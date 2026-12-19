// kem.goose's twin, built at goose's -O0 (build/kem0.bc) so that every
// function stays a function for proofs/mlkem_kpke.saw's overrides.
// ML-KEM above the polynomial arithmetic (FIPS 203 §5, §6), exported for
// SAW: the KEM's top-level functions, from the seed or the expanded keys,
// with the message given (no randomness), and the pieces under them that
// the proofs take one at a time.
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.sha3;
import crypto.bignum.mlkem;

export "verif_mlkem_keys_from_seed" fn keys_from_seed(k: i64, seed: const u8[:], ek: u8[:], dk: u8[:]) -> bool {
    return bignum::mlkem_key_from_seed_into(k, seed, dk, ek);
}

export "verif_mlkem_encaps_with" fn encaps_with(k: i64, ek: const u8[:], m: const u8[:], key: u8[:], ct: u8[:]) -> bool {
    return bignum::mlkem_encaps_with_into(k, ek, m, key, ct);
}

export "verif_mlkem_decaps_dk" fn decaps_dk(k: i64, dk: const u8[:], c: const u8[:], key: u8[:]) -> bool {
    return bignum::mlkem_decaps_dk_into(k, dk, c, key);
}

export "verif_mlkem_cbd" fn cbd(f: i16[:], s: const u8[:], b: u8, eta: i64) {
    bignum_detail::mlkem_cbd(f, s, b, eta);
}

export "verif_mlkem_cbd2" fn cbd2(f: i16[:], g: i16[:], s: const u8[:], b0: u8, b1: u8, eta: i64) {
    bignum_detail::mlkem_cbd2(f, g, s, b0, b1, eta);
}
