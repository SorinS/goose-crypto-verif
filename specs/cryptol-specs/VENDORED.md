# Vendored: cryptol-specs

The modules of [cryptol-specs](https://github.com/GaloisInc/cryptol-specs)
that this repository's specs and proofs load, and the modules those import,
copied unchanged so that the repository holds everything a proof depends on.
Copyright Galois Inc., BSD 3-Clause (LICENSE, beside this file).

- Source: the cryptol-specs bundled with SAW 1.6 (`saw --version`:
  `1.6 (68eed5f release-1.6)`), in the release archive's `deps/cryptol-specs`.
- The set is the closure found by loading every spec in `specs/` and the
  three ML-KEM instantiations with only this directory and `specs/` on
  CRYPTOLPATH; the test vectors are left out. The prime-field elliptic
  curves (`Common/EC/PrimeField/PFEC.cry`, its P-256 instantiation, and
  `Common/utils.cry`, which it imports) are here for
  `specs/P256GroupCheck.cry`, which tests P-256's group law against them.
- To update: copy the same paths from a newer cryptol-specs, rerun the
  proofs, and refresh the hashes below (`shasum -a 256`).

```
0c33f41483b634afccdf91a085aa3faf0ae8c53fd43ed3a9bef599dc9e0fd7d8  LICENSE
cf684124efdfb2aae91b5bbb1d3fa6f9e5ca4544721e4ef157a1cca46459ab04  Primitive/Asymmetric/KEM/ML_KEM/Instantiations/ML_KEM1024.cry
09ddb27e7d32e4a90353a366d4e71c8d75194b27030f03387fd025e31ddae50f  Primitive/Asymmetric/KEM/ML_KEM/Instantiations/ML_KEM512.cry
c4900992aa9808d91fc4a9b0adc7a0a6829e7062b7d859beae379119ff8776ac  Primitive/Asymmetric/KEM/ML_KEM/Instantiations/ML_KEM768.cry
11379d5507806ab0f24576a3cd55bfb87615f22867b01a5244e9e7d0eb50218a  Primitive/Asymmetric/KEM/ML_KEM/Specification.cry
dcf21954c173fecb61d9f2daedac9e8265efd066cdcb307dc0521b5594374480  Primitive/Keyless/Hash/SHA2/Instantiations/SHA256.cry
dc7e9b66cd0b8bee81224f2cb7b62260d8324cfcbc1f7a281c8dc6975a0ef509  Primitive/Keyless/Hash/SHA2/Specification.cry
2d518dece60b1b8d49e766e0b9ae8b878468783a1681948a99dcd2ba66f9887c  Primitive/Keyless/Hash/SHA3/Instantiations/SHA3_256.cry
417b5e4e0f2914d46e3cd70a825da9c58b4976f1f8cf6797b9f9a7685abf7f83  Primitive/Symmetric/MAC/HMAC/Instantiations/HMAC_SHA256.cry
1404a5b158334903c58b892285f73d831cbbd89bee02d0619b457a4dffabcce3  Primitive/Symmetric/MAC/HMAC/Specification.cry
4c474d8c6cd7460b42156005fcdd6a67f8b684754a5f0a01accebf3e2c1194fc  Primitive/Keyless/Hash/SHA3/Instantiations/SHA3_512.cry
82532c80abb1ac07353af79e71168ed32706499991979559f67a527d6aabc14c  Primitive/Keyless/Hash/SHA3/Instantiations/SHAKE128.cry
04062bdb31f9c049365a20661d9c3118879ef612133609051b43151be915fb5d  Primitive/Keyless/Hash/SHA3/Instantiations/SHAKE256.cry
1c93b2bbe2c31080567d098d62a1c661c299b4a699173cf8107e325bdfc1cdce  Primitive/Keyless/Hash/SHA3/KeccakBitOrdering.cry
36d2a29a942e57c4379e400caf7f6456baa7cfd3765634859faba5537d9b44b8  Primitive/Keyless/Hash/SHA3/SHA3.cry
bbf326408bb909c15d52d1a245663101f2c0d84252b9b54acc5e2b0afc4c4093  Primitive/Keyless/Hash/SHA3/Specification.cry
c5994bcf01c4de9e1dc1d852c200cd0fc34e86c9f84ce50d8380f6b7b36b9721  Primitive/Symmetric/Cipher/Stream/chacha20.cry
70f2bc1a0c673923745670f213651f95aeda4c84c09ea169f48d472e62b69ad0  Common/EC/PrimeField/Instantiations/P256.cry
488355254941d1453a27e44d62ca5e2b7ad792a1762cb5c0c6a174078a5fab74  Common/EC/PrimeField/PFEC.cry
f0cce5030aab00944a67dfde02e187bae692ee091bd334c7378813acba36d7b2  Common/utils.cry
```
