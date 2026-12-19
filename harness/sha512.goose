// SHA-512's software compression, exported for SAW: the function the
// dispatcher (bignum_detail::sha512_blocks) falls back to when the CPU has neither
// SHA-512 instructions nor AVX2, called directly so that no CPU check is in
// the way. SHA-384, SHA-512/224 and SHA-512/256 compress with it too.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.sha512;

// One block at a time, the rotation counts as constants.
export "verif_sha512_blocks1" fn blocks1(st: u64[8]&, data: const u8[:]) {
    bignum_detail::sha512_blocks1(st, data, bignum_detail::sha512_rot());
}
