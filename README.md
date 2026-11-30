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

- The Cryptol side is done for what is here: the gslib-shaped SHA-256
  agrees with cryptol-specs' SHA-256, ChaCha20Words with its ChaCha20, and
  the ML-KEM bit-vector forms are proved equal to FIPS 203's functions (by
  z3, or exhaustively over every input).
- A whole function proved in one piece does not finish: SHA-256's 64
  rounds, and ChaCha20's 20 (gslib's, and SAW's own ChaCha20 example too).
  SAW 1.6 hands its `abc` tactic's goal to the external abc as a plain SAT
  problem, and abc's equivalence checking (`dprove`) on the dumped AIG does
  not finish either (310k nodes for ChaCha20's rounds).
- The way through is compositional: prove a round once and use it as an
  override. gslib's rounds are `inline fn`, which goose always inlines, so
  this needs goose to keep them as functions: a draft goose patch adds
  `--no-inline-fns` for verification builds.

## Scope

Functional correctness, and with it the absence of the runtime's bounds
and overflow failures on the inputs a proof covers. Not constant time.
