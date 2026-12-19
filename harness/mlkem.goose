// ML-KEM's polynomial arithmetic and encodings (FIPS 203), exported for
// SAW: goose-crypto's scalar Goose, below the KEM's hashing and sampling.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.mlkem;

export "verif_mlkem_encode12" fn encode12(out: u8[:], f: const i16[:]) {
    bignum_detail::mlkem_encode12(out, f);
}

export "verif_mlkem_decode12" fn decode12(f: i16[:], b: const u8[:]) {
    bignum_detail::mlkem_decode12(f, b);
}

export "verif_mlkem_compress_poly" fn compress_poly(out: u8[:], f: const i16[:], d: i64) {
    bignum_detail::mlkem_compress_poly(out, f, d);
}

export "verif_mlkem_decompress_poly" fn decompress_poly(f: i16[:], b: const u8[:], d: i64) {
    bignum_detail::mlkem_decompress_poly(f, b, d);
}

export "verif_mlkem_ntt" fn ntt(f: i16[:]) {
    bignum_detail::mlkem_ntt(f);
}

export "verif_mlkem_ntt_inv" fn ntt_inv(f: i16[:]) {
    bignum_detail::mlkem_ntt_inv(f);
}

export "verif_mlkem_basemul_acc" fn basemul_acc(r: i16[:], a: const i16[:], b: const i16[:], k: i64) {
    bignum_detail::mlkem_basemul_acc(r, a, b, k);
}
