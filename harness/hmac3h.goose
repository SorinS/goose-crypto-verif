// HMAC-SHA-512 and HMAC-SHA-384 through goose-crypto's fixed-size,
// allocation-free helpers, exported for SAW: hmac_sha512_3 (the key, then
// a || b || c as the message: TLS 1.3's HKDF-Expand calls it with the
// previous block, the info and the counter) and its one-message callers
// hmac_sha384_48 and hmac_sha512_64 (HKDF-Extract's), over the
// compression the dispatcher sha512_blocks picks. Built at goose's -O0
// (GOOSE_FLAGS="--no-inline-fns -O0") so that every function stays a
// function for the proofs' overrides. A harness of its own, so that
// sha512h's function names (their _g6_N suffixes) stay as they are.
import std;
import crypto from "SorinS/goose-crypto@v0.9.8";
import crypto.bignum;
import crypto.bignum.sha512;
import crypto.bignum.hmac;

// hmac_sha512_3(bits, key, a, b, c): bits 384 or 512.
export "verif_hmac_sha512_3" fn hmac_sha512_3(bits: i64, key: const u8[:], a: const u8[:], b: const u8[:], c: const u8[:], out: u8[64]&) {
    out = bignum::hmac_sha512_3(bits, key, a, b, c);
}

// HMAC-SHA-384(key, msg), 48 bytes.
export "verif_hmac_sha384_48" fn hmac_sha384_48(key: const u8[:], msg: const u8[:], out: u8[48]&) {
    out = bignum::hmac_sha384_48(key, msg);
}

// HMAC-SHA-512(key, msg), 64 bytes.
export "verif_hmac_sha512_64" fn hmac_sha512_64(key: const u8[:], msg: const u8[:], out: u8[64]&) {
    out = bignum::hmac_sha512_64(key, msg);
}
