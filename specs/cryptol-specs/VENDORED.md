# Vendored: cryptol-specs

The modules of [cryptol-specs](https://github.com/GaloisInc/cryptol-specs)
that this repository's specs and proofs load, and the modules those import,
copied unchanged so that the repository holds everything a proof depends on.
Copyright Galois Inc., BSD 3-Clause (LICENSE, beside this file).

- Source: the cryptol-specs bundled with SAW 1.6 (`saw --version`:
  `1.6 (68eed5f release-1.6)`), in the release archive's `deps/cryptol-specs`.
- The set is the closure found by loading every spec in `specs/` and the
  three ML-KEM instantiations (and, for RSA, `Primitive/Asymmetric/Cipher/RSA.cry`
  with `Common/mod_arith.cry` and `Common/bv.cry`, which `specs/RSAPrim.cry`
  loads) with only this directory and `specs/` on
  CRYPTOLPATH; the test vectors are left out. The prime-field elliptic
  curves (`Common/EC/PrimeField/PFEC.cry`, its P-256 instantiation, and
  `Common/utils.cry`, which it imports) are here for
  `specs/P256GroupCheck.cry`, which tests P-256's group law against them.
- `Common/EC/Curve25519.cry` (RFC 7748's X25519) and the `Common/utils.cry`
  it imports were added for proofs/x25519.saw, from the same source.
  Its X25519 reduces the clamped scalar mod p, which RFC 7748 does not
  (`specs/X25519Rfc.cry` says where that matters); it is copied as it is.
- FIPS 186-5's ECDSA (`Primitive/Asymmetric/Signature/ECDSA/`: the
  specification, its unconstrained form, the P-256 / SHA-256
  instantiation) with the interfaces it imports (`Common/EC/ECInterface.cry`,
  `Primitive/Keyless/Hash/HashInterface.cry`) were added for
  `specs/P256EcdsaCheck.cry`, which tests P-256 ECDSA verification
  against it, from the same source.
- FIPS 197's AES (`Primitive/Symmetric/Cipher/Block/AES/`: the
  specification and its AES-128, AES-192 and AES-256 instantiations, with
  `Common/GF28.cry`) and SP 800-38D's GCM
  (`Primitive/Symmetric/Cipher/Authenticated/GCM/`: the specification and
  its AES-128 and AES-256 instantiations, with the block-cipher interface
  `Primitive/Symmetric/Cipher/Block/CipherInterface.cry` it imports) were
  added for `proofs/aes_fips.saw` and `proofs/gcm_fips.saw`, and SP
  800-38A's CTR and CBC (`Primitive/Symmetric/Cipher/Block/Modes/CTR.cry`,
  `CBC.cry` and their AES-128 and AES-256 instantiations) for
  `proofs/aes_ctr.saw` and `proofs/aes_cbc.saw`, from the same source.
- `Primitive/Keyless/Hash/SHA2/Instantiations/SHA224.cry` was added for
  `specs/SHA224Hash.cry` (and `specs/HMAC_SHA224.cry`, which instantiates
  the HMAC specification with it), and
  `Primitive/Symmetric/Cipher/Authenticated/ChaChaPolyCryptolIETF.md` (the
  literate RFC 7539, its AEAD decryption among it) with the
  `Common/OptionUtils.cry` it imports for `specs/ChaCha20AeadCheck.cry`,
  which checks RFC 8439's decryption against it, from the same source.
- To update: copy the same paths from a newer cryptol-specs, rerun the
  proofs, and refresh the hashes below (`shasum -a 256`).

