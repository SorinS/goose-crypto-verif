// SHA-224 and HMAC-SHA-224 whole (FIPS 180-4, RFC 2104), exported for SAW:
// goose-crypto's sha224 (sha224_init, then SHA-256's sha256_update and
// sha256_pad, and sha224_final) and hmac(224, ...), over the compression
// the dispatcher sha256_blocks picks. Built at goose's -O0
// (GOOSE_FLAGS="--no-inline-fns -O0") so that every function stays a
// function for the proofs' overrides. A harness of its own, so that
// sha256h's function names (their _g6_N suffixes) stay as they are.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.sha256;
import crypto.bignum.hmac;

// SHA-224 of data.
export "verif_sha224" fn sha224(data: const u8[:], out: u8[28]&) {
    out = bignum::sha224(data);
}

// HMAC-SHA-224(key, msg), through hmac(224, ...).
export "verif_hmac_sha224" fn hmac_sha224(key: const u8[:], msg: const u8[:], out: u8[28]&) {
    let t = bignum::hmac(224, key, msg);
    for i in 28 { out[i] = t[i]; }
}
