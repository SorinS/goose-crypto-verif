// Ed25519's point arithmetic (RFC 8032), exported for SAW: goose-crypto's
// extended-coordinate addition and doubling on Curve25519's field
// (bignum/ed25519.goose, over bignum/x25519.goose's field operations).
// Built at goose's -O0 (GOOSE_FLAGS="--no-inline-fns -O0") so that every
// function stays a function for the proofs' overrides.
import std;
import crypto from "SorinS/goose-crypto@v0.9.8";
import crypto.bignum;
import crypto.bignum.ed25519;

export "verif_ed_add" fn add(p: const bignum::EdPoint&, q: const bignum::EdPoint&, r: bignum::EdPoint&) { r = bignum::ed_add(p, q); }
export "verif_ed_dbl" fn dbl(p: const bignum::EdPoint&, r: bignum::EdPoint&) { r = bignum::ed_dbl(p); }
