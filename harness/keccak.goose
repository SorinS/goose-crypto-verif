// Keccak-f[1600] as goose-crypto computes it, exported for SAW: one state,
// and two at once (keccak_f2, for ML-KEM's paired SHAKE streams).
import std;
import crypto from "SorinS/goose-crypto@v1.0.0";
import crypto.bignum;
import crypto.bignum.sha3;

export "verif_keccak_f" fn keccak_f(a: u64[:]) {
    assert(a.len == 25);
    var s: u64[25] = [0; 25];
    for i in 25 { s[i] = a[i]; }
    bignum_detail::keccak_f(s);
    for i in 25 { a[i] = s[i]; }
}

export "verif_keccak_f2" fn keccak_f2(a: u64[:], b: u64[:]) {
    assert(a.len == 25 && b.len == 25);
    var s: u64[25] = [0; 25];
    var t: u64[25] = [0; 25];
    for i in 25 { s[i] = a[i]; t[i] = b[i]; }
    bignum_detail::keccak_f2(s, t);
    for i in 25 { a[i] = s[i]; b[i] = t[i]; }
}
