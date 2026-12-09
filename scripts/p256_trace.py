#!/usr/bin/env python3
# Writes specs/P256Trace.cry and proofs/p256_trace.saw from P-256's point
# formulas (or, given P384 or P521, the same files of that curve:
# specs/P384Trace.cry and proofs/p384_trace.saw, over P384Point.cry's
# forms, whose steps are the same) (bignum/ec.goose's fx_jdbl, fx_jadd with fx_jadd_hr, fx_jmadd
# with fx_jmadd_hr, as their steps below): each formula's intermediate
# values in order, in limbs and in Z p, and the SAW steps that prove, a
# value at a time, that on canonical inputs the limb value stands for the
# Z p value (proofs/p256_point.saw includes them). A whole formula at once
# holds too many values in Z p for the solvers.
#
#   scripts/p256_trace.py [P384 | P521]
import os
import sys

def parse(text):
    steps = []
    for line in text.strip().splitlines():
        name, rhs = [s.strip() for s in line.split('=')]
        op, *args = rhs.split()
        steps.append((name, op, *args))
    return steps

JDBL = """
delta = sqr z
gamma = sqr y
beta = mul x gamma
xm = sub x delta
xp = add x delta
a1 = mul xm xp
a2 = add a1 a1
alpha = add a2 a1
b2 = add beta beta
b4 = add b2 b2
b8 = add b4 b4
aa = sqr alpha
x3 = sub aa b8
yz = add y z
yz2 = sqr yz
z1 = sub yz2 gamma
z3 = sub z1 delta
g2 = sqr gamma
g4 = add g2 g2
g8a = add g4 g4
g8 = add g8a g8a
bx = sub b4 x3
ab = mul alpha bx
y3 = sub ab g8
"""
JADD = """
z1z1 = sqr pz
z2z2 = sqr qz
u1 = mul px z2z2
u2 = mul qx z1z1
t1 = mul py qz
s1 = mul t1 z2z2
t2 = mul qy pz
s2 = mul t2 z1z1
h = sub u2 u1
r1 = sub s2 s1
h2 = add h h
i = sqr h2
j = mul h i
r = add r1 r1
v = mul u1 i
rr = sqr r
x1 = sub rr j
v2 = add v v
x3 = sub x1 v2
vx = sub v x3
y1 = mul r vx
sj = mul s1 j
sj2 = add sj sj
y3 = sub y1 sj2
zs = add pz qz
zs2 = sqr zs
zd1 = sub zs2 z1z1
zd2 = sub zd1 z2z2
z3 = mul zd2 h
"""
JMADD = """
z1z1 = sqr pz
u2 = mul qx z1z1
z3z = mul pz z1z1
s2 = mul qy z3z
h = sub u2 px
r1 = sub s2 py
hh = sqr h
i2 = add hh hh
i = add i2 i2
j = mul h i
r = add r1 r1
v = mul px i
rr = sqr r
x1 = sub rr j
v2 = add v v
x3 = sub x1 v2
vx = sub v x3
y1 = mul r vx
yj = mul py j
yj2 = add yj yj
y3 = sub y1 yj2
zh = add pz h
zh2 = sqr zh
zd1 = sub zh2 z1z1
z3 = sub zd1 hh
"""
TOJAC = """
xz = mul x z
zz = sqr z
yzz = mul y zz
"""
FROMJAC = """
xz = mul x z
zz = sqr z
zzz = mul zz z
"""
SAW_HEADER = """// Written out by scripts/p256_trace.py: P-256's point formulas a value
// at a time (specs/P256Trace.cry), for proofs/p256_point.saw, which
// includes this file after the field theorems mul_f, sqr_f, add_f, sub_f
// and the tactic tr_tac.

"""

LOPS = {'sqr': 'fSqr', 'mul': 'fMul', 'add': 'fAdd', 'sub': 'fSub'}
ZOPS = {'sqr': 'zsq', 'mul': 'zmul', 'add': 'zadd', 'sub': 'zsub'}
LEMMA = {'sqr': 'sqr_f', 'mul': 'mul_f', 'add': 'add_f', 'sub': 'sub_f'}

