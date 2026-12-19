// SHA-512, SHA-384, SHA-512/224, SHA-512/256 and HMAC-SHA-512 and
// HMAC-SHA-384 whole (FIPS 180-4, RFC 2104), exported for SAW:
// goose-crypto's streaming hasher (sha512_update, sha512_pad, and the
// finals of each length) and hmac_sha512_3, over the compression the
// dispatcher sha512_blocks picks. Built at goose's -O0 (GOOSE_FLAGS=
// "--no-inline-fns -O0") so that every function stays a function for the
// proofs' overrides.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.sha512;
import crypto.bignum.hmac;

// SHA-512 of data (its digest comes back on goose's data stack).
export "verif_sha512" fn sha512(data: const u8[:], out: u8[64]&) {
    let t = bignum::sha512(data);
    for i in 64 { out[i] = t[i]; }
}

// SHA-384 of data.
export "verif_sha384" fn sha384(data: const u8[:], out: u8[48]&) {
    let t = bignum::sha384(data);
    for i in 48 { out[i] = t[i]; }
}

// SHA-512/256 of data (the fixed-size one-shot).
export "verif_sha512_256" fn sha512_256(data: const u8[:], out: u8[32]&) {
    out = bignum::sha512_256(data);
}

// SHA-512/224 of data, as hash_bits names it (HASH_SHA512_224).
export "verif_sha512_224" fn sha512_224(data: const u8[:], out: u8[28]&) {
    var s = bignum::sha512_224_init();
    bignum::sha512_update(s, data);
    let t = bignum::sha512_224_final(s);     // sha512_final takes only sha512_init's (1.0)
    for i in 28 { out[i] = t[i]; }
}

// SHA-512 of a || b || c || d, through four updates: Ed25519's ed_hram
// (dom2 prefix, empty for plain Ed25519, then R || A || M or prefix || M),
// and HMAC's pads.
export "verif_sha512_4" fn sha512_4(a: const u8[:], b: const u8[:], c: const u8[:], d: const u8[:], out: u8[64]&) {
    var s = bignum::sha512_init();
    bignum::sha512_update(s, a);
    bignum::sha512_update(s, b);
    bignum::sha512_update(s, c);
    bignum::sha512_update(s, d);
    let t = bignum::sha512_final(s);
    for i in 64 { out[i] = t[i]; }
}

// HMAC-SHA-512(key, msg).
export "verif_hmac_sha512" fn hmac_sha512(key: const u8[:], msg: const u8[:], out: u8[64]&) {
    let t = bignum::hmac_sha512(key, msg);
    for i in 64 { out[i] = t[i]; }
}

// HMAC-SHA-384(key, msg).
export "verif_hmac_sha384" fn hmac_sha384(key: const u8[:], msg: const u8[:], out: u8[48]&) {
    let t = bignum::hmac_sha384(key, msg);
    for i in 48 { out[i] = t[i]; }
}
