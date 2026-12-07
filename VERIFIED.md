# What is verified

A tracker: for each of goose-crypto's primitives, whether its C is proved
against a standard, with which proof, under which assumptions, and when the
proof last ran. The README's [Status](README.md#status) has the details of
each proof (functions, lengths, specs); this file is the overview, kept up
to date as proofs are added and run.

Every proof is about the LLVM IR clang -O0 makes of goose's C (built with
the draft `--no-inline-fns` patch), at the lengths and input ranges the
README lists, and shows besides that the code reaches none of the
runtime's failures (bounds, asserts) on those inputs. It trusts clang's
optimizer and goose's C generation.

## Proved

| Primitive | Proof | Against | Assumes | Last run |
|---|---|---|---|---|
| ChaCha20 block | `chacha20` | RFC 8439 (cryptol-specs) | | 2026-12-05, macOS arm64, 5 s |
| ChaCha20 encryption, Poly1305, ChaCha20-Poly1305 encryption (C) | `chacha20_aead` | their Cryptol forms | | 2026-12-06, Linux x86-64, 69 min |
| Poly1305, ChaCha20-Poly1305 encryption (Cryptol level) | `poly1305_fips` | RFC 8439 | **admits** `mulInt`: a 64×64-bit product's integer value | 2026-12-05, macOS arm64, 1 min |
| SHA-256 compression | `sha256` | FIPS 180-4 | rotation counts as goose-crypto passes them | 2026-12-05, macOS arm64, 7 s |
| SHA-256, HMAC-SHA-256 (C) | `sha256_hash` | their Cryptol forms | | 2026-12-05, macOS arm64, 16 s |
| SHA-256, HMAC-SHA-256 (Cryptol level) | `sha256_hash_fips` | cryptol-specs | | 2026-12-05, macOS arm64, 33 s |
| Keccak-f[1600] | `keccak` | FIPS 202 | | 2026-12-05, macOS arm64, 52 s |
| SHA3-256/512, SHAKE256 at ML-KEM's lengths (Cryptol level) | `sha3` | cryptol-specs | | 2026-12-06, Linux x86-64, 19 min |
| SHA3-256/512, SHAKE256 at ML-KEM's lengths (C) | `mlkem_hash` | their Cryptol forms | | 2026-12-06, Linux x86-64, 8 min |
| ML-KEM encodings, compression | `mlkem` | FIPS 203 | | 2026-12-05, macOS arm64, 4 min |
| ML-KEM CBD sampling | `mlkem_cbd` | FIPS 203 | | 2026-12-05, macOS arm64, 4 min |
| ML-KEM SampleNTT, a block at a time (Cryptol level) | `mlkem_rej` | FIPS 203 | | 2026-12-05, macOS arm64, 1 s |
| ML-KEM NTT, NTT⁻¹ | `mlkem_ntt` | FIPS 203 | inputs in (−q, q); **admits** `recip 128 == 3303` in Z q (SAW cannot evaluate `recip` there) | 2026-12-06, Linux x86-64, 2 h |
| ML-KEM multiplication in the NTT domain | `mlkem_basemul` | FIPS 203 | a in [0, 2¹²), \|b\| < q/2 | 2026-12-06, Linux x86-64, 22 min |
| ML-KEM K-PKE (C) | `mlkem_kpke` | its Cryptol forms | | 2026-12-06, Linux x86-64, 4 h 54 min |
| ML-KEM K-PKE (Cryptol level) | `mlkem_kpke_fips` | FIPS 203 | cites the NTT, basemul and CBD proofs (8 citations) | 2026-12-06, Linux x86-64, 35 min |
| ML-KEM KeyGen, Encaps, Decaps (C) | `mlkem_kem` | their Cryptol forms | cites the K-PKE, matrix, decode12 and hash proofs | 2026-12-06, Linux x86-64, 49 min |
| ML-KEM (Cryptol level) | `mlkem_kem_fips` | FIPS 203's internal algorithms and input checks | cites the K-PKE and SHA-3 proofs (25 citations) | 2026-12-06, Linux x86-64, 15 min |
| X25519 field arithmetic mod 2²⁵⁵−19 (`fe_add`, `fe_sub`, `fe_sub_lazy`, `fe_carry`, `fe_mul`, `fe_sq`, `fe_mul_a24`, `fe_cswap`, `fe_from_bytes`, `fe_to_bytes`), and `fe_sqn`, `fe_invert` as their addition chain | `x25519_field` | Z p (`X25519Proof.cry`); `fe_to_bytes` the canonical encoding; `fe_invert` the ref10 chain in Z p (`invChainZ`), not yet shown to be z^(p−2) | limb bounds per operation (`fe_mul`, `fe_sq`, `fe_mul_a24`, `fe_invert` below 2⁵⁴; `fe_sub` minuend below 2⁶³, subtrahend up to 2⁵⁵−304; outputs below 2⁵¹+2¹⁸); **admits** `mulInt`: a 64×64-bit product's integer value (Poly1305's) | 2026-12-06, macOS arm64, 3 min 40 s |
| Montgomery multiplication on 64-bit limbs (`mont_mul64`, `cond_sub64`) at 4, 6, 9 limbs, squaring (`mont_sqr64`) at 6, 9 | `mont` | `montMulMod`: r < m and r·R ≡ a·b (mod m), R = 2^(64n); `montSqrMod`: r·R ≡ a² (`MontProof.cry`) | m0i·m₀ = −1 mod 2⁶⁴; a or b < m (square: a < m); **admits** `mulInt` | 2026-12-06, macOS arm64, 1 min 58 s |
| The same at 8, 16, 32 limbs (RSA's and finite-field DH's moduli and primes, 512 to 2048 bits) | `mont_rsa` | as above | as above | 2026-12-06, Linux x86-64, 8 min 50 s (on the bitcode before the 9-limb exports were added; the 8, 16 and 32-limb functions are the same C) |
| Modular exponentiation (`mont_modexp64`) at 8 limbs, exponents of 1 and 16 32-bit limbs; the public-exponent one (`mont_modexp_public64`) at 8 limbs, e = 65537 | `mont_exp` | x^e mod m (`MontExpProof.cry`'s `powMod`, checked against cryptol-specs' RSAEP/RSADP) | odd m > 1, x < m, r2 = R² mod m; `ct_barrier_u32` the identity (assumed, as for ML-KEM); cites `mont_rsa` (`montMulMod`, `montSqrMod`, the C of `mont_mul64`, `mont_sqr64`), so rests on `mulInt` | 2026-12-07, Linux x86-64, 7 min 29 s |
| `mont_modexp64`'s value at 16 limbs (1024-bit prime, 1024-bit exponent) and 32 limbs (2048-bit modulus; 256- and 2048-bit exponents) (Cryptol level) | `mont_exp_rsa` | x^e mod m (`powMod`) | as above | 2026-12-07, Linux x86-64: the last steps 16 min (16/32), 28 min (32/8), 1 h 38 min (32/64), in a run of the file with the C still in it (since moved to `mont_exp_rsa_c`) |
| `mont_modexp64`'s C at those widths | `mont_exp_rsa_c` | `MontExp.cry`'s `modExp64` | cites `mont_rsa`; `ct_barrier_u32` | 16/32 proved (38 min, 2026-12-07, Linux x86-64, in the same run); 32/8 failed there (`mont_sqr64`'s spec did not say w stays zero, which at 32 limbs, passed by pointer, the next call needs; fixed) and is rerunning with 16/32 and 32/64 |
| `mont_modexp_public64` at 32 limbs, e = 65537 (RSA-2048's public operation) | `mont_exp_pub` | as above | as above | 2026-12-07, macOS arm64, 53 s |

"Linux x86-64": SAW 1.6 with its solvers, in an Ubuntu 24.04 container on
the Linux test machine, four proofs at a time (so times there are under
load, and longer than alone).

**Admitted** goals are of two kinds, and the log counts both as admitted.
A **citation** states a theorem proved in another file, named in the
admit (`cite "proofs/sha3.saw: …"`), so that a proof can use it without
proving it again: those rest on the cited proof, which is in this table. A
real **admit** is a fact no proof here establishes; there are two, in
bold in the Assumes column: `mulInt` and `recip 128 == 3303`. (`mont_exp`
and `mont_exp_rsa` also assume `ct_barrier_u32`, an empty inline asm, to
return its input, as the ML-KEM top level does.)

## Partly verified

- **ChaCha20-Poly1305 decryption**: proved down to `Poly1305Limbs.cry`'s
  `aeadDecryptImpl`, not compared with an RFC 8439 decryption, which
  cryptol-specs does not have. Its tag is the proved Poly1305 and its
  plaintext the proved ChaCha20.
- **The Montgomery kernels' CPU steps**: `cpu::mul_wide`, `cpu::add_carry`
  and `cpu::sub_borrow` are C (goose-crypto's `bignum/src/cpu.h`, compiled
  into each program). The Montgomery proofs cover them as clang compiles
  them into the proofs' bitcode (the `unsigned __int128` product and
  `__builtin_addcll`/`__builtin_subcll` paths); the TinyCC, MSVC and
  older-GCC fallbacks in the same header are tested, not proved.
- **Modular exponentiation**: proved for `mont_modexp64`, the 64-bit kernel
  `mont_modexp` runs for moduli of 16 to 128 32-bit limbs, at the widths in
  the table; not yet `mont_modexp` itself (a dispatcher on goose's data
  stack), the 32-bit-limb fallback for other widths (`mont_mul`), `mont_r2`
  (its r2 is a precondition here), `mont_reduce`; and
  `mont_modexp_public64` only for e = 65537 (it branches on e's bits,
  which a proof fixes).
- **SHA-256 over four blocks at once** (`sha256_blocks4`), **ChaCha20's
  SIMD kernels** and the other **C-shim kernels** (AES, GCM, CLMUL, the
  SHA instructions): not proved; the scalar paths they replace are.

## Not verified yet

In the order planned (the user's: new proofs one cipher at a time, run on
the Linux box as they are written):

| Primitive | goose-crypto | Notes |
|---|---|---|
| X25519 | `x25519` | the field arithmetic and the inversion's chain are proved (above); next the chain as z^(p−2) (exponent laws), the ladder step, and `x25519` against RFC 7748 (cryptol-specs' `Common::EC::Curve25519`) |
| Ed25519 | `ed25519` | shares X25519's field |
| P-256, P-384 (ECDH, ECDSA) | `ec`, `p256_table`, `mont` | the generic Montgomery field paths (`fx_mont`, `fx_sqr` at 4 and 6 limbs) are proved (`mont`); P-256's own `p256_mul` next |
| RSA | `rsa`, `mont` | Montgomery multiplication and exponentiation are proved (above), RSAEP/RSADP specified (`RSAPrim.cry`); `mont_modexp_public64` (RSAEP's kernel) is proved for e = 65537; next `mont_modexp`'s dispatch, `mont_r2`, `mont_reduce`, the CRT and the check; blinding draws random numbers in a loop SAW does not follow |
| Finite-field DH | `ffdh` | `mont_modexp64` at group 14's width is proved (above); next the dispatcher `mont_modexp`, `mont_r2` and `ffdh_modexp`'s byte conversions |
| P-521, secp256k1, X448, Ed448 | `ec`, `x448`, `ed448` | after P-256 and Curve25519 |
| AES, AES-GCM, CTR, CBC | `aes`, `gcm`, `modes` | cryptol-specs has AES; GCM to write |
| SHA-1, SHA-512, HMAC-SHA-512 | `sha1`, `sha512`, `hmac` | as SHA-256 was done |
| SHA-3 and SHAKE at every length | `sha3` | proved today at ML-KEM's lengths only |
| ML-DSA, SLH-DSA | `mldsa`, `slhdsa` | after ML-KEM |
| HKDF, PBKDF2, scrypt, Argon2, bcrypt | `kdf`, `argon2`, `bcrypt` | over the proved hashes |
| BLAKE2, HPKE, NaCl, KMAC, CMAC, CCM, key wrap | `blake2`, `hpke`, `nacl`, `kmac`, `cmac`, `ccm`, `keywrap` | |
| Legacy: MD4, MD5, RIPEMD-160, DES, RC2, RC4, Blowfish, CAST5, Camellia, Twofish, TEA, Salsa20, DSA, Shamir | | as needed |

## How to update this file

After `make NAME` or `make all`, copy each result line from
`build/proofs/NAME.ok` ("proved in … min … s, n admitted") into the table
with the date and the machine, and move a primitive from "Not verified
yet" to "Proved" when its proof lands. `make list` shows what holds for
the current files.
