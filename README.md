# goose-crypto-verif

Formal verification of [goose-crypto](https://github.com/SorinS/goose-crypto)'s
cryptography with [SAW](https://saw.galois.com) and
[Cryptol](https://cryptol.net): the C that goose generates from goose-crypto's
Goose source, compiled to LLVM bitcode, proved equal to Cryptol
specifications of the standards.

Work in progress. The repository was gslib-verif until the cryptography
moved from gslib to goose-crypto (gslib v0.9.5 → goose-crypto v0.9.6).

## Layout

- `harness/`: Goose programs that export the goose-crypto functions under
  proof (`export fn`), importing goose-crypto v0.9.6 as a package.
- `scripts/bitcode.sh`: harness → C (goose `--standalone`) → LLVM 20
  bitcode in `build/`.
- `specs/`: every specification and model a proof depends on, kept in
  this repository rather than fetched from elsewhere.
  - `SHA256Compress.cry`: FIPS 180-4's compression. `SHA256Impl.cry`:
    goose-crypto's way of computing it, term for term.
  - `ChaCha20Words.cry`: RFC 8439's block function as words, and the
    four-block layout of goose-crypto's kernel.
  - `MLKEMPoly.cry`: FIPS 203's encodings and compression, and bit-vector
    forms of them, each proved equal to its FIPS function.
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
scripts/bitcode.sh sha256        # or GOOSE=/path/to/goose GOOSE_FLAGS=... scripts/bitcode.sh sha256
cd proofs
CRYPTOLPATH=../specs/cryptol-specs:../specs saw sha256.saw
```

`build/NAME.goose-version` records the goose that made each bitcode file.

## Status

Proved, with the bitcode built by a goose that has the draft
`--no-inline-fns` patch (`GOOSE_FLAGS=--no-inline-fns`), which keeps
goose-crypto's `inline fn`s as functions so that each is proved once and used as
an override:

| | C functions | Against | Time |
|---|---|---|---|
| ChaCha20 | `chacha_qr`, `chacha_dround`, `chacha20_block`, `chacha20_blocks4` | cryptol-specs' RFC ChaCha20 (`qround`, `cdround`, `stream`) | 4 s |
| SHA-256 | `sha256_round`, `_8`, `_16`, `_sched`, `sha256_blocks1` (1 and 2 blocks), the harness's `blocks1` | `SHA256Impl.cry`, itself proved equal to FIPS 180-4's compression (`SHA256Compress.cry`) round by round | 7 s |
| ML-KEM | `mlkem_canon`, `_compress`, `_decompress` (d = 4, 5, 10, 11), `_pack`, `_unpack` (and d = 12), `mlkem_encode12`, `_decode12`, `_compress_poly`, `_decompress_poly` | `MLKEMPoly.cry`'s bit-vector forms, each proved equal to its FIPS 203 function | 4 min |

Each proof also shows that the function cannot reach the runtime's
failures (bounds, asserts) on the inputs it covers.

The proofs are about the LLVM IR that clang -O0 makes of goose's C, not
about the -O2 binary a release build ships: they trust clang's optimizer,
and goose's C generation with the patch applied. The SHA-256 proofs take
the rotation counts as 6, 11, 25, 2, 13 and 22, which both of goose-crypto's ways
of passing them (`sha256_rot()`, and `SHA256_ROT_MEM` when the counts are
read from memory) supply.

What is checked rather than proved:

- `SHA256Compress.cry` against cryptol-specs' SHA-256 (random messages of
  0 to 55 bytes, one padded block): the transcription of FIPS 180-4 is
  mine, cryptol-specs keeps its compression private.
- ML-KEM: the C is proved against the bit-vector forms, and each form
  against its FIPS 203 function, a coefficient at a time for Compress and
  Decompress (on [0, q) and every d-bit value). That the polynomial
  functions are then FIPS 203's (`ByteEncode_d (Compress_d f)` with f's
  coefficients mod q) follows by applying those lemmas pointwise; the step
  is not yet mechanized.

Where goose-crypto differs from FIPS 203 on purpose, the proofs say so:
`mlkem_decode12` returns the 12-bit values unreduced (FIPS 203's
ByteDecode_12 reduces them mod q; goose-crypto checks the encapsulation key's
coefficients separately), so its spec is the unreduced values, and
`decode12IsByteDecode12` proves that reducing them gives FIPS's.

Not covered yet: ML-KEM's NTT, inverse NTT and base multiplication
(Montgomery and Barrett arithmetic against the spec's arithmetic mod q),
the KEM above them, and the SIMD and CPU-instruction paths
(`sha256_blocks4`, the C shim's kernels).

Proving a whole function in one piece does not finish (SHA-256's 64
rounds, ChaCha20's 20, and SAW's own ChaCha20 example too): SAW 1.6 hands
its `abc` tactic's goal to the external abc as plain SAT, and abc's
equivalence checking on the dumped AIG does not finish either. Hence the
patch and the compositional proofs.
