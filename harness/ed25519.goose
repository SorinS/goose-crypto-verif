// Ed25519's point arithmetic (RFC 8032), exported for SAW: goose-crypto's
// extended-coordinate addition and doubling on Curve25519's field
// (bignum/ed25519.goose, over bignum/x25519.goose's field operations).
// Built at goose's -O0 (GOOSE_FLAGS="--no-inline-fns -O0") so that every
// function stays a function for the proofs' overrides.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.ed25519;

export "verif_ed_add" fn add(p: const bignum::EdPoint&, q: const bignum::EdPoint&, r: bignum::EdPoint&) { r = bignum::ed_add(p, q); }
export "verif_ed_dbl" fn dbl(p: const bignum::EdPoint&, r: bignum::EdPoint&) { r = bignum_detail::ed_dbl(p); }
export "verif_ed_madd" fn madd(p: const bignum::EdPoint&, q: const bignum_detail::EdNiels&, r: bignum::EdPoint&) { r = bignum_detail::ed_madd(p, q); }
export "verif_ed_msub" fn msub(p: const bignum::EdPoint&, q: const bignum_detail::EdNiels&, r: bignum::EdPoint&) {
    let s = bignum_detail::ed_msub_p1p1(p, q);
    r = bignum_detail::ed_to_p3(s);
}
export "verif_ed_sub" fn sub(p: const bignum::EdPoint&, q: const bignum_detail::EdCached&, r: bignum::EdPoint&) {
    let s = bignum_detail::ed_sub_p1p1(p, q);
    r = bignum_detail::ed_to_p3(s);
}
export "verif_ed_mul_base" fn mul_base(k: const u8[:], r: bignum::EdPoint&) { r = bignum::ed_mul_base(k); }
export "verif_ed_mul" fn mul(k: const u8[:], p: const bignum::EdPoint&, r: bignum::EdPoint&) { r = bignum::ed_mul(k, p); }
