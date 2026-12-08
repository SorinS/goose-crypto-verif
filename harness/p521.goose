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
import crypto from "SorinS/goose-crypto@v0.9.8";
import crypto.bignum;
import crypto.bignum.ec;

// The field: P-521's product and square (fx_mont and fx_sqr at u64[9]
// with the special flag set: p521_mul, p521_sqr), the fold they end with,
// and addition and subtraction mod p.
export "verif_p521_mul" fn mul(a: const u64[9]&, b: const u64[9]&, r: u64[9]&) { bignum::p521_mul(r, a, b); }
export "verif_p521_sqr" fn sqr(a: const u64[9]&, r: u64[9]&) { bignum::p521_sqr(r, a); }
export "verif_p521_fold" fn fold(t: const u64[18]&, r: u64[9]&) { bignum::p521_fold(r, t); }
export "verif_p521_mont" fn mont(a: const u64[9]&, b: const u64[9]&, m: const u64[9]&, m0i: u64, r: u64[9]&) {
    bignum::fx_mont(r, a, b, m, m0i, true);
}
export "verif_p521_sqrf" fn sqrf(a: const u64[9]&, m: const u64[9]&, m0i: u64, r: u64[9]&) {
    bignum::fx_sqr(r, a, m, m0i, true);
}
export "verif_p521_add" fn add(a: const u64[9]&, b: const u64[9]&, p: const u64[9]&, r: u64[9]&) { bignum::fx_add_mod(r, a, b, p); }
export "verif_p521_sub" fn sub(a: const u64[9]&, b: const u64[9]&, p: const u64[9]&, r: u64[9]&) { bignum::fx_sub_mod(r, a, b, p); }

// Bytes and limbs: P-521's 66 bytes into its 18 32-bit limbs and back,
// and the 64-bit pairs.
export "verif_from_be" fn from_be(s: const u8[:], x: u32[18]&) { bignum::limbs_from_be(x[..], s); }
export "verif_to_be" fn to_be(x: const u32[18]&, s: u8[:]) { bignum::be_from_limbs(s, x[..]); }
export "verif_load64" fn load(x: const u32[18]&, r: u64[9]&) { bignum::load64(r, x[..]); }
export "verif_store64" fn store(a: const u64[9]&, x: u32[18]&) { bignum::store64(x[..], a); }

// x^e mod p (fx_pow at u64[9], special set), as finv runs it.
export "verif_p521_pow" fn pow(x: const u64[9]&, e: const u32[18]&, m: const u64[9]&, m0i: u64, r2: const u64[9]&, r: u64[9]&) {
    r = bignum::fx_pow(x, e[..], m, m0i, r2, true);
}
