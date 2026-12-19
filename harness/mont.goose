// goose-crypto's Montgomery arithmetic (bignum/mont.goose), exported for
// SAW: the 64-bit-limb multiplication and squaring at the widths its
// callers use (4, 6 and 9 limbs for P-256's, P-384's and P-521's generic
// field paths, 8 to 64 for RSA's and finite-field DH's moduli and primes), the
// conditional subtraction under them, -1/m mod 2^64, and the
// exponentiations on 32-bit limbs that pick the 64-bit kernels. Built at
// goose's -O0 (GOOSE_FLAGS="--no-inline-fns -O0") so that every function
// stays a function for the proofs' overrides.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.mont;

// r = a b / 2^(64 N) mod m, N 64-bit limbs.
export "verif_mont_mul64_4" fn mul4(r: u64[4]&, a: const u64[4]&, b: const u64[4]&, m: const u64[4]&, m0i: u64) {
    bignum_detail::mont_mul64(r, a, b, m, m0i);
}
export "verif_mont_mul64_6" fn mul6(r: u64[6]&, a: const u64[6]&, b: const u64[6]&, m: const u64[6]&, m0i: u64) {
    bignum_detail::mont_mul64(r, a, b, m, m0i);
}
export "verif_mont_mul64_8" fn mul8(r: u64[8]&, a: const u64[8]&, b: const u64[8]&, m: const u64[8]&, m0i: u64) {
    bignum_detail::mont_mul64(r, a, b, m, m0i);
}
export "verif_mont_mul64_16" fn mul16(r: u64[16]&, a: const u64[16]&, b: const u64[16]&, m: const u64[16]&, m0i: u64) {
    bignum_detail::mont_mul64(r, a, b, m, m0i);
}
export "verif_mont_mul64_32" fn mul32(r: u64[32]&, a: const u64[32]&, b: const u64[32]&, m: const u64[32]&, m0i: u64) {
    bignum_detail::mont_mul64(r, a, b, m, m0i);
}

// r = a^2 / 2^(64 N) mod m, with the square's own shape.
export "verif_mont_sqr64_6" fn sqr6(r: u64[6]&, a: const u64[6]&, m: const u64[6]&, m0i: u64) {
    let w: u64[12] = [0; 12];
    bignum_detail::mont_sqr64(r, a, m, m0i, w);
}
export "verif_mont_sqr64_8" fn sqr8(r: u64[8]&, a: const u64[8]&, m: const u64[8]&, m0i: u64) {
    let w: u64[16] = [0; 16];
    bignum_detail::mont_sqr64(r, a, m, m0i, w);
}
export "verif_mont_sqr64_32" fn sqr32(r: u64[32]&, a: const u64[32]&, m: const u64[32]&, m0i: u64) {
    let w: u64[64] = [0; 64];
    bignum_detail::mont_sqr64(r, a, m, m0i, w);
}

// -1/m mod 2^64 from m's low two 32-bit limbs, and -1/m mod 2^32.
export "verif_mont_m0i64" fn m0i64(m: const u32[:]) -> u64 { bignum_detail::mont_m0i64(m) }
export "verif_mont_m0i" fn m0i(m0: u32) -> u32 { bignum::mont_m0i(m0) }

// r = x^e mod m on 32-bit limbs: every window (secret e), and e's bits
// branched on (public e).
export "verif_mont_modexp" fn modexp(r: u32[:], x: const u32[:], e: const u32[:], m: const u32[:], m0i: u32,
                                     r2: const u32[:]) {
    bignum::mont_modexp(r, x, e, m, m0i, r2);
}
export "verif_mont_modexp_public" fn modexp_public(r: u32[:], x: const u32[:], e: const u32[:], m: const u32[:],
                                                   m0i: u32, r2: const u32[:]) {
    bignum_detail::mont_modexp_public(r, x, e, m, m0i, r2);
}

// 9 limbs: P-521's generic field arithmetic (fx_mont, fx_sqr for u64[9]).
export "verif_mont_mul64_9" fn mul9(r: u64[9]&, a: const u64[9]&, b: const u64[9]&, m: const u64[9]&, m0i: u64) {
    bignum_detail::mont_mul64(r, a, b, m, m0i);
}
export "verif_mont_sqr64_9" fn sqr9(r: u64[9]&, a: const u64[9]&, m: const u64[9]&, m0i: u64) {
    let w: u64[18] = [0; 18];
    bignum_detail::mont_sqr64(r, a, m, m0i, w);
}
