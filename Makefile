# Runs the proofs.
#
#   make                  this list of targets
#   make list             the proofs: what each proves, how long it takes, whether it holds
#   make quick            the quick proofs (about 1 h)
#   make all              every proof (about 35 h; mont_exp_rsa_c alone is 9 h 30 min, Ed25519 signing 6 h in four parts, P-256's double multiplication 6 h, ML-KEM's K-PKE 3 h 30 min)
#   make poly1305_fips    one proof, by its name in proofs/ (make list names them)
#   make status           which proofs hold, failed or were not run
#   make bitcode          the bitcode, from harness/ (built as needed by the proofs)
#   make clean            forget the proofs' results (build/proofs), not the bitcode
#
# A proof is rerun only when something it reads has changed: its script, the
# scripts it includes, the specs it imports (cryptol-specs' too) and its
# bitcode (scripts/deps.sh works these out). Each run's output is in
# build/proofs/NAME.log.
#
# SAW_HOME names SAW's directory: its bin/ has saw and the solvers the
# proofs were run with, ahead of PATH. By default ../tools/saw-1.6 beside
# this repository when it is there, else saw and the solvers on PATH.
# GOOSE and LLVM are scripts/bitcode.sh's.

SAW_HOME ?= $(wildcard ../tools/saw-1.6)
ifneq ($(SAW_HOME),)
export PATH := $(abspath $(SAW_HOME))/bin:$(PATH)
endif
SAW ?= saw

QUICK := chacha20 sha256 sha256_hash sha256_hash_fips sha512 sha512_hash sha512_hash_fips sha1 sha1_hash sha1_hash_fips poly1305_fips keccak mlkem mlkem_cbd mlkem_rej x25519_field p256_field p256_point p256_pow p256_scalar p256_mul x25519_inv ed25519_point p256_prime p256_ecdh_fips mont mont_exp_pub mont_modexp mul_int ed25519_codec ed25519_codec_rfc ed25519_scalar p256_ninv p256_curve p256_ecdsa_sign_fips hmac_sha512_3 sha224_hash sha224_hash_fips sha256_blocks4 sha512_blocks4 chacha20_aead chacha20_aead_tls hkdf256 hkdf256_fips hkdf384 hkdf384_fips pbkdf2 pbkdf2_fips pbkdf2_sha1 pbkdf2_sha1_fips p384_field p384_point p384_pow p384_prime p384_curve p384_ninv p521_field aes p384_ecdsa_sign_fips p521_proof p521_pow p521_prime p521_point p521_curve p521_ecdh_fips p521_ninv
SLOW := sha512_hash_lengths sha3 mlkem_hash mlkem_ntt mlkem_basemul mlkem_kpke mlkem_kpke_fips mlkem_kem mlkem_kem_fips x25519 ed25519_mul ed25519_group p256_smul p256_ecdh mont_rsa mont_exp mont_exp_rsa mont_exp_rsa_c mont_r2 rsa_public ffdh mont32 rsa_crt rsa_pkcs1 mont_rsa4k ed25519_sign_rfc ed25519_sign_rfc2 ed25519_sign_rfc3 ed25519_sign_rfc4 ed25519_sign ed25519_verify p256_wnaf p256_mul2 p256_ecdsa p256_wnaf_value p256_ecdsa_fips rsa_private ffdh_full rsa_sign rsa_pss rsa_pss_sign rsa_oaep p256_ecdsa_sign p384_mul p384_smul p384_ecdh p384_ecdh_fips aes_fips gcm gcm_fips aes_ctr aes_cbc gcm_nonce gcm_seal p384_mul2 p384_wnaf p384_wnaf_value p384_ecdsa p384_ecdsa_fips p384_ecdsa_sign p521_mul p521_scalar p521_mul2 p521_ecdh rsa_oaep_dec mont_exp_pub4k rsa_public4k chacha20_aead ed25519_sign0 ed25519_naf ed25519_naf_value ed25519_straus ed25519_straus_skip ed25519_straus_group ed25519_vstrict ed25519_vstrict_rfc ed25519_vfull p521_smul p521_wnaf p521_wnaf_value p521_ecdsa p521_ecdsa_fips
PROOFS := $(QUICK) $(SLOW)

# The harnesses whose proofs need every function kept a function: built at
# goose's -O0 as well as with --no-inline-fns.
O0_HARNESSES := chacha20h ed25519 ed25519d kem0 p256 sha1h sha256h sha512h x25519 mont rsa hmac3h sha224h kdf kdf1 p384 p521 aes

.PHONY: help quick all list status bitcode clean $(PROOFS)

help:
	@sed -n '3,21s/^# \{0,1\}//p' Makefile

quick: $(QUICK:%=build/proofs/%.ok)

