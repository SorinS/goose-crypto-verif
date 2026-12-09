#!/bin/sh
# Make rules for each proof's inputs: its SAW script, the scripts it
# includes, the specs it imports (and theirs, transitively, cryptol-specs'
# too) and the bitcode it loads. The Makefile includes the output, so that a
# proof is rerun only when something it reads has changed.
#
#   scripts/deps.sh > build/deps.mk
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"

# A Cryptol module name (A::B::c) as a file under specs/, or nothing.
module_file() {
    mpath=$(printf '%s' "$1" | sed 's|::|/|g')
    for cand in "specs/$mpath.cry" "specs/cryptol-specs/$mpath.cry"; do
        [ -f "$cand" ] && { printf '%s\n' "$cand"; return 0; }
    done
    return 0
}

# Every file a SAW script reads, one per line.
inputs() {
    todo=$1
    seen=
    while [ -n "$todo" ]; do
        set -- $todo
        f=$1; shift; todo=$*
        case " $seen " in *" $f "*) continue ;; esac
        seen="$seen $f"
        printf '%s\n' "$f"
        case $f in
        *.saw)
            for i in $(sed -n 's/^include "\([^"]*\)".*/\1/p' "$f"); do todo="$todo proofs/$i"; done
            for i in $(sed -n 's/^import "\.\.\/specs\/\([^"]*\)".*/\1/p' "$f"); do todo="$todo specs/$i"; done
            for i in $(sed -n 's/^import "\([A-Z][^"]*\)".*/\1/p' "$f"); do todo="$todo specs/cryptol-specs/$i"; done
            for i in $(sed -n 's/.*llvm_load_module "\.\.\/build\/\([^"]*\)".*/\1/p' "$f"); do printf 'build/%s\n' "$i"; done
            ;;
        *.cry)
            # Imports, and the modules instantiations name (module X = Y,
            # submodule K = Y), which may be on the next line.
            for m in $(sed -n 's/^import  *\([A-Za-z0-9_:]*\).*/\1/p' "$f"; sed -n 's/^module .*= *\([A-Za-z0-9_:]*\).*/\1/p' "$f"; grep -oE '[A-Z][A-Za-z0-9_]*(::[A-Za-z0-9_]+)+' "$f" || true); do
                g=$(module_file "$m")
                [ -n "$g" ] && todo="$todo $g"
            done
            ;;
        esac
    done
}

for p in proofs/*.saw; do
    name=$(basename "$p" .saw)
    printf 'build/proofs/%s.ok:' "$name"
    inputs "$p" | sort -u | tr '\n' ' '
    printf '\n'
done
