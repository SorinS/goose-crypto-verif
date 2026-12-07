# Runs the proofs.
#
#   make                  this list of targets
#   make list             the proofs: what each proves, how long it takes, whether it holds
#   make quick            the quick proofs (about 20 min)
#   make all              every proof (about 7 h; ML-KEM's K-PKE alone is 3 h 30 min)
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

QUICK := chacha20 sha256 sha256_hash sha256_hash_fips poly1305_fips keccak mlkem mlkem_cbd mlkem_rej x25519_field mont mont_exp_pub
SLOW := chacha20_aead sha3 mlkem_hash mlkem_ntt mlkem_basemul mlkem_kpke mlkem_kpke_fips mlkem_kem mlkem_kem_fips mont_rsa mont_exp mont_exp_rsa mont_exp_rsa_c
PROOFS := $(QUICK) $(SLOW)

# The harnesses whose proofs need every function kept a function: built at
# goose's -O0 as well as with --no-inline-fns.
O0_HARNESSES := chacha20h kem0 sha256h x25519 mont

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

build/%.bc: harness/%.goose scripts/bitcode.sh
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
	row() { printf '%-17s %-6s %-11s %-8s %s\n' "$$1" "$$2" "$$3" "$$(held $$1)" "$$4"; }; \
	printf '%-17s %-6s %-11s %-8s %s\n' PROOF GROUP TIME NOW WHAT; \
	row chacha20         $(call group,chacha20)         "5 s"      "ChaCha20's quarter round, double round, blocks (C) against RFC 8439"; \
	row chacha20_aead    $(call group,chacha20_aead)    "29 min"   "ChaCha20 encryption, Poly1305, ChaCha20-Poly1305 (C) against their Cryptol forms"; \
	row poly1305_fips    $(call group,poly1305_fips)    "1 min"    "Poly1305 and ChaCha20-Poly1305 encryption (Cryptol) against RFC 8439"; \
	row sha256           $(call group,sha256)           "7 s"      "SHA-256's compression (C) against FIPS 180-4"; \
	row sha256_hash      $(call group,sha256_hash)      "20 s"     "SHA-256 and HMAC-SHA-256 whole (C) against their Cryptol forms"; \
	row sha256_hash_fips $(call group,sha256_hash_fips) "35 s"     "SHA-256 and HMAC-SHA-256 (Cryptol) against cryptol-specs"; \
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
	row mont             $(call group,mont)             "2 min"    "Montgomery multiplication on 4, 6 and 9 64-bit limbs, squaring on 6 and 9 (C) against a b / R mod m, given mulInt"; \
	row mont_rsa         $(call group,mont_rsa)         "30 min"   "Montgomery multiplication and squaring on 8, 16 and 32 64-bit limbs (C) against a b / R mod m, given mulInt"; \
	row mont_exp         $(call group,mont_exp)         "11 min"   "Modular exponentiation, 512-bit modulus, 32- and 512-bit exponents, and e = 65537 (C) against x^e mod m"; \
	row mont_exp_rsa     $(call group,mont_exp_rsa)     "1 h 30 min" "Modular exponentiation at RSA-2048's widths (1024/1024, 2048/256, 2048/2048 bits) (Cryptol) against x^e mod m"; \
	row mont_exp_rsa_c   $(call group,mont_exp_rsa_c)   "hours"    "Modular exponentiation at RSA-2048's widths (C) against its Cryptol form"; \
	row mont_exp_pub     $(call group,mont_exp_pub)     "1 min"    "Public-exponent exponentiation at 2048 bits, e = 65537 (C) against x^e mod m"

status:
	@for p in $(PROOFS); do \
	    if $(MAKE) -s -q build/proofs/$$p.ok 2>/dev/null; then s=$$(cat build/proofs/$$p.ok); \
	    elif [ -f build/proofs/$$p.ok ]; then s="stale: an input changed since it was proved"; \
	    elif [ -f build/proofs/$$p.log ]; then s="failed (or running), see build/proofs/$$p.log"; \
	    else s="not run"; fi; \
	    printf '%-18s %s\n' $$p "$$s"; \
	done

clean:
	rm -rf build/proofs build/deps.mk
