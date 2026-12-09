#!/usr/bin/env python3
# Writes Pocklington certificates of primality as Cryptol, from the chain
# of proofs SafeCurves publishes (https://safecurves.cr.yp.to/proof/N.html:
# a base b with b^(N - 1) = 1 mod N, prime factors of N - 1 whose product
# F has F^2 > N, each with b^((N - 1)/q) - 1 a unit mod N, and each factor
# above 2^32 proved the same way on its own page). Each entry is (N, b,
# the factors padded with 1), the factors before the numbers they serve;
# the proof (specs/Pocklington.cry's certOK) checks every condition by
# evaluation, factors below 2^32 by trial division, so nothing here is
# trusted. The pages are fetched with curl into a scratch directory.
#
#   scripts/safecurves_certs.py NAME N...  > specs/<module>.cry's entries
import os
import re
import subprocess
import sys
import tempfile

cache = tempfile.mkdtemp(prefix='safecurves-')

def page(n):
    f = os.path.join(cache, f'{n}.html')
    subprocess.run(['curl', '-sS', '-m', '60', '-o', f, f'https://safecurves.cr.yp.to/proof/{n}.html'], check=True)
    return re.sub(r'\s+', ' ', re.sub(r'<[^>]*>', ' ', open(f).read()))

def walk(n, out):
    if n < 2 ** 32 or any(e[0] == n for e in out):
        return
    t = page(n)
    b = int(re.search(r'Take b = (\d+)', t).group(1))
    fs = [int(x) for x in re.search(r'\(([\d *^]+)\) divides n-1', t).group(1).split('*')]
    for q in fs:
        walk(q, out)
    out.append((n, b, fs))

name = sys.argv[1]
out = []
for n in map(int, sys.argv[2:]):
    walk(n, out)
width = max(len(fs) for _, _, fs in out)
print(f'{name} : [{len(out)}](Integer, Integer, [{width}]Integer)')
print(f'{name} = [')
print(',\n'.join(f'    ({n}, {b}, [{", ".join(str(q) for q in fs + [1] * (width - len(fs)))}])' for n, b, fs in out))
print('  ]')
