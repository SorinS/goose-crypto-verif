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
optimizer and goose's C generation. In `build/p256.bc` the heads of three
loops (`fx_mul2_jac_vartime`'s, `ec_wnaf_vartime`'s and
`ecdsa_sign_digest_into`'s retry loop) carry a call to an undefined
`__cutpoint__` function (`scripts/cutpoint.py`, `harness/p256.cuts`):
SAW takes the call out again when it cuts the function there, and nothing
else in the IR differs from clang's. `build/kdf.bc` and `build/kdf1.bc`
have one each, at `pbkdf2_iter_sha256`'s and `pbkdf2_iter_sha1`'s
iteration loops (`harness/kdf.cuts`, `harness/kdf1.cuts`).

## Proved

| Primitive | Proof | Against | Assumes | Last run |
|---|---|---|---|---|
| ChaCha20 block | `chacha20` | RFC 8439 (cryptol-specs) | | 2026-12-05, macOS arm64, 5 s |
| ChaCha20 encryption, Poly1305, ChaCha20-Poly1305 encryption and decryption (C) | `chacha20_aead` | their Cryptol forms; the decryption's tag comparison (`ct_eq_bytes`) the tags' equality | no SIMD kernel (`cpu::chacha20_blocks`, `cpu::chacha20_poly1305`); `ct_barrier_u32` returns its input | 2026-12-08, macOS arm64, 35 s (Linux x86-64 48 s; 69 min before `poly1305_final`'s override) |
| ChaCha20-Poly1305 encryption and decryption (C) at TLS's record sizes: a 13-byte AAD with 0, 1, 16, 17, 64, 255, 256 bytes, a 5-byte AAD with 17 and 256 | `chacha20_aead_tls` | their Cryptol forms, as `chacha20_aead` | as `chacha20_aead` | 2026-12-08, macOS arm64, 40 s (Linux x86-64 1 min 2 s) |
| Poly1305, ChaCha20-Poly1305 encryption and decryption (Cryptol level), at the C proofs' sizes and TLS's | `poly1305_fips` | RFC 8439 (decryption: §2.8 written out, `ChaCha20Aead.cry`'s `aeadDecrypt`, checked on Appendix A.5 and against cryptol-specs' literate RFC 7539 by evaluation, `ChaCha20AeadCheck.icry`) | **admits** `mulInt`: a 64×64-bit product's integer value | 2026-12-08, macOS arm64, 3 min 29 s |
| SHA-256 compression | `sha256` | FIPS 180-4 | rotation counts as goose-crypto passes them | 2026-12-05, macOS arm64, 7 s |
| SHA-256, HMAC-SHA-256 (C), with RFC 6979's HMAC-DRBG lengths | `sha256_hash` | their Cryptol forms | CPU without SHA-256 instructions or AVX2 | 2026-12-08, macOS arm64, 28 s |
| SHA-256, HMAC-SHA-256 (Cryptol level) | `sha256_hash_fips` | cryptol-specs | | 2026-12-08, macOS arm64, 2 min 56 s |
| SHA-256 four blocks at a time (`sha256_blocks4`, x86-64's path for an update of four blocks or more without SHA instructions or AVX2; C), and the dispatcher and `sha256` at 4 to 8 blocks over it | `sha256_blocks4` | `SHA256Impl.cry`'s compression, block after block (FIPS 180-4's, `sha256`); `hashI` | as `sha256_hash` | 2026-12-08, macOS arm64, 1 min 37 s |
| SHA-512 four blocks at a time (`sha512_blocks4`; C), and the dispatcher and `sha512` at 4 to 8 blocks over it | `sha512_blocks4` | `SHA512Impl.cry`'s compression, block after block (FIPS 180-4's, `sha512`); `hash512I` | as `sha512_hash` | 2026-12-08, macOS arm64, 2 min 38 s |
| SHA-224, HMAC-SHA-224 (C): `sha224` (SHA-256's update and padding from SHA-224's initial value, cut to 28 bytes), `hmac(224, ...)` | `sha224_hash` | their Cryptol forms (`SHA224Hash.cry`'s `hash224I`, `hmac224I`), on SHA-256's compression (`sha256`) | as `sha256_hash` | 2026-12-08, macOS arm64, 25 s |
| SHA-224, HMAC-SHA-224 (Cryptol level) | `sha224_hash_fips` | cryptol-specs' SHA224, and cryptol-specs' HMAC instantiated with it (`HMAC_SHA224.cry`: cryptol-specs has no HMAC_SHA224) | | 2026-12-08, macOS arm64, 55 s |
| SHA-512 compression (SHA-384's, SHA-512/224's and SHA-512/256's too) | `sha512` | FIPS 180-4 | rotation counts as goose-crypto passes them | 2026-12-06, macOS arm64, 29 s |
| SHA-512, SHA-384, SHA-512/224, SHA-512/256, HMAC-SHA-512, HMAC-SHA-384 (C) | `sha512_hash` | their Cryptol forms | CPU without SHA-512 instructions or AVX2 (as SHA-256's) | 2026-12-08, macOS arm64, 2 min 33 s |
| HMAC-SHA-384 and HMAC-SHA-512 through the allocation-free `hmac_sha512_3` (key, then a ‖ b ‖ c) and its callers `hmac_sha384_48`, `hmac_sha512_64` (C), at TLS 1.3's HKDF lengths | `hmac_sha512_3` | their Cryptol forms (`hmac384_3I`, `hmac512_3I`, `hmac384I`, `hmac512I`) | as `sha512_hash`; keys of at most 128 bytes; **assumes** `ct_zeroize` zeroes its buffer (a memset and an empty asm, as in `mlkem_kem`) | 2026-12-08, macOS arm64, 1 min 0 s |
| SHA-512 family, HMAC-SHA-512/384, `hmac_sha512_3`'s forms (Cryptol level) | `sha512_hash_fips` | cryptol-specs | | 2026-12-08, macOS arm64, 7 min 37 s |
| SHA-512 at every length 0 to 511 bytes (Cryptol level; for Ed25519 to cite) | `sha512_hash_lengths` | cryptol-specs | | 2026-12-06, Linux x86-64, 29 min |
| SHA-1 compression | `sha1` | FIPS 180-4 | CPU without SHA-1 instructions or AVX2; proved on goose's -O0 bitcode (`sha1h.bc`), trusting goose's inliner | 2026-12-06, macOS arm64, 4 s |
| SHA-1, HMAC-SHA-1 (C) | `sha1_hash` | their Cryptol forms | as above | 2026-12-06, macOS arm64, 11 s |
| SHA-1, HMAC-SHA-1 (Cryptol level) | `sha1_hash_fips` | cryptol-specs | | 2026-12-06, macOS arm64, 27 s |
| HKDF-SHA256, TLS 1.3's HKDF-Expand-Label and Derive-Secret (C): `hkdf_extract`, `hkdf_expand` (over `hmac`: the path TLS 1.3's key schedule takes), tls's `hkdf_expand_label`, `derive_secret` | `hkdf256` | their Cryptol forms (`HKDFImpl256.cry`) | TLS 1.3's and RFC 5869's lengths (README); the CPU queries as `sha256_hash` | 2026-12-09, macOS arm64, 5 min 1 s (under load; alone 1 min 50 s) |
| HKDF-SHA256, HKDF-Expand-Label, Derive-Secret (Cryptol level) | `hkdf256_fips` | RFC 5869 and RFC 8446 §7.1 (`HKDF.cry`, written from the RFCs) over cryptol-specs' SHA-256 and HMAC; checked on RFC 5869 A.1–A.3 and RFC 8448 §3's key schedule (`HKDFCheck.cry`) | cites `sha256_hash_fips` (`impl_is_fips`, `fips_is_copy`); no new admit | 2026-12-09, macOS arm64, 3 min 45 s (under load; alone 2 min 16 s) |
| HKDF-SHA384 and -SHA512, HKDF-Expand-Label and Derive-Secret with SHA-384 (C) | `hkdf384` | their Cryptol forms (`HKDFImpl384.cry`, `HKDFImpl512.cry`) | TLS_AES_256_GCM_SHA384's lengths (README); a salt given (the no-salt branch only with SHA-256); the CPU queries as `sha512_hash` | 2026-12-09, macOS arm64, 1 min 30 s |
| HKDF-SHA384/512, HKDF-Expand-Label, Derive-Secret (Cryptol level) | `hkdf384_fips` | RFC 5869 and RFC 8446 §7.1 over cryptol-specs' SHA-384, SHA-512 and their HMACs | cites `sha512_hash_fips` (`impl_is_fips`, `fips_is_copy`); no new admit | 2026-12-09, macOS arm64, 5 min 15 s (under load; alone 2 min 0 s) |
| PBKDF2-HMAC-SHA256 (C): `pbkdf2(256, ...)` with `pbkdf2_iter_sha256` | `pbkdf2` | its Cryptol form (`PBKDF2Impl256.cry`'s `pbkdf2I`) for every iteration count ≥ 1 | six password, salt and output lengths (README); **partial correctness**: the iteration loop is proved by induction through a SAW cutpoint at its head (`harness/kdf.cuts`), the cut's specification assumed for the recursive call, as `p256_ecdsa_sign`'s retry loop; that it ends is not proved; the CPU queries as `sha256_hash` | 2026-12-09, macOS arm64, 1 min 46 s (under load; alone 53 s) |
| PBKDF2-HMAC-SHA256 (Cryptol level) | `pbkdf2_fips` | RFC 8018 §5.2 over cryptol-specs' HMAC-SHA-256 (`PBKDF2_SHA256.cry`, the iterations over HMAC with the password's K_0, HMAC(K_0, x) = HMAC(P, x) proved at each length), for every iteration count; checked on RFC 7914 §11's first vector (`PBKDF2Check.cry`) | cites `sha256_hash_fips` (`impl_is_fips`, `fips_is_copy`); no new admit | 2026-12-09, macOS arm64, 1 min 32 s (under load; alone 1 min 6 s) |
| PBKDF2-HMAC-SHA1 (C): `pbkdf2(160, ...)` with `pbkdf2_iter_sha1` | `pbkdf2_sha1` | its Cryptol form (`PBKDF2Impl160.cry`) for every iteration count ≥ 1 | RFC 6070's lengths and an 80-byte password; **partial correctness**, the loop by induction (`harness/kdf1.cuts`), as `pbkdf2`; the CPU queries as `sha1_hash` | 2026-12-08, macOS arm64, 22 s |
| PBKDF2-HMAC-SHA1 (Cryptol level) | `pbkdf2_sha1_fips` | RFC 8018 §5.2 over cryptol-specs' HMAC-SHA-1 (`PBKDF2_SHA1.cry`), every iteration count; checked on RFC 6070 (`PBKDF2Check1.cry`) | cites `sha1_hash_fips` (`impl_is_fips`, `fips_is_copy`); no new admit | 2026-12-08, macOS arm64, 20 s |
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
| Ed25519 encoding and decoding (C): `ed_encode`, `ed_decode` (a 32-byte string), with `fe_pow22523`, `fe_invert`, `fe_neg`, `fe_eq`, `fe_is_odd` and the field operations, on `harness/ed25519d.goose`'s bitcode | `ed25519_codec` | their limb forms (`Ed25519Codec.cry`); `fe_pow22523` in Z p its addition chain | **assumes** libc's `memcmp` returns 0 exactly when its two 32-byte arguments are equal (SAW does not execute it); `ED_D` and `ED_SQRTM1` in the start-up's table of constants (`ed25519_codec_rfc` shows they are d and 2^((p−1)/4)); **admits** `mulInt` | 2026-12-08, Linux x86-64, 7 min 0 s |
| Ed25519 encoding and decoding (Cryptol level): `edEncodeL`, `edDecodeL` | `ed25519_codec_rfc` | RFC 8032 §5.1.2's encoding of X/Z, Y/Z (§6's `point_compress`, `modp_inv` = fe_invert's chain), and §5.1.3's decoding of every 32-byte string: it refuses exactly what §5.1.3 refuses (y not below p, no square root of u/v, x = 0 with the sign bit set), returns the point (x, y, 1, x y) reduced, and the point is on the curve; `fe_pow22523`'s chain is (u v⁷)^((p−5)/8) | limbs below 2⁵⁴ for encoding; cites `x25519_field`'s, `x25519_inv`'s and `ed25519_codec`'s theorems (so `mulInt`) | 2026-12-08, Linux x86-64, 50 s (macOS arm64 39 s) |
| Ed25519 scalars mod L (C and Cryptol level): `sc_mont_mul` (and with `SC_R`, `SC_R2` in place), `sc_cond_sub`, `sc_add`, `sc_load`, `sc_store`, `ed_reduce` (32 and 64 bytes), `ed_muladd`, `le_limbs` with `ct_lt` (the check S < L) | `ed25519_scalar` | their limb forms (`Ed25519Scalar.cry`; `sc_mont_mul`'s is `mont_mul64`'s at 4 limbs), and those: `ed_reduce` is x mod L, `ed_muladd` (r + k a) mod L for r, k, a below L, `sc_add` (a + b) mod L, `sc_mont_mul` a b / R mod L, `ct_lt(le_limbs(S), ED_L)` ≠ 0 exactly when S < L | cites `mont`'s `montMulW` and `condSubI` at 4 limbs and `mont_common`'s `addCarryI` (so **admits** `mulInt`); `SC_L`, `SC_M0I`, `SC_R`, `SC_R2`, `ED_L` in the table of constants, proved to be L, −1/L mod 2⁶⁴, R mod L, R² mod L, L | 2026-12-08, Linux x86-64, 5 min 2 s |
| Ed25519 public key and signing (Cryptol level): `Ed25519Sign.cry`'s `publicL`, `signL` (`ed25519_public`, `ed25519_sign` over the proved forms of SHA-512, `ed_mul_base`, `ed_encode`, `ed_reduce`, `ed_muladd`) | `ed25519_sign_rfc`, `_rfc2`, `_rfc3`, `_rfc4` (messages of 0–111, 112–223, 224–335, 336–447 bytes) | RFC 8032 §5.1.5's public key and §5.1.6's signature (`Ed25519Rfc.cry`, over cryptol-specs' SHA-512), for every 32-byte seed and every message of 0 to 447 bytes (R ‖ A ‖ M up to 511, what `sha512_hash_lengths` covers), one goal per length | a table holding (j + 1) 256ⁱ B (ED_BTAB does); cites `sha512_hash_lengths`, `ed25519_group` (so **admits** `fieldInv`, `complete`, `groupHom`), `ed25519_codec_rfc`, `ed25519_scalar`, `x25519_field` (so `mulInt`) | 2026-12-08, Linux x86-64, 82 min 26 s, 83 min 10 s, 84 min 14 s, 86 min 18 s (three side by side, then the fourth) |
| Ed25519 public key and signing (C): `ed25519_public`, and `ed25519_sign` at 21 message lengths from 1 to 447 bytes (around SHA-512's block and padding limit), with `ed25519_key`, `ed_expand`, `ed_sign_dom`, `ed_sign_key_dom`, `ed_hram`, SHA-512's compression and dispatcher, `ed_mul_base` (`ed_digits`, `ed_base_select`, the point formulas), `ed_encode`, `ed_reduce`, `ed_muladd` proved again here with the whole frame of globals they read | `ed25519_sign` (includes `ed25519_codec`) | their Cryptol forms `publicL`, `signL` (`Ed25519Sign.cry`), which `ed25519_sign_rfc` proves are RFC 8032's for every 32-byte seed | any ED_BTAB (RFC 8032's result needs `tableOK`, checked of ED_BTAB); **assumes** the CPU queries (no SHA-512 instructions, no AVX2) and the FMA test's boolean (as `sha512_hash`), `ct_barrier_u32` (as `ed25519_mul`); **admits** `mulInt` | 2026-12-08, Linux x86-64, 21 min 48 s (macOS arm64 9 min 41 s) |
| Ed25519 verification (C), its refusals and the key: `ed25519_public_key` (with `ed_decode`, `ed_neg`, `ed_odd_multiples`, `ed_small_order`, `ed_cached`, `ed_add_p1p1`, `ed_dbl`); `ed25519_verify` returns false for a signature not of 64 bytes, and for one of 64 bytes under a key that does not decode, whose R does not decode, or whose S is not below L (messages of 1 and 32 bytes; it returns before reading the message); `ed25519_verify_strict` the same, and for a key or an R of small order (beyond RFC 8032, as libsodium's and dalek's `verify_strict`) | `ed25519_verify` (includes `ed25519_codec`) | `Ed25519Verify.cry`'s `publicKeyL`; the refusals RFC 8032 §5.1.7's (`refusedRfc`: `verifyRfc` and `verifyRfc6` both false, from `ed25519_codec_rfc`'s `decodeOK` and `ed25519_scalar`'s `ltOK`, cited). Not what it returns past them (see below) | **assumes** `memcmp` (through `ed25519_codec`); `ED_D`, `ED_SQRTM1`, `ED_D2`, `ED_L` in the table of constants; **admits** `mulInt` | 2026-12-08, Linux x86-64, 7 min 37 s (macOS arm64 4 min 11 s) |
| Ed25519 as RFC 8032 writes it, and goose-crypto's forms of it | `Ed25519RfcCheck.cry`, `Ed25519SignCheck.cry` (`cryptol -b`, checks by evaluation) | RFC 8032 §7.1 TEST 1, 2, 3 and three longer vectors (32, 64, 200 bytes) from goose-crypto's test vectors (checked there against OpenSSL): public keys, signatures, both verifications (cofactored §5.1.7 and §6's), their refusals of changed messages, R, S and S + L; §5.1.3 against §6's `recover_x`; the forms `publicL`, `signL` with the program's ED_BTAB give the same keys and signatures | | 2026-12-08, macOS arm64, 10 s and 2 min 16 s |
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
| P-256 double multiplication `fx_mul2_jac_vartime` and its NAF `ec_wnaf_vartime` (C), each loop a pass at a time | `p256_mul2` | `P256Mul2.cry`'s `mul2P` over q's odd multiples and `wnafL`'s digits (`wnafSt`) | each loop cut at its head by a SAW cutpoint (a call SAW removes, put into the IR by `scripts/cutpoint.py`), the cut proved at each value of the counter; **assumes** `ct_barrier_u32`; **admits** `mulInt` | 2026-12-08, Linux x86-64, 6 h 36 min (395 min 56 s, the 262 positions of the scan, the 258 counts of the loop and the whole function; macOS arm64 1 to 31 s a count) |
| P-256's NAF (Cryptol level): `wnafL`'s digits | `p256_wnaf` | digits 0 or odd in [−15, 15], 0 from position 257, weighted sum the scalar | | 2026-12-08, Linux x86-64, 61 min 22 s (most of it the 261 rules for the scan's steps; macOS arm64 about 40 min, untimed) |
| P-256 ECDSA verification (C): `ecdsa_verify_digest` | `p256_ecdsa` | `P256Ecdsa.cry`'s `verifyC`, which `p256_ecdsa_fips` proves to be FIPS 186-5's verification; evaluated against cryptol-specs' ECDSA on RFC 6979's vectors and on refusals | 65-byte key, 32-byte digest, 64-byte r ‖ s, P-256's curve structure as stated; **assumes** `ct_barrier_u32`; **admits** `mulInt`; cites `p256_mul2` (`fx_mul2_jac_vartime`) | 2026-12-08, Linux x86-64, 9 min 25 s (macOS arm64 7 min 18 s) |
| P-256's NAF as an integer (Cryptol level): `wnafSt`'s digits | `p256_wnaf_value` | their weighted sum is the scalar, in Integer | | 2026-12-08, macOS arm64, 35 min 25 s |
| P-256 ECDSA verification (Cryptol level): `verifyC` | `p256_ecdsa_fips` | FIPS 186-5 §6.4.2's verification (`verifySpec`) for every 65-byte key, 32-byte digest and 64-byte r ‖ s | **admits** `cyclic` (every curve point is [dlog Q]G, so [k]Q = [k dlog Q]G; `P256Ec.cry`), `multiples`, `orderN`; cites `p256_point`, `p256_smul`, `p256_wnaf`, `p256_wnaf_value`, `p256_ecdh_fips` (and `fermat` through it), `p256_ninv` (`mulInt`) | 2026-12-08, Linux x86-64, 17 min 5 s (macOS arm64 12 min 51 s) |
| P-256 ECDSA's comb points and vectors, and signing | `P256EcdsaCheck.cry` (`cryptol -b`, a check by evaluation, not a SAW proof) | `P256Ec.cry`'s law; RFC 6979 A.2.5 (verification; signing by `P256EcdsaSign.cry`'s FIPS 186-5 with RFC 6979's k, signatures and nonces); cryptol-specs' ECDSA (vendored) | the points as written out from the source | 2026-12-08, macOS arm64, 4 min 51 s (signing 12 s; `signFrom` as the loop on the DRBG's state since) |
| P-256 ECDSA signing (C): `ecdsa_sign_digest_into`, with RFC 6979's deterministic k | `p256_ecdsa_sign` | `P256EcdsaSign.cry`'s `signSpec` (FIPS 186-5 §6.4.1 with RFC 6979 §3.2's HMAC-DRBG k, which `P256EcdsaCheck.cry` evaluates to RFC 6979 A.2.5's signatures): for a key outside [1, n − 1] it returns false, out untouched; otherwise, **if it returns**, true with `signSpec`'s r ‖ s. The C's steps are `P256EcdsaSignC.cry`'s (`seedC`, `tryC`, `reseedC`), which `p256_ecdsa_sign_fips` proves are the spec's | 32-byte key and digest, hash_id 256, 64-byte out, gs_sp 0, P-256's curve structure as stated; any P256_G_TABLE with `tabFacts` (P256_G_TABLE's: `P256BaseCheck.cry`); **partial correctness**: the retry loop is proved by induction through a SAW cutpoint at its head, the cut's own specification assumed for the recursive call (the induction hypothesis); that the loop ends is not proved (each try is refused with probability about 2⁻³²); **assumes** the CPU queries and the FMA test's boolean (as `sha256_hash`) and `ct_barrier_u32`; **admits** `mulInt`; cites `p256_ecdsa_sign_fips` (`signUnfold`, `tryOK`, `reseedOK`, `seedOK`) | 2026-12-08, Linux x86-64, 9 min 32 s |
| P-256 ECDSA signing (Cryptol level): the C's steps | `p256_ecdsa_sign_fips` | `P256EcdsaSign.cry`'s steps: the seed (§3.2 b–g) for every key and digest; the reseed for every state; a try (V = HMAC_K(V), k, [k]G's x mod n, s = k^(n−2) (e + r d) mod n) accepted exactly when the spec's is, with its r ‖ s, for a key in [1, n − 1] and a table with `tabFacts`; `signFrom` unfolded once (from SAWCore's `fix_unfold`, the meaning of `signFrom = signStep signFrom`: no admit) | **admits** `orderN`; cites `sha256_hash_fips` (`hmacI` is cryptol-specs' HMAC at 32-byte keys and 97-, 32-, 33-byte messages), `p256_smul` (`mulBaseOK`, so `fermat`, `multiples`), `p256_ecdh_fips`, `p256_ecdsa_fips`, `p256_ninv` (so `mulInt`) | 2026-12-08, Linux x86-64, 4 min 48 s (macOS arm64 about 6 min) |
| P-384 field arithmetic mod p in Montgomery form, R = 2^384: `fx_mont` and `fx_sqr` at u64[6] (`mont_mul64`, `mont_sqr64` with `cond_sub64`: P-384 has no reduction of its own), `fx_add_mod`, `fx_sub_mod`, negation, to/from Montgomery form, bytes to and from limbs (48 bytes), and `fx_pow` as its windowed form | `p384_field` | Z p (`P384Proof.cry`), as P-256's; `EcLimbs.cry`/`EcProof.cry` state the add/sub/bytes forms at any width | canonical inputs; **admits** `mulInt` (through `mont_common.saw`); cites `mont`'s `montMulMod` and `montSqrMod` at six limbs (the C of `mont_mul64`/`mont_sqr64` proved again on `build/p384.bc`) | 2026-12-08, macOS arm64, 1 min 29 s |
| P-384 point formulas: `fx_jdbl`, `fx_jadd`, `fx_jadd_complete`, `fx_jmadd`, `fx_to_jac`, `fx_from_jac` at u64[6] | `p384_point` | P-384's group law in Z p (`P384Group.cry`, division-free), as P-256's | as `p256_point`; **assumes** `ct_barrier_u32`; **admits** `mulInt` | 2026-12-08, macOS arm64, 3 min 27 s |
| P-384 exponentiation: `fx_pow` at u64[6] at e = p − 2 and (p + 1)/4 | `p384_pow` | x^e in Z p by e's bits (96 windows) | canonical x, r2 = R² mod p; as `p384_field` | 2026-12-08, macOS arm64, 6 min 27 s |
| P-384's numbers: p and n prime (Pocklington certificates from SafeCurves' published chains, checked by evaluation), G on the curve, n G = inf, Hasse's window | `p384_prime` | evaluation | | 2026-12-08, macOS arm64, 21 s |
| P-384 scalar multiplications down to their limb forms: `fx_mul_jac`, the comb `fx_mul_base_jac` (any table), `fx_jadd_vartime`, `fx_jmadd_vartime`, `fx_neg`, `comb_digit`, `ec_booth`; Booth's 77 digits exact; the windows' and the comb's multiples, no p = ±q but at infinity (the comb's for s < n) | `p384_mul` | their Cryptol forms (`P384Mul.cry`), over the proved point formulas | **assumes** `ct_barrier_u32`; **admits** `mulInt` | 2026-12-08, Linux x86-64, 14 min 29 s |
| P-384's comb table: the 15 points `ec_build_p384` loads are [E(c)]G | `P384CombCheck.cry` (`cryptol -b`, a check by evaluation, not a SAW proof) | `P384Ec.cry`'s law | the points as copied from `bignum/ec.goose` | 2026-12-08, macOS arm64, 20 s |
| P-384 scalar multiplications in the group: `fx_mul_jac` = [s]P for every 384-bit s, the comb `fx_mul_base_jac` = [s]G for every s < n and a table with `combTab` (the curve's: `P384CombCheck.cry`) | `p384_smul` (over `p384_mul`'s limb forms) | `P384Ec.cry`'s group | P on the curve, not at infinity; **admits** P-384's `fermat`, `multiples`, `orderN` (`P384Ec.cry`, as P-256's); cites `p384_point` | 2026-12-09, Linux x86-64, 20 min 43 s |
| P-384 ECDH (C): `ecdh_shared_into` with its decoding and checks of the peer key, the key check, `ec_mul`, `ec_affine` | `p384_ecdh` (includes `p384_mul`) | its Cryptol form `ecdhC` (`P384Ecdh.cry`) | P-384's curve structure as stated, 48-byte key and out, 97-byte peer key; **assumes** `ct_barrier_u32`; **admits** `mulInt` | 2026-12-08, macOS arm64, 10 min 8 s |
| P-384 ECDH (Cryptol level): `ecdhC` | `p384_ecdh_fips` | SEC 1 v2 §3.3.1's ECDH primitive, SP 800-56A rev. 3 §5.7.1.2's ECC CDH with the partial peer-key validation and the key range check (`ecdhSpec`); `ecdhSpec` and `ecdhC` evaluated on RFC 5903 §8.2 and on refusals (`P384EcdhCheck.cry`, 5 min) | **admits** P-384's `fermat`; cites `p384_smul` (and its admits) and the field's proofs | 2026-12-09, Linux x86-64, 5 min 24 s (macOS arm64 3 min 29 s) |
| P-384's curve structure: `ec_build_p384` makes the constants the ECDH proofs take (and R² mod n, n − 2, the comb's points) | `p384_curve` | `P384Ecdh.cry`'s and `P384Curve.cry`'s constants | **assumes** `ct_barrier_u32` | 2026-12-08, Linux x86-64, 1 min 22 s |
| P-384 arithmetic mod n for ECDSA (Cryptol level): `ninv`'s `fx_pow` at u64[6], e = n − 2 (flag clear: `mont_mul64`, squarings `mont_sqr64`), and `nmul` | `p384_ninv` | x^(n−2) mod n and a b mod n (`MontExpProof.cry`'s `powMod`) | x, a, b < n, r2 = R² mod n; cites `mont`'s `montMulMod` and `montSqrMod` at 6 limbs (so `mulInt`) | 2026-12-08, macOS arm64, 1 min 55 s |
| P-521 field arithmetic down to its limb forms: `p521_mul`, `p521_sqr`, `p521_fold` (plain form, p = 2^521 − 1), `fx_mont` and `fx_sqr` at u64[9] with the special flag set, `fx_add_mod`, `fx_sub_mod`, `cond_sub64` at u64[9], bytes to and from limbs (66 bytes, 18 limbs), `load64`, `store64` | `p521_field` | their Cryptol forms (`P521Limbs.cry`, `EcLimbs.cry`; `p521_sqr`'s square is `mont_sqr64`'s, `MontLimbs.cry`'s `sqrWide`); not yet their values mod p (evaluated on samples only) | | 2026-12-08, macOS arm64, 29 s |
| Montgomery multiplication on 64-bit limbs (`mont_mul64`, `cond_sub64`) at 4, 6, 9 limbs, squaring (`mont_sqr64`) at 6, 9 | `mont` | `montMulMod`: r < m and r·R ≡ a·b (mod m), R = 2^(64n); `montSqrMod`: r·R ≡ a² (`MontProof.cry`) | m0i·m₀ = −1 mod 2⁶⁴; a or b < m (square: a < m); **admits** `mulInt` | 2026-12-07, macOS arm64, 1 min 9 s |
| The same at 8, 16, 32 limbs (RSA's and finite-field DH's moduli and primes, 512 to 2048 bits) | `mont_rsa` | as above | as above | 2026-12-07, Linux x86-64, 10 min 40 s |
| The same at 48, 64 limbs (3072 and 4096 bits: RSA-3072/4096, FFDH groups 15 and 16) | `mont_rsa4k` | as above | as above (**admits** `mulInt`) | 2026-12-08, macOS arm64, 1 h 41 min |
| Modular exponentiation (`mont_modexp64`) at 8 limbs, exponents of 1 and 16 32-bit limbs; the public-exponent one (`mont_modexp_public64`) at 8 limbs, e = 65537 | `mont_exp` | x^e mod m (`MontExpProof.cry`'s `powMod`, checked against cryptol-specs' RSAEP/RSADP) | odd m > 1, x < m, r2 = R² mod m; `ct_barrier_u32` the identity (assumed, as for ML-KEM); cites `mont_rsa` (`montMulMod`, `montSqrMod`, the C of `mont_mul64`, `mont_sqr64`), so rests on `mulInt` | 2026-12-07, macOS arm64, 6 min 47 s |
| `mont_modexp64`'s value at 16 limbs (1024-bit prime, 1024-bit exponent) and 32 limbs (2048-bit modulus; 256- and 2048-bit exponents) (Cryptol level) | `mont_exp_rsa` | x^e mod m (`powMod`) | as above | 2026-12-07, Linux x86-64: the last steps 16 min (16/32), 28 min (32/8), 1 h 38 min (32/64), in a run of the file with the C still in it (since moved to `mont_exp_rsa_c`) |
| `mont_modexp64`'s C at those widths | `mont_exp_rsa_c` | `MontExp.cry`'s `modExp64` | cites `mont_rsa`; `ct_barrier_u32` | 2026-12-07, Linux x86-64, 9 h 29 min for all three (32/8, 16/32, and 32/64: RSA-2048 with a 2048-bit exponent, 512 windows, 8 h 37 min alone); `mont_sqr64`'s spec says w stays zero (at 32 limbs w is passed by pointer and the next call needs it zero) |
| `mont_modexp_public64` at 32 limbs, e = 65537 (RSA-2048's public operation) | `mont_exp_pub` | as above | as above | 2026-12-07, macOS arm64, 55 s |
| The exponentiation dispatchers `mont_modexp`, `mont_modexp_public` (what RSA and FFDH call) at 16, 32, 64 limbs, at the exponent lengths whose kernels are proved | `mont_modexp` | they run the proved kernels (cited) and restore the data stack | cites `mont_exp`, `mont_exp_rsa_c`, `mont_exp_pub` (its log's one admit is `mulInt`, admitted by the included `mont_common.saw` and not used here) | 2026-12-08, macOS arm64, 48 s |
| R² mod m (`mont_r2`, with `ct_mod_double`, `ct_cond_sub`, `mont_square64`) at 16, 32, 64 limbs | `mont_r2` | R² mod m (`CtProof.cry`'s `montR2I`) | odd m with a nonzero top limb; cites `mont_rsa` (`montMulMod`, so `mulInt`); `ct_barrier_u32` | 2026-12-08, Linux x86-64, 1 h 23 min (three proofs at a time) |
| Montgomery multiplication on 32-bit limbs (`mont_mul`) at 32, 64 limbs | `mont32` | a b / R mod m below m (`Mont32.cry`'s `montMul32Mod`) | m0i = −1/m mod 2³², a or b below m; nothing admitted (the 32 × 32 products' integer values proved by SBV's z3); `ct_barrier_u32` | 2026-12-08, Linux x86-64, 6 min 25 s |
| RSA-2048 public operation (`rsa_public_op_ct`, = `rsa_public_op`), e = 65537 | `rsa_public` | RFC 8017 §5.1.1: I2OSP(RSAEP((n, e), OS2IP x), 256), refusing x ≥ n | n odd, top bit set; r2 cached (= R² mod n) or computed; cites `mont_exp_pub` (`modExpPubI`), `mont_r2` (`montR2I`) | 2026-12-08, Linux x86-64, 5 min 15 s (its two admits the citations of `modExpPubI` and `montR2I`) |
| RSA-2048 PKCS #1 v1.5 verification over a SHA-256 digest (`rsa_verify_pkcs1_digest`, with `pkcs1_encode`) | `rsa_pkcs1` | RFC 8017 §8.2.2 RSASSA-PKCS1-V1_5-VERIFY with H given; §9.2 EMSA-PKCS1-v1_5 (written out, `PKCS1.cry`) | as above, r2 cached; cites `rsa_public` (`rsaPublicI`) | 2026-12-08, Linux x86-64, 4 min 23 s (its one admit the citation of `rsa_public`'s `rsaPublicI`) |
| RSA-2048 private operation through the CRT (`rsa_crt`, with `mont_reduce`, `ct_mod_add`, `ct_mod_sub`, `ct_mul`, the kernel at 16 limbs with 32-limb exponents) | `rsa_crt` | Garner's recombination of (c mod p)^dp mod p, (c mod q)^dq mod q (`crtI`), and that is RFC 8017 §5.1.2 RSADP, c^d mod n (`rsaCrtI`) | p, q odd with nonzero top limbs, prime (`isPrime`, a hypothesis), n = p q, dp = d mod (p − 1), dq = d mod (q − 1), both ≥ 1, qinv q = 1 mod p, r2p, r2q cached, c < n; **admits** `fermatPow` (Fermat's little theorem for prime p), `crtUnique` (CRT uniqueness for coprime p, q), `powDiv` (x^e mod n reduced mod a divisor p is x^e mod p) (`RSACrt.cry`); cites `mont32`, `mont_exp_rsa` (so `mulInt`); `ct_barrier_u32` | 2026-12-08, Linux x86-64, 54 min 1 s (the kernel's C 50 min of it; five admits in its log: the three above and the citations of `montMul32Mod` and `modExpI`) |
| Finite-field DH exponentiation (`ffdh_modexp`) for a 2048-bit prime (group 14's length), 32-byte exponent, base of 1 or 256 bytes | `ffdh` | base^x mod p as 256 bytes (`FFDH.cry`'s `ffdhI`, `powMod` by x's bits) | odd p, nonzero top limb, base < p; cites `mont_exp_rsa` (`modExpI`), `mont_r2`; `ct_barrier_u32` | 2026-12-08, Linux x86-64, 15 min 5 s |
| RSA-2048 checked private operation (`rsa_private_checked`: blinding, the CRT, unblinding, the check against e) | `rsa_private` | its out is RFC 8017 §5.1.2 RSADP, c^d mod n, and the check passes (`RSAPriv.cry`'s `privI`) | a valid key as for `rsa_crt`, e = 65537, r2 cached, c < n; **assumes** `random_below` writes some r in [1, n) and `rsa_blind_inverse` returns true with ri < n, r ri = 1 mod n (ghost values; the first draw invertible; the C proofs use the latter as `rsa_blind_inverse`'s assumed postcondition, the theorem `privI` takes both as hypotheses); **admits** `fermatInverse` ((x^e1)^e2 = x mod p for prime p, e1 e2 = 1 mod p − 1); cites `rsa_crt` (`rsaCrtI`, `crtUnique`, `powDiv`), `mont32`, `mont_exp_pub`, `mont_r2`; `ct_barrier_u32` | 2026-12-08, Linux x86-64, 2 min 1 s (eight admits in its log: `fermatInverse` at two exponent orders, `rsa_crt`'s `powDiv` at two widths and `crtUnique` stated again, and the citations of `modExpPubI`, `montMul32Mod`, `rsaCrtI`) |
| RSA-2048 PKCS #1 v1.5 signing over a SHA-256 digest (`rsa_sign_pkcs1_digest`) | `rsa_sign` | RFC 8017 §8.2.1 RSASSA-PKCS1-V1_5-SIGN with H given (`RSASign.cry`'s `signI`) | as above; **assumes** libc's `__memmove_chk` copies; cites `rsa_private` (`privI`) | 2026-12-08, Linux x86-64, 4 min 1 s |
| RSA-2048 PSS verification, SHA-256, MGF1-SHA-256, salt 32 (`rsa_verify_pss_digest`, with `mgf1`, `pss_hash`, SHA-256's C on `build/rsa.bc`) | `rsa_pss` | RFC 8017 §8.1.2 RSASSA-PSS-VERIFY, §9.1.2 EMSA-PSS-VERIFY, §B.2.1 MGF1 over cryptol-specs' SHA-256 (`PSS.cry`; checked against an OpenSSL signature, `PSSCheck.icry`) | n odd, top bit set, r2 cached; **assumes** the CPU queries as `sha256_hash` (no SHA instructions, no AVX2); cites `rsa_pkcs1` (`rsa_public_op_ct`'s C), `rsa_public` (`rsaPublicI`), `sha256_hash_fips` (`impl_is_fips`, `fips_is_copy`) | 2026-12-08, Linux x86-64, 15 min 1 s |
| RSA-2048 PSS signing, the 32-byte salt given (`rsa_sign_pss_digest_with_salt`) | `rsa_pss_sign` | RFC 8017 §8.1.1 RSASSA-PSS-SIGN, §9.1.1 EMSA-PSS-ENCODE (`PSSSign.cry`'s `signPssI`) | as for `rsa_sign` and `rsa_pss` | 2026-12-08, Linux x86-64, 4 min 51 s |
| RSA-2048 OAEP encryption, SHA-256, MGF1-SHA-256, the empty label, the seed given, messages of 0, 32, 190 bytes (`rsa_encrypt_oaep_with_seed`) | `rsa_oaep` | RFC 8017 §7.1.1 RSAES-OAEP-ENCRYPT over cryptol-specs' SHA-256 (`OAEP.cry`; OpenSSL decrypts its ciphertexts, `OAEPCheck.icry`) | as for `rsa_pss`; cites `rsa_public` (the kernel's C); `ct_barrier_u32` | 2026-12-08, Linux x86-64, 2 min 0 s |
| Finite-field DH exponentiation (`ffdh_modexp`) for a 2048-bit prime with a 256-byte exponent | `ffdh_full` | as `ffdh` | as `ffdh`; the kernel's C (32 limbs, 64-limb exponent) proved again for `build/rsa.bc` | running (Linux x86-64, about 9 h expected) |
| `mulInt` (a 64 × 64 product's integer value) | `mul_int` | integers | none: proved (SBV's z3, `mul128` unfolded); the files that admit it could cite this instead | 2026-12-08, macOS arm64, 3 s |
| AES-128, AES-192, AES-256 (C): `aes_init`, `aes_encrypt_block`, `aes_decrypt_block` on the bitsliced, fixsliced code and every function under them | `aes` | `AesImpl.cry`'s forms | **assumes** `cpu::hardware_aes()` returns false (a CPU without AES instructions; the AES-NI/ARMv8 path is tested, not proved) | 2026-12-09, Linux x86-64, 5 min 31 s (two proofs side by side; macOS arm64 2 min 42 s) |
| AES-128, AES-192, AES-256 (Cryptol level): the key schedule, aes_encrypt4/aes_decrypt4 on four blocks, one block each way | `aes_fips` | FIPS 197 (cryptol-specs' `keyExpansion`, `encrypt`, `decrypt`) for every key and block | none: no admit, no assumption | 2026-12-09, Linux x86-64, 16 min 50 s (two proofs side by side) |
| AES-GCM (C): GHASH's pieces, `ghash_update`, `aes_ctr_xor` with inc32, `gcm_init`, `gcm_encrypt`, `gcm_decrypt` (12-byte nonce, 16-byte tag), AES-128 and AES-256, aad/data lengths (0, 0), (13, 0), (0, 1), (13, 1), (13, 16), (13, 17), (0, 64), (13, 64), (13, 65), (13, 128), (13, 129) | `gcm` (includes `aes`) | `GcmImpl.cry`'s forms; decryption: false and the data zeroed on a bad tag | **assumes** `cpu::hardware_aes()` and `cpu::hardware_clmul()` return false (the one-pass `cpu::gcm_blocks` kernel and PMULL/PCLMULQDQ GHASH tested, not proved), `ct_barrier_u32` returns its input | 2026-12-09, Linux x86-64, 7 min 43 s (two side by side) |
| AES-GCM (Cryptol level): `gcmEncryptC`, `gcmDecryptC` on `gcm_init`'s state, at the C proof's lengths | `gcm_fips` | SP 800-38D GCM-AE and GCM-AD (Algorithms 4, 5) as cryptol-specs writes them (through `GcmCopy.cry`, proved equal to cryptol-specs' at each length: GCM_AE the same, GCM_AD's (ok, P) its Some P / None) | cites `aes_fips` (AES-128/256 on four blocks and on one); GF(2^128) associativity and distributivity proved (`rme`), no admit | 2026-12-09, Linux x86-64, 58 min 18 s (5 admits in its log, the citations of `aes_fips`; (13, 128) and (13, 129) about 6 min a step) |
| AES-CTR (C and Cryptol level): `aes_ctr` (128-bit counter) over `aes_ctr_xor`, AES-128 and AES-256, at 1, 15, 16, 17, 32, 64, 65, 80, 128, 129 bytes | `aes_ctr` (includes `aes`) | SP 800-38A §6.5 CTR encryption (cryptol-specs' `CTR::encrypt` on the message zero-padded to whole blocks, cut to its length: the partial-block rule) | **assumes** `cpu::hardware_aes()` returns false (through `aes`); cites `aes_fips` | 2026-12-09, Linux x86-64, 20 min 20 s (two side by side; macOS arm64 7 min 7 s); 3 admits in its log, the citations of `aes_fips` |
| AES-CBC (C and Cryptol level): `cbc_encrypt`, `cbc_decrypt` (AES forms over `aes_encrypt_words`, `aes_decrypt_n`), AES-128 and AES-256, 1 to 5 and 8 blocks | `aes_cbc` (includes `aes`) | SP 800-38A §6.2 CBC (cryptol-specs' `CBC::encrypt`, `CBC::decrypt`) | **assumes** `cpu::hardware_aes()` returns false (through `aes`); cites `aes_fips` | 2026-12-09, Linux x86-64, 9 min 30 s (macOS arm64 6 min 30 s); 5 admits in its log, the citations of `aes_fips` |
| AES-GCM with 8- and 16-byte nonces (C and Cryptol level): `gcm_j0`'s GHASH branch, `gcm_encrypt`, `gcm_decrypt`, AES-128 and AES-256, (aad, data) (0, 0) and (13, 17) | `gcm_nonce` (includes `gcm`) | SP 800-38D GCM-AE and GCM-AD with J0 from GHASH (`GcmNonce.cry`'s `GCM_AEH`, `GCM_ADH`), proved to be cryptol-specs' | as `gcm`; cites `gcm_fips` (`mulL`, `powerL`, `ghash1L`, `ghash_update` at 0, 13, 16, 17 bytes) and `aes_fips` | 2026-12-09, Linux x86-64, 15 min 27 s (macOS arm64 6 min 36 s; `gcm` included); 12 admits in its log, all citations |
| AES-GCM one-shot (C): `aes_gcm_seal`, `aes_gcm_open`, 16- and 32-byte keys, 12-byte nonces, `gcm`'s 11 lengths | `gcm_seal` (includes `gcm`) | `gcmEncryptC` / `gcmDecryptC` on `gcm_init`'s state, which `gcm_fips` takes to SP 800-38D; open refuses with an empty result | as `gcm` | 2026-12-09, Linux x86-64, 8 min 16 s (macOS arm64 2 min 59 s; `gcm` included); open's refusal states the result empty (rl 0), not where the stack's top is left |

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
real **admit** is a fact no proof here establishes; there are sixteen, in
bold in the Assumes column: `mulInt`, `recip 128 == 3303`, Ed25519's
`fieldInv`, `complete` and `groupHom` (each stated in
`specs/Ed25519Group.cry`, the concrete facts they rest on checked by
`Ed25519GroupCheck.cry`), P-256's group facts `fermat`, `multiples`,
`orderN` and **`cyclic`** (`P256Ec.cry` says why each holds; `p256_prime`
checks the numbers they rest on), P-384's `fermat`, `multiples` and
`orderN` (the same facts of P-384's field and group, `P384Ec.cry`;
`p384_prime` checks its numbers, p and n prime by Pocklington
certificates), RSA's CRT's `fermatPow`, `crtUnique`
and `powDiv` (`RSACrt.cry`; that p and q are prime is the theorem's
hypothesis), and RSA's **`fermatInverse`** (`RSAPriv.cry`: Fermat's
little theorem for exponents whose product is 1 mod p − 1, from which
`rsa_private` derives (x^e)^d = x mod n). `cyclic`, for ECDSA
verification's two-point sum, bundles two facts: every point of the curve
is a multiple of G (the group has prime order n, so any point other than
inf generates it: Lagrange), and [k]([d]G) = [k d]G (a power of a
power); it replaces an associativity and commutativity of the law for two
points. Beside admits, some proofs **assume** a function's behaviour (an
`llvm_unsafe_assume_spec`): the CPU queries under SHA-256 (and AES's and
GHASH's: `cpu::hardware_aes()` and `cpu::hardware_clmul()` false under
AES, AES-GCM and AES-CTR),
`ct_barrier_u32`, and for RSA's checked private operation what
`random_below` and `rsa_blind_inverse` return (an r with an inverse ri
mod n), and libc's `__memmove_chk` under signing. `mulInt` is proved
since 2026-12-08 (`mul_int`: SBV's z3 relates a zero-extended product to
integers once `mul128` is unfolded); the proofs that admit it have not
been changed to cite it yet. (`mont_exp`
and `mont_exp_rsa` also assume `ct_barrier_u32`, an empty inline asm, to
return its input, as the ML-KEM top level does; `ed25519_codec` assumes
libc's `memcmp`, which SAW does not execute, to return 0 exactly for equal
arguments, as the ML-KEM top level does of the runtime's `gs_memeq`.)

`p256_ecdsa_sign` proves ECDSA signing's retry loop by induction: the
loop is cut at its head and the cut's specification (from the DRBG's
state, the loop's signature) is assumed for the loop's recursive call
(`llvm_unsafe_assume_spec`) while a pass is proved, as SAW's manual
describes for loop invariants. That is the induction hypothesis of a
partial-correctness proof, not a fact taken on trust: if the loop ends,
its result is the specification's; that it ends is not proved (a try is
refused with probability about 2⁻³², so it ends with probability 1, not
always). The specification's own loop, `signFrom`, is a recursive Cryptol
function; its one-step unfolding is SAWCore's `fix_unfold` (the
definition of `fix`), not an admit.

`pbkdf2` proves PBKDF2's iteration loop the same way, for every iteration
count: the cut's specification (from the loop's state at count it, the
result is T ^ U_(it+1) ^ ... ^ U_iter) is the induction hypothesis, and
the iterations' Cryptol form (`PBKDF2Loop.cry`'s `loop32`, a fixpoint) is
unfolded once by `fix_unfold`; the unfolding is a precondition of the cut,
discharged by that theorem where the cut is applied (at count 1, and at
`1 + it`, the form clang's IR gives the count; `pbkdf2_sha1` the same for
SHA-1, in `build/kdf1.bc`). `pbkdf2_fips` then relates
the C's iterations to RFC 8018's without induction: both are `loop32` of a
PRF, and the C's PRF (HMAC from the keyed states) is rewritten into
cryptol-specs' HMAC under the loop's function argument.

## Partly verified

- **X25519's wrappers** `x25519_base`, `x25519_keypair` and
  `x25519_shared` are not proved; each calls the proved `x25519`.

- **ChaCha20's SIMD kernels** and the other **C-shim kernels** (AES, GCM,
  CLMUL, the SHA-1, SHA-256 and SHA-512 instructions and their AVX2
  kernels): not proved; the scalar paths they replace are, and the Goose
  four-block paths `sha256_blocks4` and `sha512_blocks4` (above).
- **The SHA-2 hashes, SHA-1 and their HMACs** are proved at the lengths
  listed in the README (the C at 6 to 20 lengths each, every SHA-512
  length up to 511 bytes at the Cryptol level), not at all lengths;
  `hmac_sha512_3`, `hmac_sha384_48` and `hmac_sha512_64` at TLS 1.3's HKDF
  lengths with keys of at most 128 bytes (a longer key, hashed first by
  `sha384_48` or `sha512_64`, is not proved).
- **HKDF and PBKDF2**: proved at the lengths the README lists (TLS 1.3's
  key schedule with SHA-256 and SHA-384, RFC 5869's shapes; PBKDF2 with
  HMAC-SHA-256 and HMAC-SHA-1 at the length triples listed, every
  iteration count, partial correctness), not at all lengths. Not yet: the zero-allocation
  `hkdf_extract_into` and `hkdf_expand_into` (over `hmac_sha256_3`, not
  proved, and `hmac_sha512_3`, proved by `hmac_sha512_3`; and
  `ct_zeroize`'s inline asm, which SAW does not execute and a proof would
  assume), HKDF-Extract with no salt over
  SHA-384 and SHA-512 (not diagnosed: with the compression opaque the
  solver returns a counterexample, interpreted it does not finish), the
  transcript hash under Derive-Secret
  (`empty_hash`, `transcript_hash`), PBKDF2 over SHA-512 and the other
  hashes, scrypt.
- **The Montgomery kernels' CPU steps**: `cpu::mul_wide`, `cpu::add_carry`
  and `cpu::sub_borrow` are C (goose-crypto's `bignum/src/cpu.h`, compiled
  into each program). The Montgomery proofs (and `aes_ctr`, whose 128-bit
  counter adds through `cpu::add_carry`) cover them as clang compiles
  them into the proofs' bitcode (the `unsigned __int128` product and
  `__builtin_addcll`/`__builtin_subcll` paths); the TinyCC, MSVC and
  older-GCC fallbacks in the same header are tested, not proved.
- **Modular exponentiation**: proved for the dispatchers `mont_modexp` and
  `mont_modexp_public` at 16, 32 and 64 limbs over the 64-bit kernels at the
  widths in the table, for `mont_r2` (m with a nonzero top limb), and for
  `mont_reduce` at 32 limbs (x of 32 and 64 limbs); not yet the 32-bit
  fallback for other widths, 48 and 64 64-bit limbs (3072- and 4096-bit
  moduli), `ct_reduce`, and `mont_modexp_public64` for e other than 65537
  (it branches on e's bits, which a proof fixes).
- **RSA**: proved for RSA-2048 with e = 65537: the raw public operation,
  PKCS #1 v1.5 verification and signing over a SHA-256 digest, the private
  operation through the CRT (three admits) and checked with its blinding
  (one more admit; the draws assumed), PSS verification and signing (salt
  32, given for signing) and OAEP encryption (the empty label, the seed
  given; messages of 0, 32 and 190 bytes) over MGF1-SHA-256. Not yet OAEP
  decryption (the message's length depends on the decrypted block),
  PKCS #1 v1.5 encryption, other hashes, salt lengths and labels, keys
  without their cached Montgomery constants, other sizes.
- **Finite-field DH**: `ffdh_modexp` proved for a 2048-bit prime with 32-
  and 256-byte exponents; not the peer value's range check
  (`ffdh_value_ok`, on BigInt), or groups 15 and 16 (their multiplication
  is proved; the exponentiation kernel at 48 and 64 limbs would take
  several times the 2048-bit one's 9 hours).

## Not verified yet

In the order planned (the user's: new proofs one cipher at a time, run on
the Linux box as they are written):

| Primitive | goose-crypto | Notes |
|---|---|---|
| Ed25519 | `ed25519` | the point formulas, the scalar multiplications as [k] B and [k] p, encoding and decoding against RFC 8032, the scalar arithmetic mod L, and signing (the C of `ed25519_public` and `ed25519_sign` at 21 message lengths, their Cryptol forms against RFC 8032 for messages of up to 447 bytes) are proved (above). Of verification, the key's decoding and the refusals before the double multiplication are proved (above), not what it returns past them: `ed25519_verify` and `ed25519_verify_strict` both take their scalars' NAFs from `ed_naf_vartime`, whose loop (a digit, then w positions on, by the window's value; its form is `Ed25519Naf.cry`'s `nafL`) SAW did not finish executing (25 min, then a runaway solver timeout on a path condition, 2026-12-08); next a proof of it in pieces (a position at a time, outside SAW's simulator) or a rewrite in goose-crypto with a fixed loop, then the Straus loops (`ed_double_mul_tab_vartime`, `ed_check_halves_vartime`: with every callee assumed and returning fresh values, SAW executed 42 of `ed_double_mul_tab_vartime`'s up to 256 iterations in an hour, each digit's sign a branch it keeps apart, so these need a form SAW can take a step at a time too) to the group, which needs the group law for distinct points and its order 8L (to admit, named), and the lattice reduction treated through the check the C makes of its result (c₀ = c₁ k mod L, c₁ ≠ 0) |
| P-256 (ECDSA) | `ec`, `p256_table` | verification and signing on a digest are proved, C to FIPS 186-5 (above; signing with RFC 6979's k, partial correctness: the retry loop's end is not proved); next `ecdsa_sign_into` and `ecdsa_verify` (the message hashed by `hash_bits`: the proved SHA-256 through the `hash2` dispatcher), the DER forms of the signature (`ecdsa_sig_to_der`, `ecdsa_sig_from_der`), and digests of other lengths (`ec_bits2int`'s shift) |
| P-384 | `ec`, `mont` | the field, the point formulas, the inversion, p and n prime, the scalar multiplications to the group ([s]P; the comb [s]G for s < n), the curve structure and ECDH from the C to SEC 1 / SP 800-56A are proved (above), and the arithmetic mod n; next ECDSA as P-256's: the double multiplication `fx_mul2_jac_vartime` (385 positions, by loop cuts; its vartime additions are proved) and its NAF (`P384Mul.cry` has their forms), `ecdsa_verify_digest`, then signing with SHA-384's HMAC-DRBG (RFC 6979: HMAC-SHA-384 with a 48-byte key on 145-, 48- and 49-byte messages, which `sha512_hash_fips` does not yet cover) |
| RSA | `rsa`, `mont` | RSA-2048's public operation, the CRT, the checked private operation, PKCS #1 v1.5 verification and signing, PSS verification and signing, OAEP encryption are proved (above); next OAEP decryption, `rsa_blind_inverse` (BigInt), keys loaded without cached constants, RSA-3072/4096 |
| Finite-field DH | `ffdh` | `ffdh_modexp` at group 14's length with 32- and 256-byte exponents is proved (above); next `ffdh_value_ok` (BigInt), groups 15 and 16 |
| P-521, secp256k1, X448, Ed448 | `ec`, `x448`, `ed448` | P-521 next: its field is `p521_mul`, `p521_sqr` and `p521_fold` (plain form, p = 2^521 − 1) at u64[9], new proofs; its point formulas and scalar multiplications are the generic ones at u64[9] (the P-384 files at nine limbs, `scripts/p256_trace.py P521`); `mont` already covers its arithmetic mod n (9 limbs). secp256k1, X448, Ed448 after |
| AES-GCM at other lengths and nonce sizes, the other AES modes | `gcm`, `modes` | AES, AES-GCM (12-, 8-, 16-byte nonces, the one-shot forms), CTR and CBC at the lengths above are proved; next GCM at more lengths (the C proofs take a second a length, the Cryptol ones grow with the blocks), CFB, OFB, XTS, AES Key Wrap, and the CPU-instruction kernels (AES-NI/ARMv8 AES, PCLMULQDQ/PMULL, `cpu::gcm_blocks`) |
| SHA-3 and SHAKE at every length | `sha3` | proved today at ML-KEM's lengths only |
| ML-DSA, SLH-DSA | `mldsa`, `slhdsa` | after ML-KEM |
| HKDF and PBKDF2 beyond the above, scrypt, Argon2, bcrypt | `hmac`, `kdf`, `argon2`, `bcrypt` | HKDF (SHA-256/384/512, TLS 1.3's functions) and PBKDF2-HMAC-SHA256 and -SHA1 are proved (above); next the `_into` paths (over `hmac_sha256_3`, and `hmac_sha512_3`, proved), PBKDF2 over SHA-512 (`pbkdf2_iter_sha512`, a loop cut as SHA-256's), scrypt's Salsa20/8 and BlockMix |
| BLAKE2, HPKE, NaCl, KMAC, CMAC, CCM, key wrap | `blake2`, `hpke`, `nacl`, `kmac`, `cmac`, `ccm`, `keywrap` | |
| Legacy: MD4, MD5, RIPEMD-160, DES, RC2, RC4, Blowfish, CAST5, Camellia, Twofish, TEA, Salsa20, DSA, Shamir | | as needed |

## How to update this file

After `make NAME` or `make all`, copy each result line from
`build/proofs/NAME.ok` ("proved in … min … s, n admitted") into the table
with the date and the machine, and move a primitive from "Not verified
yet" to "Proved" when its proof lands. `make list` shows what holds for
the current files.
