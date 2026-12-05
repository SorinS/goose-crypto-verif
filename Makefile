# Runs the proofs.
#
#   make                  the quick proofs (about 10 min)
#   make all              every proof (about 7 h; ML-KEM's K-PKE alone is 3 h 30 min)
#   make poly1305_fips    one proof, by its name in proofs/
#   make status           which proofs hold for the current files
#
# A proof is rerun only when something it reads has changed: its script, the
# scripts it includes, the specs it imports (cryptol-specs' too) and its
# bitcode (scripts/deps.sh works these out). Each run's output is in
# build/proofs/NAME.log.
#
# SAW_HOME names SAW's directory when saw is not on PATH (its bin/ has the
# solvers too); GOOSE and LLVM are scripts/bitcode.sh's.

SAW_HOME ?=
ifneq ($(SAW_HOME),)
export PATH := $(SAW_HOME)/bin:$(PATH)
endif
SAW ?= saw

QUICK := chacha20 sha256 sha256_hash sha256_hash_fips poly1305_fips keccak mlkem mlkem_cbd mlkem_rej
SLOW := chacha20_aead sha3 mlkem_hash mlkem_ntt mlkem_basemul mlkem_kpke mlkem_kpke_fips mlkem_kem mlkem_kem_fips
PROOFS := $(QUICK) $(SLOW)

# The harnesses whose proofs need every function kept a function: built at
# goose's -O0 as well as with --no-inline-fns.
O0_HARNESSES := chacha20h kem0 sha256h

.PHONY: quick all status bitcode clean help $(PROOFS)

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

help:
	@sed -n '2,15s/^# \{0,1\}//p' Makefile
