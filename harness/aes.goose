// AES (FIPS 197), AES-GCM (SP 800-38D) and AES's CTR and CBC modes (SP
// 800-38A), exported for SAW: goose-crypto's key schedule (aes_init), one
// block each way, the counter mode GCM runs on, GCM's set-up, encryption
// and decryption, and CBC. The proofs take the bitsliced AES and the
// table-free GHASH, the code a CPU without AES and carry-less multiply
// instructions runs. Built at goose's -O0 (GOOSE_FLAGS="--no-inline-fns
// -O0") so that every function stays a function for the proofs' overrides.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.aes;
import crypto.bignum.gcm;
import crypto.bignum.modes;

// The key schedule of a 16-, 24- or 32-byte key.
export "verif_aes_init" fn init(key: const u8[:], k: bignum::Aes&) {
    k = bignum::aes_init(key);
}

// One block each way.
export "verif_aes_encrypt_block" fn encrypt_block(k: const bignum::Aes&, blk: const u8[:], out: u8[16]&) {
    out = bignum::aes_encrypt_block(k, blk);
}
export "verif_aes_decrypt_block" fn decrypt_block(k: const bignum::Aes&, blk: const u8[:], out: u8[16]&) {
    out = bignum::aes_decrypt_block(k, blk);
}

// AES-CTR: data ^= the keystream from the 16-byte counter block iv.
export "verif_aes_ctr" fn ctr(k: const bignum::Aes&, iv: const u8[:], data: u8[:]) {
    bignum::aes_ctr(k, iv, data);
}

// AES-CBC, whole blocks, in place.
export "verif_aes_cbc_encrypt" fn cbc_encrypt(k: const bignum::Aes&, iv: const u8[:], data: u8[:]) {
    bignum::cbc_encrypt(k, iv, data);
}
export "verif_aes_cbc_decrypt" fn cbc_decrypt(k: const bignum::Aes&, iv: const u8[:], data: u8[:]) {
    bignum::cbc_decrypt(k, iv, data);
}

// GCM's set-up: the key schedule and the hash key's powers.
export "verif_gcm_init" fn gcm_init(key: const u8[:], g: bignum::AesGcm&) {
    g = bignum::aes_gcm_init(key);
}

// GCM encryption: data encrypted in place, the tag out.
export "verif_gcm_encrypt" fn gcm_encrypt(g: const bignum::AesGcm&, nonce: const u8[:], aad: const u8[:], data: u8[:], tag: u8[16]&) {
    tag = bignum::aes_gcm_encrypt(g, nonce, aad, data);
}

// GCM decryption: data decrypted in place when the tag matches (true),
// zeroed when it does not (false).
export "verif_gcm_decrypt" fn gcm_decrypt(g: const bignum::AesGcm&, nonce: const u8[:], aad: const u8[:], data: u8[:], tag: const u8[:]) -> bool {
    return bignum::aes_gcm_decrypt(g, nonce, aad, data, tag);
}

// The one-shot forms TLS calls: the ciphertext and the tag into out
// (plaintext length + 16 bytes), and back (out takes the plaintext; false
// and out untouched when refused).
export "verif_aes_gcm_seal" fn gcm_seal(key: const u8[:], nonce: const u8[:], aad: const u8[:], pt: const u8[:], out: u8[:]) {
    let s = bignum::aes_gcm_seal(key, nonce, aad, pt);
    for i in out.len { out[i] = s[i]; }
}
export "verif_aes_gcm_open" fn gcm_open(key: const u8[:], nonce: const u8[:], aad: const u8[:], sealed: const u8[:], out: u8[:]) -> bool {
    let p, ok = bignum::aes_gcm_open(key, nonce, aad, sealed);
    if !ok { return false; }
    for i in out.len { out[i] = p[i]; }
    return true;
}
