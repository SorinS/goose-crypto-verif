// SHA-256 and HMAC-SHA-256 whole (FIPS 180-4, RFC 2104), exported for SAW:
// goose-crypto's streaming hasher (sha256_update, sha256_pad, sha256_final)
// and hmac(256, ...), over the compression the dispatcher sha256_blocks
// picks. Built at goose's -O0 (GOOSE_FLAGS="--no-inline-fns -O0") so that
// every function stays a function for the proofs' overrides.
import std;
import crypto from "SorinS/goose-crypto@v0.9.8";
import crypto.bignum;
import crypto.bignum.sha256;
import crypto.bignum.hmac;

// SHA-256 of data.
export "verif_sha256" fn sha256(data: const u8[:], out: u8[32]&) {
    out = bignum::sha256(data);
}

// SHA-256 of a || b, through two updates (as HMAC hashes its pads).
export "verif_sha256_2" fn sha256_2(a: const u8[:], b: const u8[:], out: u8[32]&) {
    var s = bignum::sha256_init();
    bignum::sha256_update(s, a);
    bignum::sha256_update(s, b);
    out = bignum::sha256_final(s);
}

// HMAC-SHA-256(key, msg).
export "verif_hmac_sha256" fn hmac_sha256(key: const u8[:], msg: const u8[:], out: u8[32]&) {
    let t = bignum::hmac_sha256(key, msg);
    for i in 32 { out[i] = t[i]; }
}
