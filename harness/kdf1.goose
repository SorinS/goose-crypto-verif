// PBKDF2 with HMAC-SHA-1 (RFC 8018 §5.2; RFC 6070's vectors), exported for
// SAW: goose-crypto's pbkdf2(160, ...) and its iterations,
// pbkdf2_iter_sha1, over the compression the dispatcher sha1_blocks picks.
// A harness of its own (harness/kdf.goose has SHA-256's), so that its
// loop's cut (harness/kdf1.cuts) leaves build/kdf.bc as its proofs have
// it. Built at goose's -O0 (GOOSE_FLAGS="--no-inline-fns -O0") so that
// every function stays a function for the proofs' overrides.
import std;
import crypto from "SorinS/goose-crypto@v0.9.8";
import crypto.bignum;
import crypto.bignum.kdf;

// PBKDF2 with HMAC over the hash `bits`: out.len bytes from iter
// iterations.
export "verif_pbkdf2" fn pbkdf2(bits: i64, password: const u8[:], salt: const u8[:], iter: i64, out: u8[:]) {
    let t = bignum::pbkdf2(bits, password, salt, iter, out.len);
    for i in out.len { out[i] = t[i]; }
}
