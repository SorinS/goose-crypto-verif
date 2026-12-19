// ChaCha20 (RFC 8439), exported for SAW: the one-block function and the
// four-block scalar kernel under chacha20_xor. Both are goose-crypto's own Goose,
// with no CPU check in the way.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.chacha20;

// One 64-byte keystream block.
export "verif_chacha20_block" fn one_block(out: u8[64]&, key: const u8[:], counter: u32, nonce: const u8[:]) {
    out = bignum::chacha20_block(key, counter, nonce);
}

// Four blocks from the input words s, block j's word w in ks[4 w + j].
export "verif_chacha20_blocks4" fn blocks4(s: const u32[16]&, counter: u32, ks: u32[64]&) {
    bignum_detail::chacha20_blocks4(s, counter, ks);
}
