#!/usr/bin/env python3
"""Puts a SAW cutpoint at the head of a loop in LLVM IR (build/NAME.ll).

    scripts/cutpoint.py FILE.ll FUNCTION BLOCK CUT

inserts, as the first instruction of FUNCTION's block BLOCK (its label
number, the loop's head), a call to `__cutpoint__CUT`, a function the
program declares and never defines, and writes FILE.ll back. SAW's cut
feature (the user manual's "Multi-Step Proofs and Loop Invariants with
Cuts") recognises the name: it takes the call out of the code and makes
the rest of the function from that point a function of its own,
`__cutpoint__CUT#FUNCTION`, whose arguments are the call's; the loop
becomes recursion through it, so that a specification of it is a loop
invariant and the loop is proved by induction (partial correctness: if
the loop ends, the result is as specified).

The call passes every value the rest of the function may use: the
function's parameters that it uses after the block, and every alloca (at
-O0 the locals, clang's temporaries among them, are allocas, and no other
value lives across the loop's head). It changes nothing the program
computes: it is the only difference between this IR and clang's, and SAW
removes it before it simulates.

The cut function returns what the function returns, so the placeholder is
declared with the function's return type (SAW reads the cut's return type
from it; the call's result, named, is unused). The types of the call's
arguments, in order, are printed, for the specification of the cut (they
are the allocas' types: `ptr` for each, the allocated type in a comment).
"""
import re
import sys

path, func, block, cut = sys.argv[1:5]
lines = open(path).read().split("\n")

start = next(i for i, l in enumerate(lines) if l.startswith("define ") and re.search(r"@" + re.escape(func) + r"\(", l))
end = next(i for i in range(start, len(lines)) if lines[i] == "}")
head = next(i for i in range(start, end) if re.match(r"^" + block + r":", lines[i]))
# A loop's head has two predecessors (the entry and the back edge): a
# block number that no longer names one (the IR changed) is refused.
preds = re.findall(r"%\d+", lines[head].split("preds =")[-1]) if "preds =" in lines[head] else []
if len(preds) < 2:
    sys.exit("cutpoint.py: block %s of %s has %d predecessors, not a loop's head" % (block, func, len(preds)))

# The function's return type: the last word before its name (after the
# linkage and attributes such as zeroext).
ret = lines[start][len("define "):lines[start].index("@" + func + "(")].split()[-1]

params = re.findall(r"%(\d+)(?=[,)])", lines[start][lines[start].index("("):])
after = "\n".join(lines[head:end])
used = [p for p in params if re.search(r"%" + p + r"\b", after)]

allocas = []
for i in range(start + 1, end):
    m = re.match(r"^  %(\d+) = alloca (.*?), align", lines[i])
    if m:
        allocas.append((m.group(1), m.group(2)))

args = ["ptr %" + p for p in used] + ["ptr %" + a for a, _ in allocas]
name = "__cutpoint__" + cut
# A value's call is named (an unnamed one would take the next number of
# the function's numbered values).
res = "" if ret == "void" else "%%%s.ret = " % name
lines.insert(head + 1, "  %scall %s @%s(%s)" % (res, ret, name, ", ".join(args)))
# The declaration goes at the end of the module; noduplicate as SAW's
# manual has it.
text = "\n".join(lines)
text += "\ndeclare %s @%s(%s) noduplicate\n" % (ret, name, ", ".join("ptr" for _ in args))
open(path, "w").write(text)

print("%s: %d arguments" % (name, len(args)))
for p in used:
    print("  param %%%s" % p)
for a, t in allocas:
    print("  %%%s alloca %s" % (a, t))