all: $(PROOFS:%=build/proofs/%.ok)

$(PROOFS): %: build/proofs/%.ok

build/proofs/%.ok:
	@mkdir -p build/proofs
	@echo "saw proofs/$*.saw"
	@start=$$(date +%s); \
	if (cd proofs && CRYPTOLPATH=../specs/cryptol-specs:../specs $(SAW) $*.saw) > build/proofs/$*.log 2>&1; then \
	    secs=$$(( $$(date +%s) - start )); \
	    admits=$$(grep -c 'WARNING: admitting' build/proofs/$*.log || true); \
	    line="proved in $$((secs / 60)) min $$((secs % 60)) s"; \
	    [ "$$admits" -gt 0 ] && line="$$line, $$admits admitted"; \
	    echo "$$line" > $@; \
	    echo "  $*: $$line"; \
	else \
	    echo "  $*: FAILED, see build/proofs/$*.log:"; \
	    tail -n 20 build/proofs/$*.log; \
	    exit 1; \
	fi

bitcode: $(patsubst harness/%.goose,build/%.bc,$(wildcard harness/*.goose))

.SECONDEXPANSION:
build/%.bc: harness/%.goose scripts/bitcode.sh $$(wildcard harness/$$*.cuts) $$(if $$(wildcard harness/$$*.cuts),scripts/cutpoint.py)
	GOOSE_FLAGS="--no-inline-fns$(if $(filter $*,$(O0_HARNESSES)), -O0)" scripts/bitcode.sh $*

build/deps.mk: scripts/deps.sh $(wildcard proofs/*.saw specs/*.cry)
	@mkdir -p build
	@scripts/deps.sh > $@

-include build/deps.mk

# One row per proof: name, group, rough time, whether it holds for the
# current files (proved: make ran it and nothing it reads has changed since;
# stale: something has; not run: make has no result for it), and what it
# proves ("C": goose-crypto's C, "Cryptol": its
# Cryptol forms against the standard).
group = $(if $(filter $(1),$(QUICK)),quick,slow)

list:
	@held() { if $(MAKE) -s -q build/proofs/$$1.ok 2>/dev/null; then echo proved; \
	          elif [ -f build/proofs/$$1.ok ]; then echo stale; else echo "not run"; fi; }; \
	row() { printf '%-19s %-6s %-11s %-8s %s\n' "$$1" "$$2" "$$3" "$$(held $$1)" "$$4"; }; \
	printf '%-19s %-6s %-11s %-8s %s\n' PROOF GROUP TIME NOW WHAT; \
	row chacha20         $(call group,chacha20)         "5 s"      "ChaCha20's quarter round, double round, blocks (C) against RFC 8439"; \
	row chacha20_aead    $(call group,chacha20_aead)    "35 s"   "ChaCha20 encryption, Poly1305, ChaCha20-Poly1305 (C) against their Cryptol forms"; \
	row chacha20_aead_tls $(call group,chacha20_aead_tls) "40 s"   "ChaCha20-Poly1305 encryption and decryption (C) at TLS's record sizes against their Cryptol forms"; \
	row poly1305_fips    $(call group,poly1305_fips)    "4 min"    "Poly1305 and ChaCha20-Poly1305 encryption and decryption (Cryptol) against RFC 8439"; \
	row sha256           $(call group,sha256)           "7 s"      "SHA-256's compression (C) against FIPS 180-4"; \
	row sha256_hash      $(call group,sha256_hash)      "35 s"     "SHA-256 and HMAC-SHA-256 whole (C) against their Cryptol forms"; \
	row sha256_hash_fips $(call group,sha256_hash_fips) "2 min"    "SHA-256 and HMAC-SHA-256 (Cryptol) against cryptol-specs"; \
	row sha224_hash      $(call group,sha224_hash)      "25 s"     "SHA-224 and HMAC-SHA-224 whole (C) against their Cryptol forms"; \
	row sha256_blocks4   $(call group,sha256_blocks4)   "1 min"    "SHA-256 four blocks at a time (C), the dispatcher and sha256 at 4 to 8 blocks, against their Cryptol forms"; \
	row sha224_hash_fips $(call group,sha224_hash_fips) "1 min"    "SHA-224 and HMAC-SHA-224 (Cryptol) against cryptol-specs"; \
	row sha512           $(call group,sha512)           "30 s"     "SHA-512's compression (C) against FIPS 180-4 (SHA-384 and SHA-512/t's too)"; \
	row sha512_hash      $(call group,sha512_hash)      "2 min"    "SHA-512, -384, -512/224, -512/256, HMAC-SHA-512/384 whole (C) against their Cryptol forms"; \
	row sha512_blocks4   $(call group,sha512_blocks4)   "2 min"    "SHA-512 four blocks at a time (C), the dispatcher and sha512 at 4 to 8 blocks, against their Cryptol forms"; \
	row sha512_hash_fips $(call group,sha512_hash_fips) "7 min"    "SHA-512, -384, -512/224, -512/256, HMAC-SHA-512/384, hmac_sha512_3's forms (Cryptol) against cryptol-specs"; \
	row hmac_sha512_3    $(call group,hmac_sha512_3)    "2 min"    "hmac_sha512_3, hmac_sha384_48, hmac_sha512_64 (C) at TLS 1.3's HKDF lengths against their Cryptol forms"; \
	row sha512_hash_lengths $(call group,sha512_hash_lengths) "29 min" "SHA-512 (Cryptol) against cryptol-specs at every length up to 511 bytes"; \
	row sha1             $(call group,sha1)             "4 s"      "SHA-1's compression (C) against FIPS 180-4"; \
	row sha1_hash        $(call group,sha1_hash)        "11 s"     "SHA-1 and HMAC-SHA-1 whole (C) against their Cryptol forms"; \
	row sha1_hash_fips   $(call group,sha1_hash_fips)   "30 s"     "SHA-1 and HMAC-SHA-1 (Cryptol) against cryptol-specs"; \
	row hkdf256          $(call group,hkdf256)          "2 min"    "HKDF-SHA256, TLS 1.3's HKDF-Expand-Label and Derive-Secret (C) against their Cryptol forms"; \
	row hkdf256_fips     $(call group,hkdf256_fips)     "2 min"    "HKDF-SHA256, HKDF-Expand-Label, Derive-Secret (Cryptol) against RFC 5869 and RFC 8446 over cryptol-specs"; \
	row hkdf384          $(call group,hkdf384)          "2 min"    "HKDF-SHA384/512, TLS 1.3's HKDF-Expand-Label and Derive-Secret with SHA-384 (C) against their Cryptol forms"; \
	row hkdf384_fips     $(call group,hkdf384_fips)     "2 min"    "HKDF-SHA384/512, HKDF-Expand-Label, Derive-Secret (Cryptol) against RFC 5869 and RFC 8446 over cryptol-specs"; \
	row pbkdf2           $(call group,pbkdf2)           "1 min"    "PBKDF2-HMAC-SHA256 (C), every iteration count (its loop by induction), against its Cryptol form"; \
	row pbkdf2_fips      $(call group,pbkdf2_fips)      "1 min"    "PBKDF2-HMAC-SHA256 (Cryptol), every iteration count, against RFC 8018 over cryptol-specs"; \
	row pbkdf2_sha1      $(call group,pbkdf2_sha1)      "1 min"    "PBKDF2-HMAC-SHA1 (C), every iteration count (its loop by induction), against its Cryptol form"; \
	row pbkdf2_sha1_fips $(call group,pbkdf2_sha1_fips) "1 min"    "PBKDF2-HMAC-SHA1 (Cryptol), every iteration count, against RFC 8018 over cryptol-specs"; \
	row keccak           $(call group,keccak)           "1 min"    "Keccak-f[1600] (C) against FIPS 202"; \
	row sha3             $(call group,sha3)             "10 min"   "ML-KEM's SHA3-256/512 and SHAKE256 (Cryptol) against cryptol-specs"; \
	row mlkem_hash       $(call group,mlkem_hash)       "14 min"   "ML-KEM's SHA3-256/512 and SHAKE256 (C) against their Cryptol forms"; \
	row mlkem            $(call group,mlkem)            "4 min"    "ML-KEM's encodings and compression (C) against FIPS 203"; \
	row mlkem_ntt        $(call group,mlkem_ntt)        "51 min"   "ML-KEM's NTT and inverse NTT (C) against FIPS 203"; \
	row mlkem_basemul    $(call group,mlkem_basemul)    "11 min"   "ML-KEM's multiplication in the NTT domain (C) against FIPS 203"; \
	row mlkem_cbd        $(call group,mlkem_cbd)        "4 min"    "ML-KEM's CBD sampling (C) against FIPS 203"; \
	row mlkem_rej        $(call group,mlkem_rej)        "1 s"      "ML-KEM's SampleNTT, a block at a time (Cryptol) against FIPS 203"; \
	row mlkem_kpke       $(call group,mlkem_kpke)       "3 h 30 min" "ML-KEM's K-PKE, k = 2, 3, 4 (C) against its Cryptol forms"; \
	row mlkem_kpke_fips  $(call group,mlkem_kpke_fips)  "31 min"   "ML-KEM's K-PKE (Cryptol) against FIPS 203"; \
	row mlkem_kem        $(call group,mlkem_kem)        "37 min"   "ML-KEM's key generation, encapsulation, decapsulation (C) against their Cryptol forms"; \
	row mlkem_kem_fips   $(call group,mlkem_kem_fips)   "10 min"   "ML-KEM (Cryptol) against FIPS 203's internal algorithms and input checks"; \
	row x25519_field     $(call group,x25519_field)     "4 min"    "X25519's field arithmetic mod 2^255 - 19 and inversion chain (C) against Z p, given mulInt"; \
	row p256_field       $(call group,p256_field)       "2 min"    "P-256's field arithmetic (Montgomery, mod p), conversions and exponentiation (C) against Z p, given mulInt"; \
	row p256_point       $(call group,p256_point)       "5 min"    "P-256's Jacobian point formulas (C) against the group law in Z p, given mulInt and ct_barrier_u32"; \
	row p256_pow         $(call group,p256_pow)         "3 min"    "P-256's fx_pow (C) is x^(p - 2) and x^((p + 1) / 4) in Z p, given mulInt"; \
	row p256_scalar      $(call group,p256_scalar)      "10 s"     "P-256's scalar loops (Cryptol): the accumulators' multiples, Booth's recoding, no p = q but where handled"; \
	row p256_mul         $(call group,p256_mul)         "6 min"    "P-256's constant-time scalar multiplications (C) against their limb forms; the recodings exact"; \
	row p256_prime       $(call group,p256_prime)       "15 s"     "P-256's p and n prime (Pratt certificates), n G = inf, Hasse's window (by evaluation)"; \
	row p256_smul        $(call group,p256_smul)        "15 min"   "P-256's fx_mul_jac and fx_mul_base_p256 (Cryptol) are [s]P and [s]G in the group, given fermat, multiples, orderN"; \
	row p256_ecdh        $(call group,p256_ecdh)        "6 min"    "P-256's ecdh_shared_into (C) against its Cryptol form, given mulInt and ct_barrier_u32"; \
	row p256_ecdh_fips   $(call group,p256_ecdh_fips)   "2 min"    "P-256 ECDH (Cryptol) against SEC 1 / SP 800-56A with the key checks, given fermat, multiples, orderN"; \
	row x25519_inv       $(call group,x25519_inv)       "11 s"     "X25519's inversion chain (Cryptol) is z^(p - 2)"; \
	row x25519           $(call group,x25519)           "7 min"    "X25519 (C) against RFC 7748 and cryptol-specs, given mulInt"; \
	row ed25519_point    $(call group,ed25519_point)    "5 min"    "Ed25519's point formulas (C): addition, mixed addition and subtraction, doubling, against RFC 8032, given mulInt"; \
	row ed25519_mul      $(call group,ed25519_mul)      "9 min"    "Ed25519's scalar multiplications ed_mul_base, ed_mul (C) against their limb forms, given mulInt and ct_barrier_u32"; \
	row ed25519_group    $(call group,ed25519_group)    "17 min"   "Ed25519's scalar multiplications (Cryptol) are [k] B and [k] p, given fieldInv, complete and groupHom"; \
	row ed25519_codec    $(call group,ed25519_codec)    "7 min"    "Ed25519's ed_encode, ed_decode, fe_pow22523 (C) against their limb forms, given mulInt and memcmp"; \
	row ed25519_codec_rfc $(call group,ed25519_codec_rfc) "1 min"   "Ed25519's encoding and decoding (Cryptol) against RFC 8032 §5.1.2-5.1.3, refusals included"; \
	row ed25519_scalar   $(call group,ed25519_scalar)   "5 min"    "Ed25519's scalars mod L: sc_mont_mul, sc_add, ed_reduce, ed_muladd, the check S < L (C), mod L, given mulInt"; \
	row ed25519_sign     $(call group,ed25519_sign)     "22 min"   "Ed25519's ed25519_public and ed25519_sign (C) against their Cryptol forms, at 21 message lengths, given mulInt, ct_barrier_u32 and the CPU queries"; \
	row ed25519_sign_rfc $(call group,ed25519_sign_rfc) "1 h 25 min" "Ed25519's public key and signing (Cryptol) against RFC 8032 §5.1.5-5.1.6, messages of 0 to 111 bytes"; \
	row ed25519_sign_rfc2 $(call group,ed25519_sign_rfc2) "1 h 25 min" "The same, messages of 112 to 223 bytes"; \
	row ed25519_sign_rfc3 $(call group,ed25519_sign_rfc3) "1 h 25 min" "The same, messages of 224 to 335 bytes"; \
	row ed25519_sign_rfc4 $(call group,ed25519_sign_rfc4) "1 h 25 min" "The same, messages of 336 to 447 bytes"; \
	row ed25519_verify   $(call group,ed25519_verify)   "8 min"    "Ed25519's ed25519_public_key (C) against its form, and ed25519_verify's refusals (C), RFC 8032 §5.1.7's, given mulInt and memcmp"; \
	row ed25519_sign0    $(call group,ed25519_sign0)    "13 min"     "Ed25519's ed25519_sign (C) with the empty message, as ed25519_sign at the others"; \
	row ed25519_straus_skip $(call group,ed25519_straus_skip) "1 h 55 min"  "Ed25519's ed_double_mul_tab_vartime (C): its skip of the leading zero digits and the whole function, from ed25519_straus's main loop (cited), given mulInt"; \
	row ed25519_straus_group $(call group,ed25519_straus_group) "1 h 35 min" "Ed25519's double multiplication (Cryptol) stands for [c n] a + [m] b, given fieldInv, complete, groupHom and groupLaw"; \
	row ed25519_naf      $(call group,ed25519_naf)      "49 min"   "Ed25519's ed_naf_vartime (C), widths 5 and 8, against its scan's states, its loop a position at a time"; \
	row ed25519_naf_value $(call group,ed25519_naf_value) "3 h 20 min"      "Ed25519's NAF digits (Cryptol): in range, and their value is the scalar"; \
	row ed25519_straus   $(call group,ed25519_straus)   "5 h 40 min"     "Ed25519's ed_double_mul_tab_vartime (C): its main loop against its Straus form, a pass at a time, given mulInt"; \
	row ed25519_vfull    $(call group,ed25519_vfull)    "9 min"    "Ed25519's ed_check_full_vartime (C), the cofactored verification's full-size check, against its Cryptol form, given mulInt, memcmp and the double multiplication as proved"; \
	row ed25519_vstrict_rfc $(call group,ed25519_vstrict_rfc) "7 min" "Ed25519's strict verification (Cryptol): strictL with ED_BNAF is RFC 8032's strict check at 22 message lengths, given fieldInv, complete, groupHom, groupLaw"; \
	row ed25519_vstrict  $(call group,ed25519_vstrict)  "11 min"        "Ed25519's ed25519_verify_strict (C) against strictL at 22 message lengths, given mulInt, memcmp, ed_hram and the double multiplication as proved"; \
	row mont             $(call group,mont)             "2 min"    "Montgomery multiplication on 4, 6 and 9 64-bit limbs, squaring on 6 and 9 (C) against a b / R mod m, given mulInt"; \
	row mont_rsa         $(call group,mont_rsa)         "30 min"   "Montgomery multiplication and squaring on 8, 16 and 32 64-bit limbs (C) against a b / R mod m, given mulInt"; \
	row mont_exp         $(call group,mont_exp)         "11 min"   "Modular exponentiation, 512-bit modulus, 32- and 512-bit exponents, and e = 65537 (C) against x^e mod m"; \
	row mont_exp_rsa     $(call group,mont_exp_rsa)     "1 h 30 min" "Modular exponentiation at RSA-2048's widths (1024/1024, 2048/256, 2048/2048 bits) (Cryptol) against x^e mod m"; \
	row mont_exp_rsa_c   $(call group,mont_exp_rsa_c)   "hours"    "Modular exponentiation at RSA-2048's widths (C) against its Cryptol form"; \
	row mont_exp_pub     $(call group,mont_exp_pub)     "1 min"    "Public-exponent exponentiation at 2048 bits, e = 65537 (C) against x^e mod m"; \
	row mont_modexp      $(call group,mont_modexp)      "1 min"    "The exponentiation dispatchers mont_modexp, mont_modexp_public (C) run the proved 64-bit kernels"; \
	row mont_r2          $(call group,mont_r2)          "1 h"      "R^2 mod m at 512, 1024 and 2048 bits (C) against its Cryptol form, and that form (Cryptol) is R^2 mod m"; \
	row rsa_public       $(call group,rsa_public)       "15 min"   "RSA-2048's raw public operation, e = 65537 (C), against I2OSP(RSAEP(OS2IP x)) with its range check"; \
	row ffdh             $(call group,ffdh)             "15 min"   "FFDH's base^x mod p on bytes, 2048-bit p, 256-bit x (C), against x's power mod p"; \
	row mont32           $(call group,mont32)           "9 min"    "Montgomery multiplication on 32-bit limbs at 32 and 64 limbs (C) against a b / R mod m, no admit"; \
	row rsa_crt          $(call group,rsa_crt)          "1 h"      "RSA-2048's private operation through the CRT (C) against c^d mod n, given fermatPow, crtUnique, powDiv"; \
	row rsa_pkcs1        $(call group,rsa_pkcs1)        "10 min"   "RSA-2048 PKCS #1 v1.5 verification over a SHA-256 digest (C) against RFC 8017's RSASSA-PKCS1-V1_5-VERIFY"; \
	row mul_int          $(call group,mul_int)          "1 s"      "mulInt, the integer value of a 64 x 64 product (the proofs that admit it can cite this)"; \
	row rsa_oaep_dec     $(call group,rsa_oaep_dec)     "4 min"    "RSA-2048 OAEP decryption, SHA-256, empty label, messages of 0, 32, 190 bytes (C): an encryption gives back the message"; \
	row mont_exp_pub4k   $(call group,mont_exp_pub4k)   "3 min"    "mont_modexp_public64 at 48 and 64 limbs, e = 65537 (Cryptol level) against x^e mod m"; \
	row rsa_public4k     $(call group,rsa_public4k)     "80 min"   "RSA-3072/4096 public operation, e = 65537, r2 cached, and PKCS #1 v1.5 verification (C) against RSAEP and RSASSA-PKCS1-V1_5-VERIFY"; \
	row mont_rsa4k       $(call group,mont_rsa4k)       "1 h 40 min" "Montgomery multiplication and squaring on 48 and 64 64-bit limbs (C) against a b / R mod m, given mulInt"; \
	row p256_curve       $(call group,p256_curve)       "35 s"     "P-256's ec_build_p256 (C) makes the curve structure the ECDH and ECDSA proofs take, given ct_barrier_u32"; \
	row p256_ninv        $(call group,p256_ninv)        "2 min"    "P-256's arithmetic mod n for ECDSA (Cryptol): fx_pow at n - 2 is x^(n - 2) mod n, nmul a b mod n"; \
	row p256_wnaf        $(call group,p256_wnaf)        "1 h"         "P-256's width-5 NAF (Cryptol): digits 0 or odd in [-15, 15], summing to the scalar"; \
	row p256_mul2        $(call group,p256_mul2)        "6 h 40 min"  "P-256's ec_wnaf_vartime and fx_mul2_jac_vartime (C), a loop pass at a time, against their Cryptol forms"; \
	row p256_ecdsa       $(call group,p256_ecdsa)       "9 min"    "P-256's ecdsa_verify_digest (C) against its Cryptol form, given mulInt and ct_barrier_u32"; \
	row p256_wnaf_value  $(call group,p256_wnaf_value)  "35 min"     "P-256's width-5 NAF (Cryptol): the digits weighted are the scalar, in Integer"; \
	row p256_ecdsa_fips  $(call group,p256_ecdsa_fips)  "13 min"      "P-256 ECDSA verification (Cryptol) against FIPS 186-5, given multiples, orderN and cyclic (the group cyclic of order n)"; \
	row rsa_private      $(call group,rsa_private)      "2 min"    "RSA-2048's checked private operation with blinding (C) against c^d mod n and its check, given the draws and fermatInverse"; \
	row ffdh_full        $(call group,ffdh_full)        "12 h"     "FFDH's base^x mod p on bytes, 2048-bit p, 2048-bit x (C), against x's power mod p"; \
	row rsa_sign         $(call group,rsa_sign)         "4 min"    "RSA-2048 PKCS #1 v1.5 signing over a SHA-256 digest (C) against RSASSA-PKCS1-V1_5-SIGN, given the draws"; \
	row rsa_pss          $(call group,rsa_pss)          "15 min"   "RSA-2048 PSS verification, SHA-256, salt 32 (C) against RSASSA-PSS-VERIFY with MGF1 over cryptol-specs' SHA-256"; \
	row rsa_pss_sign     $(call group,rsa_pss_sign)     "5 min"    "RSA-2048 PSS signing, SHA-256, salt given (C) against RSASSA-PSS-SIGN with MGF1 over cryptol-specs' SHA-256, given the draws"; \
	row rsa_oaep         $(call group,rsa_oaep)         "2 min"    "RSA-2048 OAEP encryption, SHA-256, empty label, seed given, messages of 0, 32, 190 bytes (C) against RSAES-OAEP-ENCRYPT"; \
	row p256_ecdsa_sign  $(call group,p256_ecdsa_sign)  "10 min"      "P-256's ecdsa_sign_digest_into (C) against FIPS 186-5 signing with RFC 6979's k, when it returns (the retry loop by induction), given mulInt, ct_barrier_u32, the CPU queries"; \
	row p256_ecdsa_sign_fips $(call group,p256_ecdsa_sign_fips) "5 min" "P-256 ECDSA signing's steps (Cryptol): the C's seed, try and reseed are FIPS 186-5 with RFC 6979's, given orderN"; \
	row p384_field       $(call group,p384_field)       "2 min"    "P-384's field arithmetic (mont_mul64, mont_sqr64 at six limbs, mod p), conversions and exponentiation (C) against Z p, given mulInt"; \
	row p384_point       $(call group,p384_point)       "4 min"    "P-384's Jacobian point formulas (C) against the group law in Z p, given mulInt and ct_barrier_u32"; \
	row p384_pow         $(call group,p384_pow)         "8 min"    "P-384's fx_pow (C) is x^(p - 2) and x^((p + 1) / 4) in Z p, given mulInt"; \
	row p384_mul2        $(call group,p384_mul2)        "11 h 40 min"  "P-384's ec_wnaf_vartime and fx_mul2_jac_vartime (C), a loop pass at a time, against their Cryptol forms"; \
	row p384_wnaf        $(call group,p384_wnaf)        "2 h 30 min"   "P-384's width-5 NAF (Cryptol): digits 0 or odd in [-15, 15], summing to the scalar"; \
	row p384_wnaf_value  $(call group,p384_wnaf_value)  "2 h"      "P-384's width-5 NAF (Cryptol): the digits weighted are the scalar, in Integer"; \
	row p384_ecdsa       $(call group,p384_ecdsa)       "7 min"    "P-384's ecdsa_verify_digest (C) against its Cryptol form, given mulInt and ct_barrier_u32"; \
	row p384_ecdsa_fips  $(call group,p384_ecdsa_fips)  "23 min"   "P-384 ECDSA verification (Cryptol) against FIPS 186-5, given multiples, orderN and cyclic"; \
	row p384_ecdsa_sign  $(call group,p384_ecdsa_sign)  "11 min"   "P-384's ecdsa_sign_digest_into (C) against FIPS 186-5 signing with RFC 6979's k (HMAC-SHA-384), when it returns (the retry loop by induction), given mulInt, ct_barrier_u32, the CPU queries"; \
	row p384_ecdsa_sign_fips $(call group,p384_ecdsa_sign_fips) "5 min" "P-384 ECDSA signing's steps (Cryptol): the C's seed, try and reseed are FIPS 186-5 with RFC 6979's (HMAC-SHA-384), given orderN"; \
	row p384_curve       $(call group,p384_curve)       "1 min"     "P-384's ec_build_p384 (C) makes the curve structure the ECDH proofs take, given ct_barrier_u32"; \
	row p384_ninv        $(call group,p384_ninv)        "2 min"     "P-384's arithmetic mod n for ECDSA (Cryptol): fx_pow at n - 2 is x^(n - 2) mod n, nmul a b mod n"; \
	row p521_field       $(call group,p521_field)       "30 s"     "P-521's field arithmetic (p521_mul, p521_sqr, p521_fold, fx_add_mod, fx_sub_mod at u64[9]), conversions, fx_pow (C) against their limb forms"; \
	row p521_proof       $(call group,p521_proof)       "1 min"    "P-521's field forms (Cryptol): p521_fold is t mod p (t < 2^1042), p521_mul, p521_sqr, fx_add_mod, fx_sub_mod at u64[9] the field's operations in Z p, given mulInt"; \
	row p521_pow         $(call group,p521_pow)         "8 min"    "P-521's fx_pow (Cryptol) is x^(p - 2) and x^((p + 1) / 4) in Z p, given mulInt"; \
	row p521_point       $(call group,p521_point)       "2 min"    "P-521's Jacobian point formulas (C) against the group law in Z p, given mulInt and ct_barrier_u32"; \
	row p521_mul         $(call group,p521_mul)         "5 min"    "P-521's scalar multiplications fx_mul_jac, fx_mul_base_jac (the comb) and the vartime additions (C) against their limb forms"; \
	row p521_scalar      $(call group,p521_scalar)      "28 min"   "P-521's scalar loops (Cryptol): Booth's recoding exact, the windows' and the comb's multiples, no p = q but where handled"; \
	row p521_mul2        $(call group,p521_mul2)        "17 h 30 min""P-521's ec_wnaf_vartime and fx_mul2_jac_vartime (C), a loop pass at a time, against their Cryptol forms"; \
	row p521_smul        $(call group,p521_smul)        "2 h 22 min" "P-521's fx_mul_jac and fx_mul_base_jac (Cryptol) are [s]P (s < 2^521) and [s]G (s < n) in the group, given fermat, multiples, orderN"; \
	row p521_wnaf        $(call group,p521_wnaf)        "4 h"     "P-521's NAF (Cryptol): digits 0 or odd in [-15, 15], and for a scalar below 2^521 their weighted sum the scalar"; \
	row p521_wnaf_value  $(call group,p521_wnaf_value)  "3 h"     "P-521's NAF (Cryptol): the digits weighted are the scalar, in Integer, for a scalar below 2^521"; \
	row p521_ecdh        $(call group,p521_ecdh)        "9 min"    "P-521's ecdh_shared_into (C) against its Cryptol form, given mulInt and ct_barrier_u32"; \
	row p521_ecdh_fips   $(call group,p521_ecdh_fips)   "1 min"   "P-521 ECDH (Cryptol) against SEC 1 / SP 800-56A with the key checks, given fermat, multiples, orderN"; \
	row p521_ninv        $(call group,p521_ninv)        "3 min"   "P-521 mod n (Cryptol): fx_pow at n - 2 (flag clear, 131 windows) is x^(n - 2) mod n, nmul is a b mod n, given mulInt"; \
	row p521_ecdsa       $(call group,p521_ecdsa)       "9 min"   "P-521's ecdsa_verify_digest (C) against its Cryptol form, fx_mul2_jac_vartime cited from p521_mul2, given mulInt and ct_barrier_u32"; \
	row p521_ecdsa_fips  $(call group,p521_ecdsa_fips)  "57 min"  "P-521 ECDSA verification (Cryptol) against FIPS 186-5, given cyclic, multiples, orderN (and fermat, mulInt through citations)"; \
	row p521_curve       $(call group,p521_curve)       "1 min"    "P-521's ec_build_p521 (C) makes the curve structure the ECDH proof takes, given ct_barrier_u32"; \
	row p521_prime       $(call group,p521_prime)       "1 min"    "P-521's p prime (a Pocklington certificate) and n prime (an elliptic-curve primality certificate), G on the curve, n G = inf, Hasse's window (by evaluation)"; \
	row p384_prime       $(call group,p384_prime)       "25 s"     "P-384's p and n prime (Pocklington certificates), n G = inf, Hasse's window (by evaluation)"; \
	row p384_mul         $(call group,p384_mul)         "15 min"     "P-384's scalar multiplications fx_mul_jac, fx_mul_base_jac (the comb) and the vartime additions (C) against their limb forms; the recodings exact"; \
	row p384_smul        $(call group,p384_smul)        "21 min"     "P-384's fx_mul_jac and fx_mul_base_jac (Cryptol) are [s]P and [s]G in the group, given fermat, multiples, orderN"; \
	row p384_ecdh        $(call group,p384_ecdh)        "10 min"     "P-384's ecdh_shared_into (C) against its Cryptol form, given mulInt and ct_barrier_u32"; \
	row p384_ecdh_fips   $(call group,p384_ecdh_fips)   "6 min"     "P-384 ECDH (Cryptol) against SEC 1 / SP 800-56A with the key checks, given fermat, multiples, orderN"; \
	row aes              $(call group,aes)              "3 min"    "AES-128/192/256's key schedule, block encryption and decryption (C, the bitsliced code) against their Cryptol forms, given the CPU query"; \
	row aes_fips         $(call group,aes_fips)         "17 min"   "AES-128/192/256's key schedule, encryption and decryption (Cryptol, the bitsliced and fixsliced forms) against FIPS 197 (cryptol-specs)"; \
	row gcm              $(call group,gcm)              "6 min"    "AES-GCM's GHASH, CTR, set-up, encryption and decryption (C) against their Cryptol forms, AES-128/256, TLS record lengths"; \
	row gcm_fips         $(call group,gcm_fips)         "1 h"      "AES-GCM (Cryptol) against SP 800-38D's GCM-AE and GCM-AD (cryptol-specs), AES-128/256, 12-byte nonces, 16-byte tags"; \
	row aes_ctr          $(call group,aes_ctr)          "7 min"    "AES-CTR (C, and Cryptol against SP 800-38A's CTR, cryptol-specs), AES-128/256, 1 to 129 bytes"; \
	row aes_cbc          $(call group,aes_cbc)          "7 min"    "AES-CBC encryption and decryption (C, and Cryptol against SP 800-38A's CBC, cryptol-specs), AES-128/256, 1 to 5 and 8 blocks"; \
	row gcm_nonce        $(call group,gcm_nonce)        "7 min"    "AES-GCM with 8- and 16-byte nonces (C, and Cryptol against SP 800-38D's GCM-AE/AD, cryptol-specs)"; \
	row gcm_seal         $(call group,gcm_seal)         "3 min"    "AES-GCM's one-shot aes_gcm_seal and aes_gcm_open (C) against gcm_encrypt's and gcm_decrypt's forms on gcm_init's state"

status:
	@for p in $(PROOFS); do \
	    if $(MAKE) -s -q build/proofs/$$p.ok 2>/dev/null; then s=$$(cat build/proofs/$$p.ok); \
	    elif [ -f build/proofs/$$p.ok ]; then s="stale: an input changed since it was proved"; \
	    elif [ -f build/proofs/$$p.log ]; then s="failed (or running), see build/proofs/$$p.log"; \
	    else s="not run"; fi; \
	    printf '%-20s %s\n' $$p "$$s"; \
	done

clean:
	rm -rf build/proofs build/deps.mk
