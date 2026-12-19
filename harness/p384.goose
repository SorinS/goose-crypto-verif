// P-384 (FIPS 186-5, SEC 2's secp384r1), exported for SAW: goose-crypto's
// field arithmetic mod p = 2^384 - 2^128 - 2^96 + 2^32 - 1 in six 64-bit
// limbs (bignum/ec.goose's fixed-width engine at T = u64[6]; P-384 has no
// reduction of its own: its products are mont.goose's mont_mul64 and
// mont_sqr64), the conversions between bytes and limbs, the
// exponentiation that inverts, the point formulas over them, and the
// scalar multiplications, ECDH and ECDSA on the curve. Built at goose's
// -O0 (GOOSE_FLAGS="--no-inline-fns -O0") so that every function stays a
// function for the proofs' overrides. A harness of its own (not
// harness/p256.goose) so that the _g6_N names of the P-256 proofs'
// functions do not move.
//
// The curve's constants (p, -1/p mod 2^64, R^2 mod p, the exponent) are
// passed in, as the engine passes them from its Curve, and the proofs fix
// them to P-384's.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.ec;

// The field: Montgomery multiplication and squaring (R = 2^384) as the
// engine calls them (fx_mont, fx_sqr at u64[6], special clear: mont_mul64
// and mont_sqr64), addition and subtraction mod p (fx_add_mod, fx_sub_mod
// at u64[6]: fxa and fxs).
export "verif_p384_mont" fn mont(a: const u64[6]&, b: const u64[6]&, m: const u64[6]&, m0i: u64, r: u64[6]&) {
    bignum_detail::fx_mont(r, a, b, m, m0i, false);
}
export "verif_p384_sqr" fn sqr(a: const u64[6]&, m: const u64[6]&, m0i: u64, r: u64[6]&) {
    bignum_detail::fx_sqr(r, a, m, m0i, false);
}
export "verif_p384_add" fn add(a: const u64[6]&, b: const u64[6]&, p: const u64[6]&, r: u64[6]&) { bignum_detail::fx_add_mod(r, a, b, p); }
export "verif_p384_sub" fn sub(a: const u64[6]&, b: const u64[6]&, p: const u64[6]&, r: u64[6]&) { bignum_detail::fx_sub_mod(r, a, b, p); }

// Bytes and limbs: big-endian bytes into 32-bit limbs and back
// (limbs_from_be, be_from_limbs at P-384's 48 bytes and 12 limbs), and
// 32-bit limbs paired into the engine's 64-bit ones and back (load64,
// store64 at u64[6]).
export "verif_from_be" fn from_be(s: const u8[:], x: u32[12]&) { bignum::limbs_from_be(x[..], s); }
export "verif_to_be" fn to_be(x: const u32[12]&, s: u8[:]) { bignum::be_from_limbs(s, x[..]); }
export "verif_load64" fn load(x: const u32[12]&, r: u64[6]&) { bignum_detail::load64(r, x[..]); }
export "verif_store64" fn store(a: const u64[6]&, x: u32[12]&) { bignum_detail::store64(x[..], a); }

// x^e mod p in normal form (fx_pow at u64[6], special clear), as finv
// runs it for e = p - 2 and ec_decode_compressed for (p + 1) / 4, and
// ninv for e = n - 2 mod n.
export "verif_p384_pow" fn pow(x: const u64[6]&, e: const u32[12]&, m: const u64[6]&, m0i: u64, r2: const u64[6]&, r: u64[6]&) {
    r = bignum_detail::fx_pow(x, e[..], m, m0i, r2, false);
}

// The point formulas the engine uses on P-384 (a = -3): Jacobian doubling
// (fx_jdbl), addition (fx_jadd, made complete for the one addition that
// needs it by fx_jadd_complete), mixed addition of an affine point
// (fx_jmadd), and the conversions from and to the projective coordinates
// of EcPoint (fx_to_jac, fx_from_jac). k is the curve at u64[6].
export "verif_jdbl" fn jdbl(k: const bignum_detail::FCurve<u64[6]>&, p: const bignum_detail::FPoint<u64[6]>&, r: bignum_detail::FPoint<u64[6]>&) {
    r = bignum_detail::fx_jdbl(k, p);
}
export "verif_jadd" fn jadd(k: const bignum_detail::FCurve<u64[6]>&, p: const bignum_detail::FPoint<u64[6]>&, q: const bignum_detail::FPoint<u64[6]>&, r: bignum_detail::FPoint<u64[6]>&) {
    r = bignum_detail::fx_jadd(k, p, q);
}
export "verif_jadd_complete" fn jadd_complete(k: const bignum_detail::FCurve<u64[6]>&, p: const bignum_detail::FPoint<u64[6]>&, q: const bignum_detail::FPoint<u64[6]>&, r: bignum_detail::FPoint<u64[6]>&) {
    r = bignum_detail::fx_jadd_complete(k, p, q);
}
export "verif_jmadd" fn jmadd(k: const bignum_detail::FCurve<u64[6]>&, p: const bignum_detail::FPoint<u64[6]>&, q: const bignum_detail::FPoint<u64[6]>&, r: bignum_detail::FPoint<u64[6]>&) {
    r = bignum_detail::fx_jmadd(k, p, q);
}
export "verif_to_jac" fn to_jac(k: const bignum_detail::FCurve<u64[6]>&, p: const bignum_detail::FPoint<u64[6]>&, r: bignum_detail::FPoint<u64[6]>&) {
    r = bignum_detail::fx_to_jac(k, p);
}
export "verif_from_jac" fn from_jac(k: const bignum_detail::FCurve<u64[6]>&, p: const bignum_detail::FPoint<u64[6]>&, r: bignum_detail::FPoint<u64[6]>&) {
    r = bignum_detail::fx_from_jac(k, p);
}

// The scalar multiplications on P-384's path (k with a = -3 and bits =
// 384, scalars as twelve 32-bit limbs): k p in constant time by signed
// 5-bit windows (fx_mul_jac, over fx_jdbl, fx_jadd and fx_jadd_complete);
// k G by the comb with four teeth over the curve's 15 affine entries
// (fx_mul_base_jac over fx_jdbl and fx_jmadd; P-384 has no table of its
// own, so fx_mul_base_table declines); and u1 G + u2 q in variable time
// for ECDSA verification (fx_mul2_jac_vartime, over fx_jdbl,
// fx_jadd_vartime and fx_jmadd_vartime, tab the comb's table).
export "verif_mul_jac" fn mul_jac(k: const bignum_detail::FCurve<u64[6]>&, s: const u32[12]&, p: const bignum_detail::FPoint<u64[6]>&, r: bignum_detail::FPoint<u64[6]>&) {
    r = bignum_detail::fx_mul_jac(k, s[..], p);
}
export "verif_mul_base" fn mul_base(k: const bignum_detail::FCurve<u64[6]>&, tab: const bignum_detail::FPoint<u64[6]>[16]&, s: const u32[12]&, r: bignum_detail::FPoint<u64[6]>&) {
    r = bignum_detail::fx_mul_base_jac(k, tab, s[..]);
}
export "verif_mul2" fn mul2(k: const bignum_detail::FCurve<u64[6]>&, tab: const bignum_detail::FPoint<u64[6]>[16]&, u1: const u32[12]&,
                            q: const bignum_detail::FPoint<u64[6]>&, u2: const u32[12]&, r: bignum_detail::FPoint<u64[6]>&) {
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

