// Ed25519's encoding and decoding, its scalars mod L, signing and
// verification (RFC 8032 §5.1), exported for SAW: goose-crypto's
// bignum/ed25519.goose above the point formulas and scalar
// multiplications that harness/ed25519.goose exports. A harness of its
// own: exports added to harness/ed25519.goose would rename the functions
// its proofs name (goose numbers them, _g6_N, in the order it meets them).
// Built at goose's -O0 (GOOSE_FLAGS="--no-inline-fns -O0") so that every
// function stays a function for the proofs' overrides.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.ed25519;

export "verif_ed_encode" fn encode(p: const bignum::EdPoint&, out: u8[32]&) { out = bignum::ed_encode(p); }
export "verif_ed_decode" fn decode(s: const u8[:], r: bignum::EdPoint&) -> bool {
    let p, ok = bignum::ed_decode(s);
    r = p;
    return ok;
}
export "verif_ed_reduce" fn reduce(x: const u8[:], out: u8[32]&) { out = bignum::ed_reduce(x); }
export "verif_ed_muladd" fn muladd(r: const u8[:], k: const u8[:], a: const u8[:], out: u8[32]&) { out = bignum_detail::ed_muladd(r, k, a); }
export "verif_ed25519_public" fn public(seed: const u8[:], out: u8[32]&) { out = bignum::ed25519_public(seed); }
export "verif_ed25519_sign" fn sign(seed: const u8[:], msg: const u8[:], out: u8[64]&) { out = bignum::ed25519_sign(seed, msg); }
export "verif_ed25519_verify_strict" fn verify_strict(pk: const u8[:], msg: const u8[:], sig: const u8[:]) -> bool {
    return bignum::ed25519_verify_strict(pk, msg, sig);
}
export "verif_ed25519_verify" fn verify(pk: const u8[:], msg: const u8[:], sig: const u8[:]) -> bool {
    return bignum::ed25519_verify(pk, msg, sig);
}
