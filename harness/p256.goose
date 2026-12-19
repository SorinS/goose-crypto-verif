// P-256 (FIPS 186-5, SEC 2's secp256r1), exported for SAW: goose-crypto's
// field arithmetic mod p = 2^256 - 2^224 + 2^192 + 2^96 - 1 in four 64-bit
// limbs (bignum/ec.goose's fixed-width engine at T = u64[4], with P-256's
// own Montgomery multiplication p256_mul), the conversions between bytes
// and limbs, the exponentiation that inverts, and the point formulas over
// them. Built at goose's -O0 (GOOSE_FLAGS="--no-inline-fns -O0") so that
// every function stays a function for the proofs' overrides.
//
// The curve's constants (p, R^2 mod p, the exponent) are passed in, as
// the engine passes them from its Curve, and the proofs fix them to
// P-256's.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.ec;

// The field: Montgomery multiplication and squaring (R = 2^256), addition
// and subtraction mod p (fx_add_mod, fx_sub_mod at u64[4]: fxa and fxs).
export "verif_p256_mul" fn mul(a: const u64[4]&, b: const u64[4]&, r: u64[4]&) { bignum_detail::p256_mul(r, a, b); }
export "verif_p256_sqr" fn sqr(a: const u64[4]&, r: u64[4]&) { bignum_detail::p256_sqr(r, a); }
export "verif_p256_add" fn add(a: const u64[4]&, b: const u64[4]&, p: const u64[4]&, r: u64[4]&) { bignum_detail::fx_add_mod(r, a, b, p); }
export "verif_p256_sub" fn sub(a: const u64[4]&, b: const u64[4]&, p: const u64[4]&, r: u64[4]&) { bignum_detail::fx_sub_mod(r, a, b, p); }

// Bytes and limbs: big-endian bytes into 32-bit limbs and back
// (limbs_from_be, be_from_limbs at P-256's 32 bytes and 8 limbs), and
// 32-bit limbs paired into the engine's 64-bit ones and back (load64,
// store64 at u64[4]).
export "verif_from_be" fn from_be(s: const u8[:], x: u32[8]&) { bignum::limbs_from_be(x[..], s); }
export "verif_to_be" fn to_be(x: const u32[8]&, s: u8[:]) { bignum::be_from_limbs(s, x[..]); }
export "verif_load64" fn load(x: const u32[8]&, r: u64[4]&) { bignum_detail::load64(r, x[..]); }
export "verif_store64" fn store(a: const u64[4]&, x: u32[8]&) { bignum_detail::store64(x[..], a); }

// x^e mod p in normal form (fx_pow with P-256's multiplication, special
// set), as finv runs it for e = p - 2 and ec_decode_compressed for
// (p + 1) / 4; m0i is unused on this path.
export "verif_p256_pow" fn pow(x: const u64[4]&, e: const u32[8]&, m: const u64[4]&, m0i: u64, r2: const u64[4]&, r: u64[4]&) {
    r = bignum_detail::fx_pow(x, e[..], m, m0i, r2, true);
}

// The point formulas the engine uses on P-256 (a = -3): Jacobian doubling
// (fx_jdbl), addition (fx_jadd, made complete for the one addition that
// needs it by fx_jadd_complete), mixed addition of an affine point
// (fx_jmadd), and the conversions from and to the projective coordinates
// of EcPoint (fx_to_jac, fx_from_jac). k is the curve at u64[4].
export "verif_jdbl" fn jdbl(k: const bignum_detail::FCurve<u64[4]>&, p: const bignum_detail::FPoint<u64[4]>&, r: bignum_detail::FPoint<u64[4]>&) {
    r = bignum_detail::fx_jdbl(k, p);
}
export "verif_jadd" fn jadd(k: const bignum_detail::FCurve<u64[4]>&, p: const bignum_detail::FPoint<u64[4]>&, q: const bignum_detail::FPoint<u64[4]>&, r: bignum_detail::FPoint<u64[4]>&) {
    r = bignum_detail::fx_jadd(k, p, q);
}
export "verif_jadd_complete" fn jadd_complete(k: const bignum_detail::FCurve<u64[4]>&, p: const bignum_detail::FPoint<u64[4]>&, q: const bignum_detail::FPoint<u64[4]>&, r: bignum_detail::FPoint<u64[4]>&) {
    r = bignum_detail::fx_jadd_complete(k, p, q);
}
export "verif_jmadd" fn jmadd(k: const bignum_detail::FCurve<u64[4]>&, p: const bignum_detail::FPoint<u64[4]>&, q: const bignum_detail::FPoint<u64[4]>&, r: bignum_detail::FPoint<u64[4]>&) {
    r = bignum_detail::fx_jmadd(k, p, q);
}
export "verif_to_jac" fn to_jac(k: const bignum_detail::FCurve<u64[4]>&, p: const bignum_detail::FPoint<u64[4]>&, r: bignum_detail::FPoint<u64[4]>&) {
    r = bignum_detail::fx_to_jac(k, p);
}
export "verif_from_jac" fn from_jac(k: const bignum_detail::FCurve<u64[4]>&, p: const bignum_detail::FPoint<u64[4]>&, r: bignum_detail::FPoint<u64[4]>&) {
    r = bignum_detail::fx_from_jac(k, p);
}

// The scalar multiplications on P-256's path (k with P-256's a = -3 and
// bits = 256, scalars as eight 32-bit limbs): k p in constant time by
// signed 5-bit windows (fx_mul_jac, over fx_jdbl, fx_jadd and
// fx_jadd_complete); k G from the precomputed table P256_G_TABLE by
// signed 6-bit windows (fx_mul_base_p256, over fx_jmadd; n is the
// group's order); and u1 G + u2 q in variable time for ECDSA
// verification (fx_mul2_jac_vartime, over fx_jdbl, fx_jadd_vartime and
// fx_jmadd_vartime, tab the comb's table of G's multiples).
export "verif_mul_jac" fn mul_jac(k: const bignum_detail::FCurve<u64[4]>&, s: const u32[8]&, p: const bignum_detail::FPoint<u64[4]>&, r: bignum_detail::FPoint<u64[4]>&) {
    r = bignum_detail::fx_mul_jac(k, s[..], p);
}
export "verif_mul_base" fn mul_base(k: const bignum_detail::FCurve<u64[4]>&, n: const u32[8]&, s: const u32[8]&, r: bignum_detail::FPoint<u64[4]>&) {
    r = bignum_detail::fx_mul_base_p256(k, n[..], s[..]);
}
export "verif_mul2" fn mul2(k: const bignum_detail::FCurve<u64[4]>&, tab: const bignum_detail::FPoint<u64[4]>[16]&, u1: const u32[8]&,
                            q: const bignum_detail::FPoint<u64[4]>&, u2: const u32[8]&, r: bignum_detail::FPoint<u64[4]>&) {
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

// The same on a message, hashed with the curve's hash (SHA-256 on P-256).
export "verif_ecdsa_sign_msg" fn ecdsa_sign_msg(c: const bignum::Curve&, sk: const u8[:], msg: const u8[:], out: u8[:]) -> bool {
    return bignum::ecdsa_sign_into(c, sk, msg, out);
}
export "verif_ecdsa_verify_msg" fn ecdsa_verify_msg(c: const bignum::Curve&, pk: const u8[:], msg: const u8[:], sig: const u8[:]) -> bool {
    return bignum::ecdsa_verify(c, pk, msg, sig);
}
