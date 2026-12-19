// SHA-1 and HMAC-SHA-1 (FIPS 180-4, RFC 2104), exported for SAW: the
// compression sha1_blocks (its software path: every round written out in
// it, under the CPU checks), goose-crypto's streaming hasher (sha1_update,
// sha1_final) and hmac(160, ...). Built at goose's -O0 (GOOSE_FLAGS=
// "--no-inline-fns -O0") so that every function stays a function for the
// proofs' overrides.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.sha1;
import crypto.bignum.hmac;

// The compression over the blocks of data.
export "verif_sha1_blocks" fn blocks(st: u32[5]&, data: const u8[:]) {
    bignum_detail::sha1_blocks(st, data);
}

// SHA-1 of data.
export "verif_sha1" fn sha1(data: const u8[:], out: u8[20]&) {
    out = bignum::sha1(data);
}

// SHA-1 of a || b, through two updates (as HMAC hashes its pads).
export "verif_sha1_2" fn sha1_2(a: const u8[:], b: const u8[:], out: u8[20]&) {
    var s = bignum::sha1_init();
    bignum::sha1_update(s, a);
    bignum::sha1_update(s, b);
    out = bignum::sha1_final(s);
}

// HMAC-SHA-1(key, msg), through hmac(160, ...).
export "verif_hmac_sha1" fn hmac_sha1(key: const u8[:], msg: const u8[:], out: u8[20]&) {
    let t = bignum::hmac(160, key, msg);
    for i in 20 { out[i] = t[i]; }
}
