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
loops (`fx_mul2_jac_vartime`'s and `ec_wnaf_vartime`'s), and in
`build/ed25519d.bc` three (`ed_naf_vartime`'s and
`ed_double_mul_tab_vartime`'s two), carry a call to an undefined
`__cutpoint__` function (`scripts/cutpoint.py`, `harness/p256.cuts`,
`harness/ed25519d.cuts`): SAW takes the call out again when it cuts the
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
| Ed25519 scalar multiplications in the group: `ed_mul_base`'s limb form is [k] B, `ed_mul`'s [k] p; the point formulas stand for the affine group law | `ed25519_group` | RFC 8032's `point_mul` (its double-and-add over `point_add`, made affine), B RFC 8032's base point, k the 32 bytes' little-endian integer (`decodeint`) | k < 2²⁵⁵ for `ed_mul_base`, a table holding (j + 1) 256ⁱ B (checked of ED_BTAB below); p reduced and standing for a point on the curve for `ed_mul`; **admits** `fieldInv` (x · x^(p−2) = 1 for x ≠ 0: Fermat, p prime), **admits** `complete` (the addition law's denominators 1 ± d x₁x₂y₁y₂ are nonzero on the curve: Bernstein–Lange 2007 Thm 3.3, a = −1 a square, d not), **admits** `groupHom` ([m]a + [n]a = [m+n]a and [m]a on the curve, for a on the curve and \|m\|, \|n\|, \|m+n\| < 2²⁵⁶: the group law); cites `ed25519_point`'s theorems | 2026-12-07, Linux x86-64, 34 min 38 s (macOS arm64 29 min); to rerun: its first part moved to `ed25519_group_law.saw`, no statement changed |
| Ed25519's concrete facts: d = −121665/121666, p and L prime (Pocklington certificates), −1 a square and d not, B = (x, 4/5) on the curve and the source's ED_BX/ED_BY/ED_BT, [L] B = O, ED_BTAB's 256 entries (j + 1) 256ⁱ B, and ED_BNAF's and ED_BNAF128's 64 entries each, (2j + 1) B and (2j + 1) 2¹²⁸ B, reduced | `Ed25519GroupCheck.cry` (`cryptol -b`, a check by evaluation, not a SAW proof) | RFC 8032 (`point_mul`, `point_equal`) | the tables and base point as written out from the source by `scripts/ed25519_table.py`; the certificates by `scripts/pocklington.py` | 2026-12-08, macOS arm64, 11 s |
| Ed25519 encoding and decoding (C): `ed_encode`, `ed_decode` (a 32-byte string), with `fe_pow22523`, `fe_invert`, `fe_neg`, `fe_eq`, `fe_is_odd` and the field operations, on `harness/ed25519d.goose`'s bitcode | `ed25519_codec` | their limb forms (`Ed25519Codec.cry`); `fe_pow22523` in Z p its addition chain | **assumes** libc's `memcmp` returns 0 exactly when its two 32-byte arguments are equal (SAW does not execute it); `ED_D` and `ED_SQRTM1` in the start-up's table of constants (`ed25519_codec_rfc` shows they are d and 2^((p−1)/4)); **admits** `mulInt` | 2026-12-08, Linux x86-64, 7 min 0 s |
| Ed25519 encoding and decoding (Cryptol level): `edEncodeL`, `edDecodeL` | `ed25519_codec_rfc` | RFC 8032 §5.1.2's encoding of X/Z, Y/Z (§6's `point_compress`, `modp_inv` = fe_invert's chain), and §5.1.3's decoding of every 32-byte string: it refuses exactly what §5.1.3 refuses (y not below p, no square root of u/v, x = 0 with the sign bit set), returns the point (x, y, 1, x y) reduced, and the point is on the curve; `fe_pow22523`'s chain is (u v⁷)^((p−5)/8) | limbs below 2⁵⁴ for encoding; cites `x25519_field`'s, `x25519_inv`'s and `ed25519_codec`'s theorems (so `mulInt`) | 2026-12-08, Linux x86-64, 50 s (macOS arm64 39 s) |
| Ed25519 scalars mod L (C and Cryptol level): `sc_mont_mul` (and with `SC_R`, `SC_R2` in place), `sc_cond_sub`, `sc_add`, `sc_load`, `sc_store`, `ed_reduce` (32 and 64 bytes), `ed_muladd`, `le_limbs` with `ct_lt` (the check S < L) | `ed25519_scalar` | their limb forms (`Ed25519Scalar.cry`; `sc_mont_mul`'s is `mont_mul64`'s at 4 limbs), and those: `ed_reduce` is x mod L, `ed_muladd` (r + k a) mod L for r, k, a below L, `sc_add` (a + b) mod L, `sc_mont_mul` a b / R mod L, `ct_lt(le_limbs(S), ED_L)` ≠ 0 exactly when S < L | cites `mont`'s `montMulW` and `condSubI` at 4 limbs and `mont_common`'s `addCarryI` (so **admits** `mulInt`); `SC_L`, `SC_M0I`, `SC_R`, `SC_R2`, `ED_L` in the table of constants, proved to be L, −1/L mod 2⁶⁴, R mod L, R² mod L, L | 2026-12-08, Linux x86-64, 5 min 2 s |
| Ed25519 public key and signing (Cryptol level): `Ed25519Sign.cry`'s `publicL`, `signL` (`ed25519_public`, `ed25519_sign` over the proved forms of SHA-512, `ed_mul_base`, `ed_encode`, `ed_reduce`, `ed_muladd`) | `ed25519_sign_rfc`, `_rfc2`, `_rfc3`, `_rfc4` (messages of 0–111, 112–223, 224–335, 336–447 bytes) | RFC 8032 §5.1.5's public key and §5.1.6's signature (`Ed25519Rfc.cry`, over cryptol-specs' SHA-512), for every 32-byte seed and every message of 0 to 447 bytes (R ‖ A ‖ M up to 511, what `sha512_hash_lengths` covers), one goal per length | a table holding (j + 1) 256ⁱ B (ED_BTAB does); cites `sha512_hash_lengths`, `ed25519_group` (so **admits** `fieldInv`, `complete`, `groupHom`), `ed25519_codec_rfc`, `ed25519_scalar`, `x25519_field` (so `mulInt`) | 2026-12-08, Linux x86-64, 82 min 26 s, 83 min 10 s, 84 min 14 s, 86 min 18 s (three side by side, then the fourth) |
| Ed25519 public key and signing (C): `ed25519_public`, and `ed25519_sign` at 21 message lengths from 1 to 447 bytes (around SHA-512's block and padding limit), with `ed25519_key`, `ed_expand`, `ed_sign_dom`, `ed_sign_key_dom`, `ed_hram`, SHA-512's compression and dispatcher, `ed_mul_base` (`ed_digits`, `ed_base_select`, the point formulas), `ed_encode`, `ed_reduce`, `ed_muladd` proved again here with the whole frame of globals they read | `ed25519_sign` (includes `ed25519_codec`) | their Cryptol forms `publicL`, `signL` (`Ed25519Sign.cry`), which `ed25519_sign_rfc` proves are RFC 8032's for every 32-byte seed | any ED_BTAB (RFC 8032's result needs `tableOK`, checked of ED_BTAB); **assumes** the CPU queries (no SHA-512 instructions, no AVX2) and the FMA test's boolean (as `sha512_hash`), `ct_barrier_u32` (as `ed25519_mul`); **admits** `mulInt` | 2026-12-08, Linux x86-64, 17 min 11 s (with `ed_hram` at R ‖ A for `ed25519_vstrict`) |
| Ed25519 verification (C), its refusals and the key: `ed25519_public_key` (with `ed_decode`, `ed_neg`, `ed_odd_multiples`, `ed_small_order`, `ed_cached`, `ed_add_p1p1`, `ed_dbl`); `ed25519_verify` returns false for a signature not of 64 bytes, and for one of 64 bytes under a key that does not decode, whose R does not decode, or whose S is not below L (messages of 1 and 32 bytes; it returns before reading the message); `ed25519_verify_strict` the same, and for a key or an R of small order (beyond RFC 8032, as libsodium's and dalek's `verify_strict`) | `ed25519_verify` (includes `ed25519_codec`) | `Ed25519Verify.cry`'s `publicKeyL`; the refusals RFC 8032 §5.1.7's (`refusedRfc`: `verifyRfc` and `verifyRfc6` both false, from `ed25519_codec_rfc`'s `decodeOK` and `ed25519_scalar`'s `ltOK`, cited). What it returns: `ed25519_vstrict` below (strict); the cofactored check not yet | **assumes** `memcmp` (through `ed25519_codec`); the whole frame of globals (`proofs/ed25519_frame.saw`); **admits** `mulInt` | 2026-12-08, Linux x86-64, 8 min 2 s |
| Ed25519 NAFs (C): `ed_naf_vartime` at widths 5 and 8, for any 32-byte scalar below 2²⁵⁵ | `ed25519_naf` | `Ed25519Naf.cry`'s `nafL`: the scan's states a position at a time, its loop cut at its head by a SAW cutpoint (a call SAW removes, put into the IR by `scripts/cutpoint.py`), the cut proved at each position from 255 + w down, each proof using the ones at the next positions | none | 2026-12-08, macOS arm64, 31 min |
| Ed25519 NAFs (Cryptol level): the digits of `nafL k 5` and `nafL k 8` | `ed25519_naf_value` | each 0, or odd and below 2^(w−1) in magnitude (so they index the double multiplications' tables in range); their value Σ dⱼ 2ʲ is the scalar's (k < 2²⁵⁵) | none | not run whole yet: the range for w = 5 and 8 and the value for w = 5 proved on macOS arm64 (2026-12-08, 2 h 15 min under load) before the run was stopped; to run on Linux |
| Ed25519 double multiplication (C): `ed_double_mul_tab_vartime`, k and s below 2²⁵⁵, any table of eight EdCached points, with `ed_bnaf` and the point formulas | `ed25519_straus` | `Ed25519Straus.cry`'s `skipFrom` over the two NAFs: both loops cut at their heads by SAW cutpoints (as `ed25519_naf`) and proved at each value of i (256 positions of the main loop, 257 of the skip); `ed_naf_vartime` and the digits' range cited | **admits** `mulInt` | running (Linux; ~4 h on macOS under load) |
| Ed25519 double multiplication (group) | `ed25519_straus_group` | `strausOK`: `skipFrom` over digit strings (k's 0 or odd in [−15, 15], s's 0 or odd in [−127, 127]) with tables of [c(2j + 1)] a (c = ±1) and [2j + 1] b stands for [c n] a + [m] b, n and m the strings' values below 2²⁵⁵, a pass at a time | cites `ed25519_point`'s theorems; **admits** `fieldInv`, `complete`, `groupHom` and **`groupLaw`** (the affine addition is closed and associative for any points on the curve: Bernstein, Birkner, Joye, Lange and Peters 2008, `specs/Ed25519Group.cry`; commutativity proved) | running |
| Ed25519 strict verification (C): `ed25519_verify_strict` at 22 message lengths, 0 to 447 bytes, over `ed25519_public_key`, `ed_verify_strict_key_dom`, `ed_decode`, `ed_small_order`, `le_limbs`, `ct_lt`, `ed_encode` and the 32-byte compare | `ed25519_vstrict` (includes `ed25519_verify`) | `Ed25519Verify.cry`'s `strictL` (A and R decode and are not of small order, S < L, and the double multiplication over the key's odd multiples of −A and ED_BNAF encodes to R's bytes). Not yet against RFC 8032 (see Partly verified) | cites `ed_hram` from `ed25519_sign` and `ed_double_mul_tab_vartime` from `ed25519_straus`; **assumes** `memcmp` (through `ed25519_codec`); **admits** `mulInt` | 2026-12-08, Linux x86-64, 10 min 33 s |
| Ed25519 signing the empty message (C) | `ed25519_sign0` | `signL` with M empty, as `ed25519_sign` at the other lengths | as `ed25519_sign` | not run: on Linux it reached the final goal, then was stopped for the box's limit; to run alone |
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
| P-256 double multiplication `fx_mul2_jac_vartime` and its NAF `ec_wnaf_vartime` (C), each loop a pass at a time | `p256_mul2` | `P256Mul2.cry`'s `mul2P` over q's odd multiples and `wnafL`'s digits (`wnafSt`) | each loop cut at its head by a SAW cutpoint (a call SAW removes, put into the IR by `scripts/cutpoint.py`), the cut proved at each value of the counter; **assumes** `ct_barrier_u32`; **admits** `mulInt` | not yet run whole: on the Linux box since 2026-12-08 12:00 UTC (a first run there proved the scan at all 262 positions, the whole `ec_wnaf_vartime`, the digits' range and the loop's last count, then stopped at count 256 on a rule whose literal was written k + 1 instead of the cut's k1, since fixed; on macOS arm64 the counts 257, 256, 255 and the whole function, over the cut at 0, are proved: 1 to 31 s each) |
| P-256's NAF (Cryptol level): `wnafL`'s digits | `p256_wnaf` | digits 0 or odd in [−15, 15], 0 from position 257, weighted sum the scalar | | 2026-12-08, Linux x86-64, 61 min 22 s (most of it the 261 rules for the scan's steps; macOS arm64 about 40 min, untimed) |
| P-256 ECDSA verification (C): `ecdsa_verify_digest` | `p256_ecdsa` | `P256Ecdsa.cry`'s `verifyC`, which `p256_ecdsa_fips` proves to be FIPS 186-5's verification; evaluated against cryptol-specs' ECDSA on RFC 6979's vectors and on refusals | 65-byte key, 32-byte digest, 64-byte r ‖ s, P-256's curve structure as stated; **assumes** `ct_barrier_u32`; **admits** `mulInt`; cites `p256_mul2` (`fx_mul2_jac_vartime`) | 2026-12-08, Linux x86-64, 9 min 25 s (macOS arm64 7 min 18 s) |
| P-256's NAF as an integer (Cryptol level): `wnafSt`'s digits | `p256_wnaf_value` | their weighted sum is the scalar, in Integer | | 2026-12-08, macOS arm64, 35 min 25 s |
| P-256 ECDSA verification (Cryptol level): `verifyC` | `p256_ecdsa_fips` | FIPS 186-5 §6.4.2's verification (`verifySpec`) for every 65-byte key, 32-byte digest and 64-byte r ‖ s | **admits** `cyclic` (every curve point is [dlog Q]G, so [k]Q = [k dlog Q]G; `P256Ec.cry`), `multiples`, `orderN`; cites `p256_point`, `p256_smul`, `p256_wnaf`, `p256_wnaf_value`, `p256_ecdh_fips` (and `fermat` through it), `p256_ninv` (`mulInt`) | 2026-12-08, Linux x86-64, 17 min 5 s (macOS arm64 12 min 51 s) |
| P-256 ECDSA's comb points and vectors, and signing | `P256EcdsaCheck.cry` (`cryptol -b`, a check by evaluation, not a SAW proof) | `P256Ec.cry`'s law; RFC 6979 A.2.5 (verification; signing by `P256EcdsaSign.cry`'s FIPS 186-5 with RFC 6979's k, signatures and nonces); cryptol-specs' ECDSA (vendored) | the points as written out from the source | 2026-12-08, macOS arm64, 4 min 35 s (signing 13 s) |
| Montgomery multiplication on 64-bit limbs (`mont_mul64`, `cond_sub64`) at 4, 6, 9 limbs, squaring (`mont_sqr64`) at 6, 9 | `mont` | `montMulMod`: r < m and r·R ≡ a·b (mod m), R = 2^(64n); `montSqrMod`: r·R ≡ a² (`MontProof.cry`) | m0i·m₀ = −1 mod 2⁶⁴; a or b < m (square: a < m); **admits** `mulInt` | 2026-12-07, macOS arm64, 1 min 9 s |
| The same at 8, 16, 32 limbs (RSA's and finite-field DH's moduli and primes, 512 to 2048 bits) | `mont_rsa` | as above | as above | 2026-12-07, Linux x86-64, 10 min 40 s |
| The same at 48, 64 limbs (3072 and 4096 bits: RSA-3072/4096, FFDH groups 15 and 16) | `mont_rsa4k` | as above | as above (**admits** `mulInt`) | 2026-12-08, macOS arm64, 1 h 41 min |
| Modular exponentiation (`mont_modexp64`) at 8 limbs, exponents of 1 and 16 32-bit limbs; the public-exponent one (`mont_modexp_public64`) at 8 limbs, e = 65537 | `mont_exp` | x^e mod m (`MontExpProof.cry`'s `powMod`, checked against cryptol-specs' RSAEP/RSADP) | odd m > 1, x < m, r2 = R² mod m; `ct_barrier_u32` the identity (assumed, as for ML-KEM); cites `mont_rsa` (`montMulMod`, `montSqrMod`, the C of `mont_mul64`, `mont_sqr64`), so rests on `mulInt` | 2026-12-07, macOS arm64, 6 min 47 s |
| `mont_modexp64`'s value at 16 limbs (1024-bit prime, 1024-bit exponent) and 32 limbs (2048-bit modulus; 256- and 2048-bit exponents) (Cryptol level) | `mont_exp_rsa` | x^e mod m (`powMod`) | as above | 2026-12-07, Linux x86-64: the last steps 16 min (16/32), 28 min (32/8), 1 h 38 min (32/64), in a run of the file with the C still in it (since moved to `mont_exp_rsa_c`) |
| `mont_modexp64`'s C at those widths | `mont_exp_rsa_c` | `MontExp.cry`'s `modExp64` | cites `mont_rsa`; `ct_barrier_u32` | 2026-12-07, Linux x86-64, 9 h 29 min for all three (32/8, 16/32, and 32/64: RSA-2048 with a 2048-bit exponent, 512 windows, 8 h 37 min alone); `mont_sqr64`'s spec says w stays zero (at 32 limbs w is passed by pointer and the next call needs it zero) |
| `mont_modexp_public64` at 32 limbs, e = 65537 (RSA-2048's public operation) | `mont_exp_pub` | as above | as above | 2026-12-07, macOS arm64, 55 s |
| The exponentiation dispatchers `mont_modexp`, `mont_modexp_public` (what RSA and FFDH call) at 16, 32, 64 limbs, at the exponent lengths whose kernels are proved | `mont_modexp` | they run the proved kernels (cited) and restore the data stack | cites `mont_exp`, `mont_exp_rsa_c`, `mont_exp_pub` (its log's one admit is `mulInt`, admitted by the included `mont_common.saw` and not used here) | 2026-12-08, macOS arm64, 48 s |
| R² mod m (`mont_r2`, with `ct_mod_double`, `ct_cond_sub`, `mont_square64`) at 16, 32, 64 limbs | `mont_r2` | R² mod m (`CtProof.cry`'s `montR2I`) | odd m with a nonzero top limb; cites `mont_rsa` (`montMulMod`, so `mulInt`); `ct_barrier_u32` | 2026-12-08, Linux x86-64, 1 h 44 min (three proofs at a time) |
| Montgomery multiplication on 32-bit limbs (`mont_mul`) at 32, 64 limbs | `mont32` | a b / R mod m below m (`Mont32.cry`'s `montMul32Mod`) | m0i = −1/m mod 2³², a or b below m; nothing admitted (the 32 × 32 products' integer values proved by SBV's z3); `ct_barrier_u32` | 2026-12-08, Linux x86-64, 9 min 18 s |
| RSA-2048 public operation (`rsa_public_op_ct`, = `rsa_public_op`), e = 65537 | `rsa_public` | RFC 8017 §5.1.1: I2OSP(RSAEP((n, e), OS2IP x), 256), refusing x ≥ n | n odd, top bit set; r2 cached (= R² mod n) or computed; cites `mont_exp_pub` (`modExpPubI`), `mont_r2` (`montR2I`) | 2026-12-08, Linux x86-64, 6 min 26 s (its two admits the citations of `modExpPubI` and `montR2I`) |
| RSA-2048 PKCS #1 v1.5 verification over a SHA-256 digest (`rsa_verify_pkcs1_digest`, with `pkcs1_encode`) | `rsa_pkcs1` | RFC 8017 §8.2.2 RSASSA-PKCS1-V1_5-VERIFY with H given; §9.2 EMSA-PKCS1-v1_5 (written out, `PKCS1.cry`) | as above, r2 cached; cites `rsa_public` (`rsaPublicI`) | 2026-12-08, Linux x86-64, 5 min 48 s (its one admit the citation of `rsa_public`'s `rsaPublicI`) |
| RSA-2048 private operation through the CRT (`rsa_crt`, with `mont_reduce`, `ct_mod_add`, `ct_mod_sub`, `ct_mul`, the kernel at 16 limbs with 32-limb exponents) | `rsa_crt` | Garner's recombination of (c mod p)^dp mod p, (c mod q)^dq mod q (`crtI`), and that is RFC 8017 §5.1.2 RSADP, c^d mod n (`rsaCrtI`) | p, q odd with nonzero top limbs, prime (`isPrime`, a hypothesis), n = p q, dp = d mod (p − 1), dq = d mod (q − 1), both ≥ 1, qinv q = 1 mod p, r2p, r2q cached, c < n; **admits** `fermatPow` (Fermat's little theorem for prime p), `crtUnique` (CRT uniqueness for coprime p, q), `powDiv` (x^e mod n reduced mod a divisor p is x^e mod p) (`RSACrt.cry`); cites `mont32`, `mont_exp_rsa` (so `mulInt`); `ct_barrier_u32` | 2026-12-08, Linux x86-64, 54 min 4 s (the kernel's C 50 min of it; five admits in its log: the three above and the citations of `montMul32Mod` and `modExpI`) |
| Finite-field DH exponentiation (`ffdh_modexp`) for a 2048-bit prime (group 14's length), 32-byte exponent, base of 1 or 256 bytes | `ffdh` | base^x mod p as 256 bytes (`FFDH.cry`'s `ffdhI`, `powMod` by x's bits) | odd p, nonzero top limb, base < p; cites `mont_exp_rsa` (`modExpI`), `mont_r2`; `ct_barrier_u32` | 2026-12-08, Linux x86-64, 19 min 51 s |
| `mulInt` (a 64 × 64 product's integer value) | `mul_int` | integers | none: proved (SBV's z3, `mul128` unfolded); the files that admit it could cite this instead | 2026-12-08, macOS arm64, 3 s |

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
real **admit** is a fact no proof here establishes; there are thirteen,
in bold in the Assumes column: `mulInt`, `recip 128 == 3303`, Ed25519's
`fieldInv`, `complete`, `groupHom` and `groupLaw` (each stated in
`specs/Ed25519Group.cry`, the concrete facts they rest on checked by
`Ed25519GroupCheck.cry`), P-256's group facts `fermat`, `multiples`,
`orderN` and **`cyclic`** (`P256Ec.cry` says why each holds; `p256_prime`
checks the numbers they rest on), and RSA's CRT's `fermatPow`, `crtUnique`
and `powDiv` (`RSACrt.cry`; that p and q are prime is the theorem's
hypothesis). `cyclic`, for ECDSA verification's two-point sum, bundles two
facts: every point of the curve is a multiple of G (the group has prime
order n, so any point other than inf generates it: Lagrange), and
[k]([d]G) = [k d]G (a power of a power); it replaces an associativity and
commutativity of the law for two points. `mulInt` is proved since
2026-12-08 (`mul_int`: SBV's z3 relates a zero-extended product to
integers once `mul128` is unfolded); the proofs that admit it have not
been changed to cite it yet. (`mont_exp`
and `mont_exp_rsa` also assume `ct_barrier_u32`, an empty inline asm, to
return its input, as the ML-KEM top level does; `ed25519_codec` assumes
libc's `memcmp`, which SAW does not execute, to return 0 exactly for equal
arguments, as the ML-KEM top level does of the runtime's `gs_memeq`.)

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
- **Modular exponentiation**: proved for the dispatchers `mont_modexp` and
  `mont_modexp_public` at 16, 32 and 64 limbs over the 64-bit kernels at the
  widths in the table, for `mont_r2` (m with a nonzero top limb), and for
  `mont_reduce` at 32 limbs (x of 32 and 64 limbs); not yet the 32-bit
  fallback for other widths, 48 and 64 64-bit limbs (3072- and 4096-bit
  moduli), `ct_reduce`, and `mont_modexp_public64` for e other than 65537
  (it branches on e's bits, which a proof fixes).
- **RSA**: proved for RSA-2048 with e = 65537: the raw public operation,
  PKCS #1 v1.5 verification over a SHA-256 digest, and the private
  operation through the CRT (three admits). Not yet the checked private
  operation `rsa_private_checked` (its blinding draws random numbers in a
  loop and inverts through BigInt: a proof would assume `random_below`
  returns some 1 <= r < n and `rsa_blind_inverse` returns true with r rinv
  = 1 mod n, the first draw invertible, and would need (x^e)^d = x and
  (a b)^d = a^d b^d mod n admitted), hence signing; PSS, OAEP, PKCS #1 v1.5
  encryption; keys without their cached Montgomery constants; other sizes.
- **Finite-field DH**: `ffdh_modexp` proved for a 2048-bit prime with a
  32-byte exponent; not the peer value's range check (`ffdh_value_ok`, on
  BigInt), groups 15 and 16, or a 256-byte exponent (whose kernel's C,
  proved for `build/mont.bc` in 9 hours, is not proved again for
  `build/rsa.bc`).
- **SHA-256 over four blocks at once** (`sha256_blocks4`), **ChaCha20's
  SIMD kernels** and the other **C-shim kernels** (AES, GCM, CLMUL, the
  SHA instructions): not proved; the scalar paths they replace are.

## Not verified yet

In the order planned (the user's: new proofs one cipher at a time, run on
the Linux box as they are written):

| Primitive | goose-crypto | Notes |
|---|---|---|
| Ed25519 | `ed25519` | the point formulas, the scalar multiplications as [k] B and [k] p, encoding and decoding against RFC 8032, the scalar arithmetic mod L, and signing (the C of `ed25519_public` and `ed25519_sign` at 21 message lengths, their Cryptol forms against RFC 8032 for messages of up to 447 bytes) are proved (above). Of verification: the key, the refusals, `ed_naf_vartime`, `ed_double_mul_tab_vartime` (C, a loop position at a time) and its group meaning [c n] a + [m] b (admitting `groupLaw`; its main loop proved, the skip and the whole running), and `ed25519_verify_strict` in C against `strictL`. Next, the strict check against RFC 8032 (`strictL` with ED_BNAF = §6's verify, `verifyRfc6`, refusing A and R with [8]P = O): the key's table as [−(2j + 1)] A, `ed_small_order` as [8]P = O, k = SHA-512(R ‖ A ‖ M) mod L as `ed25519_sign_rfc` has it, `ed_encode`'s compare as point equality (decoding then encoding is the identity, and encoding is one-to-one on the curve), and RFC 8032's `point_mul` standing for [n] a (a chain over its 256 steps, for `point_equal`). Then the cofactored `ed25519_verify` (C): cut heads for `ed_check_halves_vartime`'s two loops (its four NAFs over −A, −R, B and 2¹²⁸ B), `ed_halves_vartime` assumed to return any (c₀, c₁, ok) (its 2000-iteration loop; the C checks c₀ = c₁ k mod L and c₁ ≠ 0 itself), `ed_check_full_vartime`, and to the group, where [8](c₁(S B − k A − R)) = O ⇔ [8](S B − k A − R) = O needs the group's order 8L (to admit, named) |
| P-256 (ECDSA) | `ec`, `p256_table` | verification is proved, C to FIPS 186-5 (above); signing: FIPS 186-5 with RFC 6979's k is stated (`P256EcdsaSign.cry`) and checked on RFC 6979 A.2.5, and HMAC-SHA-256 is proved in C at the DRBG's lengths; next `ecdsa_sign_digest_into` in C (the DRBG's growable arrays on goose's data stacks, the `hmac` dispatcher's SHA-256 inside `p256.bc`, `ec_mul_base`, `nadd`, the retry loop cut at its head: one try's step and a returned signature, its termination not proved) |
| P-384 | `ec`, `mont` | the generic Montgomery field paths (`fx_mont`, `fx_sqr` at 6 limbs) are proved (`mont`); next P-384's point formulas and scalar multiplications, as P-256's |
| RSA | `rsa`, `mont` | RSA-2048's public operation, PKCS #1 v1.5 verification and the CRT are proved (above); next `rsa_private_checked` (blinding, the check against e) and signing, PSS and OAEP over MGF1 and the proved SHA-256, keys loaded without cached constants, RSA-3072/4096 |
| Finite-field DH | `ffdh` | `ffdh_modexp` at group 14's length with a 32-byte exponent is proved (above); next `ffdh_value_ok` (BigInt), groups 15 and 16, full-length exponents |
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
