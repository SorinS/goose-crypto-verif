// goose-crypto's RSA and finite-field DH above the Montgomery arithmetic
// (bignum/mont.goose, rsa.goose, ffdh.goose), exported for SAW: R^2 mod m
// (mont_r2, over ct_mod_double and mont_square64), the exponentiation's
// dispatcher (mont_modexp), the 32-bit-limb Montgomery multiplication and
// reduction (mont_mul, mont_reduce), RSA's public operation, its CRT and
// checked private operation, PKCS #1 v1.5's encoding, and FFDH's
// exponentiation on bytes. Built at goose's -O0 (GOOSE_FLAGS="--no-inline-fns
// -O0") so that every function stays a function for the proofs' overrides.
// A harness of its own, so that build/mont.bc's instance names, which
// proofs/mont*.saw use, stay as they are.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.mont;
import crypto.bignum.rsa;
import crypto.bignum.ffdh;

// r = R^2 mod m, R = 2^(32 m.len).
export "verif_mont_r2" fn r2(r: u32[:], m: const u32[:]) {
    bignum::mont_r2(r, m);
}

// r = x^e mod m, every window (the dispatcher: 64-bit kernels for the
// common widths).
export "verif_mont_modexp" fn modexp(r: u32[:], x: const u32[:], e: const u32[:], m: const u32[:], m0i: u32,
                                     r2: const u32[:]) {
    bignum::mont_modexp(r, x, e, m, m0i, r2);
}

// r = x^e mod m for a public e.
export "verif_mont_modexp_public" fn modexp_public(r: u32[:], x: const u32[:], e: const u32[:], m: const u32[:],
                                                   m0i: u32, r2: const u32[:]) {
    bignum_detail::mont_modexp_public(r, x, e, m, m0i, r2);
}

// r = x mod m for x of up to 2 m.len limbs.
export "verif_mont_reduce" fn reduce(r: u32[:], x: const u32[:], m: const u32[:], m0i: u32, r2: const u32[:]) {
    bignum_detail::mont_reduce(r, x, m, m0i, r2);
}

// -1/m mod 2^32.
export "verif_mont_m0i" fn m0i(m0: u32) -> u32 { bignum::mont_m0i(m0) }

// RSA's raw public operation x^e mod n, on k-byte strings.
export "verif_rsa_public_op" fn public_op(key: const bignum::RsaPublicKey&, x: const u8[:], out: u8[:]) -> bool {
    let r, ok = bignum::rsa_public_op(key, x);
    if ok { for i in out.len { out[i] = r[i]; } }
    return ok;
}

// The CRT: mb = cb^d mod n through p and q.
export "verif_rsa_crt" fn crt(key: const bignum::RsaPrivateKey&, mb: u32[:], cb: const u32[:]) {
    bignum_detail::rsa_crt(key, mb, cb);
}

// The checked private operation: out = c^d mod n, and whether out^e == c.
export "verif_rsa_private_checked" fn private_checked(key: const bignum::RsaPrivateKey&, out: u32[:], c: const u32[:]) -> u32 {
    return bignum_detail::rsa_private_checked(key, out, c);
}

// EMSA-PKCS1-v1_5's encoding of a digest.
export "verif_pkcs1_encode" fn pkcs1_encode(em: u8[:], bits: i64, digest: const u8[:]) {
    bignum_detail::pkcs1_encode(em, bits, digest);
}

// base^x mod p on big-endian bytes.
export "verif_ffdh_modexp" fn ffdh_modexp(base: const u8[:], x: const u8[:], p: const u8[:], out: u8[:]) {
    let r = bignum::ffdh_modexp(base, x, p);
    for i in out.len { out[i] = r[i]; }
}

// RSASSA-PKCS1-v1_5 verification over a SHA-256 digest.
export "verif_rsa_verify_pkcs1_digest" fn verify_pkcs1_digest(key: const bignum::RsaPublicKey&, digest: const u8[:], sig: const u8[:]) -> bool {
    return bignum::rsa_verify_pkcs1_digest(key, digest, sig, 256);
}

// RSASSA-PKCS1-v1_5 signing of a SHA-256 digest.
export "verif_rsa_sign_pkcs1_digest" fn sign_pkcs1_digest(key: const bignum::RsaPrivateKey&, digest: const u8[:], sig: u8[:]) -> bool {
    let s, ok = bignum::rsa_sign_pkcs1_digest(key, digest, 256);
    if ok { for i in sig.len { sig[i] = s[i]; } }
    return ok;
}

// RSASSA-PSS with SHA-256 and MGF1-SHA-256, a 32-byte salt: signing with
// the salt given, and verification.
export "verif_rsa_sign_pss_digest_with_salt" fn sign_pss_digest(key: const bignum::RsaPrivateKey&, digest: const u8[:], salt: const u8[:],
                                                                 sig: u8[:]) -> bool {
    let s, ok = bignum::rsa_sign_pss_digest_with_salt(key, digest, salt, 256);
    if ok { for i in sig.len { sig[i] = s[i]; } }
    return ok;
}
export "verif_rsa_verify_pss_digest" fn verify_pss_digest(key: const bignum::RsaPublicKey&, digest: const u8[:], sig: const u8[:]) -> bool {
    return bignum::rsa_verify_pss_digest(key, digest, sig, 256, 32);
}

// RSAES-OAEP with SHA-256 and MGF1-SHA-256, the empty label: encryption with
// the seed given, and decryption (the message's length, or -1).
export "verif_rsa_encrypt_oaep_with_seed" fn encrypt_oaep(key: const bignum::RsaPublicKey&, msg: const u8[:], seed: const u8[:],
                                                          out: u8[:]) {
    let c = bignum::rsa_encrypt_oaep_with_seed(key, msg, seed, 256, "", 0);
    for i in out.len { out[i] = c[i]; }
}
export "verif_rsa_decrypt_oaep" fn decrypt_oaep(key: const bignum::RsaPrivateKey&, ct: const u8[:], out: u8[:]) -> i64 {
    let m, ok = bignum::rsa_decrypt_oaep(key, ct, 256, "", 0);
    if !ok { return -1; }
    for i in m.len { if i < out.len { out[i] = m[i]; } }
    return m.len;
}
