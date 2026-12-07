#!/usr/bin/env python3
# Writes specs/Ed25519Certs.cry: Pocklington certificates that p = 2^255 - 19
# and L = 2^252 + 27742317777372353535851937790883648493 are prime, which
# specs/Ed25519GroupCheck.cry checks by evaluation. Each entry (n, a, qs):
# qs are prime factors of n - 1 (with multiplicity) whose product F
# exceeds sqrt(n), each below 2^32 or certified by an earlier entry, and a
# is a witness: a^(n - 1) = 1 mod n, gcd(a^((n - 1)/q) - 1, n) = 1 for each q.
# Finding the factors needs sympy (python3 -m venv v && v/bin/pip install
# sympy); checking the certificates needs only Cryptol. L - 1's two large
# factors are given (ECM is slow to find them).
#
#   v/bin/python scripts/pocklington.py
import os, sympy, sys, math
from sympy.ntheory import factorint
from sympy.ntheory.ecm import ecm
sys.setrecursionlimit(10000)
SMALL = 2**32
def isqrt_ceil(n): r = math.isqrt(n); return r if r*r == n else r+1
def partial(m):
    # small factors by trial division / rho, with limits; returns dict of probable-prime factors found and the remaining cofactor
    fs = factorint(m, limit=10**6, use_rho=True, use_pm1=True, verbose=False, multiple=False)
    found = {}; rest = 1
    for q, e in fs.items():
        if sympy.isprime(q): found[q] = e
        else: rest *= q**e
    return found, rest
KNOWN = {2**252 + 27742317777372353535851937790883648493 - 1: {2:2, 3:1, 11:1, 198211423230930754013084525763697:1, 276602624281642239937218680557139826668747:1}}
def cert(n, out):
    if n < SMALL: return
    if any(e[0]==n for e in out): return
    if n-1 in KNOWN:
        found, rest = dict(KNOWN[n-1]), 1
    else:
        found, rest = partial(n-1)
    F = 1
    for q, e in found.items(): F *= q**e
    while F*F <= n and rest > 1:
        # try ECM on the rest
        try:
            fs = ecm(rest, B1=50000, B2=5000000, max_curve=2000)
        except Exception as ex:
            print('ecm failed', n, rest, ex, flush=True); raise
        for q in fs:
            if sympy.isprime(q):
                e = 0
                while rest % q == 0: rest //= q; e += 1
                found[q] = found.get(q,0)+e; F *= q**e
    assert F*F > n, (n, F)
    qs = sorted(q for q in found if q*0 == 0)
    # keep only as many factors as needed: all found (fine)
    for q in qs: cert(q, out)
    a = 2
    while True:
        if pow(a, n-1, n) == 1 and all(math.gcd(pow(a, (n-1)//q, n) - 1, n) == 1 for q in qs): break
        a += 1
    out.append((n, a, F, [q for q in qs for _ in range(found[q])]))
res = {}
for name, n in [('p', 2**255-19), ('L', 2**252 + 27742317777372353535851937790883648493)]:
    out=[]; cert(n, out); res[name] = out
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
lines = ['/*', ' * Pocklington certificates that p and L are prime, written out by',
         ' * scripts/pocklington.py; Ed25519GroupCheck.cry checks them. Do not edit:',
         ' * regenerate.', ' */', 'module Ed25519Certs where', '']
for name, cname in [('p', 'pCert'), ('L', 'lCert')]:
    out = res[name]
    m = max(len(e[3]) for e in out)
    lines.append('%s : [%d](Integer, Integer, [%d]Integer)' % (cname, len(out), m))
    lines.append('%s = [' % cname)
    for i, (n, a, F, qs) in enumerate(out):
        qs = qs + [1] * (m - len(qs))
        sep = ',' if i + 1 < len(out) else ''
        lines.append('    (%d, %d, [%s])%s' % (n, a, ', '.join(str(q) for q in qs), sep))
    lines.append('  ]')
    lines.append('')
path = os.path.join(root, 'specs', 'Ed25519Certs.cry')
open(path, 'w').write('\n'.join(lines))
print(path)
