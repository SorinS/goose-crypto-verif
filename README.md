# goose-crypto-verif

Formal verification of [goose-crypto](https://github.com/SorinS/goose-crypto)'s
cryptography with [SAW](https://saw.galois.com) and
[Cryptol](https://cryptol.net): the C that goose generates from goose-crypto's
Goose source, compiled to LLVM bitcode, proved equal to Cryptol
specifications of the standards.

Work in progress. The repository was gslib-verif until the cryptography
moved from gslib to goose-crypto (gslib v0.9.5 → goose-crypto v0.9.6). So
far it proves ML-KEM (ML-KEM-512, -768 and -1024: key generation from a
seed, encapsulation and decapsulation, in C, equal to FIPS 203's internal
algorithms, given its matrix sampling and three runtime primitives SAW
cannot execute), and SHA-256, HMAC-SHA-256, ChaCha20 encryption, Poly1305
and ChaCha20-Poly1305 encryption at the lengths proved, X25519's field
arithmetic mod 2^255 - 19, and the Montgomery multiplication, squaring and
modular exponentiation under RSA, finite-field DH and the NIST curves'
generic field paths (Poly1305, X25519's field and the Montgomery
arithmetic given one admitted fact, the integer value of a 64 x 64
product):
[Status](#status) lists what is proved and what is assumed.

## Layout

- `harness/`: Goose programs that export the goose-crypto functions under
  proof (`export fn`), importing goose-crypto v0.9.8 as a package.
- `Makefile`: runs the proofs (see [Tools](#tools)).
- `scripts/bitcode.sh`: harness → C (goose `--standalone`) → LLVM 20
  bitcode in `build/`. `scripts/deps.sh`: the files each proof reads, for
  the Makefile.
- `specs/`: every specification and model a proof depends on, kept in
  this repository rather than fetched from elsewhere.
  - `SHA256Compress.cry`: FIPS 180-4's compression. `SHA256Impl.cry`:
    goose-crypto's way of computing it, term for term. `SHA256Hash.cry`:
    the padding over the compression, and HMAC on it, and the statements
    about cryptol-specs'. `SHA256Copy.cry`: cryptol-specs' SHA-2 for
    SHA-256 copied (its compression is private there).
  - `KeccakF.cry`: FIPS 202's Keccak-f[1600] and sponge (cryptol-specs'
    step mappings and Keccak, copied for b = 1600), and goose-crypto's
    round on 25 lanes and sponge on lanes.
  - `SHA3KEM.cry`: ML-KEM's G, H and J as cryptol-specs defines them.
  - `MLKEMSample.cry`: FIPS 203's PRF and SamplePolyCBD (copied from
    cryptol-specs, where they are private), and goose-crypto's PRF on lanes
    and binomial sums on lanes.
  - `ChaCha20Words.cry`: RFC 8439's block function as words, and the
    four-block layout of goose-crypto's kernel. `ChaCha20Aead.cry`:
    ChaCha20 encryption as goose-crypto's loop computes it, and RFC 8439's
    Poly1305 and ChaCha20-Poly1305 (written out: cryptol-specs has neither).
    `Poly1305Limbs.cry`: Poly1305 and the AEAD as goose-crypto computes them,
    in limbs. `Poly1305Proof.cry`: the lemmas that take the limb form to
    RFC 8439's Poly1305.
  - `X25519Limbs.cry`: X25519's field arithmetic as goose-crypto computes
    it, in five 64-bit limbs of nominally 51 bits, and its inversion's
    addition chain: each operation the C's steps. `X25519Proof.cry`: what
    they compute mod p = 2^255 - 19 (in integers and in Z p, with the limb
    bounds each accepts and returns), the chain in Z p, and the lemmas the
    proof goes through.
  - `MontLimbs.cry`: Montgomery multiplication (CIOS), squaring and the
    conditional subtraction as goose-crypto computes them on 64-bit limbs.
    `MontProof.cry`: what they compute (a b / R mod m, as `montMulMod` and
    `montSqrMod`, and with the multiple of m named) and the lemmas the
    proof goes through. `MontExp.cry`: the exponentiations (the table,
    the 4-bit windows, -1/m by Newton's iteration). `MontExpProof.cry`:
    `powMod`, x^e mod m by e's bits from the top, and what the windowed
    exponentiation is proved to compute, through representatives in
    Montgomery form and facts about mod with m symbolic. `RSAPrim.cry`:
    RFC 8017's RSAEP and RSADP as `powMod`, checked against cryptol-specs'
    (`proofs/rsa_spec.icry`).
  - `MLKEMPoly.cry`: FIPS 203's encodings and compression, and bit-vector
    forms of them, each proved equal to its FIPS function.
  - `MLKEMNTT.cry`: FIPS 203's NTT, NTT^-1 and MultiplyNTTs, and the i16,
    residue and Z q forms of the transforms that the NTT proof goes through.
  - `MLKEMBaseMul.cry`: goose-crypto's multiplication in the NTT domain as
    i16s, on residues and in Z q, and the one-operation pieces its proof is
    built from.
  - `MLKEMKPKE.cry`: goose-crypto's K-PKE (key generation from the matrix,
    encryption, decryption) and the samplers under it, as the C's steps
    over the proved pieces' forms.
  - `MLKEMKEM.cry`: goose-crypto's ML-KEM top level (keys from the seed,
    encapsulation, decapsulation) over the K-PKE forms and the sponges.
  - `MLKEMFIPS.cry`: FIPS 203's K-PKE and ML-KEM internal algorithms and
    G, H, J, copied from cryptol-specs (private there) with the parameter
    set as type parameters.
  - `MLKEMChain.cry`: the lemmas and named steps the proofs from
    goose-crypto's forms to FIPS 203's go through.
  - `cryptol-specs/`: the modules of Galois' cryptol-specs that these
    import, copied unchanged (`VENDORED.md` there gives the source and
    hashes).
  - Protocol models (CryptoVerif and the like, for Kerberos say) go here
    too, in a directory per tool.
- `proofs/`: SAW scripts.

## Tools

- goose (the version is recorded beside each bitcode file);
- LLVM 20 (`brew install llvm@20`): SAW is tested with LLVM up to 20;
- SAW 1.6 with its solvers (from
  [its releases](https://github.com/GaloisInc/saw-script/releases), not in
  Homebrew).

The proofs need goose with the draft patch `verif-no_inline.patch`, which
adds `--no-inline-fns`: every `inline fn` is compiled as a function of its
own (marked noinline), so that a proof can use it as an override. It is
tested (goose's suite, 705 fixtures with identical output, goose-crypto's bignum
suite with the flag on), not proved to preserve meaning. The patched
compiler lives beside this repository in `goose-verif.git` (goose's
`verif` branch, the patch in its `patches/`), as `bin/goose`, which
`scripts/bitcode.sh` uses by default, with `--no-inline-fns`.

```sh
make                    # the targets and what they do
make list               # the proofs: what each proves, how long it takes, whether it holds now
make quick              # the quick proofs (about 20 min)
make all                # every proof (about 7 h)
make poly1305_fips      # one proof, by its name in proofs/
make status             # which proofs hold for the current files
```

`make` uses the SAW in `SAW_HOME` (by default `../tools/saw-1.6` beside
this repository, when it is there; else `saw` on PATH), with the solvers
in its `bin/` ahead of any others on PATH: the proofs were run with
those. A proof is rerun only when something it reads has changed (its
script, the scripts it includes, the specs it imports, its bitcode), and
a bitcode file is rebuilt first when its harness has changed. Each run's
output is in `build/proofs/NAME.log`. By hand:

```sh
scripts/bitcode.sh sha256        # or GOOSE=/path/to/goose GOOSE_FLAGS=... scripts/bitcode.sh sha256
cd proofs
CRYPTOLPATH=../specs/cryptol-specs:../specs saw sha256.saw
```

`build/NAME.goose-version` records the goose that made each bitcode file.

## Status

[VERIFIED.md](VERIFIED.md) tracks, primitive by primitive, what is proved,
under which assumptions, when it last ran, and what is not verified yet.

Proved, with the bitcode built by a goose that has the draft
`--no-inline-fns` patch (`GOOSE_FLAGS=--no-inline-fns`), which keeps
goose-crypto's `inline fn`s as functions so that each is proved once and used as
an override:

| | C functions | Against | Time |
|---|---|---|---|
| ChaCha20 | `chacha_qr`, `chacha_dround`, `chacha20_block`, `chacha20_blocks4` | cryptol-specs' RFC ChaCha20 (`qround`, `cdround`, `stream`) | 4 s |
| ChaCha20 encryption (C) | `chacha20_xor` at 0 to 600 bytes, over `chacha20_blocks4`, with no SIMD kernel | cryptol-specs' ChaCha20 `encrypt` (RFC 7539 = RFC 8439 §2.4): the C computes `ChaCha20Aead.cry`'s `xorImpl`, its loop over the four-block kernel, proved equal to `encrypt` at each length with the double round uninterpreted (`proofs/chacha20_aead.saw`) | 20 s |
| Poly1305, ChaCha20-Poly1305 (C) | `poly1305` at 0 to 100 bytes; `chacha20_poly1305_encrypt` and `_decrypt` with 0 to 16 bytes of aad and 0 to 114 of data (RFC 8439's example among them), with `chacha20_block`, `chacha20_xor`, `poly1305_init`, `_update`, `_blocks`, `_final` and `aead_mac`, `mul_wide` and `add_carry` executed or proved here | `Poly1305Limbs.cry`'s limb forms: Poly1305 in three limbs of 44, 44 and 42 bits, as the C computes it, and the AEAD over it; decryption returns the plaintext when the tag matches, zeros when not (`proofs/chacha20_aead.saw`) | 29 min |
| Poly1305, ChaCha20-Poly1305 (Cryptol level) | `polyImpl` at 0, 1, 15, 16, 17, 34, 48, 64, 96, 100 and 160 bytes (the C's lengths, and the AEAD's MAC data), `aeadEncryptImpl` at the C's four aad and data lengths | RFC 8439's Poly1305 and ChaCha20-Poly1305 encryption (`ChaCha20Aead.cry`'s `poly1305`, over integers mod 2^130 - 5, and `aeadEncrypt`, over cryptol-specs' ChaCha20): each stage of a block (the block added in, the three products, the carries, the final reduction) as a 256-bit identity, its integer value through proved bit-vector-to-integer facts, the integer value of a 64 x 64 product ADMITTED, and the blocks chained mod P (`proofs/poly1305_fips.saw`) | 1 min |
| SHA-256 | `sha256_round`, `_8`, `_16`, `_sched`, `sha256_blocks1` (1 and 2 blocks), the harness's `blocks1` | `SHA256Impl.cry`, itself proved equal to FIPS 180-4's compression (`SHA256Compress.cry`) round by round | 7 s |
| SHA-256, HMAC-SHA-256 (C) | `sha256` (`sha256_init`, `_update`, `_pad`, `_final`) at 0 to 191 bytes in one update (both padding cases) and in two updates (the buffered path), `hmac_sha256` with 20- to 64-byte keys and a 100-byte key (hashed first), over the dispatcher `sha256_blocks` and `sha256_blocks1` | `SHA256Hash.cry`'s `hashI` and `hmacI`: the padding and the compression over the blocks, on a CPU with neither SHA-256 instructions nor AVX2 (`proofs/sha256_hash.saw`) | 21 s |
| SHA-256, HMAC-SHA-256 (Cryptol level) | `hashI` at those 17 lengths, `hmacI` at those 5 key and message lengths | cryptol-specs' SHA256 `hashBytes` and HMAC_SHA256 `hmac`: goose-crypto's compression is FIPS 180-4's (`SHA256Compress.cry`), which is a block of a copy of cryptol-specs' SHA-2 (`SHA256Copy.cry`, its compression private there), which is cryptol-specs' by evaluation (`proofs/sha256_hash_fips.saw`) | 35 s |
| Keccak-f[1600] | `keccak_round`, `keccak_xor_f` with nothing absorbed (which is `keccak_f`), `keccak_f2` | `KeccakF.cry`'s lane form, proved equal to FIPS 202's Keccak-f round by round (`proofs/keccak.saw`) | 1 min |
| SHA-3, SHAKE256 (Cryptol level) | goose-crypto's sponge on lanes (absorb a block with `keccak_xor_f`, pad, squeeze) at ML-KEM's lengths: SHA3-512 of 33 and 64 bytes, SHA3-256 of 800, 1184 and 1568, SHAKE256 to 32 bytes of 800, 1120 and 1600 | cryptol-specs' `hashBytes` and `xofBytes`, through a copy of its sponge (`proofs/sha3.saw`) | 10 min |
| SHA-3, SHAKE256 (C) | `sha3` (SHA3-512 of 33 and 64 bytes, SHA3-256 of 800, 1184 and 1568) and `shake` (SHAKE256 to 32 bytes of 800, 1120 and 1600), with `sha3_init`, `sha3_update`, `keccak_pad`, `shake_read`, `sha3_final` executed and `keccak_f`, `keccak_xor_f` as overrides | `KeccakF.cry`'s lane sponges, which the row above takes to cryptol-specs, for any data-stack index they are passed (`proofs/mlkem_hash.saw`) | 14 min |
| ML-KEM sampling, CBD | `mlkem_cbd` and `mlkem_cbd2` (eta = 2, 3), with `mlkem_prf_init`, `mlkem_cbd_eta2`, `mlkem_cbd_eta3`, `keccak_xor_f`, `keccak_f2` | FIPS 203's `SamplePolyCBD_eta(PRF_eta(s, b))`: the PRF on lanes is cryptol-specs' SHAKE256 through the Keccak-f lemma, the masked popcounts are the bit sums, and those in Z q are SamplePolyCBD (`proofs/mlkem_cbd.saw`) | 4 min |
| ML-KEM sampling, SampleNTT pieces | `mlkem_rej16`'s candidates and keep test, `mlkem_xof_init`'s block (Cryptol level) | FIPS 203's d1, d2 (Algorithm 7 steps 6-7) and c < q; SHAKE128's padded block (`proofs/mlkem_rej.saw`) | 1 s |
| ML-KEM | `mlkem_canon`, `_compress`, `_decompress` (d = 4, 5, 10, 11), `_pack`, `_unpack` (and d = 12), `mlkem_encode12`, `_decode12`, `_compress_poly`, `_decompress_poly` | `MLKEMPoly.cry`'s bit-vector forms, each proved equal to its FIPS 203 function | 4 min |
| ML-KEM NTT | `mlkem_ntt`, `mlkem_ntt_inv`, the layer functions they call, `mlkem_fqmul`, `mlkem_mont`, `mlkem_barrett` | `MLKEMNTT.cry`'s i16 forms, proved to be FIPS 203's NTT (`NTT`) and R times its NTT^-1 (`NTTInv`) for coefficients in (−q, q), through a residue form and Z q, layer by layer (`proofs/mlkem_ntt.saw`) | 51 min |
| ML-KEM base multiplication | `mlkem_basemul_acc` (k = 2, 3, 4), with `mlkem_fqmul`, `mlkem_mont`, `mlkem_barrett` | `MLKEMBaseMul.cry`'s i16 form, proved to be R^-1 times FIPS 203's sum of k `MultiplyNTTs` products, for a's coefficients in [0, 2^12) and b's below q/2, through residues and Z q, a coefficient pair at a time (`proofs/mlkem_basemul.saw`) | 11 min |
| ML-KEM K-PKE | `kpke_keygen_with`, `kpke_encrypt` (both of goose's copies), `kpke_decrypt`, for k = 2, 3, 4, with `mlkem_noise`, `mlkem_matrix`, `mlkem_cbd`, `mlkem_encode12`, `mlkem_compress_poly`, the NTT, base multiplication and Keccak-f as overrides proved in the same file | `MLKEMKPKE.cry`'s forms: the C's steps in order, over the forms the rows above take to FIPS 203, at the data-stack indices ML-KEM's top level passes (`proofs/mlkem_kpke.saw`; bitcode from `harness/kem0.goose` at goose's -O0) | 3 h 30 min |
| ML-KEM K-PKE (Cryptol level) | `MLKEMKPKE.cry`'s `kpkeKeyGenWithBV` (with `mlkem_matrix`'s matrix), `kpkeEncryptBV` and `kpkeDecryptBV`, for k = 2, 3, 4 | FIPS 203's K-PKE.KeyGen, K-PKE.Encrypt and K-PKE.Decrypt (`MLKEMFIPS.cry`): rewriting FIPS 203's side into goose-crypto's one step at a time (sampling, CBD, NTT, base multiplication and the R^2 fqmul, NTT^-1's linearity, NTT^-1, the encodings, compression of sums), citing the NTT, base multiplication and CBD theorems from their files (`proofs/mlkem_kpke_fips.saw`) | 31 min |
| ML-KEM (Cryptol level) | `MLKEMKEM.cry`'s `keysFromSeedBV`, `encapsBV`, `decapsBV` (goose-crypto's `mlkem_keys_from_seed`, `mlkem_encaps_with`, `mlkem_decaps_dk`), for k = 2, 3, 4 | FIPS 203's ML-KEM.KeyGen_internal, Encaps_internal and Decaps_internal (`MLKEMFIPS.cry`): G, H and J as the lane sponges through `proofs/sha3.saw`'s lemmas, then the K-PKE theorems above; and `ekOK`, `dkOK` are FIPS 203's input checks (`proofs/mlkem_kem_fips.saw`) | 10 min |
| ML-KEM (C) | `mlkem_keys_from_seed_into`, `mlkem_encaps_with_into`, `mlkem_decaps_dk_into`, for k = 2, 3, 4, with `mlkem_ek_ok` proved and the K-PKE, matrix, decode12 and hash overrides cited from their files | `MLKEMKEM.cry`'s forms on the inputs they accept; false and nothing written for the others (`proofs/mlkem_kem.saw`) | 37 min |
| X25519 field arithmetic | `fe_add`, `fe_sub`, `fe_sub_lazy`, `fe_carry` (`fe_carry_limbs`), `fe_mul`, `fe_sq`, `fe_mul_a24` (with `fe_mac`, `fe_reduce_wide`, `cpu::mul_wide`, `cpu::add_carry`), `fe_cswap`, `fe_from_bytes`, `fe_to_bytes`, `fe_sqn`, `fe_invert` | `X25519Limbs.cry`'s limb forms, each proved to be its operation mod p = 2^255 - 19 in Z p (`X25519Proof.cry`): `fe_mul`, `fe_sq` and `fe_mul_a24` for limbs below 2^54, `fe_sub` for a minuend below 2^63 and a subtrahend up to 2^55 - 304, `fe_add` (exact) below 2^63, `fe_carry` for any limbs, each returning limbs below 2^51 + 2^18 (two such added are below 2^54 again); `fe_to_bytes` the canonical encoding, the value mod p, for any limbs; `fe_from_bytes` the 32 bytes' value with the top bit dropped; `fe_cswap` a swap for bit 1 and none for 0. And `fe_sqn` (at the n `fe_invert` passes) and `fe_invert`: for limbs below 2^54, `fe_invert`'s ref10 addition chain of squarings and products in Z p (`invChainZ`), each value reduced; that the chain is z^(p - 2) is not proved yet. A 64 x 64 product's integer value ADMITTED (Poly1305's `mulInt`) (`proofs/x25519_field.saw`) | 3 min 40 s |
| Montgomery multiplication and squaring | `mont_mul64` (with `cond_sub64`, `cpu::mul_wide`, `cpu::add_carry`, `cpu::sub_borrow`) at 4, 6 and 9 limbs, `mont_sqr64` at 6 and 9 (P-256's, P-384's and P-521's generic field paths) | `MontLimbs.cry`'s `montMul64` and `montSqr64`, each proved (`MontProof.cry`) to be below m and a b / R mod m (`montMulMod`: r < m and r R mod m = a b mod m, R = 2^(64 n)) for m0i m_0 = -1 mod 2^64 and a or b below m (the square: a below m), and with the multiple of m named (`montMulW`, `montSqrW`): a row is its 64 x 64 steps' integer identities chained, the loop its passes', the products kept opaque; a 64 x 64 product's integer value ADMITTED (`mulInt`) (`proofs/mont.saw`, pieces in `proofs/mont_common.saw`) | 2 min |
| The same at RSA's widths | `mont_mul64` and `mont_sqr64` at 8, 16 and 32 limbs (512, 1024, 2048 bits) | as above (`proofs/mont_rsa.saw`) | 9 min |
| Modular exponentiation | `mont_modexp64` (the kernel `mont_modexp` runs for moduli of 2N 32-bit limbs) at 8 limbs with 32- and 512-bit exponents (`proofs/mont_exp.saw`), at 16 limbs with 1024-bit and 32 limbs with 256- and 2048-bit exponents (`proofs/mont_exp_rsa.saw`), over the cited `mont_mul64` and `mont_sqr64`; `mont_modexp_public64` (RSA's public operation, branching on e's bits) at 8 and 32 limbs with e = 65537 (`proofs/mont_exp.saw`, `proofs/mont_exp_pub.saw`) | `MontExp.cry`'s `modExp64` and `modExpPub64`, proved (`MontExpProof.cry`'s `modExpI`) to be `powMod`, x^e mod m by e's bits from the top, for odd m > 1, x < m and r2 = R^2 mod m: the table holds x^k R, each window's four squarings and product are four of the specification's steps, runs of windows compose, `mont_m0i64` is -1/m mod 2^64; the public exponent a bit at a time (`modExpPubI`); `powMod` is cryptol-specs' RSAEP and RSADP on its 2048-bit test key (`proofs/rsa_spec.icry`, evaluation) | 11 min; 1 min (`mont_exp_pub`); hours (`mont_exp_rsa`) |

Each proof also shows that the function cannot reach the runtime's
failures (bounds, asserts) on the inputs it covers.

The proofs are about the LLVM IR that clang -O0 makes of goose's C, not
about the -O2 binary a release build ships: they trust clang's optimizer,
and goose's C generation with the patch applied. The SHA-256 proofs take
the rotation counts as 6, 11, 25, 2, 13 and 22, which both of goose-crypto's ways
of passing them (`sha256_rot()`, and `SHA256_ROT_MEM` when the counts are
read from memory) supply.

What is checked rather than proved:

- The Poly1305 proof admits one fact: that the 128-bit product of two
  64-bit numbers, as an integer, is the product of their integer values
  (`Poly1305Proof.cry`'s `mulInt`). It is the definition of unsigned
  multiplication at a width that holds the product, but none of z3, cvc5,
  yices or bitwuzla, through What4 or SBV, relates a product of two 64-bit
  variables to integers. Everything else between the limbs and the
  integers (masks, shifts, sums, products by 5 and 20, the final
  reduction) is proved, from a few shapes SBV's z3 does relate.
- The X25519 field proof admits the same fact, `mulInt`, for the 25
  products of a multiplication (15 of a squaring, 5 of fe_mul_a24), and
  nothing else: the columns, carries and reductions are proved as for
  Poly1305. Its theorems hold for the limb bounds stated in
  `X25519Proof.cry` (fe_mul, fe_sq, fe_mul_a24 below 2^54; fe_sub's
  minuend below 2^63 and subtrahend up to 2^55 - 304); that goose-crypto's
  ladder stays within them is shown by the output bounds (every carried
  result below 2^51 + 2^18, two of them added below 2^54) but the ladder
  itself and `x25519` are not proved yet. `fe_invert` is proved to compute
  its addition chain in Z p (`X25519Proof.cry`'s `invChainZ`, squarings
  and products as the C does them); that the chain is z^(p - 2), RFC
  7748's inversion, is a fact about exponents the solvers do not prove,
  and is not proved yet.
- The Montgomery proofs admit the same fact, `mulInt`, for each 64 x 64
  product, and nothing else. They hold at the widths proved (4, 6, 9 limbs
  in `mont`; 8, 16, 32 in `mont_rsa`): SAW proves at fixed sizes. The
  multiplication's C at 32 limbs takes 3 min to execute symbolically, its
  value seconds per lemma; the exponentiation's C takes 6 min for 128
  windows at 8 limbs. `cpu::mul_wide`, `cpu::add_carry` and
  `cpu::sub_borrow` are C in goose-crypto's `bignum/src/cpu.h`; the proofs
  cover them as clang compiles them here (the `unsigned __int128` and
  `__builtin_addcll` paths), not the TinyCC, MSVC or older-GCC fallbacks.
- The exponentiation proofs (`mont_exp`, `mont_exp_rsa`) cite
  `mont_rsa`'s theorems (the C of `mont_mul64`, `mont_sqr64` and their
  values mod m) and assume `ct_barrier_u32` returns its input. Their r2 =
  R^2 mod m is a precondition (`mont_r2`, which computes it, is not proved
  yet), and so is m0i's correctness for the multiplication alone (the
  exponentiation computes m0i itself, and that is proved). Solvers here
  reason mod a symbolic m only from facts proved over plain integers
  (adding a multiple of m, by cvc5; the definition of division; equal
  residues times c), instantiated, the window's algebra then a matter of
  normalizing polynomials; What4's z3 gave a spurious counterexample for
  the table selection, which SBV's z3 proves.
- ChaCha20-Poly1305 decryption is proved down to `Poly1305Limbs.cry`'s
  `aeadDecryptImpl` (the plaintext when the tag is `polyImpl`'s, zeros when
  not), which is not compared with an RFC 8439 decryption:
  `ChaCha20Aead.cry` has none. Its tag is the proved Poly1305, its
  plaintext the proved ChaCha20.
- ChaCha20's SIMD kernels (`cpu::chacha20_blocks`, `cpu::chacha20_poly1305`,
  C shims of AVX2 and NEON code) are ASSUMED to decline, as on a CPU
  without them, and `ct_barrier_u32` (an empty inline asm) to return its
  input; the SIMD paths are tested, not proved.
- `ChaCha20Aead.cry`'s Poly1305 and AEAD are written from RFC 8439
  (cryptol-specs has neither), checked against the RFC's test vectors.

- SHA-256's hasher holds on a CPU with neither SHA-256 instructions nor
  AVX2: `cpu::hardware_sha256` and `cpu::sha256_blocks_avx2` (C shims
  under them) are ASSUMED to answer so, and `sha_rot_counts` (an FMA
  test) to return a boolean, either one proved. The hardware paths are
  tested, not proved. It holds at the lengths proved (17 one- and two-update
  lengths up to 191 bytes, 5 HMAC key and message lengths), not at any.
- ML-KEM's encodings and compression: the C is proved against the
  bit-vector forms, and each form against its FIPS 203 function, a
  coefficient at a time for Compress and Decompress (on [0, q) and every
  d-bit value). The step to whole polynomials is mechanized where the
  K-PKE proofs use them (`proofs/mlkem_kpke_fips.saw`).
- The NTT proof admits one fact: that `recip 128` in Z q is 3303. FIPS
  203's NTT^-1 multiplies by it, and SAW cannot evaluate `recip` in Z q
  ("Unimplemented: recip IntMod"). Cryptol evaluates it to 3303, and the
  proof shows 128 · 3303 = 1, so 3303 is the only possible value (q is
  prime).
- The NTT proofs hold for input coefficients in (−q, q), as goose-crypto's
  ML-KEM supplies them; that its callers do is not proved.
- ML-KEM's SampleNTT is tested, not proved: `sampleK`, goose-crypto's loop
  over a block's candidates (`mlkem_rej_block`), matches cryptol-specs'
  SampleNTT on random seeds. The loop runs a data-dependent, unbounded
  number of times, which SAW's symbolic execution does not follow, and the
  C of `mlkem_rej16` and `mlkem_rej_block` (writes at positions that
  depend on which candidates are kept) does not finish with z3, bitwuzla
  or yices. What is proved is in `proofs/mlkem_rej.saw`.
- The base multiplication proof holds for a's coefficients in [0, 2^12)
  and b's below q/2 in absolute value, as goose-crypto's ML-KEM calls it
  (sampled or decoded polynomials times NTT outputs); that its callers do
  is not proved. It covers k = 2, 3 and 4, ML-KEM-512, -768 and -1024.
- The K-PKE proof assumes `mlkem_sample_ntt` and `mlkem_sample_ntt2`
  compute SampleNTT (as above, their loop is not traced), so the matrix
  is FIPS 203's by assumption. Its bitcode is built with goose's own -O0
  as well (`GOOSE_FLAGS="--no-inline-fns -O0" scripts/bitcode.sh kem0`),
  so that goose keeps every function a function and each is proved once;
  the shipped -O2 build inlines them, which this proof trusts goose to do
  without changing their meaning. That `MLKEMKPKE.cry`'s forms are FIPS
  203's K-PKE is proved in `proofs/mlkem_kpke_fips.saw`; together with
  the row above, goose-crypto's kpke_keygen_with, kpke_encrypt and
  kpke_decrypt compute FIPS 203's K-PKE, given SampleNTT.
- `MLKEMFIPS.cry`'s K-PKE and ML-KEM internals are copies of cryptol-specs'
  (private there), with k, eta1, du and dv as type parameters; the copies
  are tested, not proved, equal to cryptol-specs' public ML-KEM-512 and
  -768 KeyGen, Encaps and Decaps on random inputs. Its G, H and J are
  proved to be cryptol-specs' SHA3-512, SHA3-256 and SHAKE256.
- ML-KEM's top level (`proofs/mlkem_kem.saw`) computes the internal
  algorithms on the inputs the C accepts, and refuses the others (false,
  the caller's buffers untouched), both proved; and what the C accepts
  (`ekOK`, `dkOK`) is proved to be what FIPS 203's input checks accept
  (§7.2's modulus check, §7.3's hash check; `proofs/mlkem_kem_fips.saw`).
  It is proved with the top-level functions called at data-stack index 0,
  and assumes three things SAW cannot execute: `ct_barrier_u32` (an empty
  inline asm that returns its input), `ct_zeroize` (a memset followed by
  an empty inline asm) and the runtime's `gs_memeq` for 32 bytes (libc's
  memcmp). The overrides it uses from `proofs/mlkem_kpke.saw` and
  `proofs/mlkem_hash.saw` are cited, as the K-PKE and hash proofs take
  minutes to hours.
- Altogether: given SampleNTT, goose-crypto's `mlkem_keys_from_seed_into`,
  `mlkem_encaps_with_into` and `mlkem_decaps_dk_into` compute FIPS 203's
  ML-KEM.KeyGen_internal, Encaps_internal and Decaps_internal for ML-KEM-512,
  -768 and -1024 on the inputs FIPS 203's checks accept, and refuse the
  rest, trusting goose's inliner (the -O0 bitcode) and clang.

Where goose-crypto differs from FIPS 203 on purpose, the proofs say so:
`mlkem_decode12` returns the 12-bit values unreduced (FIPS 203's
ByteDecode_12 reduces them mod q; goose-crypto checks the encapsulation key's
coefficients separately), so its spec is the unreduced values, and
`decode12IsByteDecode12` proves that reducing them gives FIPS's.

### What the proofs do not cover

The table above is everything proved: ML-KEM's internal algorithms, and
pieces of ChaCha20 and SHA-256, and X25519's field arithmetic. In particular:

- **The C shim.** The proofs are about goose-crypto's Goose code. On
  hardware that has them, goose-crypto runs C kernels instead: SHA-NI and
  ARMv8 SHA for SHA-256, AVX2 and NEON for ChaCha20, AES-NI and ARMv8 AES,
  PCLMULQDQ and PMULL for GHASH. Those are checked by test vectors,
  Wycheproof and goose-crypto's tests that compare each kernel with the
  Goose path (`hw_paths`), not proved. So are the SIMD paths in Goose
  (`sha256_blocks4`).
- **The rest of each proved algorithm.** ChaCha20: lengths other than those
  proved; Poly1305 and ChaCha20-Poly1305: lengths other than those proved.
  SHA-256 and
  HMAC: lengths other than those proved. ML-KEM: SampleNTT (the
  matrix), and the entropy-drawing wrappers `mlkem_keygen`, `mlkem_encaps`
  and `mlkem_decaps` (from the seed): each calls the proved functions on
  fresh bytes, and exporting them would make goose specialize the K-PKE
  functions again under new names, so the 3.5-hour K-PKE proof would have
  to be redone for three lines each.
- **SHA-3 and SHAKE at any length but ML-KEM's:** the C of absorbing,
  padding and squeezing is proved at ML-KEM's lengths only.
- **Every other algorithm:** SHA-1, SHA-384/512,
  BLAKE2, HMAC, CMAC, Poly1305; AES, GCM, Camellia, AES Key Wrap and the
  legacy ciphers; HKDF, PBKDF2, scrypt, Argon2, bcrypt; X25519 (its field
  arithmetic is proved, and the inversion as its addition chain, not as
  z^(p - 2); not the ladder or the function),
  Ed25519, X448, Ed448, the NIST and brainpool curves (ECDH, ECDSA), RSA, DSA,
  ML-DSA, SLH-DSA, HPKE, NaCl (of RSA and finite-field DH, the Montgomery
  multiplication and the exponentiation kernel are proved, not the
  operations over them); the rest of the bignum arithmetic (`mont_modexp`'s
  dispatch, `mont_modexp_public64`, `mont_r2`, `mont_reduce`, the 32-bit
  `mont_mul`, inversion).
- **Constant time.** The proofs are about values, not timing; goose-crypto's
  `ct_audit` and the dudect runs from gslib's hardening work are the only
  checks of that.
- **asn1, x509, tls and ssh.** Parsing and protocols need other tools
  (protocol models in `specs/`, fuzzing), not equivalence proofs.
- **The shipped binary.** As above, the proofs are about clang -O0's IR
  from goose with the draft `--no-inline-fns` patch, so they trust clang's
  optimizer at -O2, and goose's C generation, unpatched.

Proving a whole function in one piece does not finish (SHA-256's 64
rounds, ChaCha20's 20, and SAW's own ChaCha20 example too): SAW 1.6 hands
its `abc` tactic's goal to the external abc as plain SAT, and abc's
equivalence checking on the dumped AIG does not finish either. Hence the
patch and the compositional proofs.