```
0c33f41483b634afccdf91a085aa3faf0ae8c53fd43ed3a9bef599dc9e0fd7d8  LICENSE
bec34ae7fcb060542c4cfba5dcbf6d8ffa7720bc3750d05db1060d870d8b7083  Common/bv.cry
2c3bdb14d7830e3755cf07374029b31ff73723fa60e7e584182f072f3c1f9eb2  Common/mod_arith.cry
341afce6d21a4a592af8e5a84e1ea792d13e7103e3b703c3d70e19601d3398f4  Primitive/Asymmetric/Cipher/RSA.cry
cf684124efdfb2aae91b5bbb1d3fa6f9e5ca4544721e4ef157a1cca46459ab04  Primitive/Asymmetric/KEM/ML_KEM/Instantiations/ML_KEM1024.cry
09ddb27e7d32e4a90353a366d4e71c8d75194b27030f03387fd025e31ddae50f  Primitive/Asymmetric/KEM/ML_KEM/Instantiations/ML_KEM512.cry
c4900992aa9808d91fc4a9b0adc7a0a6829e7062b7d859beae379119ff8776ac  Primitive/Asymmetric/KEM/ML_KEM/Instantiations/ML_KEM768.cry
11379d5507806ab0f24576a3cd55bfb87615f22867b01a5244e9e7d0eb50218a  Primitive/Asymmetric/KEM/ML_KEM/Specification.cry
dcf21954c173fecb61d9f2daedac9e8265efd066cdcb307dc0521b5594374480  Primitive/Keyless/Hash/SHA2/Instantiations/SHA256.cry
dc7e9b66cd0b8bee81224f2cb7b62260d8324cfcbc1f7a281c8dc6975a0ef509  Primitive/Keyless/Hash/SHA2/Specification.cry
759f2e3ce644865b4b3ec62eb7aad6fb670f2e5e91b25481d10f95f3703c4aed  Primitive/Keyless/Hash/SHA2/Instantiations/SHA512.cry
a4df601c73237d6618652ec30bcb682c9298c5241852e719a1418ade86dd5b6d  Primitive/Keyless/Hash/SHA2/Instantiations/SHA384.cry
4d90d968d28782a060d2c6204d45d3ecc72f98ac3760f56b385f60810c383d6e  Primitive/Keyless/Hash/SHA2/Instantiations/SHA512_224.cry
c42a7f5a2d44e8426ef2f75ad59ea8a8c05f2074ad982c69c143312c174202ad  Primitive/Keyless/Hash/SHA2/Instantiations/SHA512_256.cry
882553a1cef0d735ca2ba2e4a2436da3661077ce09805549149dc0605cd135d9  Primitive/Keyless/Hash/SHA1/Specification.cry
2d518dece60b1b8d49e766e0b9ae8b878468783a1681948a99dcd2ba66f9887c  Primitive/Keyless/Hash/SHA3/Instantiations/SHA3_256.cry
417b5e4e0f2914d46e3cd70a825da9c58b4976f1f8cf6797b9f9a7685abf7f83  Primitive/Symmetric/MAC/HMAC/Instantiations/HMAC_SHA256.cry
c30a856a861e4bd6b03f7b71502b8872d6a65c98d37975817535899039efa39d  Primitive/Symmetric/MAC/HMAC/Instantiations/HMAC_SHA512.cry
ed72c961416cc0a01ac23c55b1b040c07bc54aec9a391771a95e331ebad2c8aa  Primitive/Symmetric/MAC/HMAC/Instantiations/HMAC_SHA384.cry
25b1a556036676822da64c85c0bd17a635c94e12b672c2d83fd7629049eb1734  Primitive/Symmetric/MAC/HMAC/Instantiations/HMAC_SHA1.cry
1404a5b158334903c58b892285f73d831cbbd89bee02d0619b457a4dffabcce3  Primitive/Symmetric/MAC/HMAC/Specification.cry
4c474d8c6cd7460b42156005fcdd6a67f8b684754a5f0a01accebf3e2c1194fc  Primitive/Keyless/Hash/SHA3/Instantiations/SHA3_512.cry
82532c80abb1ac07353af79e71168ed32706499991979559f67a527d6aabc14c  Primitive/Keyless/Hash/SHA3/Instantiations/SHAKE128.cry
04062bdb31f9c049365a20661d9c3118879ef612133609051b43151be915fb5d  Primitive/Keyless/Hash/SHA3/Instantiations/SHAKE256.cry
1c93b2bbe2c31080567d098d62a1c661c299b4a699173cf8107e325bdfc1cdce  Primitive/Keyless/Hash/SHA3/KeccakBitOrdering.cry
36d2a29a942e57c4379e400caf7f6456baa7cfd3765634859faba5537d9b44b8  Primitive/Keyless/Hash/SHA3/SHA3.cry
bbf326408bb909c15d52d1a245663101f2c0d84252b9b54acc5e2b0afc4c4093  Primitive/Keyless/Hash/SHA3/Specification.cry
c5994bcf01c4de9e1dc1d852c200cd0fc34e86c9f84ce50d8380f6b7b36b9721  Primitive/Symmetric/Cipher/Stream/chacha20.cry
8007bdbf0eb97bc505b00ae0b511ff905c5f1c3532e0cac6cef1b6cbbfca2b7c  Common/EC/Curve25519.cry
70f2bc1a0c673923745670f213651f95aeda4c84c09ea169f48d472e62b69ad0  Common/EC/PrimeField/Instantiations/P256.cry
488355254941d1453a27e44d62ca5e2b7ad792a1762cb5c0c6a174078a5fab74  Common/EC/PrimeField/PFEC.cry
f0cce5030aab00944a67dfde02e187bae692ee091bd334c7378813acba36d7b2  Common/utils.cry
912a843bf6fa1b5a657d9ac1c6d9cd9708099ed74d1e9df50a5a756f6d0cb3a3  Primitive/Asymmetric/Signature/ECDSA/Specification.cry
75e80be1392ad649ac2ef9f2d407c3abce77eb365e8c0354f332098394b84931  Primitive/Asymmetric/Signature/ECDSA/UnconstrainedSpec.cry
68fef469afe24b84c965db7f844dd3b5a67e7059080089afa81b76e87bd3652a  Primitive/Asymmetric/Signature/ECDSA/Instantiations/ECDSA_P256_SHA256.cry
3f1aa6e8f0a8fd0e12a1868556f5a378fd622d56b594d7365cf74e774d524f14  Common/EC/ECInterface.cry
9096d9f835b83fae4d00942f77face2c44ca6ab1d2fdb31676b1e955c5437ad8  Primitive/Keyless/Hash/HashInterface.cry
edfc6a97028b93fbd8201119db1b72944ac5fe57127991c0c2f1f83d53663cf0  Common/GF28.cry
1982808613be3da66c7a883ebd9bf286fb92b6d6a52022f14f885edad16fb7bb  Primitive/Symmetric/Cipher/Block/AES/Specification.cry
c1836655f5421445161517644695053216f30aae36b5b0ffcdf25f2127ae092f  Primitive/Symmetric/Cipher/Block/AES/Instantiations/AES128.cry
d549ed9fc52792e338180848036c2dcac6e5ffa6cb778d8d087690160acee188  Primitive/Symmetric/Cipher/Block/AES/Instantiations/AES192.cry
064d74fbe020b18f2721ff4a2e9b60bbe48246647fc5a33c43a9c423cae6f9c2  Primitive/Symmetric/Cipher/Block/AES/Instantiations/AES256.cry
38d9fa6a99c26e9c9b02abe281c6e5ce1c0b6e0a77d0e1acdb6bb6b189330307  Primitive/Symmetric/Cipher/Block/CipherInterface.cry
c8d4868256952a8052785b15bc484cc8004fcf7d7590cbb5bac1e55d0c74eb36  Primitive/Symmetric/Cipher/Authenticated/GCM/Specification.cry
18fbb15b3c5c85249171757e3c642a6894f905bca163c530a494daa5fd32c67f  Primitive/Symmetric/Cipher/Authenticated/GCM/Instantiations/AES128_GCM.cry
08535e066719b7233dc70c41724886661ba602fca01c8f5893a44730c94f5e78  Primitive/Symmetric/Cipher/Authenticated/GCM/Instantiations/AES256_GCM.cry
29dc2785d7bba56892fd74055caee3c6e40697eaef7f0ce3decdc840997efcac  Primitive/Symmetric/Cipher/Block/Modes/CTR.cry
1f29bc5b7e536adb6a6d471ef3cd726ef2b020cb3cf49f2cbdc3bf4663408f5b  Primitive/Symmetric/Cipher/Block/Modes/Instantiations/AES128_CTR.cry
b734fe1a9822c8204a8bfeb7559dae59db8fdab2b18d776b73f9859aa62e1dfa  Primitive/Symmetric/Cipher/Block/Modes/Instantiations/AES256_CTR.cry
1dd994bac1ebf00d551293e750448f308a25abf76449e6de7eb0ae03f61cf849  Primitive/Symmetric/Cipher/Block/Modes/CBC.cry
fb7cd53bbed27399f91997022ce9d4eabe5d356f3152caaa355940e792697f43  Primitive/Symmetric/Cipher/Block/Modes/Instantiations/AES128_CBC.cry
1d7de3c44962e9dc87df1df67022f6e5a3d6cf82a6978f18e38390d22469b5b0  Primitive/Symmetric/Cipher/Block/Modes/Instantiations/AES256_CBC.cry
53cccc7ab55b1fd7dc12e6667d68f84052bb1fbcb5036b8a9004f7dfa03fb4c4  Primitive/Keyless/Hash/SHA2/Instantiations/SHA224.cry
0fc6011b29bc5be3862812196b71441a78b9a3c49719b744658fe06aab50e7be  Primitive/Symmetric/Cipher/Authenticated/ChaChaPolyCryptolIETF.md
0d0aa8f6467f71555c11dd719b15da7591534e79558a1620de5eab8035991f79  Common/OptionUtils.cry
```
