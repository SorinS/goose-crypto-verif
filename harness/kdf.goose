// HKDF (RFC 5869), TLS 1.3's HKDF-Expand-Label and Derive-Secret (RFC 8446
// §7.1) and PBKDF2 (RFC 8018 §5.2), exported for SAW: goose-crypto's
// hkdf_extract and hkdf_expand (over hmac, the path TLS 1.3's key schedule
// takes), hkdf_extract_into and hkdf_expand_into (over the fixed-size
// HMACs), tls's hkdf_expand_label and derive_secret, and pbkdf2, over the
// compressions the dispatchers sha256_blocks, sha512_blocks and sha1_blocks
// pick. Built at goose's -O0 (GOOSE_FLAGS="--no-inline-fns -O0") so that
// every function stays a function for the proofs' overrides.
import std;
import crypto from "SorinS/goose-crypto@v0.9.8";
import crypto.bignum;
import crypto.bignum.hmac;
import crypto.bignum.kdf;
import crypto.tls.schedule;

// HKDF-Extract(salt, ikm) with the hash `bits`, into out (the hash's
// length).
export "verif_hkdf_extract" fn hkdf_extract(bits: i64, salt: const u8[:], ikm: const u8[:], out: u8[:]) {
    let t = bignum::hkdf_extract(bits, salt, ikm);
    for i in out.len { out[i] = t[i]; }
}

// HKDF-Expand(prk, info, out.len) with the hash `bits`, into out.
export "verif_hkdf_expand" fn hkdf_expand(bits: i64, prk: const u8[:], info: const u8[:], out: u8[:]) {
    let t = bignum::hkdf_expand(bits, prk, info, out.len);
    for i in out.len { out[i] = t[i]; }
}

// The same through the zero-allocation paths.
export "verif_hkdf_extract_into" fn hkdf_extract_into(bits: i64, salt: const u8[:], ikm: const u8[:], out: u8[:]) -> bool {
    return bignum::hkdf_extract_into(bits, salt, ikm, out);
}
export "verif_hkdf_expand_into" fn hkdf_expand_into(bits: i64, prk: const u8[:], info: const u8[:], out: u8[:]) -> bool {
    return bignum::hkdf_expand_into(bits, prk, info, out);
}

// TLS 1.3's HKDF-Expand-Label(secret, label, context, out.len), "tls13 "
// put before the label by tls.
export "verif_hkdf_expand_label" fn hkdf_expand_label(bits: i64, secret: const u8[:], label: const u8[:], context: const u8[:], out: u8[:]) {
    let t = tls::hkdf_expand_label(bits, secret, label, context, out.len);
    for i in out.len { out[i] = t[i]; }
}

// TLS 1.3's Derive-Secret(secret, label, transcript hash), into out (the
// hash's length).
export "verif_derive_secret" fn derive_secret(bits: i64, secret: const u8[:], label: const u8[:], th: const u8[:], out: u8[:]) {
    let t = tls::derive_secret(bits, secret, label, th);
    for i in out.len { out[i] = t[i]; }
}

// PBKDF2 with HMAC over the hash `bits`: out.len bytes from iter
// iterations.
export "verif_pbkdf2" fn pbkdf2(bits: i64, password: const u8[:], salt: const u8[:], iter: i64, out: u8[:]) {
    let t = bignum::pbkdf2(bits, password, salt, iter, out.len);
    for i in out.len { out[i] = t[i]; }
}
