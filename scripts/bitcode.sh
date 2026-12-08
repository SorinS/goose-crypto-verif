#!/bin/sh
# harness/NAME.goose -> build/NAME.bc, the LLVM bitcode SAW verifies.
#
#   scripts/bitcode.sh sha256
#
# 1. goose --standalone writes the program's C with the runtime in it, and
#    --header the exported functions' prototypes (build/NAME.h).
# 2. clang -O0 -g: SAW is tested with LLVM up to 20, and -O0 keeps the
#    code as the C has it; -g lets the proofs name struct fields.
# 3. The llvm.assume calls with operand bundles ("align", from
#    aligned_alloc in the runtime's allocator) are dropped: SAW's bitcode
#    parser has no operand bundles. Dropping an assumption can only make a
#    proof harder, never let a wrong one through.
# 4. If harness/NAME.cuts exists, a SAW cutpoint is put at the head of each
#    loop it lists (scripts/cutpoint.py): a call to an undefined function
#    __cutpoint__CUT, which SAW takes out again, cutting the function there
#    so that a proof can take the loop a pass at a time.
#
# GOOSE names the compiler: by default goose-verif.git's bin/goose beside
# this repository (goose with the --no-inline-fns patch), else goose on
# PATH. GOOSE_FLAGS are its options (default --no-inline-fns, which keeps
# each inline fn a function of its own, so that a proof can use it as an
# override). LLVM names the LLVM 20 bin directory (default: Homebrew's
# llvm@20).
set -eu

name=${1:?usage: scripts/bitcode.sh NAME (harness/NAME.goose)}
root=$(cd "$(dirname "$0")/.." && pwd)
verif_goose="$root/../goose-verif.git/bin/goose"
if [ -z "${GOOSE:-}" ] && [ -x "$verif_goose" ]; then goose=$verif_goose; else goose=${GOOSE:-goose}; fi
flags=${GOOSE_FLAGS---no-inline-fns}
llvm=${LLVM:-/opt/homebrew/opt/llvm@20/bin}
out="$root/build"
mkdir -p "$out"

"$goose" version > "$out/$name.goose-version"
"$goose" $flags --standalone --header "$out/$name.h" -o "$out/$name.c" "$root/harness/$name.goose"
"$llvm/clang" -g -O0 -emit-llvm -c "$out/$name.c" -o "$out/$name.raw.bc"
"$llvm/llvm-dis" "$out/$name.raw.bc" -o "$out/$name.raw.ll"
grep -v 'call void @llvm.assume(i1 true) \[ "' "$out/$name.raw.ll" > "$out/$name.ll"
if grep -q '\[ "' "$out/$name.ll"; then
    echo "bitcode.sh: operand bundles other than llvm.assume's are left in $out/$name.ll" >&2
    exit 1
fi
if [ -f "$root/harness/$name.cuts" ]; then
    grep -v '^#' "$root/harness/$name.cuts" | while read -r fn block cut; do
        [ -n "$fn" ] && python3 "$root/scripts/cutpoint.py" "$out/$name.ll" "$fn" "$block" "$cut" > "$out/$name.cut-$cut.txt"
    done
fi
"$llvm/llvm-as" "$out/$name.ll" -o "$out/$name.bc"
echo "$out/$name.bc ($(cat "$out/$name.goose-version"))"
