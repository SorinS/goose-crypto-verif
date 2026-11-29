// Pieces of gslib's SHA-256 software compression, each its own C function,
// to check one at a time (and to see what the C makes of each).
import std;
import gslib from "SorinS/gslib@v0.9.5";
import gslib.crypto.bignum;
import gslib.crypto.bignum.sha256;

// One round: s = [a, b, c, d, e, f, g, h, kw, xbc]; d, h and s[9] (xab) change.
export "verif_sha256_round" fn round(s: u32[10]&) {
    var d = s[3]; var h = s[7]; var xab: u32 = 0;
    bignum::sha256_round(s[0], s[1], s[2], d, s[4], s[5], s[6], h, s[8], xab, s[9], bignum::sha256_rot());
    s[3] = d; s[7] = h; s[9] = xab;
}

// One big-endian word load.
export "verif_sha_ld32be" fn ld32be(p: const u8[:]) -> u32 { bignum::sha_ld32be(p, 0) }

// One schedule step: s = [w0, w1, w9, w14]; w0 changes.
export "verif_sha256_sched" fn sched(s: u32[4]&) {
    var w0 = s[0];
    bignum::sha256_sched(w0, s[1], s[2], s[3]);
    s[0] = w0;
}

// Eight rounds: s = [a..h, x0, x1, kw0..kw7]; a..h and x0, x1 change.
export "verif_sha256_8" fn rounds8(s: u32[18]&) {
    var a = s[0]; var b = s[1]; var c = s[2]; var d = s[3];
    var e = s[4]; var f = s[5]; var g = s[6]; var h = s[7];
    var x0 = s[8]; var x1 = s[9];
    bignum::sha256_8(a, b, c, d, e, f, g, h, x0, x1, bignum::sha256_rot(),
                     s[10], s[11], s[12], s[13], s[14], s[15], s[16], s[17]);
    s[0] = a; s[1] = b; s[2] = c; s[3] = d; s[4] = e; s[5] = f; s[6] = g; s[7] = h;
    s[8] = x0; s[9] = x1;
}
