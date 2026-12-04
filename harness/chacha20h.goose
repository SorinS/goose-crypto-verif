// ChaCha20, Poly1305 and ChaCha20-Poly1305 (RFC 8439) whole, exported for
// SAW: goose-crypto's chacha20_xor over the four-block kernel, poly1305 and
// the AEAD's encryption and decryption. Built at goose's -O0
// (GOOSE_FLAGS="--no-inline-fns -O0") so that every function stays a
// function for the proofs' overrides.
import std;
import crypto from "SorinS/goose-crypto@v0.9.8";
import crypto.bignum;
import crypto.bignum.chacha20;

// data ^= the keystream from block `counter`.
export "verif_chacha20_xor" fn xor(key: const u8[:], counter: u32, nonce: const u8[:], data: u8[:]) {
    bignum::chacha20_xor(key, counter, nonce, data);
}

// Poly1305(key, msg).
export "verif_poly1305" fn poly(key: const u8[:], msg: const u8[:], out: u8[16]&) {
    out = bignum::poly1305(key, msg);
}

// ChaCha20-Poly1305: data encrypted in place, the tag out.
export "verif_aead_encrypt" fn aead_encrypt(key: const u8[:], nonce: const u8[:], aad: const u8[:], data: u8[:], tag: u8[16]&) {
    tag = bignum::chacha20_poly1305_encrypt(key, nonce, aad, data);
}

// ChaCha20-Poly1305 decryption: data decrypted in place when the tag
// matches (true), zeroed when it does not (false).
export "verif_aead_decrypt" fn aead_decrypt(key: const u8[:], nonce: const u8[:], aad: const u8[:], data: u8[:], tag: const u8[:]) -> bool {
    return bignum::chacha20_poly1305_decrypt(key, nonce, aad, data, tag);
}
