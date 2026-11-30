# gslib-verif

Formal verification of [gslib](https://github.com/SorinS/gslib)'s
cryptography with [SAW](https://saw.galois.com) and
[Cryptol](https://cryptol.net): the C that goose generates from gslib's
Goose source, compiled to LLVM bitcode, proved equal to Cryptol
specifications of the standards.

Work in progress: SHA-256's software compression first.

## Layout

- `harness/`: Goose programs that export the gslib functions under proof
  (`export fn`), importing gslib v0.9.5 as a package.
- `scripts/bitcode.sh`: harness → C (goose `--standalone`) → LLVM 20
  bitcode in `build/`.
- `specs/`: every specification and model a proof depends on, kept in
  this repository rather than fetched from elsewhere.
  - `SHA256Compress.cry`: FIPS 180-4's compression. `SHA256Impl.cry`:
    gslib's way of computing it, term for term.
  - `ChaCha20Words.cry`: RFC 8439's block function as words, and the
    four-block layout of gslib's kernel.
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

```sh
GOOSE=/path/to/goose scripts/bitcode.sh sha256
cd proofs
CRYPTOLPATH=../specs/cryptol-specs:../specs saw sha256.saw
```

## Status

Proved, with the bitcode built by a goose that has the draft
`--no-inline-fns` patch (`GOOSE_FLAGS=--no-inline-fns`), which keeps
gslib's `inline fn`s as functions so that each is proved once and used as
an override:

| | C functions | Against | Time |
|---|---|---|---|
| ChaCha20 | `chacha_qr`, `chacha_dround`, `chacha20_block`, `chacha20_blocks4` | cryptol-specs' RFC ChaCha20 (`qround`, `cdround`, `stream`) | 4 s |
| SHA-256 | `sha256_round`, `_8`, `_16`, `_sched`, `sha256_blocks1` (1 and 2 blocks), the harness's `blocks1` | `SHA256Impl.cry`, itself proved equal to FIPS 180-4's compression (`SHA256Compress.cry`) round by round | 7 s |

Each proof also shows that the function cannot reach the runtime's
failures (bounds, asserts) on the inputs it covers.

What is checked rather than proved:

- `SHA256Compress.cry` against cryptol-specs' SHA-256 (random messages of
  0 to 55 bytes, one padded block): the transcription of FIPS 180-4 is
  mine, cryptol-specs keeps its compression private.
- `ChaCha20Words.blockWordsAreCore` is proved (abc); `blocks4IsStream` is
  proved in `proofs/chacha20.saw`.

Not covered yet: the SIMD and CPU-instruction paths (`sha256_blocks4`, the
C shim's kernels), and ML-KEM's C (its specs are done:
`MLKEMPoly.cry`'s bit-vector forms are proved equal to FIPS 203's
functions).

Proving a whole function in one piece does not finish (SHA-256's 64
rounds, ChaCha20's 20, and SAW's own ChaCha20 example too): SAW 1.6 hands
its `abc` tactic's goal to the external abc as plain SAT, and abc's
equivalence checking on the dumped AIG does not finish either. Hence the
patch and the compositional proofs.
