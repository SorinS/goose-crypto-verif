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
cannot execute), and SHA-256, SHA-512, SHA-384, SHA-512/224, SHA-512/256,
SHA-1 and their HMACs, HKDF with SHA-256, SHA-384 and SHA-512 and TLS
1.3's HKDF-Expand-Label and Derive-Secret (RFC 5869, RFC 8446, at TLS
1.3's lengths), PBKDF2 with HMAC-SHA-256 and HMAC-SHA-1 (RFC 8018, for
every iteration count at the lengths proved, if it returns), ChaCha20 encryption, Poly1305 and ChaCha20-Poly1305
encryption at the lengths proved, X25519 whole (RFC 7748's, for every
scalar and u-coordinate), Ed25519's point formulas and scalar
multiplications (in the group, given three admitted facts about it), its
point encoding and decoding against RFC 8032 (refusals included), its
scalars mod L, and its public key and signing against RFC 8032 (in C at
21 message lengths up to 447 bytes, in Cryptol at every length up to
447), and P-256's field arithmetic, point formulas
and constant-time scalar multiplications, the latter as [s]P and [s]G in
the group, given three admitted facts about it (Fermat's little theorem,
the group law's associativity, the group's prime order n, with p's and
n's primality checked), and P-256 ECDH against SEC 1's and SP
800-56A's primitive with the key checks; P-256 ECDSA verification in C
against FIPS 186-5, with its variable-time double multiplication, NAF and
arithmetic mod n, and P-256 ECDSA signing on a digest in C against FIPS
186-5 with RFC 6979's deterministic k (when it returns: its retry loop by
induction, partial correctness); P-384's field arithmetic (the generic
Montgomery path at six limbs), point formulas, inversion and scalar
multiplications ([s]P, and [s]G by the comb for s < n), given the same
three facts of P-384's group (p's and n's primality checked by
Pocklington certificates), P-384 ECDH against SEC 1's and SP
800-56A's primitive with the key checks, and P-384 ECDSA verification and
signing on a digest in C against FIPS 186-5 (signing with RFC 6979's k
over HMAC-SHA-384, partial correctness as P-256's); P-521 likewise up to
ECDSA verification (its field in plain form, the point formulas, the
scalar multiplications to the group for scalars below 2^521, ECDH, the
arithmetic mod n, verification on a 64-byte digest; n's primality by an
elliptic-curve certificate; signing specified and checked on RFC 6979's
vectors, its C not proved yet); and the Montgomery
multiplication, squaring and modular exponentiation under RSA,
finite-field DH and the NIST curves' generic field paths (Poly1305,
X25519, P-256's field and the Montgomery arithmetic given one admitted
fact, the integer value of a 64 x 64 product, which `proofs/mul_int.saw`
now proves), and over them RSA-2048's public operation (RFC 8017's RSAEP
on bytes, e = 65537), PKCS #1 v1.5 signature verification over a SHA-256
digest (RSASSA-PKCS1-V1_5-VERIFY), the private operation through the CRT
(RSADP, given three admitted facts of number theory), the checked private
operation with its blinding (given what the random draws return and a
fourth fact, Fermat's little theorem for RSA's exponents), PKCS #1 v1.5
and PSS signing (RSASSA-PKCS1-V1_5-SIGN, RSASSA-PSS-SIGN), PSS
verification (RSASSA-PSS-VERIFY), OAEP encryption (RSAES-OAEP-ENCRYPT)
and OAEP decryption of what encryption makes (it returns the message),
these over MGF1 and SHA-256 as proved, RSA-3072's and RSA-4096's public
operation and PKCS #1 v1.5 verification, and finite-field DH's
exponentiation on bytes for a 2048-bit prime with 32-byte and 256-byte
exponents; and AES-128, AES-192 and AES-256 (the bitsliced, fixsliced
code: key schedule, encryption and decryption of a block, against FIPS
197 for every key and block), AES-GCM with AES-128 and AES-256 (GHASH's
table-free multiplication, GCM encryption and decryption with its tag
check, against SP 800-38D at TLS record lengths, 12-byte nonces) and
AES-CTR (against SP 800-38A at whole-block lengths), on a CPU without
AES or carry-less multiply instructions: [Status](#status) lists what
is proved and what is assumed.

## Layout

- `harness/`: Goose programs that export the goose-crypto functions under
  proof (`export fn`), importing goose-crypto v1.0.0 as a package
  (`harness/rsa.goose`: RSA and finite-field DH above the Montgomery
  arithmetic, a harness of its own so that `build/mont.bc`'s instance
  names stay as the Montgomery proofs use them).
- `Makefile`: runs the proofs (see [Tools](#tools)).
- `scripts/bitcode.sh`: harness → C (goose `--standalone`) → LLVM 20
  bitcode in `build/`; with `harness/NAME.cuts`, SAW cutpoints at the
  heads of the loops it lists (`scripts/cutpoint.py`). `scripts/deps.sh`: the files each proof reads, for
  the Makefile.
- `specs/`: every specification and model a proof depends on, kept in
  this repository rather than fetched from elsewhere.
  - `SHA256Compress.cry`: FIPS 180-4's compression. `SHA256Impl.cry`:
    goose-crypto's way of computing it, term for term. `SHA256Hash.cry`:
    the padding over the compression, and HMAC on it, and the statements
    about cryptol-specs'. `SHA256Copy.cry`: cryptol-specs' SHA-2 for
    SHA-256 copied (its compression is private there).
  - `SHA512Compress.cry`, `SHA512Impl.cry`, `SHA512Hash.cry`,
    `SHA512Copy.cry`: the same for the SHA-512 family (SHA-512, SHA-384,
    SHA-512/224, SHA-512/256: one compression, four initial values), the
    copy of cryptol-specs' SHA-2 with 64-bit words taking the initial
    value and digest size as arguments.
  - `SHA1Compress.cry`, `SHA1Impl.cry`, `SHA1Hash.cry`, `SHA1Copy.cry`:
    the same for SHA-1.
  - `HKDF.cry`: RFC 5869's HKDF-Extract and HKDF-Expand and RFC 8446
    §7.1's HkdfLabel, HKDF-Expand-Label and Derive-Secret, written from
    the RFCs over a hash and its HMAC (a parameterized module; T(1)'s
    message, with T(0) empty, a type of its own, so that outputs of one
    block, TLS 1.3's, are allowed, which cryptol-specs' HKDF does not
    allow). `HKDF_SHA256.cry`, `HKDF_SHA384.cry`, `HKDF_SHA512.cry`: it
    over cryptol-specs' SHA-2 and HMAC (the standards');
    `HKDFImpl256.cry`, `HKDFImpl384.cry`, `HKDFImpl512.cry`: it over
    goose-crypto's forms (`SHA256Hash.cry`'s and `SHA512Hash.cry`'s).
    `HMACAny.cry`: HMAC for a key of any length (hashed first past the
    block), by the key's length, goose-crypto's form and cryptol-specs'.
    `HKDFCheck.cry` evaluates `HKDF_SHA256.cry` on RFC 5869's A.1 to A.3
    and on every key schedule value of RFC 8448 §3's TLS 1.3 handshake
    (`cryptol -b HKDFCheck.icry`, a few seconds).
  - `PBKDF2Loop.cry`: PBKDF2's iterations (U_(j+1) ^ ... ^ U_c from U_j,
    for any PRF: a higher-order fixpoint). `PBKDF2_SHA256.cry`: RFC 8018
    §5.2's PBKDF2 with cryptol-specs' HMAC-SHA-256, the iterations over
    HMAC with the password's K_0 (FIPS 198-1's padded key), with
    `prfIsHmac`, HMAC(K_0, x) = HMAC(P, x). `PBKDF2Impl256.cry`:
    goose-crypto's pbkdf2(256, ...): U_1 by HMAC, the iterations by one
    compression from each of HMAC's keyed states (`prfS`), as
    `pbkdf2_iter_sha256` computes them. `PBKDF2Check.cry` evaluates
    `PBKDF2_SHA256.cry` on RFC 7914 §11's first vector (the second, 80000
    iterations, is written out; the interpreter takes long).
    `PBKDF2_SHA1.cry`, `PBKDF2Impl160.cry`, `PBKDF2Check1.cry`: the same
    with HMAC-SHA-1 (its iterations `loop20`), checked on RFC 6070's
    vectors (all but the 16777216-iteration one).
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
  - `AesImpl.cry`: AES as goose-crypto computes it, bitsliced and
    fixsliced (the S-box circuit, the layouts, the rounds, the key
    schedule's planes). `AesProof.cry`: `phi`, the planes as four FIPS 197
    states, the rounds written out over it, and the lemmas that take them
    to cryptol-specs' AES. `GcmImpl.cry`: AES-GCM and the counter mode as
    goose-crypto computes them (GHASH from integer multiplies by lanes,
    Karatsuba, aggregated reduction). `GcmProof.cry`: GHASH's pieces in
    SP 800-38D's terms (carry-less products, the product of blocks,
    Horner's rule) and the GCM statements; `GcmCopy.cry`: cryptol-specs'
    GCM copied (its GHASH, product and GCTR are private there).
    `AesGcmCheck.cry`: the forms against cryptol-specs by evaluation.
  - `P256Limbs.cry`: P-256's field arithmetic as goose-crypto computes it
    in four 64-bit limbs in Montgomery form (R = 2^256): the product's
    rows, the square's cross products, doubling and squares, the four
    reduction steps, the conditional subtraction, addition and
    subtraction mod p, the conversions between bytes and limbs, and
    fx_pow's windowed exponentiation: each operation the C's steps.
    `P256Proof.cry`: what they compute (in integers, in Z p, and in
    Montgomery form, for canonical inputs below p) and the lemmas the
    proof goes through.
  - `P256Point.cry`: P-256's Jacobian point formulas (a = -3) as
    goose-crypto computes them over the field operations, with the
    selections around the point at infinity, and the same formulas in Z
    p; `P256Trace.cry` the formulas' values in order, which the proof
    goes through a value at a time (written out, with
    `proofs/p256_trace.saw`, by `scripts/p256_trace.py`). `P256Group.cry`: P-256's group law, with and without the
    division, and the theorems that the formulas compute it.
    `P256GroupCheck.cry` tests the law against cryptol-specs' P-256.
  - `P256Pow.cry`: what fx_pow computes, x^e in Z p by e's bits
    (square-and-multiply), for e = p - 2 and (p + 1) / 4, and the lemmas
    that take its windowed form there a window at a time;
    `P256PowCheck.cry` tests the bitwise power against Cryptol's `^^`.
  - `P256Mul.cry`: P-256's scalar multiplications as goose-crypto computes
    them (`fx_mul_jac`, `fx_mul_base_p256`, `fx_mul2_jac_vartime` and their
    recodings and additions), each loop written out over its callees, and
    the scalars' facts: each loop's accumulator's multiple window by
    window, Booth's recodings exact, and where p = q can and cannot occur.
    `P256Table.cry`: goose-crypto's P256_G_TABLE written out from the
    source by `scripts/p256_table.py`; `P256TableCheck.cry` checks each
    of its 1376 entries against cryptol-specs' P-256 (about 45 s, from
    specs/: `CRYPTOLPATH=.:cryptol-specs cryptol -b P256TableCheck.icry`).
  - `P256Ec.cry`: P-256's group (SEC 1's affine law with x^(p - 2) for
    division, [k]P by double-and-add), the three facts admitted about it
    (`fermat`, `multiples`, `orderN`), points in Jacobian and projective
    coordinates standing for the group's (`repJ`, `repP`), and the
    lemmas that relate the point formulas to the law. `P256Smul.cry` and
    `P256Base.cry`: `fx_mul_jac`'s and `fx_mul_base_p256`'s windows in
    the group, the scalars in integers, the table's facts.
    `P256Prime.cry`: Pratt certificates for p and n, n G = inf and
    Hasse's window. `P256BaseCheck.cry` evaluates `tabFacts` on
    P256_G_TABLE. `P256SmulCheck.cry` tests the group and `mulJacL`
    against cryptol-specs' P-256 (`cryptol -b P256SmulCheck.icry`).
  - `P256Ecdh.cry`: `ecdh_shared_into` on P-256 as its C computes it
    (`ecdhC`), and SEC 1's / SP 800-56A's ECDH primitive with the key
    checks (`ecdhSpec`); `P256EcdhCheck.cry` evaluates both on RFC 5903's
    exchange and on keys to refuse.
  - `P256Mul2.cry`: ECDSA verification's double multiplication
    (`fx_mul2_jac_vartime`) and its NAF (`ec_wnaf_vartime`) by their
    loops' states: `mul2AccsG` (the accumulator after k positions over
    given odd multiples and digits), `accsP`, `mul2P`; `wnafSt` (the
    scan by its states, wnafL's), and the NAF's invariants (`digitsInv`,
    `sumInv`) and value (`wnafSum`).
  - `P256Ninv.cry`: arithmetic mod n (ninv: `fx_pow` with the special
    flag clear, over `mont_mul64`; nmul) as the C computes it, and what
    it computes mod n through `MontExpProof.cry`'s representatives.
  - `P256Ecdsa.cry`: `ecdsa_verify_digest` on P-256 as its C computes it
    (`verifyC`), and FIPS 186-5 §6.4.2's verification (`verifySpec`);
    `P256EcdsaCheck.cry` checks the comb's fifteen points against the
    law and evaluates both forms, and cryptol-specs' ECDSA (vendored), on
    RFC 6979's P-256 / SHA-256 signatures and on signatures to refuse.
  - `P256EcdsaSign.cry`: FIPS 186-5 §6.4.1's signing with RFC 6979 §3.2's
    k (`signSpec`; step h the loop `signFrom` on the DRBG's state), which
    `P256EcdsaCheck.cry` evaluates to RFC 6979 A.2.5's signatures and
    nonces. `P256EcdsaSignC.cry`: `ecdsa_sign_digest_into` as its C
    computes it, a step of the DRBG at a time (`seedC`, `tryC`,
    `reseedC`, with `nadd`'s and `ec_mul_base`'s forms), and the lemmas
    that make each step the spec's.
  - `EcLimbs.cry`, `EcProof.cry`: the fixed-width engine's forms at any
    width T = u64[n] for the curves without field code of their own
    (`fx_add_mod`, `fx_sub_mod`, the byte and limb conversions, `fx_pow`
    over `mont_mul64` and `mont_sqr64`), and their values as integers.
  - `P384*.cry`: P-384's, as the P-256 files of the same names, at six
    64-bit (twelve 32-bit) limbs: `P384Limbs.cry` (p, -1/p, the field's
    products as `mont_mul64`/`mont_sqr64`), `P384Proof.cry`,
    `P384Point.cry` and `P384Trace.cry` (written by `scripts/p256_trace.py
    P384`), `P384Group.cry`, `P384Pow.cry`, `P384Ec.cry` (the group and
    its admitted facts, P-384's), `P384Prime.cry` (Pocklington
    certificates, `Pocklington.cry`'s check, written by
    `scripts/safecurves_certs.py` from SafeCurves' published chains:
    P-384's p − 1 and n − 1 have large factors that rule out Pratt
    certificates), `P384Mul.cry` and `P384Smul.cry` (`fx_mul_jac`, the
    comb `fx_mul_base_jac` that P-384's k G takes, P-256's table being
    P-256's alone), `P384CombCheck.cry` (the curve's 15 comb points are
    [E(c)]G, by evaluation), `P384Ecdh.cry`, `P384Curve.cry`,
    `P384Ninv.cry`. Copies rather than one parameterized set: the P-256
    files fix four limbs, P-256's own reduction and its table throughout,
    and changing them would mean re-running proofs already merged; the
    width-independent parts are in `EcLimbs.cry`/`EcProof.cry`, and the
    trace generator takes the curve.
  - `P521Point.cry`, `P521Trace.cry`, `P521Group.cry`, `P521Mul.cry`,
    `P521Smul.cry`, `P521Mul2.cry`, `P521Mul2Group.cry`, `P521Ec.cry`,
    `P521Ecdh.cry`, `P521Curve.cry`, `P521Ninv.cry`, `P521Ecdsa.cry`,
    `P521EcdsaFips.cry`, `P521Prime.cry`: P-521's, as P-384's files of the
    same names, at nine 64-bit (eighteen 32-bit) limbs, bits = 521 (105
    Booth windows, a comb of 131 columns, 522 passes of the double
    multiplication), 66-byte strings; the statements about a scalar's
    windows, comb columns and NAF take it below 2^521 (`sSmall`: bits =
    521 sits in a 576-bit scalar), as a scalar below n is.
    `P521EcdhCheck.cry` and `P521EcdsaCheck.cry` evaluate RFC 5903 §8.3
    and RFC 6979 A.2.7.
  - `Ecpp.cry`: elliptic-curve primality certificates (Goldwasser–Kilian's
    test, the form of PARI/GP's `primecert`), checked by evaluation;
    `P521NCert.cry`: the certificate for P-521's n, written by
    `scripts/ecpp_cert.py` (which needs `gp`; checking needs only
    Cryptol).
  - `P521Limbs.cry`, `P521Proof.cry`, `P521Pow.cry`: P-521's field
    (p = 2^521 − 1, nine limbs in plain form: `p521_mul`, `p521_sqr`,
    `p521_fold`), what it computes in Z p, and `fx_pow` at nine limbs.
    `P384EcdsaSign.cry`, `P384EcdsaSignC.cry`: P-384 signing as
    P-256's files, with HMAC-SHA-384 and the comb.
    `P521EcdsaSign.cry`: P-521 signing's standard side (HMAC-SHA-512, two
    blocks a candidate), `P521SignCheck.cry` its evaluation on RFC 6979
    A.2.7.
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
  - `CtLimbs.cry`: goose-crypto's constant-time arithmetic on 32-bit limbs
    (`ct_sub`, `ct_add`, `ct_lt`, `ct_cond_sub`, `ct_mod_double`,
    `ct_mod_add`, `ct_mod_sub`, `ct_eq`) and `mont_r2`, the C's steps.
    `CtProof.cry`: what they compute, the limbs taken as one bit-vector
    (`wide`) for the chains and SBV's z3 for their integer values; R^2 mod m
    (`montR2I`). `Mont32.cry`: `mont_mul`, Montgomery multiplication on
    32-bit limbs, and its value (`montMul32Mod`).
  - `RSAOps.cry`: RSA's raw public operation on bytes (`rsaPublicC`) and
    I2OSP(RSAEP(OS2IP x)) (`rsaPublicI`). `RSACrt.cry`: `mont_reduce`,
    `ct_mul` and `rsa_crt` (`crtC`), Garner's recombination, and the
    statement that the CRT is c^d mod n (`rsaCrtI`) with the three facts
    of number theory it admits (`fermatPow`, `crtUnique`, `powDiv`).
    `PKCS1.cry`: RFC 8017 §9.2's EMSA-PKCS1-v1_5 for SHA-256 and §8.2.2's
    RSASSA-PKCS1-V1_5-VERIFY, written out from the RFC (cryptol-specs has
    no RSA padding), and goose-crypto's verification. `RSAPriv.cry`:
    `rsa_private_checked` (`privC`: blinding, the CRT, unblinding, the
    check against e), powMod's multiplicativity, RSA's (x^e)^d = x mod n
    (`rsaInverse`) and the statement that the checked operation is c^d mod
    n with its check passing (`privI`), with the fact it admits
    (`fermatInverse`). `RSASign.cry`: §8.2.1 RSASSA-PKCS1-V1_5-SIGN and
    goose-crypto's signing. `PSS.cry`: §B.2.1 MGF1, §9.1 EMSA-PSS and §8.1
    RSASSA-PSS for SHA-256 and a 32-byte salt, over cryptol-specs'
    SHA-256, and goose-crypto's forms; `PSSSign.cry` its signing.
    `OAEP.cry`: §7.1.1 RSAES-OAEP-ENCRYPT, the empty label, and
    goose-crypto's; `OAEPDec.cry`: decryption's preconditions hold of an
    encryption (`oaepRoundTrip`). `PSSCheck.icry` and `OAEPCheck.icry` check the RFC
    forms against OpenSSL (a PSS signature it made verifies and its EM is
    rebuilt; it decrypts OAEP's ciphertexts to the messages). `FFDH.cry`: `ffdh_modexp` on bytes and base^x mod p.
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
make quick              # the quick proofs (about 50 min)
make all                # every proof (about 19 h)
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

The same SAW release's solvers can behave differently on macOS (arm64)
and Linux (x86-64), on the same goal: `x25519_field`'s integer step for
`fe_sub` took z3 4.8.14 (the same build on both) 17 s on macOS and did not
finish in 35 minutes on Linux, so it is cvc5's now (1 s on both). A step
that hangs on one machine only is worth trying with the other solvers
before restructuring.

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
| Poly1305, ChaCha20-Poly1305 (C) | `poly1305` at 0 to 100 bytes; `chacha20_poly1305_encrypt` and `_decrypt` with 0 to 16 bytes of aad and 0 to 114 of data (RFC 8439's example among them), with `chacha20_block`, `chacha20_xor`, `poly1305_init`, `_update`, `_blocks`, `_final` and `aead_mac`, `mul_wide` and `add_carry` executed or proved here; the decryption's tag comparison `ct_eq_bytes` (16 bytes) proved to return the tags' equality, over `ct_is_zero_u32` (proved: 1 if and only if its input is 0), and used as an override (its branches are on the length and the loop index alone, read off the bitcode: SAW states values, not timing); `poly1305_final` with no partial block (as the AEAD calls it) proved to be `polyFinal` and used as an override (`proofs/chacha20_aead_common.saw`, shared with `chacha20_aead_tls`) | `Poly1305Limbs.cry`'s limb forms: Poly1305 in three limbs of 44, 44 and 42 bits, as the C computes it, and the AEAD over it; decryption returns the plaintext when the tag matches, zeros when not (`proofs/chacha20_aead.saw`) | 35 s |
| ChaCha20-Poly1305 at TLS's sizes (C) | `chacha20_poly1305_encrypt` and `_decrypt` with TLS 1.2's 13-byte AAD (RFC 7905) and 0, 1, 16, 17, 64, 255 and 256 bytes of data, and TLS 1.3's 5-byte AAD (the record header) and 17 and 256 bytes; `chacha20_xor` at those lengths, `poly1305_blocks` at 0, 1, 4, 15 and 16 blocks | as above (`proofs/chacha20_aead_tls.saw`) | 40 s |
| Poly1305, ChaCha20-Poly1305 (Cryptol level) | `polyImpl` at 0, 1, 15, 16, 17, 32, 34, 48, 64, 96, 100, 160 and 288 bytes (the C's lengths, and the AEAD's MAC data), `aeadEncryptImpl` and `aeadDecryptImpl` at the C's thirteen aad and data sizes (`chacha20_aead`'s four, `chacha20_aead_tls`'s nine) | RFC 8439's Poly1305 and ChaCha20-Poly1305 encryption and decryption (`ChaCha20Aead.cry`'s `poly1305`, over integers mod 2^130 - 5, `aeadEncrypt`, over cryptol-specs' ChaCha20, and `aeadDecrypt`, §2.8's decryption written out: ChaCha20 from block 1 over the ciphertext, Poly1305 over the AAD and the ciphertext, the plaintext if and only if the tags are equal, and zeros otherwise as goose-crypto leaves the data, where the RFC releases nothing; checked by evaluation on Appendix A.5, accepted and refused, and against cryptol-specs' literate RFC 7539's `AEAD_CHACHA20_POLY1305_DECRYPT` on random messages, `specs/ChaCha20AeadCheck.icry`): each stage of a block (the block added in, the three products, the carries, the final reduction) as a 256-bit identity, its integer value through proved bit-vector-to-integer facts, the integer value of a 64 x 64 product ADMITTED, and the blocks chained mod P (`proofs/poly1305_fips.saw`) | 3 min 30 s |
| ChaCha20-Poly1305's vectors and decryption (evaluation) | `ChaCha20AeadCheck.cry` (`CRYPTOLPATH=.:cryptol-specs cryptol -b ChaCha20AeadCheck.icry` in `specs/`) | RFC 8439 §2.5.2's Poly1305 and §2.8.2's AEAD tag; Appendix A.5's decryption (its one-time key, MAC input and tag as the RFC prints them) accepted by `aeadDecrypt`, `aeadDecryptImpl` and cryptol-specs' literate RFC 7539 (`ChaChaPolyCryptolIETF.md`'s `AEAD_CHACHA20_POLY1305_DECRYPT`), and refused by all three with a tag or an AAD bit changed; `aeadDecrypt` against cryptol-specs' on 200 random forged messages and 200 sealed by `aeadEncrypt` (13-byte AAD) | 25 s |
| SHA-256 | `sha256_round`, `_8`, `_16`, `_sched`, `sha256_blocks1` (1 and 2 blocks), the harness's `blocks1` | `SHA256Impl.cry`, itself proved equal to FIPS 180-4's compression (`SHA256Compress.cry`) round by round | 7 s |
| SHA-256, HMAC-SHA-256 (C) | `sha256` (`sha256_init`, `_update`, `_pad`, `_final`) at 0 to 191 bytes in one update (both padding cases) and in two updates (the buffered path), `hmac_sha256` with 20- to 64-byte keys and a 100-byte key (hashed first), and RFC 6979's HMAC-DRBG lengths (32-byte key; 97-, 32-, 33-byte messages), through `hmac_sha256_3`, whose `ct_zeroize` of the pads is ASSUMED to zero them, over the dispatcher `sha256_blocks` and `sha256_blocks1` | `SHA256Hash.cry`'s `hashI` and `hmacI`: the padding and the compression over the blocks, on a CPU with neither SHA-256 instructions nor AVX2 (`proofs/sha256_hash.saw`) | 21 s |
| SHA-256, HMAC-SHA-256 (Cryptol level) | `hashI` at those 17 lengths and 97 and 161 (HMAC's inner messages at the DRBG's lengths) and `sha256_blocks4`'s 256, 300, 383, 447, 512 and 575, `hmacI` at those 8 key and message lengths | cryptol-specs' SHA256 `hashBytes` and HMAC_SHA256 `hmac`: goose-crypto's compression is FIPS 180-4's (`SHA256Compress.cry`), which is a block of a copy of cryptol-specs' SHA-2 (`SHA256Copy.cry`, its compression private there), which is cryptol-specs' by evaluation (`proofs/sha256_hash_fips.saw`) | 35 s |
| SHA-256, four blocks at a time (C) | `sha256_blocks4` at 4 and 8 blocks (x86-64's path for an update of four blocks or more where the CPU has neither SHA instructions nor AVX2: the four blocks' schedules first, interleaved, the round constants added, then each block's rounds over `sha256_8`), with `sha256_8`, `sha256_s0`, `sha256_s1` proved here; the dispatcher `sha256_blocks` at 4, 5, 6 and 8 blocks over it and `sha256_blocks1`; `sha256` at 256, 300, 383, 447, 512 and 575 bytes over that | `SHA256Impl.cry`'s `compressBlocksImpl` (block after block, the schedule's and the constants' sums in the C's order on one side and the specification's on the other, the rounds and the small sigmas uninterpreted); `hashI`, on a CPU with neither SHA-256 instructions nor AVX2 (`proofs/sha256_blocks4.saw`) | 1 min 40 s |
| SHA-224, HMAC-SHA-224 (C) | `sha224` (`sha224_init`, SHA-256's `sha256_update` and `sha256_pad`, `sha224_final`) at 0 to 191 bytes (SHA-256's 11 lengths), `hmac(224, ...)` with 20- to 64-byte keys and a 100-byte key (hashed first by `hash_bits(224, ...)`), over the dispatcher `sha256_blocks` and `sha256_blocks1` proved again on this bitcode (`proofs/sha256_c_common.saw`, shared with `sha256_hash`) | `SHA224Hash.cry`'s `hash224I` and `hmac224I`: SHA-256's padding and `SHA256Impl.cry`'s compression (FIPS 180-4's, `sha256`) from SHA-224's initial value, the digest cut to 28 bytes, on a CPU with neither SHA-256 instructions nor AVX2 (`proofs/sha224_hash.saw`) | 25 s |
| SHA-224, HMAC-SHA-224 (Cryptol level) | `hash224I` at those 11 lengths and HMAC's inner and outer messages and long key (16 lengths), `hmac224I` at the C's 5 key and message lengths | cryptol-specs' SHA224 `hashBytes` (vendored from the same source) and cryptol-specs' HMAC instantiated with it (`HMAC_SHA224.cry`, written as cryptol-specs' HMAC_SHA256 is: cryptol-specs has none for SHA-224), block by block through `SHA256Copy.cry`'s block, a copy of cryptol-specs' hash from SHA-224's initial value (`SHA224Hash.cry`'s `hash224Copy`, equal to cryptol-specs' SHA224 by evaluation); FIPS 180-4's "abc" and RFC 4231's test case 2 checked by evaluation (`sha224Abc`, `hmac224Rfc4231`) (`proofs/sha224_hash_fips.saw`) | 1 min |
| SHA-512 | `sha512_round`, `_8`, `_16`, `_sched`, `sha512_blocks1` (1 and 2 blocks), the harness's `blocks1` | `SHA512Impl.cry`, itself proved equal to FIPS 180-4's SHA-512 compression (`SHA512Compress.cry`) round by round; SHA-384, SHA-512/224 and SHA-512/256 compress with it (`proofs/sha512.saw`) | 30 s |
| SHA-512, SHA-384, SHA-512/224, SHA-512/256, HMAC-SHA-512, HMAC-SHA-384 (C) | `sha512` at 0 to 383 bytes (20 lengths, both padding cases, Ed25519's 32, 64, 96 and 128 among them), `sha384` (8 lengths), `sha512_256` and SHA-512/224 through `sha512_224_init` and `sha512_224_final` (6 lengths each), four updates in a row as Ed25519's `ed_hram` makes them (an empty one first; 8 shapes), `hmac_sha512` and `hmac_sha384` with keys of 20 to 128 bytes and a 200-byte key (hashed first), through `hmac_sha512_3`, whose `ct_zeroize` of the pads is ASSUMED to zero them; over the dispatcher `sha512_blocks` (1 to 3 blocks a call) and `sha512_blocks1` | `SHA512Hash.cry`'s `hash512I`, `hash384I`, `hash512_224I`, `hash512_256I`, `hmac512I`, `hmac384I`: the padding (128-bit length) and the compression over the blocks from each one's initial value, the digest cut to its length, on a CPU with neither SHA-512 instructions nor AVX2 (`proofs/sha512_hash.saw`) | 2 min |
| HMAC-SHA-384, HMAC-SHA-512 through `hmac_sha512_3` (C) | `hmac_sha512_3(bits, key, a, b, c)` (the key, then a ‖ b ‖ c; HKDF-Expand's path in `hkdf_expand_into`) for SHA-384 with a 48-byte key, a empty and b 12, 13, 18, 21, 65, 66, 68 or 70 bytes, c 1 byte (TLS 1.3's HkdfLabels for iv, key, finished, traffic upd, derived, exporter, the masters and binders, the traffic secrets; the first block of an expansion), and a 48-byte previous block with an 8-byte b; for SHA-512 the same shapes with a 64-byte key (b 13 or 86, and a 64-byte a); `hmac_sha384` (HKDF-Extract's) with a 48-byte key over 32, 48 and 64 bytes and a 128-byte key over 48; `hmac_sha512` with a 64-byte key over 32 and 64 and a 128-byte key over 64; with `sha512_init`, `sha384_init`, `sha512_update`, `sha512_pad`, `sha512_final_64` executed and the dispatcher and compression proved again on this bitcode (`proofs/sha512_c_common.saw`, shared with `sha512_hash`) | `SHA512Hash.cry`'s `hmac512_3I` (`hmac512I` of a ‖ b ‖ c), `hmac384_3I` (SHA-384's whole 64-byte state: its first 48 bytes are `hmac384I`'s, `hmac3Is384`), `hmac384I`, `hmac512I`; ASSUMES the CPU queries as `sha512_hash` does and `ct_zeroize` (the pads and the inner hash wiped: a memset and an empty asm) zeroing its buffer (`proofs/hmac_sha512_3.saw`) | 1 min |
| SHA-512, four blocks at a time (C) | `sha512_blocks4` at 4 and 8 blocks, as `sha256_blocks4` (80 rounds a block), with `sha512_8`, `sha512_s0`, `sha512_s1` proved here; the dispatcher `sha512_blocks` at 4, 5, 6 and 8 blocks over it and `sha512_blocks1` (SHA-384's and SHA-512/t's too); `sha512` at 512, 600, 767, 895, 1024 and 1151 bytes over that | `SHA512Impl.cry`'s `compressBlocksImpl`, block after block; `hash512I`, on a CPU with neither SHA-512 instructions nor AVX2 (`proofs/sha512_blocks4.saw`) | 2 min 40 s |
| SHA-512 family, HMAC-SHA-512/384 (Cryptol level) | those forms at the C proofs' lengths and the HMACs' inner and outer messages (SHA-512 at 35 lengths, SHA-384 at 26, the /t ones at 6), the HMACs at the C's 5 key and message lengths each, at `hmac_sha512_3`'s (HMAC-SHA-384 at 13 key and message lengths, HMAC-SHA-512 at 6; `hmac384_3IsSpec`, `hmac512_3IsSpec`: its forms are cryptol-specs' HMAC of a ‖ b ‖ c, the first 48 bytes for SHA-384), and HMAC-SHA-384 at RFC 6979's DRBG lengths for P-384 signing (48-byte key; 145-, 48-, 49-byte messages) and HMAC-SHA-512 at P-521's (64-byte key; 197-, 64-, 65-byte messages) | cryptol-specs' SHA512, SHA384, SHA512_224, SHA512_256 `hashBytes` and HMAC_SHA512, HMAC_SHA384 `hmac`, as for SHA-256, through `SHA512Copy.cry` (`proofs/sha512_hash_fips.saw`) | 7 min |
| SHA-512 at every length up to 511 bytes (Cryptol level) | `hash512I` at each of 0 to 511 bytes: the theorem an Ed25519 proof can cite for a message of up to 447 bytes | cryptol-specs' SHA512 `hashBytes` (`proofs/sha512_hash_lengths.saw`) | 29 min |
| SHA-1 | `sha1_ch`, `sha1_par`, `sha1_maj`, `sha1_sched`, `sha1_blocks` (1 and 2 blocks; it is the dispatcher too, with all 80 rounds written out) | `SHA1Impl.cry`, itself proved equal to FIPS 180-4's SHA-1 compression (`SHA1Compress.cry`) round by round, on a CPU with neither SHA-1 instructions nor AVX2; on the bitcode built at goose's -O0 (`sha1h.bc`, as the hash proofs'), so it trusts goose's inliner as they do (`proofs/sha1.saw`) | 4 s |
| SHA-1, HMAC-SHA-1 (C) | `sha1` (`sha1_init`, `_update`, `_final`) at 0 to 191 bytes (12 lengths) and in two updates (5 shapes), `hmac(160, ...)` with 16- to 64-byte keys and a 100-byte key | `SHA1Hash.cry`'s `sha1I` and `hmac1I` (`proofs/sha1_hash.saw`) | 11 s |
| SHA-1, HMAC-SHA-1 (Cryptol level) | `sha1I` at 19 lengths, `hmac1I` at those 5 key and message lengths | cryptol-specs' SHA1 `hashBytes` and HMAC_SHA1 `hmac`, through `SHA1Copy.cry` (cryptol-specs' SHA-1 copied, its compression private there; FIPS 180-4's compression and the copy's `sha1Block` evaluate to the same terms) (`proofs/sha1_hash_fips.saw`) | 30 s |
| HKDF-SHA256, TLS 1.3's HKDF-Expand-Label and Derive-Secret (C) | `hkdf_extract` (salt 32 bytes or none; keying material of 32, 48, 64, 66 bytes; RFC 5869 A.1 to A.3's shapes, an 80-byte salt hashed first), `hkdf_expand` (A.1 to A.3: two and three blocks), tls's `hkdf_expand_label` ("key" 16 and 32 bytes, "iv" 12, "finished", "traffic upd", "resumption" with nonces of 0, 1, 2, 8, 32 bytes: any label of those lengths) and `derive_secret` (labels of 7, 10, 11, 12 bytes, a 32-byte transcript hash), over `hmac(256, ...)`, `hash2`, the streaming hasher and the dispatcher; the label, context, salt, keying material, PRK and info symbolic | `HKDFImpl256.cry`: `HKDF.cry` (RFC 5869, RFC 8446 §7.1) over `hashI` and `hmac256AnyI`. ASSUMES the CPU queries and the FMA test (as `sha256_hash`) (`proofs/hkdf256.saw`, over `proofs/kdf_sha256.saw`) | 1 min 50 s (macOS arm64) |
| HKDF-SHA256, HKDF-Expand-Label, Derive-Secret (Cryptol level) | `HKDFImpl256.cry` at those shapes | `HKDF_SHA256.cry`: RFC 5869 and RFC 8446 §7.1 over cryptol-specs' SHA-256 and HMAC-SHA-256 (checked on RFC 5869 A.1 to A.3 and RFC 8448's key schedule, `HKDFCheck.cry`): SHA-256 at 23 lengths and HMAC at the 23 key and message lengths HKDF uses proved cryptol-specs' (as `sha256_hash_fips`, citing its compression theorems), then each shape with its HMAC equalities as premises (evaluated, the HMACs opaque), the premises discharged by the HMAC theorems (`proofs/hkdf256_fips.saw`) | 2 min 16 s (macOS arm64) |
| HKDF-SHA384, HKDF-SHA512, TLS 1.3's HKDF-Expand-Label and Derive-Secret with SHA-384 (C) | `hkdf_extract` with SHA-384 (48-byte salt; 32, 48, 64, 66 bytes) and SHA-512 (64-byte salt; 32, 64 bytes), `hkdf_expand` (one and two blocks), `hkdf_expand_label` and `derive_secret` with SHA-384 (TLS_AES_256_GCM_SHA384's shapes: "key" 32, "iv" 12, "finished", "traffic upd", "resumption" with nonces of 0 to 48 bytes; labels of 7 to 12 bytes, a 48-byte transcript hash), over `hmac(384 or 512, ...)` and SHA-512's dispatcher (1 to 3 blocks: never `sha512_blocks4`) | `HKDFImpl384.cry`, `HKDFImpl512.cry`. ASSUMES the CPU queries (as `sha512_hash`) (`proofs/hkdf384.saw`, over `proofs/kdf_sha512.saw`) | 1 min 45 s (macOS arm64) |
| HKDF-SHA384/512, HKDF-Expand-Label, Derive-Secret (Cryptol level) | those forms at those shapes | `HKDF_SHA384.cry`, `HKDF_SHA512.cry` (over cryptol-specs'), as for SHA-256, citing `sha512_hash_fips`'s compression theorems (`proofs/hkdf384_fips.saw`) | 2 min 0 s (macOS arm64) |
| PBKDF2-HMAC-SHA256 (C) | `pbkdf2(256, ...)` (`pbkdf2_with`, `kdf_update`, `kdf_final`, `pbkdf2_rest`, `pbkdf2_iter_sha256`) for every iteration count iter >= 1, passwords of 6, 8, 24, 32 and 80 bytes (hashed first), salts of 4 to 36 bytes, 25 to 64 bytes out (one and two blocks): `pbkdf2_iter_sha256`'s loop cut at its head (`harness/kdf.cuts`) and proved by induction, the cut's specification assumed for the recursive call, loopU's unfolding (from SAWCore's `fix_unfold`) a precondition discharged where the cut is applied | `PBKDF2Impl256.cry`'s `pbkdf2I`: U_1 by HMAC, the iterations from HMAC's keyed states. Partial correctness (the loop's end not proved). ASSUMES the CPU queries (as `sha256_hash`) (`proofs/pbkdf2.saw`) | 53 s (macOS arm64) |
| PBKDF2-HMAC-SHA256 (Cryptol level) | `pbkdf2I` at those lengths, for every iteration count | `PBKDF2_SHA256.cry`: RFC 8018 §5.2 over cryptol-specs' HMAC-SHA-256 (its iterations over HMAC with the password's K_0, `prfIsHmac` proved at each password length; checked on RFC 7914 §11's first vector, `PBKDF2Check.cry`): the C's PRF from the keyed states is HMAC with K_0, rewritten under the iterations' function argument (no induction: both sides iterate `PBKDF2Loop.cry`'s loop32), F and PBKDF2 from it with premises; cites `sha256_hash_fips`'s compression theorems (`proofs/pbkdf2_fips.saw`) | 1 min 6 s (macOS arm64) |
| PBKDF2-HMAC-SHA1 (C) | `pbkdf2(160, ...)` with `pbkdf2_iter_sha1` (a harness of its own, `harness/kdf1.goose`, its loop cut by `harness/kdf1.cuts`) for every iteration count iter >= 1, at RFC 6070's password, salt and output lengths (8, 4, 20; 24, 36, 25; 9, 5, 16) and an 80-byte password (hashed first), over `sha1_blocks` (as `sha1_hash`), as for SHA-256 | `PBKDF2Impl160.cry`'s `pbkdf2I`. Partial correctness. ASSUMES the CPU queries (as `sha1_hash`) (`proofs/pbkdf2_sha1.saw`) | 22 s (macOS arm64) |
| PBKDF2-HMAC-SHA1 (Cryptol level) | `pbkdf2I` at those lengths, every iteration count | `PBKDF2_SHA1.cry`: RFC 8018 §5.2 over cryptol-specs' HMAC-SHA-1 (checked on RFC 6070's vectors, `PBKDF2Check1.cry`), as for SHA-256; cites `sha1_hash_fips`'s compression theorems (`proofs/pbkdf2_sha1_fips.saw`) | 20 s (macOS arm64) |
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
| ML-KEM (Cryptol level) | `MLKEMKEM.cry`'s `keysFromSeedBV`, `encapsBV`, `decapsBV` (goose-crypto's `mlkem_key_from_seed`, `mlkem_encaps_with`, `mlkem_decaps_dk`), for k = 2, 3, 4 | FIPS 203's ML-KEM.KeyGen_internal, Encaps_internal and Decaps_internal (`MLKEMFIPS.cry`): G, H and J as the lane sponges through `proofs/sha3.saw`'s lemmas, then the K-PKE theorems above; and `ekOK`, `dkOK` are FIPS 203's input checks (`proofs/mlkem_kem_fips.saw`) | 10 min |
| ML-KEM (C) | `mlkem_key_from_seed_into`, `mlkem_encaps_with_into`, `mlkem_decaps_dk_into`, for k = 2, 3, 4, with `mlkem_ek_ok` proved and the K-PKE, matrix, decode12 and hash overrides cited from their files | `MLKEMKEM.cry`'s forms on the inputs they accept; false and nothing written for the others (`proofs/mlkem_kem.saw`) | 37 min |
| X25519 field arithmetic | `fe_add`, `fe_sub`, `fe_sub_lazy`, `fe_carry` (`fe_carry_limbs`), `fe_mul`, `fe_sq`, `fe_mul_a24` (with `fe_mac`, `fe_reduce_wide`, `cpu::mul_wide`, `cpu::add_carry`), `fe_cswap`, `fe_from_bytes`, `fe_to_bytes`, `fe_sqn`, `fe_invert` | `X25519Limbs.cry`'s limb forms, each proved to be its operation mod p = 2^255 - 19 in Z p (`X25519Proof.cry`): `fe_mul`, `fe_sq` and `fe_mul_a24` for limbs below 2^54, `fe_sub` for a minuend below 2^63 and a subtrahend up to 2^55 - 304, `fe_add` (exact) below 2^63, `fe_carry` for any limbs, each returning limbs below 2^51 + 2^18 (two such added are below 2^54 again); `fe_to_bytes` the canonical encoding, the value mod p, for any limbs; `fe_from_bytes` the 32 bytes' value with the top bit dropped; `fe_cswap` a swap for bit 1 and none for 0. And `fe_sqn` (at the n `fe_invert` passes) and `fe_invert`: for limbs below 2^54, `fe_invert`'s ref10 addition chain of squarings and products in Z p (`invChainZ`), each value reduced. A 64 x 64 product's integer value ADMITTED (Poly1305's `mulInt`) (`proofs/x25519_field.saw`) | 3 min 40 s |
| X25519 (C) | `x25519` (clamping, `fe_from_bytes`, the 255 ladder steps, the last swaps, `fe_invert`, `fe_mul`, `fe_to_bytes`), with the field operations of the row above as overrides (`proofs/x25519.saw`, which includes `proofs/x25519_field.saw` and `proofs/x25519_inv.saw`) | `X25519Ladder.cry`'s `x25519L`, the C's steps over the limb forms; and that is RFC 7748's X25519 for every scalar and u: the ladder's arithmetic (5M + 4S + a24) on reduced limbs is RFC 7748's in Z p, a value at a time; a step commutes with taking values; runs of steps of any bits, from 1 to 255, from shorter runs; the C's bits are the clamped scalar's; `fe_from_bytes` and `fe_to_bytes` are `decodeUCoordinate` and `encodeUCoordinate`; the inversion is z ^^ (p - 2). RFC 7748's X25519 is cryptol-specs' `Common::EC::Curve25519` `X25519` (term for term, by conversion) whenever the clamped scalar is below p; for the other 32 scalars cryptol-specs' reduces the scalar mod p and is not RFC 7748's (`X25519Rfc.cry`) | 7 min |
| X25519 inversion (Cryptol level) | `X25519Proof.cry`'s `invChainZ` (`fe_invert`'s chain in Z p, above) | z ^^ (p - 2) in Z p, as RFC 7748 and cryptol-specs' Curve25519 write the inversion: ^^ at p - 2 is the left-to-right binary method (`powLR`, proved at a symbolic 255-bit exponent, and p - 2 as an Integer taken to 255 bits by rewriting, so that no power is multiplied out), and the chain's values are runs of one bits, x^(2^k - 1), longer runs proved from shorter ones (`proofs/x25519_inv.saw`) | 11 s |
| Ed25519 point arithmetic (C) | `ed_add` (with `ed_cached`, `ed_add_p1p1`, `ed_to_p3`), `ed_dbl` (with `ed_p3_to_p2`, `ed_dbl_p1p1`, `ed_to_p3`), `ed_madd` (with `ed_madd_p1p1`), `ed_msub_p1p1`, `ed_sub_p1p1` and `ed_to_p2`, over the field operations, proved again on `harness/ed25519.goose`'s bitcode with `proofs/x25519_field.saw`'s specs (included); `ED_D2` assumed in the table of constants the start-up fills | `Ed25519Point.cry`'s limb forms, and those, for reduced coordinates, RFC 8032 §5.1.4's `point_add` exactly (`pointMadd`, `pointCadd`: the same A, ..., H with the second point given as EdNiels or EdCached, or its negation), and its doubling with every coordinate negated (the same point; from an EdP2 to extended or projective coordinates), in Z p with d = -121665/121666, results reduced: a value at a time through the field operations' theorems, then a polynomial identity (`proofs/ed25519_point.saw`) | 5 min |
| Ed25519 scalar multiplications (C) | `ed_mul_base` (k B for k < 2^255, constant time: 64 signed radix-16 digits, ED_BTAB's rows read whole by `ed_base_select`, mixed additions, four doublings) for any table contents, and `ed_mul` (k p, constant time, 4-bit windows over a table of j p scanned by `ed_cached_select`), with `ed_digits` (each digit in [-8, 8]), `ed_base_select` (each of the 32 rows), `fe_select`, `fe_neg`, `ct_eq_u32`, `ct_is_zero_u32` proved here and the point formulas from `ed25519_point.saw` (included) as overrides | `Ed25519Mul.cry`'s limb forms (`edMulBaseL`, `edMulL`): each loop written out over its callees by name; `ed_mul`'s first window doubles the identity, which SAW evaluates (all inputs concrete), so its form has that value (`dbl4Id`, checked). ASSUMES `ct_barrier_u32` returns its input; `mulInt` as above (`proofs/ed25519_mul.saw`) | 9 min (Linux) |
| Ed25519 scalar multiplications (group) | the limb forms above | [k] B and [k] p, [k] RFC 8032's `point_mul` made affine (`Ed25519Group.cry`'s `mulAff`), k RFC 8032's `decodeint` of the 32 bytes: the point formulas stand for the affine law on points in extended coordinates (`rep`: (x z, y z, z, x y z), z != 0), each through a polynomial identity with the hypotheses' values named and replaced (x inv x by 1, the curve's defect by 0); each loop an accumulator at a time (`halfStep`, `winGen`); ed_digits' digits sum to k (a digit and its carry at a time, and a sum that telescopes), ed_mul's windows too; a table holding (j + 1) 256^i B (`tableOK`; ED_BTAB holds it, `Ed25519GroupCheck.cry`, by evaluation). ADMITS `fieldInv` (Fermat in Z p), `complete` (Bernstein-Lange 2007 Thm 3.3) and `groupHom` ([m] a + [n] a = [m + n] a), cites `ed25519_point.saw` (`proofs/ed25519_group.saw`) | 35 min (Linux) |
| Ed25519's constants (evaluation) | `Ed25519GroupCheck.cry` (`CRYPTOLPATH=.:cryptol-specs cryptol -b Ed25519GroupCheck.icry` in `specs/`) | d = -121665/121666, p and L prime (Pocklington certificates from `scripts/pocklington.py`), sqrt(-1)^2 = -1, d^((p - 1)/2) = -1 (d not a square), B = (x, 4/5) on the curve, x even, the source's ED_BX, ED_BY, ED_BT; [L] B = O; ED_BTAB's 256 entries, from the source by `scripts/ed25519_table.py` | 5 s |
| Ed25519 encoding and decoding (C) | `ed_encode` (`fe_invert` of Z, two products, `fe_to_bytes`, `fe_is_odd`) and `ed_decode` of a 32-byte string (`fe_from_bytes`, the canonical check, u and v, `fe_pow22523`, the two `fe_eq` tests, the sign bit, `fe_neg`), on `harness/ed25519d.goose`'s bitcode (a harness of its own, so that `harness/ed25519.goose`'s functions keep their names), with the field operations proved again on it with `proofs/x25519_field.saw`'s specs (included) | `Ed25519Codec.cry`'s limb forms (`edEncodeL`, `edDecodeL`); `fe_pow22523` in Z p as the inversion chain's value 10 squared twice, times z. ASSUMES libc's `memcmp` returns 0 exactly for equal 32-byte arguments; `mulInt` (`proofs/ed25519_codec.saw`) | 7 min (Linux) |
| Ed25519 encoding and decoding (Cryptol level) | `edEncodeL` for limbs below 2^54, `edDecodeL` for every 32-byte string | RFC 8032 as `Ed25519Rfc.cry` writes it (cryptol-specs has no EdDSA): §6's `point_compress` (§5.1.2's encoding of X/Z, Y/Z, `modp_inv` = `fe_invert`'s chain, as `x25519_inv` proves it, at 256 bits) and §5.1.3's decoding: the same refusals (y not below p; neither v x^2 = u nor v x^2 = -u for x = u v^3 (u v^7)^((p-5)/8), `fe_pow22523`'s chain by the runs of one bits `x25519_inv` uses; x = 0 with the sign bit set), the point (x, y, 1, x y) reduced, on the curve. Each value through the field operations' theorems with Z p's product opaque, the encodings' bytes through their integers (`proofs/ed25519_codec_rfc.saw`) | 39 s |
| Ed25519 scalars mod L (C) | `sc_mont_mul` (`mont_mul64` with L's constants, `SC_R` and `SC_R2` passed in place), `sc_cond_sub`, `sc_add`, `sc_load`, `sc_store`, `ed_reduce` at 32 and 64 bytes, `ed_muladd`, `le_limbs` and `ct_lt` (verification's S < L) | `Ed25519Scalar.cry`'s limb forms, and those mod L: `ed_reduce` is x mod L, `ed_muladd` (r + k a) mod L, through `mont.saw`'s `montMulW` and `condSubI` at 4 limbs (cited) and R's inverse mod L written out; `mulInt` (`proofs/ed25519_scalar.saw`) | 5 min (Linux) |
| Ed25519 public key and signing (Cryptol level) | `Ed25519Sign.cry`'s `publicL` and `signL`: `ed25519_public` and `ed25519_sign` over the forms proved of SHA-512, `ed_mul_base`, `ed_encode`, `ed_reduce`, `ed_muladd`, for every message of 0 to 447 bytes | RFC 8032 §5.1.5's public key and §5.1.6's signature over cryptol-specs' SHA-512 (`sha512_hash_lengths` at 32, 32 + n and 64 + n bytes, cited): value by value (the scalar pruned, r and k reduced, R and A as `point_compress` of [r] B and [s] B, S = r + k s mod L with s reduced first), for a table holding (j + 1) 256^i B; given `ed25519_group`'s admits. Checked on RFC 8032 §7.1's vectors by evaluation (`Ed25519SignCheck.cry`) (`proofs/ed25519_sign_rfc.saw` to `ed25519_sign_rfc4.saw`, over `ed25519_sign_rfc_common.saw`) | 1 h 25 min each of four (Linux; 112 lengths each) |
| Ed25519 public key and signing (C) | `ed25519_public`, and `ed25519_sign` at 1, 2, 31, 32, 33, 63, 64, 65, 100, 111, 112, 127, 128, 129, 200, 255, 256, 300, 383, 384 and 447 bytes of message (the empty one in `proofs/ed25519_sign0.saw`, on its own, its pointer one readable byte): `ed25519_key`, `ed_expand` (SHA-512 of the seed, clamped), `ed_sign_key_dom` (`ed_hram` twice, `ed_mul_base`, `ed_encode`, `ed_reduce`, `ed_muladd`), with SHA-512's compression and dispatcher, `ed_mul_base` and its callees, and the scalars mod L proved again on this bitcode, every specification that has goose's struct of globals stating the whole frame signing reads (SAW takes a writable allocation an override does not restate as overwritten, all of it) | `Ed25519Sign.cry`'s `publicL` and `signL` for any ED_BTAB, which `ed25519_sign_rfc` proves are RFC 8032's (`ed_hram`'s result below 128 in its top byte as a postcondition, from `ed_reduce`'s value, cited, so that `ed_mul_base`'s assert holds of r). ASSUMES the CPU queries and the FMA test as `sha512_hash` does, `ct_barrier_u32` as `ed25519_mul` does; `mulInt` (`proofs/ed25519_sign.saw`) | 22 min (Linux) |
| Ed25519 verification (C): the key and the refusals | `ed25519_verifying_key` (the key decoded once: `ed_decode`, `ed_neg`, `ed_odd_multiples`, `ed_small_order`), and `ed25519_verify`'s refusals: false for a signature not of 64 bytes, and for one under a key that does not decode, whose R does not decode or whose S is not below L, each case its own goal; `ed25519_verify_strict`'s, which also refuses a key or an R of small order | `Ed25519Verify.cry`'s `publicKeyL`; the refusals are RFC 8032 §5.1.7's (`refusedRfc`, from `decodeOK` and `ltOK`, cited). Every specification with goose's globals states the whole frame (`proofs/ed25519_frame.saw`). ASSUMES memcmp; `mulInt` (`proofs/ed25519_verify.saw`) | 8 min (Linux) |
| Ed25519 NAFs (C) | `ed_naf_vartime` at widths 5 and 8 (the double multiplications' digits) for any 32-byte scalar below 2^255: its scan cut at the loop's head (`harness/ed25519d.cuts`, `scripts/cutpoint.py`) and the cut proved at each position, from 255 + w down, each using the proofs at the next positions | `Ed25519Naf.cry`'s `nafL`, the scan's states (`nafSt`: carry, next position, digits) a position at a time (`proofs/ed25519_naf.saw`) | 31 min (macOS) |
| Ed25519 NAFs (Cryptol level) | `nafL k 5`, `nafL k 8` | each digit 0, or odd and below 2^(w-1) in magnitude, so they index the tables in range (`digitsOK`); their value sum d_j 2^j is the scalar's for a scalar below 2^255 (`nafValue`): an invariant along the scan, a position at a time (`proofs/ed25519_naf_value.saw`) | 3 h 20 min (Linux) |
| Ed25519 double multiplication (C) | `ed_double_mul_tab_vartime(k, tab, s)` for k, s below 2^255 and any table of eight EdCached points: the skip of the leading zero digits and the loop over the positions each cut at its head and proved at each value of i (from the last down), with `ed_bnaf`, the point formulas, and `ed_naf_vartime` (cited) | `Ed25519Straus.cry`'s `skipFrom` over the two NAFs (`proofs/ed25519_straus.saw` the main loop, `proofs/ed25519_straus_skip.saw` the skip and the whole function). `mulInt` | 5 h 40 min and 1 h 55 min (Linux) |
| Ed25519 double multiplication (group) | `skipFrom` over digit strings (k's 0 or odd in -15 .. 15, s's 0 or odd in -127 .. 127), with a table of [c (2 j + 1)] a (c = 1 or -1) and one of [2 j + 1] b | [c n] a + [m] b, n and m the strings' values (`Ed25519StrausProof.cry`'s `strausOK`), a pass at a time: the doubling, then each digit's addition or subtraction, from the formulas' theorems and the group's algebra. ADMITS `fieldInv`, `complete`, `groupHom`, and `groupLaw` (closure and associativity for any two points: Bernstein, Birkner, Joye, Lange and Peters 2008), commutativity proved (`proofs/ed25519_straus_group.saw`) | 1 h 35 min (Linux) |
| Ed25519 strict verification (C) | `ed25519_verify_strict` at 0, 1, 2, 31, 32, 33, 63, 64, 65, 100, 111, 112, 127, 128, 129, 200, 255, 256, 300, 383, 384 and 447 bytes of message: `ed25519_verifying_key`, `ed_verify_strict_key_dom`, `ed_decode`, `ed_small_order`, `le_limbs`, `ct_lt`, `ed_encode` and the 32-byte compare (`gs_memeq`, which below 257 bytes does not call memcmp), with `ed_hram` as `ed25519_sign` proves it and `ed_double_mul_tab_vartime` as `ed25519_straus` proves it (cited) | `Ed25519Verify.cry`'s `strictL`: A and R decode and are not of small order, S below L, and the double multiplication over the key's odd multiples of -A and ED_BNAF encodes to R's bytes, which `ed25519_vstrict_rfc` proves is RFC 8032's strict check. ASSUMES memcmp (through `ed25519_codec`); `mulInt` (`proofs/ed25519_vstrict.saw`) | 11 min (Linux) |
| Ed25519 strict verification (Cryptol level) | `strictL` with ED_BNAF at the same 22 message lengths | RFC 8032's strict check (`Ed25519VerifyProof.cry`'s `verifyStrictRfc`): §6's verify, [S] B = R + [k] A' as `point_equal` compares, refusing A and R of small order ([8] P = O). From: decoding then encoding is the identity and two curve points with the same y and x's parity are one (so the C's compare of `ed_encode`'s octets with R's is the points' equality), the key's table, `ed_small_order`, RFC 8032's `point_mul` standing for its point (a chain over its 256 bits), `strausOK`, the NAFs' value, the digest mod L. The solvers' Z p variables are any integers, which opaque functions tell apart mod p: facts are carried between equal values through their normal forms. ED_BNAF's entries proved (2 j + 1) B by the solver. ADMITS `fieldInv`, `complete`, `groupHom`, `groupLaw` (`proofs/ed25519_vstrict_rfc.saw`) | 7 min (macOS) |
| Ed25519 cofactored verification (C), the full-size check | `ed_check_full_vartime` (what `ed_verify_key_dom` falls back to when `ed_halves_vartime` does not finish): the double multiplication (cited), `ed_cached`, `ed_sub_p1p1`, `ed_to_p2`, three `ed_dbl_p1p1`, `fe_to_bytes`, `fe_eq` | `Ed25519VerifyFull.cry`'s `fullL`, for any table, any R, k and s below 2^255. A piece of `ed25519_verify`'s proof only: `ed_check_halves_vartime` is not proved, nor `fullL` against RFC 8032 §5.1.7. ASSUMES memcmp; `mulInt` (`proofs/ed25519_vfull.saw`) | 6 min (macOS) |
| Ed25519 as RFC 8032 writes it (evaluation) | `Ed25519RfcCheck.cry` (`CRYPTOLPATH=.:cryptol-specs cryptol -b Ed25519RfcCheck.icry` in `specs/`) | RFC 8032 §7.1's TEST 1 to 3 and three longer vectors: public keys, signatures, the cofactored and the cofactorless verification and their refusals; §5.1.3's decoding against §6's `recover_x` | 10 s |
| P-256 field arithmetic | `p256_mul`, `p256_sqr` (with `p256_reduce`, `p256_step`, `p256_out`, `cond_sub64`, `cpu::mul_wide`, `cpu::add_carry`, `cpu::sub_borrow`), `fx_add_mod` and `fx_sub_mod` at u64[4] (the engine's `fxa`, `fxs`; negation is `fx_sub_mod` from 0), `fx_mont` and `fx_sqr` at u64[4] with P-256's flag set, `limbs_from_be`, `be_from_limbs` (32 bytes, 8 limbs), `load64`, `store64`, and `fx_pow` at e = p − 2 (`finv`) and (p + 1)/4 (point decompression's square root) | `P256Limbs.cry`'s limb forms, each proved to be its operation in Z p (`P256Proof.cry`), p = 2^256 − 2^224 + 2^192 + 2^96 − 1: for canonical inputs (below p), canonical outputs, and `p256_mul` a b R^-1 (p256_reduce: t R^-1 for t < p R), `p256_sqr` a^2 R^-1, so that on the elements limbs stand for in Montgomery form (mv f = f R^-1) they are the product and square; `fx_add_mod` and `fx_sub_mod` the sum and difference mod p (in either form), negation; from_mont and to_mont (`p256_mul` by 1 and by R^2 mod p) out of and into Montgomery form; the byte conversions the 32 bytes' big-endian value and back. `fx_pow` computes its windowed form over `p256_mul` and `p256_sqr`, whose value is x^e (`p256_pow`, below). A 64 x 64 product's integer value ADMITTED (Poly1305's `mulInt`) (`proofs/p256_field.saw`) | 1 min 45 s |
| P-256 point formulas | `fx_jdbl`, `fx_jadd` (with `fx_jadd_hr`), `fx_jadd_complete`, `fx_jmadd` (with `fx_jmadd_hr`), `fx_to_jac`, `fx_from_jac` at u64[4], over `fxm`, `fxq`, `fxa`, `fxs` (proved here over the field's proofs, `fxa` also with both operands the same), with `fx_is_zero`, `fx_select` and `ct_mask` executed | `P256Point.cry`'s limb forms; on canonical limbs, the formulas in Z p on the elements the limbs stand for (`jdblZ`, `jaddZ`, `jmaddZ`, `toJacZ`, `fromJacZ`), `fx_jadd` and `fx_jmadd` returning the other point when one is at infinity; in limbs, `fx_jadd_complete` is `fx_jdbl` when H = r1 = 0 with neither point at infinity and `fx_jadd` otherwise; and those formulas against P-256's group law (`P256Group.cry`, a = −3), division-free: for points (x z², y z³, z), the result's X3·d² = nx·Z3² and Y3·d³ = ny·Z3³, where the law's x3 = nx/d², y3 = ny/d³ (d = 2y for a doubling, x2 − x1 for a sum), and Z3 = d z⁴ for a doubling, 2(z1 z2)³(x2 − x1) for a sum (0 when x1 = x2), 2 z1³(x2 − x1) for a mixed sum. The affine law is tested equal to cryptol-specs' P-256 on random multiples of G. ASSUMES `ct_barrier_u32` returns its input; `mulInt` as above (`proofs/p256_point.saw`, which includes `p256_field.saw`) | 4 min 26 s |
| P-256 exponentiation | `fx_pow` at u64[4] with P-256's flag set, at e = p − 2 (`finv`'s inversion) and e = (p + 1)/4 (point decompression's square root), through the C proof of `p256_field.saw` (included) | `P256Pow.cry`: on canonical x, with r2 = R^2 mod p (the curve's `r2p`), canonical limbs whose value is x^e in Z p, x^e stated by e's bits as square-and-multiply (`powBits`: from 1, each bit squares and a 1 bit multiplies by x). The windowed chain is taken there a window at a time: a window on limbs is four squarings and a product in Z p (the field theorems), and for each of the 16 window values d, a^16 x^d equals the window's four bits of square-and-multiply on a (a polynomial identity in two variables, cvc5); the table's entries are x^0 .. x^15 and the accumulator before each of the 64 windows the bit chain's, by induction over the concrete exponent. No exponent laws over symbolic exponents and no new admits; `powBits` against Cryptol's `^^` is tested (`P256PowCheck.cry`), as are Fermat's x^(p−2) x = 1 and the square root, which need p prime. `mulInt` as above (`proofs/p256_pow.saw`) | 4 min 31 s |
| P-256 scalar multiplications (C) | `fx_mul_jac` (k p, constant time, signed 5-bit windows), `fx_mul_base_p256` (k G from P256_G_TABLE, constant time, signed 6-bit windows), with `ec_booth`, `ec_booth6`, `ct_cond_sub` (8 limbs, hi = 0), `fx_jinf`, `fx_select`, `fx_sel`, `fx_is_zero`, `ct_eq_u32`, `ct_is_zero_u32`, `ct_mask` proved here and the point formulas from `p256_point.saw` (included) as overrides; and `fx_mul2_jac_vartime`'s additions `fx_jadd_vartime`, `fx_jmadd_vartime`, with `fx_neg` and `comb_digit` (columns 0 .. 63, below 16) | `P256Mul.cry`'s limb forms (`mulJacL`, `mulBaseL`, `jaddVL`, `jmaddVL`, ...): each loop written out over its callees by name; `fx_mul_base_p256` for any contents of the table (the program's are `P256Table.cry`'s, written out from the source and checked entry by entry, (j + 1) 2^(6 i) G for entry 32 i + j, against cryptol-specs' P-256 by `P256TableCheck.cry`, 47 s in Cryptol). Booth's recodings are exact: the 52 signed 5-bit digits and the 43 signed 6-bit digits sum to the scalar, each digit in its range (bitwuzla). Not proved: that the limb forms are s P in the group (below). ASSUMES `ct_barrier_u32` returns its input; `mulInt` as above (`proofs/p256_mul.saw`) | 5 min 21 s (Linux) |
| P-256 scalar loops (scalars) | the multiples `fx_mul_jac`'s and `fx_mul_base_p256`'s accumulators are meant to stand for, window by window (that they do, each window adding as the group law, is not proved) | `P256Mul.cry`: before `fx_mul_jac`'s window w the multiple is A = s >> 5(w + 1) plus the bit below (each window A_w = 32 A_(w+1) + digit_w, and A_0 = s); its additions at windows 51 .. 1 would meet p = ±q only for 32 A = ±digit mod n, which (0 ≤ 32 A ≤ 2^251, \|digit\| ≤ 16) leaves 32 A = digit = 0, both at infinity, which `fx_jadd`'s selections handle; window 0 is `fx_jadd_complete`'s. `fx_mul_base_p256`'s multiple before window w is B = (s mod 2^6w) − 2^6w·bit(6w − 1), and B = ±digit·64^w mod n only for B = digit = 0, for the reduced s (`ct_cond_sub` by n leaves s mod n, below n). In 270-bit words, bitwuzla, any s (`proofs/p256_scalar.saw`) | 10 s |
| P-256's numbers | p and n prime, G on the curve, n G = inf, 2n > p + 1 + 2 sqrt p | Pratt certificates (79 primes, PARI/GP's factorizations and generators) checked by evaluation: each q - 1 the product of its listed primes, g^(q - 1) = 1 and g^((q - 1)/f) != 1 mod q for each, every factor 2 or certified before; n G by `P256Ec.cry`'s law (`proofs/p256_prime.saw`) | 8 s |
| P-256 scalar multiplications in the group | `P256Mul.cry`'s `mulJacL` (`fx_mul_jac`) and `mulBaseL` (`fx_mul_base_p256`), whose C `p256_mul` proves | `P256Ec.cry`'s [s]P and [s]G (SEC 1's law, [k]P by double-and-add): on a point P of the curve but infinity in EcPoint's projective coordinates, k's one canonical, `fx_mul_jac` returns [s]P for every 256-bit s, in projective coordinates; `fx_mul_base_p256` [s]G for every 256-bit s, for any table whose rows hold [(j + 1) 64^w]G, which P256_G_TABLE's do (checked by evaluation, `P256BaseCheck.cry`). Through: the formulas against the law by polynomial identities with u = 1/d as a variable (cvc5) and fermat, a coordinate at a time; `fx_jdbl` doubles every point, `fx_jadd` and `fx_jmadd` add every two points but equal ones, `fx_jadd_complete` every two; the windows' multiples in integers, no p = q, the table's entries. ADMITS `fermat`, `multiples`, `orderN` (`P256Ec.cry`; their numbers checked by `p256_prime`); cites `p256_point`'s theorems (`proofs/p256_smul.saw`) | 15 min |
| P-256 ECDH (C) | `ecdh_shared_into` on P-256's curve structure with a 32-byte key, a 65-byte peer key and a 32-byte out, with `ec_decode`, `ec_rhs`, `ec_scalar`, `ec_mul`, `ec_mul_at`, `fx_curve`, `fx_point`, `fx_store`, `fx_mul`, `ec_affine`, `finv`, `fx_inv`, `fx_inv_at`, `to_mont`, `from_mont`, `ec_infinity`, `ec_zero`, `ec_special`, `mont_m0i64` executed, and `fmul`, `fadd`, `ct_lt`, `ct_eq`, `ct_is_zero` (eight limbs), `load64`, `store64` (their instances), ec_mul's copy of `fx_mul_jac` proved here, `fx_mont`, `fx_pow`, `limbs_from_be`, `be_from_limbs` from `p256_mul.saw` (included) as overrides | `P256Ecdh.cry`'s `ecdhC`: the peer key decoded and checked (04, x and y below p, y^2 = x^3 - 3x + b in Montgomery form), the private key checked (1 <= k < n), `mulJacL`, the affine x by `fx_pow`'s inverse, out written only on success. ASSUMES `ct_barrier_u32`; `mulInt` (`proofs/p256_ecdh.saw`, which includes `p256_mul.saw`) | 6 min (Linux) |
| P-256 ECDH (Cryptol level) | `P256Ecdh.cry`'s `ecdhC` (the row above's), every 32-byte key and 65-byte peer key | SEC 1's ECDH primitive and SP 800-56A's ECC CDH with the peer key's partial validation and the key's range check (`ecdhSpec`, `ecdhOK`): the same verdict, the same shared secret, out untouched on refusal. ADMITS `fermat`; cites `p256_field`, `p256_point`, `p256_pow` and `p256_smul` (whose admits it rests on) (`proofs/p256_ecdh_fips.saw`) | 1 min 50 s (Linux) |
| P-256's curve structure (C) | `ec_build_p256` (the program's start makes `EC_P256` with it): the hex constants parsed (bignum's `parse` on goose's data stacks), `mont_r2` and the doublings, `ec_sub2`, `to_mont`, `fsub`, `fadd`, all executed (its inputs are constants) | the fields `P256Ecdh.cry` and `P256Ecdsa.cry` state and the ECDH and ECDSA proofs take as given: 8 limbs, 32 bytes, 256 bits, p, R² mod p, p − 2, n, R² mod n, n − 2, a = −3, b and 3b in Montgomery form, the comb's 15 points, a = −3's flag. ASSUMES `ct_barrier_u32` (`proofs/p256_curve.saw`) | 34 s |
| P-256 arithmetic mod n (Cryptol level) | `P256Ninv.cry`'s `nPow` at e = n − 2 (ninv: `fx_pow` with the special flag clear, over `mont_mul64`) and `nMulC` (nmul) | x^(n − 2) mod n (`MontExpProof.cry`'s `powMod`, by e's bits from the top) on x < n with r2 = R² mod n, and a b mod n for a, b < n: representatives as `mont_exp`'s, the table, a window, the 64 windows a window at a time (the exponent a constant), the product by 1. Cites `proofs/mont.saw`'s `montMulMod` at 4 limbs, which rests on `mulInt` (`proofs/p256_ninv.saw`) | 1 min 52 s |
| P-256 double multiplication and its NAF (C) | `ec_wnaf_vartime`, `fx_mul2_jac_vartime`'s loop, and the whole `fx_mul2_jac_vartime` (`fx_to_jac`, `fx_jdbl`, the odd multiples by `fx_jadd_vartime`, the NAF, `fx_jinf`, the loop over `fx_jdbl`, `fx_jmadd_vartime`, `fx_jadd_vartime`, `fx_neg`, `comb_digit`, `fx_is_zero`, `fx_from_jac`), with `ec_bit` proved here and the rest from `p256_mul.saw` (included) | `P256Mul2.cry`: at each position of its scan the NAF's state is `wnafL`'s (`wnafSt`), and from there the C ends with `wnafL`'s digits; after each pass of the double multiplication the accumulator is `mul2AccsG`'s, and from there the C ends with `mul2P`'s result; so `fx_mul2_jac_vartime` returns `mul2P` over q's odd multiples and u2's NAF. Each loop is cut at its head (SAW cutpoints, `scripts/cutpoint.py`) and the cut proved for each value of the loop's counter (262 positions, 258 counts), each proof using the next ones as overrides: no induction and no assumed spec; the pass from k to k + 1 matched by a rewrite with the recurrence of `mul2AccsG` (proved once, with `mul2Step` opaque). ASSUMES `ct_barrier_u32`; `mulInt` (`proofs/p256_mul2.saw`) | 6 h 36 min (Linux x86-64, 2026-12-08) |
| P-256's NAF (Cryptol level) | `P256Mul2.cry`'s `wnafSt` (`ec_wnaf_vartime`'s scan, the row above) | its digits are 0 or odd in [−15, 15], 0 from position 257, and their weighted sum is the scalar (`wnafSum`), so the double multiplication's indices into the odd multiples are in range (`wnafRange`): a position at a time, the scalar symbolic, the sums opaque with two identities of their definition instantiated. No admits (`proofs/p256_wnaf.saw`) | 61 min (Linux) |
| P-256 ECDSA verification (C) | `ecdsa_verify_digest` on P-256's curve structure (with R² mod n, n − 2 and the comb's 15 points), a 65-byte key, a 32-byte digest, a 64-byte r ‖ s: `ec_decode`, `ec_scalar`, `ec_bits2int`, `nreduce`, `ninv`, `fx_inv`, `nmul`, `mont_m0i64`, `ec_mul2_vartime` (`fx_curve`, `fx_comb_table`, `fx_point`, `fx_store`), `ec_x_is` executed; `mont_mul64` at 4 limbs, `fx_mont` and `fx_sqr` with the flag clear and `fx_pow` at n − 2 proved here; the field's operations from `p256_ecdh.saw` (included); `fx_mul2_jac_vartime` cited from `p256_mul2.saw` | `P256Ecdsa.cry`'s `verifyC`, which `p256_ecdsa_fips` proves to be FIPS 186-5's verification (the next rows), and `P256EcdsaCheck.cry` evaluates on RFC 6979's P-256 signatures and on changed ones, with cryptol-specs' ECDSA. ASSUMES `ct_barrier_u32`; `mulInt` (`proofs/p256_ecdsa.saw`) | 9 min 25 s (Linux) |
| P-256's NAF as an integer (Cryptol level) | `wnafSt`'s digits (`ec_wnaf_vartime`'s, as above) | their weighted sum is the scalar in Integer (`nafValue`), which the double multiplication's group proof uses: the scan followed again a position at a time with the sums in Integer (`sumInvI`), the sums opaque and their identities instantiated, as `p256_wnaf` does in 264-bit words (the solvers do not carry a sum of that width over to the integers). No admits (`proofs/p256_wnaf_value.saw`) | 35 min (macOS arm64) |
| P-256 ECDSA verification (Cryptol level) | `P256Ecdsa.cry`'s `verifyC` (the C's computation, the row above) | FIPS 186-5 §6.4.2's verification on a digest (`verifySpec`) for every 65-byte key, 32-byte digest and 64-byte r ‖ s: `fx_jadd_vartime` and `fx_jmadd_vartime` add every two points (their H = 0 cases too); a pass of `fx_mul2_jac_vartime`'s loop takes [S]G to [2 S + c + w d]G (the comb's column c, the NAF's digit w, Q = [d]G); the 257 passes, the odd multiples, `fx_from_jac`, so `mul2P` is [A + B d]G with A = u1 (the comb's columns) and B = u2 (`p256_wnaf_value`), and [u1]G + [u2]Q; `ec_x_is` (X = r Z, or X = (r + n) Z when r + n < p, is x mod n = r for x < p < 2n); `ec_bits2int` and `nreduce` the digest mod n; `ninv` and `nmul` mod n (`p256_ninv`'s values); the decoding and range checks (`p256_ecdh_fips`'s); the comb's 15 table entries [combV c]G, proved by evaluation in SAW. ADMITS `multiples` and `orderN` (as `p256_smul`) and **`cyclic`** (every point of the curve is [dlog Q]G, so [k]Q = [k dlog Q]G: the group has prime order n; `P256Ec.cry`); cites `p256_point`, `p256_smul`, `p256_wnaf`, `p256_wnaf_value`, `p256_ecdh_fips`, `p256_ninv` (`proofs/p256_ecdsa_fips.saw`) | 17 min 5 s (Linux; macOS arm64 12 min 51 s) |
| P-256 ECDSA's constants and vectors (evaluation) | `P256EcdsaCheck.cry` (`CRYPTOLPATH=.:cryptol-specs cryptol -b P256EcdsaCheck.icry` in `specs/`) | the comb's points are [Σ t_b 2^(64 b)] G (`P256Ec.cry`'s law); `verifyC`, `verifySpec` and cryptol-specs' ECDSA on RFC 6979 A.2.5's "sample" and "test" signatures and on refusals (a changed s, r = 0, s = n, the other digest, a key off the curve, a compressed key) | 4 min 35 s |
| P-256 ECDSA signing (C) | `ecdsa_sign_digest_into` on P-256's curve structure, a 32-byte key and digest, hash_id 256 (SHA-256: the DRBG's HMAC), a 64-byte out, gs_sp 0: `ec_scalar`, `ec_bits2int`, `nreduce`, `hash_len`, the DRBG's growable arrays on goose's data stacks 0 to 7, `ec_affine`, `finv`, `ninv`, `nmul` executed; `hmac(256, ...)` with SHA-256's compression and dispatcher proved on this bitcode at the four (dst, sp, length) the signing makes them, `fx_mul_base_p256` again with the whole frame of globals, `ec_mul_base`, `nadd` proved here; the rest from `p256_ecdsa.saw` (included). The retry loop is cut at its head (`harness/p256.cuts`) and proved by induction: the cut's specification (from the DRBG's state (K, V), the C returns true with `signFrom`'s signature from there) is assumed for the recursive call and a pass proved from it, with the pass's facts about its state (`signUnfold`, `tryOK`, `reseedOK`, cited from `p256_ecdsa_sign_fips`) as preconditions that hold of every state and are rewritten to True where the cut is applied | `P256EcdsaSign.cry`'s `signSpec` (FIPS 186-5 §6.4.1 with RFC 6979's k): for a key outside [1, n − 1] false and out untouched; otherwise, if it returns, true with `signSpec`'s r ‖ s. Partial correctness (the loop's end is not proved). Any P256_G_TABLE with `tabFacts` (P256_G_TABLE's: `P256BaseCheck.cry`). ASSUMES the CPU queries and the FMA test (as `sha256_hash`), `ct_barrier_u32`; `mulInt` (`proofs/p256_ecdsa_sign.saw`) | 9 min 32 s (Linux) |
| P-256 ECDSA signing (Cryptol level) | `P256EcdsaSignC.cry`'s steps of the C (`seedC`, `tryC`, `reseedC`) | `P256EcdsaSign.cry`'s: the seed (§3.2 b–g; int2octets of d is the key's bytes, bits2octets of h the C's h1) for every key and digest, the reseed for every state, a try for a key in [1, n − 1] and a table with `tabFacts` (accepted exactly when 1 ≤ k < n, r ≠ 0, s ≠ 0, with the spec's r ‖ s: [k]G's x through `mulBaseOK`, `orderN` and `ec_affine`, then nreduce, nmul, nadd and ninv's values mod n); and `signFrom` (`= signStep signFrom`, a `fix`) unfolded once by SAWCore's `fix_unfold`, applied once with `goal_exact` and turned into a folding rewrite. ADMITS `orderN`; cites `sha256_hash_fips`, `p256_smul`, `p256_ecdh_fips`, `p256_ecdsa_fips` (`proofs/p256_ecdsa_sign_fips.saw`) | 4 min 48 s (Linux; macOS arm64 about 6 min) |
| P-384 field arithmetic | `fx_mont` and `fx_sqr` at u64[6] with the special flag clear (P-384 has no reduction of its own: `mont_mul64`, and `mont_sqr64` with a zero u64[12]), `mont_mul64`, `mont_sqr64`, `cond_sub64` at six limbs (proved again on `build/p384.bc`), `fx_add_mod`, `fx_sub_mod` at u64[6], `limbs_from_be`, `be_from_limbs` (48 bytes, 12 limbs), `load64`, `store64`, and `fx_pow` at e = p − 2 and (p + 1)/4 | `EcLimbs.cry`'s forms (any width) with P-384's p and -1/p, each its operation in Z p (`P384Proof.cry`), p = 2^384 − 2^128 − 2^96 + 2^32 − 1, R = 2^384, as P-256's: the products through `mont`'s `montMulMod` and `montSqrMod` at six limbs (cited), the sums through `EcProof.cry`'s `fxAddI`, `fxSubI` (proved at six limbs from `mont_common.saw`'s step lemmas). `mulInt` as above (`proofs/p384_field.saw`) | 1 min 29 s |
| P-384 point formulas | `fx_jdbl`, `fx_jadd` (`fx_jadd_hr`), `fx_jadd_complete`, `fx_jmadd` (`fx_jmadd_hr`), `fx_to_jac`, `fx_from_jac` at u64[6] | as P-256's, over P-384's field (`P384Point.cry`, `P384Trace.cry`, `P384Group.cry`). ASSUMES `ct_barrier_u32` (`proofs/p384_point.saw`) | 3 min 27 s |
| P-384 exponentiation | `fx_pow` at u64[6], e = p − 2 and (p + 1)/4 (the C proof of `p384_field.saw`, included) | x^e in Z p by e's bits (`P384Pow.cry`), P-256's route at 96 windows; the steps that pass equal Z p values through the opaque products by SBV's z3 (What4's z3 gives spurious counterexamples at P-384's p) (`proofs/p384_pow.saw`) | 6 min 27 s |
| P-384's numbers | p and n prime, G on the curve, n G = inf, 2n > p + 1 + 2 sqrt p | Pocklington certificates (ten numbers for each, from SafeCurves' chains, `scripts/safecurves_certs.py`) checked by evaluation (`Pocklington.cry`: F | n − 1, F² > n, a^(n−1) = 1, gcd(a^((n−1)/q) − 1, n) = 1, each factor below 2^32 by trial division or certified before); n G by `P384Ec.cry`'s law (`proofs/p384_prime.saw`) | 21 s |
| P-384 scalar multiplications (C) | `fx_mul_jac` (77 signed 5-bit windows), `fx_mul_base_jac` (the comb: 96 columns of four bits 96 apart, the column's entry found by scanning the 16-entry table with `fx_sel`, added by `fx_jmadd`, kept by `fx_select` unless the column is 0), with `ec_booth`, `comb_digit`, `fx_jinf`, `fx_select`, `fx_sel`, `fx_is_zero`, `ct_eq_u32`, `ct_is_zero_u32`, `ct_mask` proved here; `fx_jadd_vartime`, `fx_jmadd_vartime`, `fx_neg` | `P384Mul.cry`'s limb forms (the comb for any table); Booth's 77 digits sum to s; the windows' multiples (A_w = 32 A_(w+1) + d_w) and the comb's (A_j = 2 A_(j+1) + E(col_j), E(c) = Σ bit_t(c) 2^(96 t)); no p = ±q in the additions but at infinity (the comb's for s < n): bitwuzla on 400-bit words. ASSUMES `ct_barrier_u32`; `mulInt` (`proofs/p384_mul.saw`) | 14 min 29 s (Linux) |
| P-384 scalar multiplications in the group | `P384Mul.cry`'s `mulJacL` and `mulBaseJacL` | `P384Ec.cry`'s [s]P (every 384-bit s, P on the curve but infinity) and [s]G (every s < n, for a table whose entry c is [E(c)]G, as the curve's 15 points are: `P384CombCheck.cry`, by evaluation in 20 s), in projective coordinates: P-256's layers 1 to 5 at 77 windows, and the comb a column at a time (`fx_jmadd`'s equal points ruled out by the scalars' facts, in integers per column). ADMITS P-384's `fermat`, `multiples`, `orderN`; cites `p384_point` (`proofs/p384_smul.saw`) | 21 min (Linux) |
| P-384 ECDH (C) | `ecdh_shared_into` on P-384's curve structure, a 48-byte key, a 97-byte peer key and a 48-byte out, the functions of P-256's row at u64[6], over `fmul`, `fadd`, `ct_lt`, `ct_eq`, `ct_is_zero` (twelve limbs) proved here and `fx_mul_jac`, `fx_pow` from `p384_mul.saw` (included) | `P384Ecdh.cry`'s `ecdhC`. ASSUMES `ct_barrier_u32`; `mulInt` (`proofs/p384_ecdh.saw`) | 10 min 8 s |
| P-384 ECDH (Cryptol level) | `ecdhC`, every 48-byte key and 97-byte peer key | SEC 1's ECDH primitive and SP 800-56A's ECC CDH with the key checks (`ecdhSpec`, `ecdhOK`), as P-256's. ADMITS P-384's `fermat`; cites `p384_field`, `p384_point`, `p384_pow`, `p384_smul` (`proofs/p384_ecdh_fips.saw`) | 3 min 29 s |
| P-384's curve structure (C) | `ec_build_p384`, executed whole | the fields `P384Ecdh.cry` and `P384Curve.cry` state: 12 limbs, 48 bytes, 384 bits, p, R² mod p, p − 2, n, R² mod n, n − 2, a = −3, b and 3b in Montgomery form, the comb's 15 points. ASSUMES `ct_barrier_u32` (`proofs/p384_curve.saw`) | 1 min 22 s (Linux) |
| P-384 arithmetic mod n (Cryptol level) | `P384Ninv.cry`'s `nPow` at e = n − 2 (`fx_pow` at u64[6] with the flag clear: `mont_mul64` and squarings by `mont_sqr64`) and `nMulC` | x^(n − 2) mod n on x < n with r2 = R² mod n, and a b mod n, as P-256's (96 windows; the squarings through `montSqrMod`). Cites `mont`'s `montMulMod` and `montSqrMod` at 6 limbs (`proofs/p384_ninv.saw`) | 1 min 55 s |
| P-384 double multiplication and its NAF (C) | `ec_wnaf_vartime` and `fx_mul2_jac_vartime` at u64[6], each loop cut at its head (`harness/p384.cuts`, the same blocks as P-256's) and proved a count at a time (390 positions of the scan, 386 counts of the loop) | `P384Mul2.cry`'s `wnafSt` and `mul2P`, as P-256's (`proofs/p384_mul2.saw`); the NAF's digits and value at the Cryptol level in `proofs/p384_wnaf.saw`, `proofs/p384_wnaf_value.saw` (`P384Mul2Group.cry`) | 11 h 41 min (Linux) |
| P-384 ECDSA verification (C) | `ecdsa_verify_digest` on P-384's curve structure, a 97-byte key, a 48-byte digest (SHA-384's), a 96-byte r ‖ s, as P-256's row with `fx_pow` at n − 2 (u64[6], `mont_sqr64` squarings) and `ct_cond_sub` (12 limbs) proved here, `fx_mul2_jac_vartime` cited from `p384_mul2` | `P384Ecdsa.cry`'s `verifyC`; `P384EcdsaCheck.cry` evaluates it and `verifySpec` on RFC 6979 A.2.6's P-384 / SHA-384 signatures and on refusals. ASSUMES `ct_barrier_u32`; `mulInt` (`proofs/p384_ecdsa.saw`) | 7 min 22 s |
| P-384 ECDSA verification (Cryptol level) | `verifyC` | FIPS 186-5 §6.4.2's verification (`verifySpec`) for every 97-byte key, 48-byte digest and 96-byte r ‖ s, P-256's route at 385 passes. ADMITS P-384's `cyclic`, `multiples`, `orderN`; cites `p384_point`, `p384_smul`, `p384_wnaf`, `p384_wnaf_value`, `p384_ecdh_fips`, `p384_ninv` (`proofs/p384_ecdsa_fips.saw`) | 23 min |
| P-384 ECDSA signing (C) | `ecdsa_sign_digest_into` on P-384's curve structure, a 48-byte key and digest, hash_id 384 (SHA-384: the DRBG's HMAC), a 96-byte out, gs_sp 0, as P-256's row: `hmac(384, ...)` with SHA-512's compression and dispatcher (`proofs/sha512_c_common.saw`) proved on this bitcode at the four (dst, sp, length) the signing makes them (48-byte key; 145, 48, 49 bytes), `ec_mul_base` (over `fx_mul_base_jac`, the comb, with `fx_comb_table` run) and `nadd` proved here, the rest from `p384_ecdsa.saw` (included); the retry loop cut at its head (`harness/p384.cuts`) and proved by induction as P-256's | `P384EcdsaSign.cry`'s `signSpec` (FIPS 186-5 §6.4.1 with RFC 6979's k, HMAC-SHA-384): for a key outside [1, n − 1] false and out untouched; otherwise, if it returns, true with `signSpec`'s r ‖ s. Partial correctness (the loop's end is not proved). ASSUMES the CPU queries and the FMA test (as `sha512_hash`), `ct_barrier_u32`; `mulInt` (`proofs/p384_ecdsa_sign.saw`) | 10 min 58 s (macOS arm64) |
| P-384 ECDSA signing (Cryptol level) | `P384EcdsaSignC.cry`'s steps of the C (`seedC`, `tryC`, `reseedC`) | `P384EcdsaSign.cry`'s, as P-256's row, k G by the comb (`p384_smul`'s `mulBaseJacOK`; the curve's table has `combTab`, by evaluation in SAW); `P384EcdsaCheck.cry` evaluates `signSpec` to RFC 6979 A.2.6's P-384 / SHA-384 signatures and nonces (and checks the key's public key). ADMITS `orderN`; cites `sha512_hash_fips`, `p384_smul`, `p384_ecdh_fips`, `p384_ecdsa_fips` (`proofs/p384_ecdsa_sign_fips.saw`) | 5 min 5 s (macOS arm64) |
| P-521 field arithmetic (C, limb forms) | `p521_mul` (nine rows of `mont_mul64`'s row step into 18 limbs), `p521_sqr` (`mont_sqr64`'s square: cross products, doubling, diagonal), `p521_fold` (2^521 = 1 mod p: low + high halves, the carry bit folded once more, then p taken off a result equal to p), `fx_mont`, `fx_sqr` at u64[9] with the special flag (P-521's curve's), `fx_add_mod`, `fx_sub_mod`, `cond_sub64` at u64[9], `limbs_from_be`, `be_from_limbs` (66 bytes into 18 limbs), `load64`, `store64`, `fx_pow` at u64[9] (e = p − 2, (p + 1)/4) | `P521Limbs.cry`'s, `EcLimbs.cry`'s and `P521Pow.cry`'s forms (`proofs/p521_field.saw`) | 31 s |
| P-521 field arithmetic (Cryptol level) | `p521Fold`, `p521Mul`, `p521Sqr`, `fxAdd`, `fxSub` at u64[9] with p | `p521Fold` is t mod p for t < 2^1042 (its limbs a word form by bitwuzla; the word's value t mod p through integers, yices); on canonical limbs the others are Z p's product, square, sum, difference and negation, canonical (`P521Proof.cry`: plain form, R = 1; the product by rows from `mont`'s `mulRowI`, the square its `sqrWideI`, cited). `mulInt` (`proofs/p521_proof.saw`) | 42 s |
| P-521 exponentiation | `powWin521` at e = p − 2 and (p + 1)/4 | x^e in Z p by the windows' bits (`P521Pow.cry`), `p384_pow`'s route at 131 and 130 windows (the C skips the exponents' zero windows above) (`proofs/p521_pow.saw`) | 7 min 34 s |
| P-521's numbers | p = 2^521 − 1 and n prime, G on the curve, n G = inf, 2n > p + 1 + 2 sqrt p | p by a Pocklington certificate (eight numbers, `scripts/safecurves_certs.py` from SafeCurves' chain for 2^521 − 1); n by an elliptic-curve primality certificate (`specs/Ecpp.cry`: Goldwasser–Kilian's test; 24 steps from PARI/GP's `primecert`, `scripts/ecpp_cert.py`, `specs/P521NCert.cry`), n − 1 having a large factor not factored here; the group law `P521Ec.cry`'s; all by evaluation (`specs/P521Prime.cry`, `proofs/p521_prime.saw`) | 1 min 1 s (Linux) |
| P-521 point formulas | `fx_jdbl`, `fx_jadd` (`fx_jadd_hr`), `fx_jadd_complete`, `fx_jmadd` (`fx_jmadd_hr`), `fx_to_jac`, `fx_from_jac` at u64[9], the special flag set | as P-384's, over P-521's field in plain form (`P521Point.cry`, `P521Trace.cry`, `P521Group.cry`; `P521Proof.cry`'s `mv` is `fz`, R = 1). ASSUMES `ct_barrier_u32` (`proofs/p521_point.saw`) | 1 min 55 s |
| P-521 scalar multiplications (C) | `fx_mul_jac` (105 windows), `fx_mul_base_jac` (the comb, 131 columns), `ec_booth`, `comb_digit`, `fx_jadd_vartime`, `fx_jmadd_vartime`, `fx_neg` at u64[9] | `P521Mul.cry`'s limb forms (`proofs/p521_mul.saw`); the recodings' and the multiples' facts at the scalars' level in `proofs/p521_scalar.saw` (for s < 2^524, < 2^521 or < n: bits = 521 in a 576-bit scalar) | 5 min 2 s; `p521_scalar` 28 min 28 s (Linux) |
| P-521 scalar multiplications in the group | `P521Mul.cry`'s `mulJacL` and `mulBaseJacL` | `P521Ec.cry`'s [s]P (every s below 2^521, P on the curve but infinity) and [s]G (every s < n, for a table whose entry c is [E(c)]G, as the curve's 15 points are: `P521CombCheck.cry`), P-384's route at 105 windows and 131 columns. ADMITS P-521's `fermat`, `multiples`, `orderN`; cites `p521_point` (`proofs/p521_smul.saw`) | 2 h 22 min (Linux) |
| P-521 double multiplication and its NAF (C) | `ec_wnaf_vartime` and `fx_mul2_jac_vartime` at u64[9], each loop cut at its head (`harness/p521.cuts`) and proved a count at a time (527 positions of the scan, 523 counts of the loop) | `P521Mul2.cry`'s `wnafSt` and `mul2P`, as P-384's (`proofs/p521_mul2.saw`) | 17 h 31 min (Linux) |
| P-521's NAF (Cryptol level) | `P521Mul2.cry`'s `wnafSt` | digits 0 or odd in [−15, 15], 0 from position 522; for a scalar below 2^521 their weighted sum the scalar, in 584-bit words (`proofs/p521_wnaf.saw`) and in Integer (`proofs/p521_wnaf_value.saw`, `P521Mul2Group.cry`) | 3 h 52 min (Linux); the Integer one 3 h 5 min (Linux) |
| P-521 ECDH (C) | `ecdh_shared_into` on P-521's curve structure, a 66-byte key, a 133-byte peer key and a 66-byte out | `P521Ecdh.cry`'s `ecdhC` (`proofs/p521_ecdh.saw`) | 8 min 40 s (Linux) |
| P-521 ECDH (Cryptol level) | `ecdhC`, every 66-byte key and 133-byte peer key | SEC 1's ECDH primitive and SP 800-56A's ECC CDH with the key checks (`ecdhSpec`, `ecdhOK`), as P-384's; `P521EcdhCheck.cry` evaluates both on RFC 5903 §8.3 and on refusals. ADMITS P-521's `fermat`; cites `p521_point`, `p521_proof`, `p521_pow`, `p521_smul` (`proofs/p521_ecdh_fips.saw`) | 1 min 12 s (Linux) |
| P-521's curve structure (C) | `ec_build_p521`, executed whole | the fields `P521Ecdh.cry` and `P521Curve.cry` state: 18 limbs, 66 bytes, 521 bits, p, r2p = 1, p − 2, n, R² mod n, n − 2, a = −3, b, 3b, the comb's 15 points (`P521CombCheck.cry`: [E(c)]G by evaluation, 39 s). ASSUMES `ct_barrier_u32` (`proofs/p521_curve.saw`) | 41 s |
| P-521 arithmetic mod n | `P521Ninv.cry`'s `nPow` (`fx_pow` at u64[9] over `mont_mul64`/`mont_sqr64`, e = n − 2, 131 windows) and `nMulC` | x^(n − 2) mod n and a b mod n, `p384_ninv`'s route at nine limbs, R = 2^576; `powMod`'s steps over n − 2's 52 zero bits at the top leave 1. Cites `mont` at 9 limbs (`proofs/p521_ninv.saw`) | 3 min 7 s (Linux) |
| P-521 ECDSA verification (C) | `ecdsa_verify_digest` on P-521's curve structure, a 133-byte key, a 64-byte digest and a 132-byte r ‖ s | `P521Ecdsa.cry`'s `verifyC`, as P-384's; `mont_mul64`, `mont_sqr64`, `fx_mont`, `fx_sqr` (flag clear) at nine limbs, `fx_pow` at n − 2 and `limbs_from_be` at 64 bytes proved on `build/p521.bc`; `fx_mul2_jac_vartime` cited from `p521_mul2`. `P521EcdsaCheck.cry` evaluates `verifyC` and `verifySpec` on RFC 6979 A.2.7's signatures (`proofs/p521_ecdsa.saw`) | 8 min 56 s (Linux) |
| P-521 ECDSA verification (Cryptol level) | `verifyC` | FIPS 186-5 §6.4.2's verification (`verifySpec`) for every 133-byte key, 64-byte digest and 132-byte r ‖ s, P-384's route at 522 passes. ADMITS P-521's `cyclic`, `multiples`, `orderN`; cites `p521_point`, `p521_smul`, `p521_wnaf`, `p521_wnaf_value`, `p521_ecdh_fips`, `p521_ninv` (`proofs/p521_ecdsa_fips.saw`) | 57 min 22 s (Linux) |
| P-521 ECDSA signing (the standard's side, by evaluation) | `P521EcdsaSign.cry`'s `signSpec`, `nonceSpec` | FIPS 186-5 §6.4.1 with RFC 6979's k over HMAC-SHA-512 (a candidate is the leftmost 521 bits of two HMAC blocks) makes RFC 6979 A.2.7's signatures and nonces (`P521SignCheck.cry`); the C is not proved against it yet | 48 s |
| Montgomery multiplication and squaring | `mont_mul64` (with `cond_sub64`, `cpu::mul_wide`, `cpu::add_carry`, `cpu::sub_borrow`) at 4, 6 and 9 limbs, `mont_sqr64` at 6 and 9 (P-256's, P-384's and P-521's generic field paths) | `MontLimbs.cry`'s `montMul64` and `montSqr64`, each proved (`MontProof.cry`) to be below m and a b / R mod m (`montMulMod`: r < m and r R mod m = a b mod m, R = 2^(64 n)) for m0i m_0 = -1 mod 2^64 and a or b below m (the square: a below m), and with the multiple of m named (`montMulW`, `montSqrW`): a row is its 64 x 64 steps' integer identities chained, the loop its passes', the products kept opaque; a 64 x 64 product's integer value ADMITTED (`mulInt`) (`proofs/mont.saw`, pieces in `proofs/mont_common.saw`) | 2 min |
| The same at RSA's widths | `mont_mul64` and `mont_sqr64` at 8, 16 and 32 limbs (512, 1024, 2048 bits) | as above (`proofs/mont_rsa.saw`) | 9 min |
| The same at 3072 and 4096 bits | `mont_mul64` and `mont_sqr64` at 48 and 64 limbs (`proofs/mont_rsa4k.saw`; the exponentiation at these widths is not proved) | as above | 1 h 41 min |
| Modular exponentiation | `mont_modexp64` (the kernel `mont_modexp` runs for moduli of 2N 32-bit limbs) at 8 limbs with 32- and 512-bit exponents (`proofs/mont_exp.saw`), at 16 limbs with 1024-bit and 32 limbs with 256- and 2048-bit exponents (`proofs/mont_exp_rsa.saw`), over the cited `mont_mul64` and `mont_sqr64`; `mont_modexp_public64` (RSA's public operation, branching on e's bits) at 8 and 32 limbs with e = 65537 (`proofs/mont_exp.saw`, `proofs/mont_exp_pub.saw`) | `MontExp.cry`'s `modExp64` and `modExpPub64`, proved (`MontExpProof.cry`'s `modExpI`) to be `powMod`, x^e mod m by e's bits from the top, for odd m > 1, x < m and r2 = R^2 mod m: the table holds x^k R, each window's four squarings and product are four of the specification's steps, runs of windows compose, `mont_m0i64` is -1/m mod 2^64; the public exponent a bit at a time (`modExpPubI`); `powMod` is cryptol-specs' RSAEP and RSADP on its 2048-bit test key (`proofs/rsa_spec.icry`, evaluation) | 11 min; 1 min (`mont_exp_pub`); hours (`mont_exp_rsa`) |
| Exponentiation dispatch | `mont_modexp` and `mont_modexp_public` (the functions RSA and FFDH call) at 16, 32 and 64 32-bit limbs, at the exponent lengths whose kernels are proved, on `build/mont.bc` (`proofs/mont_modexp.saw`) | they zero the kernel's buffers, run `mont_modexp64` (`mont_modexp_public64`) at N = n / 2 limbs, and return with goose's data stack as it was; the kernels' C proofs are cited | 1 min |
| R^2 mod m | `mont_r2` at 16, 32 and 64 limbs (m's top limb nonzero), with `ct_mod_double`, `ct_cond_sub`, `mont_square64` and `mont_mul64` (its C again for `build/rsa.bc`'s instances), at the data-stack indices its callers give it (`proofs/mont_r2.saw`) | `CtLimbs.cry`'s `montR2`, and that is R^2 mod m for odd m (`CtProof.cry`'s `montR2I`): 32 + a doublings mod m from 2^(32 (n - 1)), each `ct_mod_double` 2 r mod m (the limbs as one bit-vector: the shift and the borrow chain are bit-vector identities, bitwuzla; their integer values from concatenation and zero-extended sums, SBV's z3), give R 2^a mod m, which represents 2^a in Montgomery form; s Montgomery squarings (`mont_rsa.saw`'s `montMulMod`, cited) represent 2^(a 2^s) = R | 1 h (Linux) |
| Montgomery multiplication on 32-bit limbs | `mont_mul` (with `ct_cond_sub`) at 32 and 64 limbs (`proofs/mont32.saw`, pieces in `proofs/mont32_math.saw`) | `Mont32.cry`'s `montMul32`, proved to be below m and a b / R mod m, R = 2^(32 n), for m0i = -1/m mod 2^32 and a or b below m (`montMul32Mod`): each step t + a b + c exact in 64 bits, the 32 x 32 product's integer value from SBV's z3 (no admitted fact), rows chained, passes keeping the state below R + m, the loop, the subtraction | 9 min (Linux) |
| RSA public operation | `rsa_public_op` (= `rsa_public_op_vartime`) for RSA-2048 keys with e = 65537 (n odd, its top bit set; r2 cached, or none and `mont_r2`'s), with `limbs_from_be`, `ct_lt`, `r2_of`, `be_from_limbs`, the dispatcher and kernel (their C again for `build/rsa.bc`), its result on the caller's data stack (`proofs/rsa_public.saw`) | `RSAOps.cry`'s `rsaPublicC`, refusing x not below n (false, nothing written); and that is I2OSP (RSAEP ((n, e), OS2IP x), 256), RFC 8017 §5.1.1 (`rsaPublicI`, through `mont_exp_pub.saw`'s `modExpPubI` and `mont_r2.saw`'s `montR2I`, cited) | 6 min (Linux) |
| RSA PKCS #1 v1.5 verification | `rsa_verify_pkcs1_digest` (SHA-256 digest given) for RSA-2048 keys with e = 65537 and r2 cached, with `pkcs1_encode`, `digest_info`, `rsa_public_op` (proved again at the stacks verification gives it), `ct_eq_bytes` (`proofs/rsa_pkcs1.saw`) | `PKCS1.cry`'s `pkcs1VerifyC`, which is RFC 8017 §8.2.2's RSASSA-PKCS1-V1_5-VERIFY with H given, its EMSA-PKCS1-v1_5 encoding for SHA-256 written out from §9.2; `pkcs1_encode` is that encoding at 256 bytes | 6 min (Linux) |
| RSA private operation through the CRT | `rsa_crt` for RSA-2048 keys (p, q of 1024 bits, r2p and r2q cached), with `mont_reduce`, `ct_mod_add`, `ct_mod_sub`, `ct_mul`, `mont_mul` (cited from `mont32.saw`), the dispatcher and the kernel at 16 64-bit limbs with 32-limb exponents (their C proved here), `mont_m0i` (`proofs/rsa_crt.saw`) | `RSACrt.cry`'s `crtC`; that is Garner's recombination of (c mod p)^dp mod p and (c mod q)^dq mod q (`crtI`: `mont_reduce` is x mod m, `ct_mod_sub` (a - b) mod m, `ct_mul` the exact product, the sum exact), and that is c^d mod n, RFC 8017 §5.1.2's RSADP (`rsaCrtI`), for n = p q with p, q prime, dp = d mod (p - 1), dq = d mod (q - 1), qinv = 1/q mod p, c < n; ADMITTED: `fermatPow`, `crtUnique`, `powDiv` (below) | 54 min (Linux) |
| Finite-field DH | `ffdh_modexp` for a 2048-bit prime (group 14's length: any odd p with a nonzero top limb), a 32-byte exponent, a base of 1 byte (`ffdh_keygen`'s 2) or 256 (a peer's value), with `limbs_from_be`, `mont_r2` (cited), `mont_m0i`, the dispatcher and kernel at 32 64-bit limbs with an 8-limb exponent (their C proved here), `be_from_limbs` (`proofs/ffdh.saw`) | `FFDH.cry`'s `ffdhC`, and that is base^x mod p as 256 bytes (`ffdhI`, `powMod` by x's bits), for base below p | 15 min (Linux; 20 under load) |
| RSA checked private operation | `rsa_private_checked` for RSA-2048 keys with their primes (e = 65537; r2, r2p, r2q cached), with `random_below` and `rsa_blind_inverse` ASSUMED (below), the dispatcher (r^e and the check out^e), `mont_mul` (cited from `mont32.saw`), `rsa_crt` (its C proved again at the stack index the operation gives it), `ct_eq` (`proofs/rsa_private.saw`, specs in `proofs/rsa_private_defs.saw`) | `RSAPriv.cry`'s `privC`; its out is c^d mod n and its check passes (`privI`), for a valid key, c < n and the draws r in [1, n), r ri = 1 mod n: powMod is multiplicative and depends on its base mod n only (proved, a bit at a time, then for runs of bits), so the blinding cancels, given (r^e)^d = r mod n (`rsaInverse`, derived from `fermatInverse`, ADMITTED, and the CRT's `powDiv` and `crtUnique`) | 2 min (Linux) |
| RSA PKCS #1 v1.5 signing | `rsa_sign_pkcs1_digest` (SHA-256 digest given) for RSA-2048 keys as above, with `pkcs1_encode`, `limbs_from_be`, `ct_lt`, `rsa_size`, the checked private operation (proved again at its stack index), `__memmove_chk` ASSUMED (libc) (`proofs/rsa_sign.saw`) | `RSASign.cry`'s `signC`, and that is RFC 8017 §8.2.1's RSASSA-PKCS1-V1_5-SIGN with H given, I2OSP (OS2IP (EM)^d mod n, 256), with the check passing (`signI`, from `privI`, cited) | 4 min (Linux) |
| RSA PSS verification | `rsa_verify_pss_digest` (SHA-256 digest, salt 32, MGF1-SHA-256) for RSA-2048 keys with e = 65537 and r2 cached, with `mgf1`, `hash2`, `hash_bits`, `pss_hash`, SHA-256's compression and dispatcher (their C again for `build/rsa.bc`, `proofs/rsa_sha256.saw`, the CPU queries ASSUMED as in `sha256_hash.saw`), `rsa_public_op_vartime` (over `rsa_public_op`, cited from `rsa_pkcs1.saw`), `ct_eq_bytes` (`proofs/rsa_pss.saw`) | `PSS.cry`'s `pssVerifyC`, and that is RFC 8017 §8.1.2's RSASSA-PSS-VERIFY with §9.1.2's EMSA-PSS-VERIFY and §B.2.1's MGF1 over cryptol-specs' SHA-256 (`pssVerify`), from `rsaPublicI` (cited) and SHA-256 as the C computes it being cryptol-specs' at 36 and 72 bytes (proved here from `sha256_hash_fips.saw`'s compression theorems, cited) | 15 min (Linux) |
| RSA PSS signing | `rsa_sign_pss_digest_with_salt` (SHA-256 digest, the 32-byte salt given) for RSA-2048 keys with their primes, with `pss_hash`, `mgf1`, the checked private operation (proved again at its stack index) and the pieces above (`proofs/rsa_pss_sign.saw`) | `PSSSign.cry`'s `signPssC`, and that is RSASSA-PSS-SIGN (§8.1.1, §9.1.1 EMSA-PSS-ENCODE) with the check passing (`signPssI`), as above | 5 min (Linux) |
| RSA OAEP encryption | `rsa_encrypt_oaep_with_seed` (SHA-256, MGF1-SHA-256, the empty label, the seed given) at message lengths 0, 32 and 190 for RSA-2048 keys with e = 65537 and r2 cached, with `hash_bits`, `mgf1` (both directions), `rsa_public_op` (proved again at its stacks, its assertion that EM is below n never failing) (`proofs/rsa_oaep.saw`) | `OAEP.cry`'s `oaepEncryptC`, and that is RFC 8017 §7.1.1's RSAES-OAEP-ENCRYPT over cryptol-specs' SHA-256 (`oaepEncrypt`), from `rsaPublicI` (cited) and SHA-256 at 0, 36 and 227 bytes as above | 2 min (Linux) |
| RSA OAEP decryption | `rsa_decrypt_oaep` (SHA-256, MGF1-SHA-256, the empty label) for RSA-2048 keys with their primes, on a ciphertext whose private-operation result is a message's encoding EM (lengths 0, 32 and 190), with `rsa_private_raw` (over the checked private operation, proved again at its stack index), `mgf1` (both directions), `hash_bits`, `ct_eq_bytes` and the constant-time scan for 0x01 (`proofs/rsa_oaep_dec.saw`) | it returns true and the message. The message's start depends on EM: `mgf1`'s spec for the unmasking of DB (proved of its C) takes the message as a ghost value and leaves lHash, PS and 0x01 as constants, so that the scan computes a number. And for a valid key the ciphertext I2OSP (OS2IP (EM)^e mod n, 256) is such a ciphertext (`OAEPDec.cry`'s `oaepRoundTrip`, from `privI` and `rsaInverse`, cited): decryption inverts `rsa_oaep`'s encryption. What it returns for other ciphertexts (false, in constant time) is not proved | 4 min (Linux) |
| RSA-3072 and RSA-4096: the public operation, PKCS #1 v1.5 verification | `rsa_public_op` and `rsa_verify_pkcs1_digest` (SHA-256 digest) for keys of 96 and 128 32-bit limbs with e = 65537 and r2 cached, with `mont_mul64` at 48 and 64 limbs (its C again for `build/rsa.bc`), `mont_modexp_public64` and the dispatcher at those widths, `pkcs1_encode` at 384 and 512 bytes (`proofs/rsa_public4k.saw`; the kernel's value at the Cryptol level in `proofs/mont_exp_pub4k.saw`, over `mont_rsa4k.saw`'s theorems) | as RSA-2048's rows: I2OSP (RSAEP ((n, e), OS2IP x), k), refusing x not below n, and RSASSA-PKCS1-V1_5-VERIFY with H given (`PKCS1.cry`'s `pkcs1VerifyN`) | 1 h 19 min; 3 min (`mont_exp_pub4k`) (Linux) |
| Finite-field DH, full-length exponents | `ffdh_modexp` as above with a 256-byte exponent, the dispatcher at 64 limbs and the kernel at 32 64-bit limbs with a 64-limb exponent (its C again for `build/rsa.bc`) (`proofs/ffdh_full.saw`) | as above | 12 h (Linux) |
| `mulInt` | Poly1305Proof.cry's `mulInt`: a 64 x 64 product's integer value (`proofs/mul_int.saw`) | proved by SBV's z3 with `mul128` unfolded, in well under a second; the proofs that admit it can cite this file instead | 1 s |
| AES-128, AES-192, AES-256 (C) | `aes_init` (16-, 24-, 32-byte keys), `aes_encrypt_block` and `aes_decrypt_block` (10, 12, 14 rounds) on goose-crypto's bitsliced, fixsliced code: `aes_sbox_n` (Boyar and Peralta's circuit, on u64 and u32 planes), `aes_ortho`, `aes_sub_word`, `aes_bitslice`, `aes_unbitslice`, `aes_shift_rows64`, `aes_shift_rows2`, `aes_rot64`, `aes_mix64`, `aes_inv_mix64`, `aes_inv_linear64`, `aes_inv_sbox64`, `aes_ark64`, `aes_round64`, `aes_inv_round64`, `aes_encrypt4`, `aes_decrypt4` (`harness/aes.goose`, `build/aes.bc`) | `AesImpl.cry`'s forms (`keySchedule`, `encryptBlockSk`, `decryptBlockSk`), on a CPU without AES instructions: `cpu::hardware_aes()` ASSUMED false (`proofs/aes.saw`) | 2 min 42 s (macOS; Linux 5 min 31 s) |
| AES-128, AES-192, AES-256 (Cryptol level) | `keySchedule`, `encrypt4`/`decrypt4` on four blocks, `encryptBlockSk`/`decryptBlockSk` | cryptol-specs' FIPS 197 AES (`keyExpansion`, `encrypt`, `decrypt`) for every key and block: `AesProof.cry`'s `phi` reads the eight planes as four AES states; the S-box circuit is SubBytes ^ 0x63 and `aes_inv_sbox64` InvSubBytes of the state ^ 0x63, `aes_mix64` and `aes_inv_mix64` at k are (Inv)MixColumns between ShiftRows^k and its inverse (z3 on the planes); each round, on keys stored as `aes_init` stores them (shifted by ShiftRows^-u, 0x63 in every byte past round 0), is FIPS 197's round with the state kept ShiftRows^-u behind (rewriting, then z3 with the S-box uninterpreted); `aes_encrypt4` written out over its rounds is rewritten round by round into cryptol-specs' cipher written out; the key schedule's words are `keyExpansion`'s (the S-box circuit rewritten to SubWord) and its planes `fixKeys`'; no admit (`proofs/aes_fips.saw`) | 16 min 50 s (Linux) |
| AES-GCM (C) | GHASH's pieces (`bmul64`, `rev64`, `ghash_acc`, `ghash_reduce`, `ghash_mul`, `ghash_set_power`), `ghash_update` at 0, 1, 13, 16, 17, 64, 65, 128, 129 bytes, `ctr_increment`, `aes_ctr_add` and `aes_ctr_xor` with GCM's inc32 at 0 to 129 bytes, `gcm_j0` (12-byte nonce), `gcm_ghash`, `gcm_mul_h`, `gcm_finish`, `aes_gcm_init` (16- and 32-byte keys), and `aes_gcm_encrypt`, `aes_gcm_decrypt` (16-byte tag) for AES-128 and AES-256 at 11 (aad, data) lengths: (0, 0), (13, 0), (0, 1), (13, 1), (13, 16), (13, 17), (0, 64), (13, 64), (13, 65), (13, 128), (13, 129) bytes, over the AES overrides of `proofs/aes.saw` (included) | `GcmImpl.cry`'s forms (`gcmPowers`, `ghashUpdate`, `ctrXor`, `gcmEncryptC`, `gcmDecryptC`: on a tag mismatch false and the data zeroed), on a CPU without AES or carry-less multiply instructions: `cpu::hardware_aes()` and `cpu::hardware_clmul()` ASSUMED false (so `gcm_bulk`'s kernel is not called; that it returns 0 then is proved), `ct_barrier_u32` ASSUMED to return its input (`proofs/gcm.saw`) | 7 min 43 s (Linux) |
| AES-GCM (Cryptol level) | `gcmEncryptC`, `gcmDecryptC` on `aes_gcm_init`'s state, AES-128 and AES-256, at the C's 11 lengths, 12-byte nonces, 16-byte tags | SP 800-38D's GCM-AE and GCM-AD (Algorithms 4, 5) as cryptol-specs writes them (`GcmCopy.cry`, its GHASH, product and GCTR private there; the copy is proved to be cryptol-specs' at each length, GCM_AD's (ok, P) its Some P / None). GHASH (`GcmProof.cry`): `bmul64`'s integer products are carry-less products (z3, a pair of 4-bit lanes at a time); `ghash_mul` on a power's operands is SP 800-38D's product (SAW's `rme`, Reed-Muller normal forms); the four-block aggregated reduction is a sum of four products (the accumulation and reduction linear) and, against `aes_gcm_init`'s powers H, H H, (H H) H, ((H H) H) H, Horner's rule by GF(2^128)'s associativity and distributivity, both proved by `rme`, no admit; `ghash_update` at each length Horner's rule over the zero-padded blocks; AES through `aes_fips`' theorems (cited) (`proofs/gcm_fips.saw`) | 58 min 18 s (Linux) |
| AES-CTR (C and Cryptol level) | `aes_ctr` (the 16-byte counter block incremented as a 128-bit big-endian number, `aes_ctr_add` with `cpu::add_carry`'s C) over `aes_ctr_xor`, AES-128 and AES-256, at 1, 15, 16, 17, 32, 64, 65, 80, 128 and 129 bytes | `GcmImpl.cry`'s `ctrXor` (C), and that is SP 800-38A §6.5 CTR encryption, cryptol-specs' `CTR::encrypt` (it takes whole blocks: the message zero-padded to whole blocks and the result cut to its length, SP 800-38A's rule for a partial last block), AES through `aes_fips`' theorems (cited) (`proofs/aes_ctr.saw`) | 7 min 7 s (macOS arm64; Linux 20 min 20 s) |
| AES-CBC (C and Cryptol level) | `cbc_encrypt`, `cbc_decrypt` for an Aes key (`modes.goose`'s AES forms: `cbc_encrypt_impl` over `aes_encrypt_words`, a block at a time in lane 0; `cbc_decrypt_impl` over `aes_decrypt_n`, four blocks to a pass, the last pass's other lanes zero), AES-128 and AES-256, at 1 to 5 and 8 blocks | `ModesImpl.cry`'s `cbcEncC`, `cbcDecC` (C), and those are SP 800-38A §6.2 CBC encryption and decryption, cryptol-specs' `CBC::encrypt`, `CBC::decrypt`, AES through `aes_fips`' four-block theorems (cited) (`proofs/aes_cbc.saw`) | 6 min 30 s (macOS arm64; Linux 9 min 30 s) |
| AES-GCM with other nonce sizes (C and Cryptol level) | `gcm_j0`'s GHASH branch, `aes_gcm_encrypt`, `aes_gcm_decrypt` with 8- and 16-byte nonces, AES-128 and AES-256, (aad, data) (0, 0) and (13, 17), over `gcm.saw`'s overrides (included) | `GcmNonce.cry`'s forms (C), and those are SP 800-38D's GCM-AE and GCM-AD with J0 = GHASH(IV ‖ 0 ‖ [len(IV)]₆₄) (`GCM_AEH`, `GCM_ADH`), proved to be cryptol-specs' at those lengths; GHASH and AES cited from `gcm_fips` and `aes_fips` (`proofs/gcm_nonce.saw`) | 6 min 36 s (macOS arm64, `gcm` included; Linux 15 min 27 s; 12 citations) |
| AES-GCM one-shot (C) | `aes_gcm_seal` (the plaintext copied to the caller's data stack, `aes_gcm_encrypt` on it, the tag appended) and `aes_gcm_open` (the key, nonce and length checks, the ciphertext copied, `aes_gcm_decrypt`; refused, the result empty), 16- and 32-byte keys, 12-byte nonces, at `gcm.saw`'s 11 lengths | `gcmEncryptC` / `gcmDecryptC` on `aes_gcm_init`'s state (`keySchedule`, `gcmInitHp`), the result's length and the stack's top; `gcm_fips` takes those to SP 800-38D (`proofs/gcm_seal.saw`; on a refusal, where the stack's top is left and what the region holds are not stated) | 2 min 59 s (macOS arm64, `gcm` included; Linux 8 min 16 s) |

Each proof also shows that the function cannot reach the runtime's
failures (bounds, asserts) on the inputs it covers.

The proofs are about the LLVM IR that clang -O0 makes of goose's C, not
about the -O2 binary a release build ships: they trust clang's optimizer,
and goose's C generation with the patch applied. The SHA-256 proofs take
the rotation counts as 6, 11, 25, 2, 13 and 22, which both of goose-crypto's ways
of passing them (`sha256_rot()`, and `SHA256_ROT_MEM` when the counts are
read from memory) supply.

What is checked rather than proved:

- `mulInt` is admitted by the Poly1305, X25519, P-256 and Montgomery
  proofs, but is provable: SBV's z3 proves it once `mul128` is unfolded
  (`proofs/mul_int.saw`, 2026-12-08), as it relates every zero-extended
  product that cannot overflow to integers (at 32 and 1024 bits too; the
  32-bit Montgomery multiplication relies on it). Those admits can become
  citations of `proofs/mul_int.saw`; the files that admit it have not been
  changed here.
- RSA's CRT (`proofs/rsa_crt.saw`) admits three facts of number theory,
  stated in `RSACrt.cry`: `fermatPow` (for a prime p and exponents of at
  least 1 equal mod p - 1, (c mod p)^e1 = c^e2 mod p: Fermat's little
  theorem), `crtUnique` (numbers below p q equal mod p and mod q are
  equal, for qinv q = 1 mod p: the Chinese remainder theorem) and `powDiv`
  (x^e mod n, reduced mod a divisor p of n, is x^e mod p). That p and q are
  prime is a hypothesis of the theorem (`isPrime`, a predicate no proof
  evaluates); goose-crypto checks a loaded key's other facts (n = p q, the
  exponents, qinv) and refuses keys that fail a test operation.
- RSA's checked private operation (`proofs/rsa_private.saw`) admits one
  more fact, `fermatInverse` (`RSAPriv.cry`: for a prime p and exponents
  whose product is 1 mod p - 1, (x^e1)^e2 = x mod p: Fermat's little
  theorem), from which, with the CRT's `powDiv` and `crtUnique`, it
  derives RSA's (x^e)^d = x mod n; (a b)^d = a^d b^d mod n is proved. It
  ASSUMES what the blinding's draws return: `random_below` writes some r
  in [1, n) and `rsa_blind_inverse` returns true with ri below n and r ri
  = 1 mod n (the first draw invertible; it inverts through BigInt's
  modinv, which no proof covers); r and ri are ghost values the theorems
  quantify over (the C proofs take these as the two functions' assumed
  postconditions; `privI` takes them as hypotheses).
  Signing (`rsa_sign`, `rsa_pss_sign`) rests on these, and ASSUMES libc's
  `__memmove_chk` (clang's fortified memmove) copies as memmove does.
- PSS and OAEP (`rsa_pss`, `rsa_pss_sign`, `rsa_oaep`) prove SHA-256's C
  again for `build/rsa.bc`, assuming the CPU queries as
  `proofs/sha256_hash.saw` does (no SHA-256 instructions, no AVX2; the FMA
  test either way), and cite `sha256_hash_fips.saw`'s two compression
  theorems to relate it to cryptol-specs' SHA-256 at the lengths they hash.
- The Poly1305 proof admits one fact: that the 128-bit product of two
  64-bit numbers, as an integer, is the product of their integer values
  (`Poly1305Proof.cry`'s `mulInt`). It is the definition of unsigned
  multiplication at a width that holds the product; it was admitted when
  no solver seemed to relate a product of two 64-bit variables to
  integers, but SBV's z3 does once `mul128` is unfolded (above,
  `proofs/mul_int.saw`). Everything else between the limbs and the
  integers (masks, shifts, sums, products by 5 and 20, the final
  reduction) is proved, from a few shapes SBV's z3 does relate.
- The X25519 field proof admits the same fact, `mulInt`, for the 25
  products of a multiplication (15 of a squaring, 5 of fe_mul_a24), and
  nothing else: the columns, carries and reductions are proved as for
  Poly1305. Its theorems hold for the limb bounds stated in
  `X25519Proof.cry` (fe_mul, fe_sq, fe_mul_a24 below 2^54; fe_sub's
  minuend below 2^63 and subtrahend up to 2^55 - 304), and
  `proofs/x25519.saw` shows that goose-crypto's ladder stays within them
  for every input. `fe_invert` is proved to compute its addition chain in
  Z p (`X25519Proof.cry`'s `invChainZ`, squarings and products as the C
  does them), and the chain to be z^(p - 2), RFC 7748's inversion
  (`proofs/x25519_inv.saw`, no admits).
- X25519 is proved against RFC 7748 as `X25519Rfc.cry` writes it:
  cryptol-specs' `X25519` with the clamped scalar decoded as an integer,
  as RFC 7748 §5 does. cryptol-specs' `decodeScalar25519` returns it in
  Z p, so for the two clamped scalars above p (2^255 - 16 and
  2^255 - 8, 32 byte strings) its `X25519` computes with 3 and 11
  instead, and differs from RFC 7748, from Python's reference code and
  from goose-crypto: for the scalar of 32 bytes 0xff and u = 9 it gives
  a2235435...4c066f where RFC 7748 gives 847c0d2c...aa5a22. The proof
  shows goose-crypto equal to cryptol-specs' `X25519` for every other
  scalar.
- The P-256 field proof admits the same fact, `mulInt`, for the 16
  products of a multiplication's rows, the 10 of a squaring and the one of
  each reduction step (a product by the constant 2^64 - 2^32 + 1), and
  nothing else. Which code runs: goose-crypto's curves go through
  `bignum/ec.goose`'s fixed-width engine, at u64[4] for the 256-bit ones;
  `fx_mont` and `fx_sqr` there take `p256_mul` and `p256_sqr` when the
  curve's special flag is set (`ec_special`: P-256's p), and `mont_mul64`
  otherwise (brainpoolP256r1, secp256k1); arithmetic mod n (ECDSA) is
  `mont.goose`'s on every curve and is not covered. On this path the only
  C-shim functions are `src/cpu.h`'s `gslc_mul_wide`, `gslc_add_carry`
  and `gslc_sub_borrow`, which the proof executes as clang compiles them.
  `fx_pow` is proved to compute x^(p - 2) and x^((p + 1) / 4), with the
  power stated by the exponent's bits (square-and-multiply, `powBits`),
  not by Cryptol's `^^`, which SAW evaluates only for small exponents:
  `powBits` against `^^` is tested. That x^(p - 2) is x's inverse
  (Fermat) and x^((p + 1) / 4) a square root of a square need p prime,
  which no proof here establishes; both are tested (`P256PowCheck.cry`).
- P-256's point formulas are proved for points not at infinity in the
  division-free form above: where d and Z3 are nonzero it says X3/Z3^2 =
  x3 and Y3/Z3^3 = y3, the law's. An addition with x1 = x2 gives Z3 = 0,
  infinity, which is right for p = -q and wrong for p = q: goose-crypto's
  comments argue its scalar multiplications never add p to itself
  through `fx_jadd` and `fx_jmadd` (`fx_mul_jac`'s last addition is
  `fx_jadd_complete`). `p256_scalar.saw` proves that argument for the
  scalars: in `fx_mul_jac` (any 256-bit s) and `fx_mul_base_p256` (after
  its reduction by n) an addition's two multiples of the point are equal
  or opposite mod n only when both are 0, at infinity, which the
  selections handle. That this rules out p = ±q for the points needs the
  point's order to be n (`orderN`, below); the
  variable-time additions of `fx_mul2_jac_vartime` handle p = ±q by
  branching (proved in limbs). `ct_barrier_u32`, an empty inline asm
  under the constant-time masks of the selections, is ASSUMED to return
  its input.
- The scalar multiplications are proved in the group
  (`proofs/p256_smul.saw`): `fx_mul_jac`'s limb form returns [s]P for
  every 256-bit s and every point P of the curve but infinity, and
  `fx_mul_base_p256`'s [s]G for every 256-bit s, in EcPoint's projective
  coordinates, the group being `P256Ec.cry`'s: SEC 1 v2 §2.2.1's affine
  law (division as multiplication by x^(p - 2), what `finv` computes) and
  [k]P by double-and-add. The formulas' division-free laws are taken to
  the law's points by polynomial identities with the inverse u = 1/d as
  a variable (an affine coordinate scaled by Z3 is the formula's
  coordinate plus (d u - 1) times a cofactor), and window by window the
  accumulators stand for the multiples `p256_scalar.saw` names (proved
  again here in integers). Three facts are ADMITTED, by name and nothing
  else of the group: `fermat` (x x^(p - 2) = 1 for x != 0: Fermat's
  little theorem), `multiples` ([a]P + [b]P = [a + b]P for a point P of
  the curve: the group law's associativity) and `orderN` ([k]P = inf
  exactly when n divides k, for P != inf: the group has prime order n).
  The numbers under them are checked (`proofs/p256_prime.saw`, by
  evaluation): p and n are prime by Pratt certificates (79 primes, from
  PARI/GP), n G = inf, and 2n > p + 1 + 2 sqrt p, so that Hasse's bound
  leaves the group's order n once n divides it (Lagrange); what is
  admitted is the textbook theorems (Fermat's, Lagrange's, Hasse's, and
  that the chord-and-tangent law makes the curve's points a group).
  `fx_mul_base_p256` is proved for any table whose rows hold [(j + 1)
  64^w]G (`tabFacts`), and the program's table does, checked by
  evaluation in Cryptol (`P256BaseCheck.cry`, `tabFacts` on the concrete
  table: each entry canonical and [(j + 1) 64^w]G by `P256Ec.cry`'s law),
  as `P256TableCheck.cry` checks it against cryptol-specs. Tried in SAW:
  the entries' facts from their neighbours by the law, column by column
  (43 steps, about 20 s each) went through, row by row (31 sums each) did
  not finish: the solvers do not carry equalities of Z p values through
  the law's opaque functions. The group's law and [k]P are tested
  against cryptol-specs' P-256 and `fx_mul_jac`'s limb form against both
  (`P256SmulCheck.cry`). FOUND: cryptol-specs' `scmul` takes its scalar
  into Z p (`ec_mult : Z P -> ...`), so for k >= p it computes [k mod
  p]G, not [k]G ([p + 1]G is not G, its `scmul (p + 1) G` is); no ECDH or
  ECDSA scalar reaches p.
- ECDH: `ecdh_shared_into` on P-256's curve structure is proved, in C,
  to compute `P256Ecdh.cry`'s `ecdhC` (`proofs/p256_ecdh.saw`), the
  peer key's decoding and checks, the private key's, the scalar
  multiplication and the affine x out written over the proved field
  operations, `fx_mul_jac` and `fx_pow`; and `ecdhC` is proved to be
  SEC 1 v2 §3.3.1's ECDH primitive, SP 800-56A rev. 3 §5.7.1.2's ECC CDH
  (cofactor 1), on a peer key that passes SP 800-56A §5.6.2.3.4's
  partial validation (SEC 1 §2.3.4's uncompressed encoding, x and y
  below p, on the curve) with the private key in [1, n - 1]
  (`ecdhSpec`, `ecdhOK`: it succeeds exactly when the primitive does,
  with its shared secret in out, and leaves out alone otherwise), for
  every 32-byte key and 65-byte peer key (`proofs/p256_ecdh_fips.saw`).
  Through: the byte conversions as the octet strings' integers, the limb
  operations as Z p's (the field theorems, cited), the curve check on
  Montgomery limbs as the curve's equation, `mulJacOK` (cited from
  `p256_smul.saw`), and `ec_affine`'s x^(p - 2) as the inverse
  (`fermat`). Both are also evaluated on RFC 5903's P-256 exchange and
  on keys to refuse (`P256EcdhCheck.cry`). The C proof is for a 65-byte
  peer key (any other length is refused by the function's first test,
  not proved), 32-byte key and out, and the curve structure's fields as
  `ec_build_p256` makes them (stated in `P256Ecdh.cry`: P-256's
  constants, in Montgomery form where the engine keeps them, zeros past
  8 limbs; `proofs/p256_curve.saw` proves that `ec_build_p256`, which
  runs at the program's start, makes them).
- ECDSA verification's double multiplication and its NAF are proved in
  C a loop pass at a time (`proofs/p256_mul2.saw`). Whole, neither loop
  went through: `ec_wnaf_vartime` against `wnafL` did not finish in 15
  min, `fx_mul2_jac_vartime`'s loop (257 positions, each branching on
  the accumulator, the comb's column and the NAF's digit) did not finish
  simulating in 50 min. Each loop is now cut at its head: a call to an
  undefined `__cutpoint__NAME` is put into the IR there
  (`scripts/cutpoint.py`, listed in `harness/p256.cuts`, applied by
  `scripts/bitcode.sh`), which SAW's cut feature takes out again, making
  the rest of the function from the head a function of its own whose
  arguments are the function's allocas. Its specification at a given
  value of the loop's counter says the state there is the Cryptol
  form's (`wnafSt` at the position, `mul2AccsG`'s entry after k passes);
  it is proved for each value from the last down, each proof using the
  ones at the next values as overrides (the scan moves on by 1 or 5), so
  that every run of the loop is covered and nothing is assumed. With the
  counter symbolic instead, SAW's memory model fails to load the NAF's
  digit at the index 256 − t the C computes (an offset of the form c −
  x; x − c loads), and with SMT array memory the recursive call's goal,
  its arguments read back as array lookups, did not finish in 40 min. The pass's goal relates entry k + 1 of the
  accumulators to entry k by a rewrite (`mul2RecP`, the recurrence,
  proved once with `mul2Step` opaque, instantiated at each k in the
  normal form of the goal's literals); the scan's by rules for each
  position. That the NAF's digits are of the C's kind and sum to the
  scalar is proved at the Cryptol level (`proofs/p256_wnaf.saw`), a
  position at a time, the 264-bit sums kept opaque (with them open, a
  single step did not finish in 10 min) and two identities of their
  definition instantiated.
- ECDSA verification (`ecdsa_verify_digest` on P-256) is proved in C
  against `P256Ecdsa.cry`'s `verifyC` (`proofs/p256_ecdsa.saw`), and
  `verifyC` is proved equal to FIPS 186-5's `verifySpec` for every key,
  digest and signature of the proved lengths (`proofs/p256_ecdsa_fips.saw`).
  The group side avoids two-point associativity: P-256's group is cyclic
  of prime order n, so Q = [d]G for d = dlog Q (the `cyclic` admit,
  justified in `P256Ec.cry`), and [u1]G + [u2]Q is [u1 + u2 d]G, which
  `multiples` on the single point G gives. A pass of the loop is
  [S]G to [2 S + c + w d]G; after 257 passes S = A + B d (an integer
  identity, a pass at a time), A = u1 by the comb's columns and the
  scalar's bits, B = u2 by the NAF's value in Integer
  (`proofs/p256_wnaf_value.saw`). Integers of words go through
  concatenations and zero-extended sums (`catB`, `addZ`, proved by SBV's
  z3; What4's z3 and cvc5 did not finish a 256-bit sum's integer in 2
  min), and
  `fromZ` only on an addition's coordinate (What4 does not translate
  `fromZ` on a variable of `Z P`, P a type-level sum). The products mod n
  are compared as terms (`modCong`): the solver does not substitute
  equal factors in a product.
- ECDSA signing: `P256EcdsaSign.cry` states FIPS 186-5 §6.4.1's signature
  with RFC 6979 §3.2's k (HMAC-DRBG over cryptol-specs' HMAC-SHA-256), step
  h as a loop on the DRBG's state (`signFrom`, the fixpoint of one step),
  and `P256EcdsaCheck.cry` evaluates it to RFC 6979 A.2.5's P-256 / SHA-256
  signatures and nonces. `ecdsa_sign_digest_into` is proved in C against
  it (`proofs/p256_ecdsa_sign.saw`), when it returns: its retry loop
  retries without bound, so it is cut at its head and proved by
  induction (SAW's cut, the cut's specification assumed for the
  recursive call), which is partial correctness. The loop's invariant is
  the spec's own loop from the DRBG's state; the facts a pass needs about
  that state (`signFrom` unfolded once; the C's try and reseed are the
  spec's, `proofs/p256_ecdsa_sign_fips.saw`) are preconditions of the cut,
  true of every state, rewritten to True where the cut is applied (the
  state there has an HMAC for V, a pattern the cut's own state (K, V)
  does not match, so the pass keeps them as hypotheses). Two recursions
  cannot be proved equal in SAW (no induction over the tries), so the C's
  side is a step at a time and the spec's recursion is the only one.
  The DRBG's buffers are growable arrays on goose's data stacks: each
  stack a buffer of its own in the specifications, tops where the C
  keeps them (it keeps stacks 0 to 2's tops in locals during the call).
  The `hmac` dispatcher's SHA-256 is proved again on `p256.bc` (as on
  `sha256h.bc`); `fx_mul_base_p256` again with every global the specs keep
  (an override havocs a global allocation's fields it does not restate).
  `scripts/cutpoint.py` declares the placeholder with the function's
  return type (SAW takes the cut's return type from it).
- The curve structure's fields the ECDH and ECDSA proofs take (stated in
  `P256Ecdh.cry` and `P256Ecdsa.cry`) are proved to be what
  `ec_build_p256` makes (`proofs/p256_curve.saw`: its inputs are
  constants, so SAW executes the parsing and the Montgomery constants
  whole). SAW reads the comb's points back only when they are written
  one entry at a time (an array of the packed 73-byte limb structures
  written whole is not read back at the packed offsets).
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
- The SHA-512 family's and SHA-1's hashers likewise: `cpu::hardware_sha512`,
  `cpu::sha512_blocks_avx2`, `cpu::hardware_sha1` and
  `cpu::sha1_blocks_avx2` (the C shim's `gslc_sha512_blocks`,
  `gslc_sha512_avx2`, `gslc_sha1_blocks`, `gslc_sha1_avx2` under them) are
  ASSUMED to decline, and `sha_rot_counts` (the FMA test SHA-512 shares
  with SHA-256) to return a boolean, either one proved. On arm64 CPUs with
  the SHA-512 extension (Apple's M-series among them) and x86-64 CPUs with
  AVX2, the shipped code runs those kernels instead: tested, not proved.
  Every call of `sha512_blocks` in the proofs has at most three blocks
  (no update of 512 bytes or more), so the x86-64 path through
  `sha512_blocks4` (four blocks at a time) is not reached; it is not
  proved.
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
- Altogether: given SampleNTT, goose-crypto's `mlkem_key_from_seed_into`,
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
pieces of ChaCha20, SHA-256, the SHA-512 family and SHA-1, and X25519's field arithmetic. In particular:

- **The C shim.** The proofs are about goose-crypto's Goose code. On
  hardware that has them, goose-crypto runs C kernels instead: SHA-NI and
  ARMv8 SHA for SHA-256, SHA-512 and SHA-1 (and their AVX2 kernels), AVX2
  and NEON for ChaCha20, AES-NI and ARMv8 AES (from v0.9.9 also the AES
  modes whole, CTR, CBC, CFB, OFB and XTS, which `goose run` and arm64
  Linux take), PCLMULQDQ and PMULL for GHASH; on arm64 Linux the
  instructions are found at run time and reached through inline assembly.
  Those are checked by test vectors, Wycheproof and goose-crypto's tests
  that compare each kernel with the Goose path (`hw_paths`,
  `aes_mode_kernels`), not proved. (The Goose four-block paths
  `sha256_blocks4` and `sha512_blocks4`, which x86-64 takes without those,
  are proved.)
- **The rest of each proved algorithm.** ChaCha20: lengths other than those
  proved; Poly1305 and ChaCha20-Poly1305: lengths other than those proved.
  SHA-256, the SHA-512 family, SHA-1 and their
  HMACs: lengths other than those proved. ML-KEM: SampleNTT (the
  matrix), and the entropy-drawing wrappers `mlkem_keygen`, `mlkem_encaps`
  and `mlkem_decaps` (from the seed): each calls the proved functions on
  fresh bytes, and exporting them would make goose specialize the K-PKE
  functions again under new names, so the 3.5-hour K-PKE proof would have
  to be redone for three lines each.
- **SHA-3 and SHAKE at any length but ML-KEM's:** the C of absorbing,
  padding and squeezing is proved at ML-KEM's lengths only.
- **HKDF and PBKDF2 beyond the lengths proved:** HKDF with SHA-256,
  SHA-384 and SHA-512 and TLS 1.3's HKDF-Expand-Label and Derive-Secret
  are proved at TLS 1.3's and RFC 5869's lengths (above), not at all
  lengths; HKDF-Extract with no salt only with SHA-256 (with SHA-384 and
  SHA-512 not diagnosed: with the compression opaque the solver returns
  a counterexample, interpreted it does not finish; TLS 1.3 always passes
  a salt); Derive-Secret given the transcript hash (`empty_hash` and the
  running transcript are not proved); the zero-allocation paths
  `hkdf_extract_into` and `hkdf_expand_into` (over `hmac_sha256_3` and
  `hmac_sha512_3`, and `ct_zeroize`, an inline asm SAW does not execute,
  which a proof would assume; `hmac_sha512_3` itself is proved, by
  `hmac_sha512_3`); PBKDF2 with HMAC-SHA-256 and HMAC-SHA-1 is proved for
  every iteration count at the password, salt and output lengths listed,
  and if it returns (its loop by induction); PBKDF2 over SHA-512 and the
  other hashes, and HKDF over SHA-1, not proved.
- **Every other algorithm:**
  BLAKE2, HMAC over other hashes, `hmac_sha512_3` and its fixed-size
  callers (`hmac_sha384`, `hmac_sha512`) but at the lengths proved, HKDF's `_into` paths, CMAC, Poly1305; AES-GCM at lengths and
  nonce sizes other than those proved, AES's CFB, OFB and XTS, Camellia,
  AES Key Wrap and the legacy ciphers; scrypt, Argon2, bcrypt; X25519's
  convenience wrappers (`x25519_base`, `x25519_keygen`, `x25519_shared`:
  each calls the proved `x25519`),
  Ed25519's signing at message lengths other than those proved in C,
  and its verification (`ed_naf_vartime`'s loop, which SAW does not
  finish executing, the variable-time double multiplications, the
  cofactored check's lattice reduction), X448, Ed448, the NIST and brainpool curves (ECDH, ECDSA) but P-256's ECDH and ECDSA on a digest (signing's end not proved), RSA, DSA,
  ML-DSA, SLH-DSA, HPKE, NaCl. Of RSA: `random_below` and
  `rsa_blind_inverse` (assumed, above), OAEP decryption's rejections
  (what it returns for a ciphertext that is not an encryption), PKCS #1
  v1.5 encryption and decryption, PSS and OAEP with other hashes, salt
  lengths or labels,
  the hashing wrappers over the `_digest` functions, loading and
  generating keys, keys without cached r2p, r2q for the CRT or r2 for
  verification, the private operation at RSA-3072 and RSA-4096 (the CRT's
  kernel at 24 and 32 limbs with 48- and 64-limb exponents is not
  proved), other key sizes and exponents; of finite-field DH: the
  peer value's range check (`ffdh_value_ok`, BigInt), groups 15 and 16
  (48 and 64 64-bit limbs: the multiplication is proved, `mont_rsa4k`,
  but the exponentiation kernel at those widths would take several times
  the 2048-bit one's 9 hours), exponents of other lengths. The rest of the bignum arithmetic: `mont_modexp`'s
  32-bit fallback, `ct_reduce` (x wider than 2 n limbs), `mont_r2` for a
  modulus with a zero top limb, inversion.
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
