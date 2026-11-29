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
- `specs/`: Cryptol. `SHA256Compress.cry` is FIPS 180-4's compression;
  `SHA256Impl.cry` is gslib's way of computing it, term for term.
- `proofs/`: SAW scripts.

## Tools

- goose (the version is recorded beside each bitcode file);
- LLVM 20 (`brew install llvm@20`): SAW is tested with LLVM up to 20;
- SAW 1.6 with its solvers (from
  [its releases](https://github.com/GaloisInc/saw-script/releases), not in
  Homebrew), whose `deps/cryptol-specs` the specs import.

```sh
GOOSE=/path/to/goose scripts/bitcode.sh sha256
cd proofs
CRYPTOLPATH=/path/to/saw-1.6/deps/cryptol-specs:../specs saw sha256.saw
```

## Scope

Functional correctness, and with it the absence of the runtime's bounds
and overflow failures on the inputs a proof covers. Not constant time.
