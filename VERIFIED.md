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
optimizer and goose's C generation. In `build/p256.bc` the heads of two
loops (`fx_mul2_jac_vartime`'s and `ec_wnaf_vartime`'s) carry a call to an
undefined `__cutpoint__` function (`scripts/cutpoint.py`,
`harness/p256.cuts`): SAW takes the call out again when it cuts the
function there, and nothing else in the IR differs from clang's.

## Proved

| Primitive | Proof | Against | Assumes | Last run |
|---|---|---|---|---|
| ChaCha20 block | `chacha20` | RFC 8439 (cryptol-specs) | | 2026-12-05, macOS arm64, 5 s |
| ChaCha20 encryption, Poly1305, ChaCha20-Poly1305 encryption (C) | `chacha20_aead` | their Cryptol forms | | 2026-12-06, Linux x86-64, 69 min |
| Poly1305, ChaCha20-Poly1305 encryption (Cryptol level) | `poly1305_fips` | RFC 8439 | **admits** `mulInt`: a 64×64-bit product's integer value | 2026-12-05, macOS arm64, 1 min |
| SHA-256 compression | `sha256` | FIPS 180-4 | rotation counts as goose-crypto passes them | 2026-12-05, macOS arm64, 7 s |
| SHA-256, HMAC-SHA-256 (C), with RFC 6979's HMAC-DRBG lengths | `sha256_hash` | their Cryptol forms | | 2026-12-08, macOS arm64, 34 s |
| SHA-256, HMAC-SHA-256 (Cryptol level) | `sha256_hash_fips` | cryptol-specs | | 2026-12-08, macOS arm64, 1 min 37 s |
| SHA-512 compression (SHA-384's, SHA-512/224's and SHA-512/256's too) | `sha512` | FIPS 180-4 | rotation counts as goose-crypto passes them | 2026-12-06, macOS arm64, 29 s |
| SHA-512, SHA-384, SHA-512/224, SHA-512/256, HMAC-SHA-512, HMAC-SHA-384 (C) | `sha512_hash` | their Cryptol forms | CPU without SHA-512 instructions or AVX2 (as SHA-256's) | 2026-12-06, macOS arm64, 1 min 54 s |
| SHA-512 family, HMAC-SHA-512/384 (Cryptol level) | `sha512_hash_fips` | cryptol-specs | | 2026-12-06, macOS arm64, 4 min 2 s |
| SHA-512 at every length 0 to 511 bytes (Cryptol level; for Ed25519 to cite) | `sha512_hash_lengths` | cryptol-specs | | 2026-12-06, Linux x86-64, 29 min |
| SHA-1 compression | `sha1` | FIPS 180-4 | CPU without SHA-1 instructions or AVX2; proved on goose's -O0 bitcode (`sha1h.bc`), trusting goose's inliner | 2026-12-06, macOS arm64, 4 s |
| SHA-1, HMAC-SHA-1 (C) | `sha1_hash` | their Cryptol forms | as above | 2026-12-06, macOS arm64, 11 s |
| SHA-1, HMAC-SHA-1 (Cryptol level) | `sha1_hash_fips` | cryptol-specs | | 2026-12-06, macOS arm64, 27 s |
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
| X25519 field arithmetic mod 2²⁵⁵−19 (`fe_add`, `fe_sub`, `fe_sub_lazy`, `fe_carry`, `fe_mul`, `fe_sq`, `fe_mul_a24`, `fe_cswap`, `fe_from_bytes`, `fe_to_bytes`), and `fe_sqn`, `fe_invert` as their addition chain | `x25519_field` | Z p (`X25519Proof.cry`); `fe_to_bytes` the canonical encoding; `fe_invert` the ref10 chain in Z p (`invChainZ`), which `x25519_inv` shows is z^(p−2) | limb bounds per operation (`fe_mul`, `fe_sq`, `fe_mul_a24`, `fe_invert` below 2⁵⁴; `fe_sub` minuend below 2⁶³, subtrahend up to 2⁵⁵−304; outputs below 2⁵¹+2¹⁸); **admits** `mulInt`: a 64×64-bit product's integer value (Poly1305's) | 2026-12-07, Linux x86-64, 5 min 30 s (macOS arm64 3 min 34 s) |
| X25519 inversion: `fe_invert`'s addition chain is z^(p−2) (Cryptol level) | `x25519_inv` | z ^^ (p−2) in Z p, as cryptol-specs' Curve25519 writes it | | 2026-12-07, macOS arm64, 8 s |
| X25519 (`x25519`: clamping, the ladder, the inversion, the encoding) | `x25519` | RFC 7748 for every scalar and u; cryptol-specs' `Common::EC::Curve25519` for every scalar whose clamped value is below p (cryptol-specs reduces the scalar mod p, RFC 7748 does not: they differ on 32 scalars) | **admits** `mulInt` (through `x25519_field`, which it includes) | 2026-12-07, Linux x86-64, 10 min 17 s (macOS arm64 7 min 10 s) |
| Ed25519 point formulas: `ed_add`, `ed_dbl`, `ed_madd`, `ed_msub_p1p1` and `ed_sub_p1p1` (completed by `ed_to_p3`), `ed_add_p1p1` of a cached point, `ed_cached`, `ed_dbl_p1p1` to `ed_to_p3` and `ed_to_p2` | `ed25519_point` | RFC 8032 §5.1.4 (`point_add` exactly; with the second point precomputed as EdNiels (Z = 1) or EdCached, of it or of its negation; the doubling up to the factor −1 on every coordinate, the same point), for reduced coordinates, results reduced | **admits** `mulInt` (through `x25519_field`); `ED_D2` (2d) assumed in the start-up's table of constants, and checked to be 2d | 2026-12-07, Linux x86-64, 7 min 9 s (macOS arm64 4 min 32 s) |
| Ed25519 scalar multiplications down to their limb forms: `ed_mul_base` (any table contents), `ed_mul`, with `ed_digits` (each digit in [−8, 8]), `ed_base_select`, `ed_cached_select`, `fe_select`, `fe_neg`, `ct_eq_u32` | `ed25519_mul` | their Cryptol forms (`Ed25519Mul.cry`), over the proved point formulas | k[31] < 128 for `ed_mul_base` (its assert); **assumes** `ct_barrier_u32` returns its input (as P-256); **admits** `mulInt` (through `x25519_field`); `ED_D2` and `ED_BTAB` assumed in the start-up's table of constants | 2026-12-07, Linux x86-64, 9 min 4 s |
| Ed25519 scalar multiplications in the group: `ed_mul_base`'s limb form is [k] B, `ed_mul`'s [k] p; the point formulas stand for the affine group law | `ed25519_group` | RFC 8032's `point_mul` (its double-and-add over `point_add`, made affine), B RFC 8032's base point, k the 32 bytes' little-endian integer (`decodeint`) | k < 2²⁵⁵ for `ed_mul_base`, a table holding (j + 1) 256ⁱ B (checked of ED_BTAB below); p reduced and standing for a point on the curve for `ed_mul`; **admits** `fieldInv` (x · x^(p−2) = 1 for x ≠ 0: Fermat, p prime), **admits** `complete` (the addition law's denominators 1 ± d x₁x₂y₁y₂ are nonzero on the curve: Bernstein–Lange 2007 Thm 3.3, a = −1 a square, d not), **admits** `groupHom` ([m]a + [n]a = [m+n]a and [m]a on the curve, for a on the curve and \|m\|, \|n\|, \|m+n\| < 2²⁵⁶: the group law); cites `ed25519_point`'s theorems | 2026-12-07, Linux x86-64, 34 min 38 s (macOS arm64 29 min) |
| Ed25519's concrete facts: d = −121665/121666, p and L prime (Pocklington certificates), −1 a square and d not, B = (x, 4/5) on the curve and the source's ED_BX/ED_BY/ED_BT, [L] B = O, and ED_BTAB's 256 entries (j + 1) 256ⁱ B, reduced | `Ed25519GroupCheck.cry` (`cryptol -b`, a check by evaluation, not a SAW proof) | RFC 8032 (`point_mul`, `point_equal`) | the table and base point as written out from the source by `scripts/ed25519_table.py`; the certificates by `scripts/pocklington.py` | 2026-12-07, macOS arm64, 5 s |
| P-256 field arithmetic mod p in Montgomery form (`p256_mul`, `p256_sqr`, `p256_reduce`, `fx_add_mod`, `fx_sub_mod`, negation, to/from Montgomery form, bytes to and from limbs), and `fx_pow` as its windowed form | `p256_field` | Z p (`P256Proof.cry`): products and squares times R^-1, sums and differences mod p, the byte encodings; `fx_pow` (the inversion, the square root) its windows over the proved multiplication (their value: `p256_pow`) | canonical inputs (below p); **admits** `mulInt`: a 64×64-bit product's integer value (Poly1305's) | 2026-12-06, macOS arm64, 1 min 45 s |
| P-256 point formulas: `fx_jdbl`, `fx_jadd`, `fx_jadd_complete`, `fx_jmadd`, `fx_to_jac`, `fx_from_jac` (Jacobian, a = −3) | `p256_point` | P-256's group law in Z p (`P256Group.cry`, division-free; the affine law tested against cryptol-specs' P-256) | canonical limbs, points not at infinity for the law (the selections around infinity proved); **assumes** `ct_barrier_u32` returns its input; **admits** `mulInt` | 2026-12-06, macOS arm64, 4 min 26 s |
| P-256 exponentiation: `fx_pow` at e = p − 2 (inversion) and (p + 1)/4 (square root) | `p256_pow` | x^e in Z p, by e's bits (square-and-multiply; tested against Cryptol's `^^`) | canonical x, r2 = R² mod p; **admits** `mulInt` (through `p256_field`) | 2026-12-06, macOS arm64, 4 min 31 s |
| P-256 scalar multiplications down to their limb forms: `fx_mul_jac`, `fx_mul_base_p256` (any table contents), `fx_jadd_vartime`, `fx_jmadd_vartime`, `fx_neg`, `comb_digit`, `ec_booth`, `ec_booth6`, `ct_cond_sub`; Booth's recodings exact | `p256_mul` | their Cryptol forms (`P256Mul.cry`), over the proved point formulas; not yet s P in the group | **assumes** `ct_barrier_u32` returns its input; **admits** `mulInt` (through `p256_field`) | 2026-12-06, Linux x86-64, 5 min 21 s |
| P-256 scalar loops, at the scalars' level: the multiples the accumulators are meant to stand for, window by window (not that they do), and no p = ±q for them in `fx_mul_jac` and `fx_mul_base_p256` but both 0 | `p256_scalar` | integers (270-bit words) | the window's range | 2026-12-06, macOS arm64, 10 s |
| P256_G_TABLE: each of the 1376 entries is (j + 1) 2^(6 i) G | `P256TableCheck.cry` (`cryptol -b`, a check by evaluation, not a SAW proof) | cryptol-specs' P-256 (`scmul`) | the table as written out from the source by `scripts/p256_table.py` | 2026-12-06, macOS arm64, 47 s |
| P-256's numbers: p and n prime (Pratt certificates), n G = inf, Hasse's window | `p256_prime` | evaluation | | 2026-12-07, macOS arm64, 8 s |
| P-256 scalar multiplications in the group: `fx_mul_jac` = [s]P, `fx_mul_base_p256` = [s]G for a table whose rows hold [(j + 1) 64^w]G (P256_G_TABLE's do: `P256BaseCheck.cry`, by evaluation), every 256-bit s | `p256_smul` (over `p256_mul`'s limb forms) | `P256Ec.cry`'s group: SEC 1 v2 §2.2.1's law, [k]P by double-and-add (tested against cryptol-specs' P-256) | P on the curve, not at infinity; **admits** `fermat` (x x^(p−2) = 1 for x ≠ 0), `multiples` ([a]P + [b]P = [a + b]P), `orderN` ([k]P = inf iff n \| k for P ≠ inf); cites `p256_point` | 2026-12-07, macOS arm64, 14 min 46 s |
| P-256 ECDH (C): `ecdh_shared_into` with its decoding and checks of the peer key, the key check, `ec_mul`, `ec_affine` | `p256_ecdh` (includes `p256_mul`) | its Cryptol form `ecdhC` (`P256Ecdh.cry`) | P-256's curve structure as stated, 32-byte key and out, 65-byte peer key; **assumes** `ct_barrier_u32`; **admits** `mulInt` | 2026-12-07, Linux x86-64, 6 min 5 s |
| P-256 ECDH (Cryptol level): `ecdhC` | `p256_ecdh_fips` | SEC 1 v2 §3.3.1's ECDH primitive, SP 800-56A rev. 3 §5.7.1.2's ECC CDH with §5.6.2.3.4's partial peer-key validation and the key range check (`ecdhSpec`); tested on RFC 5903 | **admits** `fermat`; cites `p256_smul` (and its admits) and the field's proofs | 2026-12-07, macOS arm64, 1 min 6 s |
| P-256's curve structure: `ec_build_p256` makes the constants the ECDH and ECDSA proofs take | `p256_curve` | `P256Ecdh.cry`'s and `P256Ecdsa.cry`'s constants (FIPS 186-5's p, n, b, G's comb points, in Montgomery form) | **assumes** `ct_barrier_u32` | 2026-12-08, macOS arm64, 34 s |
| P-256 arithmetic mod n for ECDSA (Cryptol level): `ninv`'s `fx_pow` at e = n − 2 (special flag clear, over `mont_mul64`) and `nmul` | `p256_ninv` | x^(n−2) mod n and a b mod n (`MontExpProof.cry`'s `powMod`) | x, a, b < n, r2 = R² mod n; cites `mont`'s `montMulMod` at 4 limbs, so rests on **admits** `mulInt` | 2026-12-08, Linux x86-64, 2 min 5 s (macOS arm64 1 min 52 s) |
| P-256 double multiplication `fx_mul2_jac_vartime` and its NAF `ec_wnaf_vartime` (C), each loop a pass at a time | `p256_mul2` | `P256Mul2.cry`'s `mul2P` over q's odd multiples and `wnafL`'s digits (`wnafSt`) | each loop cut at its head by a SAW cutpoint (a call SAW removes, put into the IR by `scripts/cutpoint.py`), the cut proved at each value of the counter; **assumes** `ct_barrier_u32`; **admits** `mulInt` | not yet run whole: on the Linux box since 2026-12-08 12:00 UTC (a first run there proved the scan at all 262 positions, the whole `ec_wnaf_vartime`, the digits' range and the loop's last count, then stopped at count 256 on a rule whose literal was written k + 1 instead of the cut's k1, since fixed; on macOS arm64 the counts 257, 256, 255 and the whole function, over the cut at 0, are proved: 1 to 31 s each) |
| P-256's NAF (Cryptol level): `wnafL`'s digits | `p256_wnaf` | digits 0 or odd in [−15, 15], 0 from position 257, weighted sum the scalar | | 2026-12-08, Linux x86-64, 61 min 22 s (most of it the 261 rules for the scan's steps; macOS arm64 about 40 min, untimed) |
| P-256 ECDSA verification (C): `ecdsa_verify_digest` | `p256_ecdsa` | `P256Ecdsa.cry`'s `verifyC`, which `p256_ecdsa_fips` proves to be FIPS 186-5's verification; evaluated against cryptol-specs' ECDSA on RFC 6979's vectors and on refusals | 65-byte key, 32-byte digest, 64-byte r ‖ s, P-256's curve structure as stated; **assumes** `ct_barrier_u32`; **admits** `mulInt`; cites `p256_mul2` (`fx_mul2_jac_vartime`) | 2026-12-08, Linux x86-64, 9 min 25 s (macOS arm64 7 min 18 s) |
| P-256's NAF as an integer (Cryptol level): `wnafSt`'s digits | `p256_wnaf_value` | their weighted sum is the scalar, in Integer | | 2026-12-08, macOS arm64, 35 min 25 s |
| P-256 ECDSA verification (Cryptol level): `verifyC` | `p256_ecdsa_fips` | FIPS 186-5 §6.4.2's verification (`verifySpec`) for every 65-byte key, 32-byte digest and 64-byte r ‖ s | **admits** `cyclic` (every curve point is [dlog Q]G, so [k]Q = [k dlog Q]G; `P256Ec.cry`), `multiples`, `orderN`; cites `p256_point`, `p256_smul`, `p256_wnaf`, `p256_wnaf_value`, `p256_ecdh_fips` (and `fermat` through it), `p256_ninv` (`mulInt`) | 2026-12-08, Linux x86-64, 17 min 5 s (macOS arm64 12 min 51 s) |
| P-256 ECDSA's comb points and vectors, and signing | `P256EcdsaCheck.cry` (`cryptol -b`, a check by evaluation, not a SAW proof) | `P256Ec.cry`'s law; RFC 6979 A.2.5 (verification; signing by `P256EcdsaSign.cry`'s FIPS 186-5 with RFC 6979's k, signatures and nonces); cryptol-specs' ECDSA (vendored) | the points as written out from the source | 2026-12-08, macOS arm64, 4 min 35 s (signing 13 s) |
| Montgomery multiplication on 64-bit limbs (`mont_mul64`, `cond_sub64`) at 4, 6, 9 limbs, squaring (`mont_sqr64`) at 6, 9 | `mont` | `montMulMod`: r < m and r·R ≡ a·b (mod m), R = 2^(64n); `montSqrMod`: r·R ≡ a² (`MontProof.cry`) | m0i·m₀ = −1 mod 2⁶⁴; a or b < m (square: a < m); **admits** `mulInt` | 2026-12-07, macOS arm64, 1 min 9 s |
| The same at 8, 16, 32 limbs (RSA's and finite-field DH's moduli and primes, 512 to 2048 bits) | `mont_rsa` | as above | as above | 2026-12-07, Linux x86-64, 10 min 40 s |
| Modular exponentiation (`mont_modexp64`) at 8 limbs, exponents of 1 and 16 32-bit limbs; the public-exponent one (`mont_modexp_public64`) at 8 limbs, e = 65537 | `mont_exp` | x^e mod m (`MontExpProof.cry`'s `powMod`, checked against cryptol-specs' RSAEP/RSADP) | odd m > 1, x < m, r2 = R² mod m; `ct_barrier_u32` the identity (assumed, as for ML-KEM); cites `mont_rsa` (`montMulMod`, `montSqrMod`, the C of `mont_mul64`, `mont_sqr64`), so rests on `mulInt` | 2026-12-07, macOS arm64, 6 min 47 s |
| `mont_modexp64`'s value at 16 limbs (1024-bit prime, 1024-bit exponent) and 32 limbs (2048-bit modulus; 256- and 2048-bit exponents) (Cryptol level) | `mont_exp_rsa` | x^e mod m (`powMod`) | as above | 2026-12-07, Linux x86-64: the last steps 16 min (16/32), 28 min (32/8), 1 h 38 min (32/64), in a run of the file with the C still in it (since moved to `mont_exp_rsa_c`) |
| `mont_modexp64`'s C at those widths | `mont_exp_rsa_c` | `MontExp.cry`'s `modExp64` | cites `mont_rsa`; `ct_barrier_u32` | 2026-12-07, Linux x86-64, 9 h 29 min for all three (32/8, 16/32, and 32/64: RSA-2048 with a 2048-bit exponent, 512 windows, 8 h 37 min alone); `mont_sqr64`'s spec says w stays zero (at 32 limbs w is passed by pointer and the next call needs it zero) |
| `mont_modexp_public64` at 32 limbs, e = 65537 (RSA-2048's public operation) | `mont_exp_pub` | as above | as above | 2026-12-07, macOS arm64, 55 s |

"Linux x86-64": SAW 1.6 with its solvers, in an Ubuntu 24.04 container on
the Linux test machine, four proofs at a time (so times there are under
load, and longer than alone).

`x25519_field`'s integer step for `fe_sub` (`subInt`) is proved by cvc5
(1 s on both machines): z3 4.8.14, the same build (hash df8f9d7) on both,
proves it in 17 s on macOS arm64 and did not finish in 35 minutes on
Linux x86-64 (2026-12-07).

**Admitted** goals are of two kinds, and the log counts both as admitted.
A **citation** states a theorem proved in another file, named in the
admit (`cite "proofs/sha3.saw: …"`), so that a proof can use it without
proving it again: those rest on the cited proof, which is in this table. A
real **admit** is a fact no proof here establishes; there are nine, in
bold in the Assumes column: `mulInt`, `recip 128 == 3303`, Ed25519's
`fieldInv`, `complete` and `groupHom` (each stated in
`specs/Ed25519Group.cry`, the concrete facts they rest on checked by
`Ed25519GroupCheck.cry`), and P-256's group facts `fermat`, `multiples`,
`orderN` and **`cyclic`** (`P256Ec.cry` says why each holds; `p256_prime`
checks the numbers they rest on). `cyclic`, for ECDSA verification's
two-point sum, bundles two facts: every point of the curve is a multiple
of G (the group has prime order n, so any point other than inf generates
it: Lagrange), and [k]([d]G) = [k d]G (a power of a power); it replaces
an associativity and commutativity of the law for two points. (`mont_exp`
and `mont_exp_rsa` also assume `ct_barrier_u32`, an empty inline asm, to
return its input, as the ML-KEM top level does.)

## Partly verified

- **X25519's wrappers** `x25519_base`, `x25519_keypair` and
  `x25519_shared` are not proved; each calls the proved `x25519`.

- **ChaCha20-Poly1305 decryption**: proved down to `Poly1305Limbs.cry`'s
  `aeadDecryptImpl`, not compared with an RFC 8439 decryption, which
  cryptol-specs does not have. Its tag is the proved Poly1305 and its
  plaintext the proved ChaCha20.
- **SHA-256 and SHA-512 over four blocks at once** (`sha256_blocks4`,
  `sha512_blocks4`: x86-64's path for an update of four blocks or more),
  **ChaCha20's SIMD kernels** and the other **C-shim kernels** (AES, GCM,
  CLMUL, the SHA-1, SHA-256 and SHA-512 instructions and their AVX2
  kernels): not proved; the scalar paths they replace are.
- **The SHA-2 hashes, SHA-1 and their HMACs** are proved at the lengths
  listed in the README (the C at 6 to 20 lengths each, every SHA-512
  length up to 511 bytes at the Cryptol level), not at all lengths; and
  `hmac_sha512_3` (`hmac_sha384_48`, `hmac_sha512_64`, HKDF's `_into`
  paths) and SHA-224 not at all.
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
| Ed25519 | `ed25519` | the point formulas and the scalar multiplications `ed_mul_base`, `ed_mul` as [k] B and [k] p are proved (above); next encoding (`ed_encode`: `fe_invert` is proved) and decoding (`ed_decode`, with `fe_pow22523`, the inversion chain's technique), the scalar arithmetic mod L (`sc_mont_mul`, `sc_add`, `ed_reduce`, `ed_muladd`), `ed_double_mul_*_vartime` and `ed_check_halves_vartime` (NAF, lattice-reduced halves), then signing and verifying over SHA-512 (`sha512_hash`, `hash512IsSpec` up to 447 bytes, `ed_hram`'s four updates proved at the C level); [L] B = O and L prime are checked, for verification's use |
| P-256 (ECDSA) | `ec`, `p256_table` | verification is proved, C to FIPS 186-5 (above); signing: FIPS 186-5 with RFC 6979's k is stated (`P256EcdsaSign.cry`) and checked on RFC 6979 A.2.5, and HMAC-SHA-256 is proved in C at the DRBG's lengths; next `ecdsa_sign_digest_into` in C (the DRBG's growable arrays on goose's data stacks, the `hmac` dispatcher's SHA-256 inside `p256.bc`, `ec_mul_base`, `nadd`, the retry loop cut at its head: one try's step and a returned signature, its termination not proved) |
| P-384 | `ec`, `mont` | the generic Montgomery field paths (`fx_mont`, `fx_sqr` at 6 limbs) are proved (`mont`); next P-384's point formulas and scalar multiplications, as P-256's |
| RSA | `rsa`, `mont` | Montgomery multiplication and exponentiation are proved (above), RSAEP/RSADP specified (`RSAPrim.cry`); `mont_modexp_public64` (RSAEP's kernel) is proved for e = 65537; next `mont_modexp`'s dispatch, `mont_r2`, `mont_reduce`, the CRT and the check; blinding draws random numbers in a loop SAW does not follow |
| Finite-field DH | `ffdh` | `mont_modexp64` at group 14's width is proved (above); next the dispatcher `mont_modexp`, `mont_r2` and `ffdh_modexp`'s byte conversions |
| P-521, secp256k1, X448, Ed448 | `ec`, `x448`, `ed448` | after P-256 and Curve25519 |
| AES, AES-GCM, CTR, CBC | `aes`, `gcm`, `modes` | cryptol-specs has AES; GCM to write |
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
