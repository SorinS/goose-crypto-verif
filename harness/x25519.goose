// X25519 (RFC 7748), exported for SAW: goose-crypto's field arithmetic
// mod 2^255 - 19 in five 51-bit limbs (bignum/x25519.goose), the inversion
// and the X25519 function over it. Built at goose's -O0
// (GOOSE_FLAGS="--no-inline-fns -O0") so that every function stays a
// function for the proofs' overrides.
import std;
import crypto from "SorinS/goose-crypto@v0.9.8";
import crypto.bignum;
import crypto.bignum.x25519;

export "verif_fe_add" fn add(f: const bignum::Fe&, g: const bignum::Fe&, h: bignum::Fe&) { h = bignum::fe_add(f, g); }
export "verif_fe_sub" fn sub(f: const bignum::Fe&, g: const bignum::Fe&, h: bignum::Fe&) { h = bignum::fe_sub(f, g); }
export "verif_fe_carry" fn carry(h: bignum::Fe&) { bignum::fe_carry(h); }
export "verif_fe_mul" fn mul(f: const bignum::Fe&, g: const bignum::Fe&, h: bignum::Fe&) { h = bignum::fe_mul(f, g); }
export "verif_fe_sq" fn sq(f: const bignum::Fe&, h: bignum::Fe&) { h = bignum::fe_sq(f); }
export "verif_fe_mul_a24" fn mul_a24(f: const bignum::Fe&, h: bignum::Fe&) { h = bignum::fe_mul_a24(f); }
export "verif_fe_cswap" fn cswap(f: bignum::Fe&, g: bignum::Fe&, bit: i64) { bignum::fe_cswap(f, g, bit); }
export "verif_fe_from_bytes" fn from_bytes(s: const u8[:], h: bignum::Fe&) { h = bignum::fe_from_bytes(s); }
export "verif_fe_to_bytes" fn to_bytes(f: const bignum::Fe&, out: u8[32]&) { out = bignum::fe_to_bytes(f); }
export "verif_fe_invert" fn invert(f: const bignum::Fe&, h: bignum::Fe&) { h = bignum::fe_invert(f); }
export "verif_x25519" fn x25519(scalar: const u8[:], u: const u8[:], out: u8[32]&) { out = bignum::x25519(scalar, u); }