# name, inputs (Cryptol pattern for limbs, for Z p, SAW input terms), outputs
FORMULAS = [
    ('jdbl', JDBL, ['x', 'y', 'z'], '(x, y, z)', '(x, y, z)', 'Pt', 'PtZ',
     {'x': '{{ p.0 }}', 'y': '{{ p.1 }}', 'z': '{{ p.2 }}'}, ['x3', 'y3', 'z3']),
    ('jadd', JADD, ['px', 'py', 'pz', 'qx', 'qy', 'qz'], '(px, py, pz) (qx, qy, qz)', '(px, py, pz) (qx, qy, qz)', 'Pt -> Pt', 'PtZ -> PtZ',
     {'px': '{{ p.0 }}', 'py': '{{ p.1 }}', 'pz': '{{ p.2 }}', 'qx': '{{ q.0 }}', 'qy': '{{ q.1 }}', 'qz': '{{ q.2 }}'}, ['x3', 'y3', 'z3']),
    ('jmadd', JMADD, ['px', 'py', 'pz', 'qx', 'qy'], '(px, py, pz) (qx, qy, _)', '(px, py, pz) (qx, qy)', 'Pt -> Pt', 'PtZ -> (Z P, Z P)',
     {'px': '{{ p.0 }}', 'py': '{{ p.1 }}', 'pz': '{{ p.2 }}', 'qx': '{{ q.0 }}', 'qy': '{{ q.1 }}'}, ['x3', 'y3', 'z3']),
]

def cry():
    out = ['''/*
 * The point formulas of P256Point.cry a value at a time, for the proof
 * that their limb forms compute their Z p forms (proofs/p256_point.saw):
 * each formula's intermediate values in the order the C computes them,
 * in limbs (fMul, fSqr, fAdd, fSub) and in Z p (zmul, zsq, zadd, zsub).
 * Written out by scripts/p256_trace.py from the formulas' steps; the proof
 * shows that they are P256Point.cry's (the *Out properties).
 */
module P256Trace where

import P256Limbs
import P256Proof (P, mv, canon)
import P256Point
''']
    for name, text, ins, lpat, zpat, lty, zty, _, outs in FORMULAS:
        steps = parse(text)
        n = len(steps)
        names = [s[0] for s in steps]
        for tr, pat, ty, ops, elt in [(name + 'Tr', lpat, lty, LOPS, 'Fe'), (name + 'TrZ', zpat, zty, ZOPS, 'Z P')]:
            out.append(f'{tr} : {ty} -> [{n}]({elt})')
            out.append(f'{tr} {pat} = [{", ".join(names)}]')
            out.append('  where')
            for nm, op, *args in steps:
                out.append(f'    {nm} = {ops[op]} {" ".join(args)}')
            out.append('')
        idx = [names.index(o) for o in outs]
        two = name != 'jdbl'
        args = 'p q' if two else 'p'
        zargs = {'jdbl': 'ptZ p', 'jadd': 'ptZ p) (ptZ q', 'jmadd': 'ptZ p) (mv q.0, mv q.1'}[name]
        pre = {'jdbl': 'ptCanon p', 'jadd': 'ptCanon p /\\ ptCanon q', 'jmadd': 'ptCanon p /\\ canon q.0 /\\ canon q.1'}[name]
        at_ty = 'Pt -> Pt -> [8] -> Bit' if two else 'Pt -> [8] -> Bit'
        out.append(f'// Value i of the trace, on canonical inputs, stands for value i in Z p.')
        out.append(f'{name}At : {at_ty}')
        out.append(f'{name}At {args} i = ({pre}) ==> (mv (t @ i) == tz @ i /\\ canon (t @ i))')
        out.append(f'  where')
        out.append(f'    t = {name}Tr {args}')
        out.append(f'    tz = {name}TrZ ({zargs})')
        out.append('')
        tup = lambda t: f'({t} @ {idx[0]}, {t} @ {idx[1]}, {t} @ {idx[2]})'
        if name == 'jdbl':
            out.append(f'jdblOut : Pt -> Bit')
            out.append(f'jdblOut p = jdblL p == {tup("t")} where t = jdblTr p')
            out.append('')
            out.append(f'jdblOutZ : PtZ -> Bit')
            out.append(f'jdblOutZ p = jdblZ p == {tup("t")} where t = jdblTrZ p')
        elif name == 'jadd':
            out.append(f'jaddOut : Pt -> Pt -> Bit')
            out.append(f'jaddOut p q = jaddHrL p q z1z1 z2z2 u1 s1 h r1 == {tup("t")}')
            out.append(f'  where')
            out.append(f'    (z1z1, z2z2, u1, s1, h, r1) = jaddPre p q')
            out.append(f'    t = jaddTr p q')
            out.append('')
            out.append(f'jaddOutZ : PtZ -> PtZ -> Bit')
            out.append(f'jaddOutZ p q = jaddZ p q == {tup("t")} where t = jaddTrZ p q')
        else:
            out.append(f'jmaddOut : Pt -> Pt -> Bit')
            out.append(f'jmaddOut p q = jmaddHrL p z1z1 h r1 == {tup("t")}')
            out.append(f'  where')
            out.append(f'    (px, py, pz) = p')
            out.append(f'    z1z1 = fSqr pz')
            out.append(f'    h = fSub (fMul q.0 z1z1) px')
            out.append(f'    r1 = fSub (fMul q.1 (fMul pz z1z1)) py')
            out.append(f'    t = jmaddTr p q')
            out.append('')
            out.append(f'jmaddOutZ : PtZ -> (Z P, Z P) -> Bit')
            out.append(f'jmaddOutZ p q = jmaddZ p q == {tup("t")} where t = jmaddTrZ p q')
        out.append('')
    return '\n'.join(out)

