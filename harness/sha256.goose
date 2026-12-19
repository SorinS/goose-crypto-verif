// SHA-256's software compression, exported for SAW: the functions the
// dispatcher (bignum_detail::sha256_blocks) falls back to when the CPU has no SHA
// instructions, called directly so that no CPU check is in the way.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.sha256;

// One block at a time, the rotation counts as constants.
export "verif_sha256_blocks1" fn blocks1(st: u32[8]&, data: const u8[:]) {
    bignum_detail::sha256_blocks1(st, data, bignum_detail::sha256_rot());
}

// Four blocks at a time (x86-64's path).
export "verif_sha256_blocks4" fn blocks4(st: u32[8]&, data: const u8[:]) {
    bignum_detail::sha256_blocks4(st, data);
}
