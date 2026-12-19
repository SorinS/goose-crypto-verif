// P-521 (FIPS 186-5, SEC 2's secp521r1), exported for SAW: goose-crypto's
// field arithmetic mod p = 2^521 - 1 in nine 64-bit limbs (bignum/
// ec.goose's fixed-width engine at T = u64[9], with P-521's own plain-form
// multiplication p521_mul, squaring p521_sqr and reduction p521_fold: the
// curve's special flag is set, and its elements are in plain form, R =
// 1), fx_add_mod and fx_sub_mod at u64[9], and the conversions. Built at
// goose's -O0 (GOOSE_FLAGS="--no-inline-fns -O0") so that every function
// stays a function for the proofs' overrides; a harness of its own so
// that the other curves' _g6_N names do not move.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.ec;

// The field: P-521's product and square (fx_mont and fx_sqr at u64[9]
// with the special flag set: p521_mul, p521_sqr), the fold they end with,
// and addition and subtraction mod p.
export "verif_p521_mul" fn mul(a: const u64[9]&, b: const u64[9]&, r: u64[9]&) { bignum_detail::p521_mul(r, a, b); }
export "verif_p521_sqr" fn sqr(a: const u64[9]&, r: u64[9]&) { bignum_detail::p521_sqr(r, a); }
export "verif_p521_fold" fn fold(t: const u64[18]&, r: u64[9]&) { bignum_detail::p521_fold(r, t); }
export "verif_p521_mont" fn mont(a: const u64[9]&, b: const u64[9]&, m: const u64[9]&, m0i: u64, r: u64[9]&) {
    bignum_detail::fx_mont(r, a, b, m, m0i, true);
}
export "verif_p521_sqrf" fn sqrf(a: const u64[9]&, m: const u64[9]&, m0i: u64, r: u64[9]&) {
    bignum_detail::fx_sqr(r, a, m, m0i, true);
}
export "verif_p521_add" fn add(a: const u64[9]&, b: const u64[9]&, p: const u64[9]&, r: u64[9]&) { bignum_detail::fx_add_mod(r, a, b, p); }
export "verif_p521_sub" fn sub(a: const u64[9]&, b: const u64[9]&, p: const u64[9]&, r: u64[9]&) { bignum_detail::fx_sub_mod(r, a, b, p); }

// Bytes and limbs: P-521's 66 bytes into its 18 32-bit limbs and back,
// and the 64-bit pairs.
export "verif_from_be" fn from_be(s: const u8[:], x: u32[18]&) { bignum::limbs_from_be(x[..], s); }
export "verif_to_be" fn to_be(x: const u32[18]&, s: u8[:]) { bignum::be_from_limbs(s, x[..]); }
export "verif_load64" fn load(x: const u32[18]&, r: u64[9]&) { bignum_detail::load64(r, x[..]); }
export "verif_store64" fn store(a: const u64[9]&, x: u32[18]&) { bignum_detail::store64(x[..], a); }

// x^e mod p (fx_pow at u64[9], special set), as finv runs it.
export "verif_p521_pow" fn pow(x: const u64[9]&, e: const u32[18]&, m: const u64[9]&, m0i: u64, r2: const u64[9]&, r: u64[9]&) {
    r = bignum_detail::fx_pow(x, e[..], m, m0i, r2, true);
}