def saw():
    out = []
    for name, text, ins, lpat, zpat, lty, zty, inmap, outs in FORMULAS:
        steps = parse(text)
        names = [s[0] for s in steps]
        two = name != 'jdbl'
        intro = 'p <- goal_intro "p"; q <- goal_intro "q";' if two else 'p <- goal_intro "p";'
        args = 'p q' if two else 'p'
        argl = '[p, q]' if two else '[p]'
        lam = '\\p q ->' if two else '\\p ->'
        out.append(f'// {name}: its trace a value at a time.')
        for i, (nm, op, *a) in enumerate(steps):
            terms = []
            deps = []
            for x in a:
                if x in inmap:
                    terms.append(inmap[x])
                else:
                    j = names.index(x)
                    terms.append(f'{{{{ {name}Tr {args} @ ({j} : [8]) }}}}')
                    deps.append(j)
            dep_lines = ' '.join(f'goal_insert_and_specialize {name}_at{j} {argl};' for j in sorted(set(deps)))
            out.append(f'{name}_at{i} <- step "{name}: value {i} ({nm})" (do {{ {intro}')
            out.append(f'    goal_insert_and_specialize {LEMMA[op]} [{", ".join(terms)}]; {dep_lines}')
            out.append(f'    tr_tac "{name}"; }}) {{{{ {lam} {name}At {args} ({i} : [8]) }}}};')
        out.append('')
    return '\n'.join(out)

# Another curve's files: the same text with its modules' and proof's names.
curve = sys.argv[1] if len(sys.argv) > 1 else 'P256'
assert curve in ('P256', 'P384', 'P521')
def named(text):
    for old in ['P256Trace', 'P256Limbs', 'P256Proof', 'P256Point', 'p256_point.saw', 'p256_trace.saw']:
        text = text.replace(old, old.replace('P256', curve).replace('p256', curve.lower()))
    text = text.replace("scripts/p256_trace.py:", "scripts/p256_trace.py" + ('' if curve == 'P256' else ' ' + curve) + ":")
    return text.replace("P-256's", 'P-' + curve[1:] + "'s")

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
with open(os.path.join(root, 'specs', curve + 'Trace.cry'), 'w') as f:
    f.write(named(cry()) + '\n')
with open(os.path.join(root, 'proofs', curve.lower() + '_trace.saw'), 'w') as f:
    f.write(named(SAW_HEADER + saw()) + '\n')