// The point formulas the engine uses on P-521 (a = -3): Jacobian doubling
// (fx_jdbl), addition (fx_jadd, made complete for the one addition that
// needs it by fx_jadd_complete), mixed addition of an affine point
// (fx_jmadd), and the conversions from and to the projective coordinates
// of EcPoint (fx_to_jac, fx_from_jac). k is the curve at u64[9].
export "verif_jdbl" fn jdbl(k: const bignum_detail::FCurve<u64[9]>&, p: const bignum_detail::FPoint<u64[9]>&, r: bignum_detail::FPoint<u64[9]>&) {
    r = bignum_detail::fx_jdbl(k, p);
}
export "verif_jadd" fn jadd(k: const bignum_detail::FCurve<u64[9]>&, p: const bignum_detail::FPoint<u64[9]>&, q: const bignum_detail::FPoint<u64[9]>&, r: bignum_detail::FPoint<u64[9]>&) {
    r = bignum_detail::fx_jadd(k, p, q);
}
export "verif_jadd_complete" fn jadd_complete(k: const bignum_detail::FCurve<u64[9]>&, p: const bignum_detail::FPoint<u64[9]>&, q: const bignum_detail::FPoint<u64[9]>&, r: bignum_detail::FPoint<u64[9]>&) {
    r = bignum_detail::fx_jadd_complete(k, p, q);
}
export "verif_jmadd" fn jmadd(k: const bignum_detail::FCurve<u64[9]>&, p: const bignum_detail::FPoint<u64[9]>&, q: const bignum_detail::FPoint<u64[9]>&, r: bignum_detail::FPoint<u64[9]>&) {
    r = bignum_detail::fx_jmadd(k, p, q);
}
export "verif_to_jac" fn to_jac(k: const bignum_detail::FCurve<u64[9]>&, p: const bignum_detail::FPoint<u64[9]>&, r: bignum_detail::FPoint<u64[9]>&) {
    r = bignum_detail::fx_to_jac(k, p);
}
export "verif_from_jac" fn from_jac(k: const bignum_detail::FCurve<u64[9]>&, p: const bignum_detail::FPoint<u64[9]>&, r: bignum_detail::FPoint<u64[9]>&) {
    r = bignum_detail::fx_from_jac(k, p);
}

// The scalar multiplications on P-521's path (k with a = -3 and bits =
// 521, scalars as eighteen 32-bit limbs): k p in constant time by signed
// 5-bit windows (fx_mul_jac, over fx_jdbl, fx_jadd and fx_jadd_complete);
// k G by the comb with four teeth over the curve's 15 affine entries
// (fx_mul_base_jac over fx_jdbl and fx_jmadd; P-521 has no table of its
// own, so fx_mul_base_table declines); and u1 G + u2 q in variable time
// for ECDSA verification (fx_mul2_jac_vartime, over fx_jdbl,
// fx_jadd_vartime and fx_jmadd_vartime, tab the comb's table).
export "verif_mul_jac" fn mul_jac(k: const bignum_detail::FCurve<u64[9]>&, s: const u32[18]&, p: const bignum_detail::FPoint<u64[9]>&, r: bignum_detail::FPoint<u64[9]>&) {
    r = bignum_detail::fx_mul_jac(k, s[..], p);
}
export "verif_mul_base" fn mul_base(k: const bignum_detail::FCurve<u64[9]>&, tab: const bignum_detail::FPoint<u64[9]>[16]&, s: const u32[18]&, r: bignum_detail::FPoint<u64[9]>&) {
    r = bignum_detail::fx_mul_base_jac(k, tab, s[..]);
}
export "verif_mul2" fn mul2(k: const bignum_detail::FCurve<u64[9]>&, tab: const bignum_detail::FPoint<u64[9]>[16]&, u1: const u32[18]&,
                            q: const bignum_detail::FPoint<u64[9]>&, u2: const u32[18]&, r: bignum_detail::FPoint<u64[9]>&) {
    r = bignum_detail::fx_mul2_jac_vartime(k, tab, u1[..], q, u2[..]);
}

// ECDH (SEC 1 §3.3.1, NIST SP 800-56A §5.7.1.2) on a curve c: the peer's
// public key decoded and validated (ec_decode), the private key checked
// (ec_scalar: 1 <= k < n), the shared point's x-coordinate into out.
export "verif_ecdh" fn ecdh(c: const bignum::Curve&, sk: const u8[:], peer: const u8[:], out: u8[:]) -> bool {
    return bignum::ecdh_shared_into(c, sk, peer, out);
}

// ECDSA (FIPS 186-5 §6.4) on a curve c with RFC 6979's deterministic
// nonces: signing a digest h made by the hash hash_id into out (r || s),
// and verifying an r || s signature on a digest with a public key.
export "verif_ecdsa_sign" fn ecdsa_sign(c: const bignum::Curve&, sk: const u8[:], h: const u8[:], hash_id: i64, out: u8[:]) -> bool {
    return bignum::ecdsa_sign_digest_into(c, sk, h, hash_id, out);
}
export "verif_ecdsa_verify" fn ecdsa_verify(c: const bignum::Curve&, pk: const u8[:], digest: const u8[:], sig: const u8[:]) -> bool {
    return bignum::ecdsa_verify_digest(c, pk, digest, sig);
}

