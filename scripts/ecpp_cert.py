#!/usr/bin/env python3
# Writes specs/P521NCert.cry: an elliptic-curve primality certificate that
# P-521's group order n is prime, which specs/Ecpp.cry's chainOK checks by
# evaluation (specs/P521Prime.cry's nPrime). The chain is PARI/GP's
# primecert(n) (Atkin-Morain ECPP: steps [N, t, s, a, [x, y]], each N prime
# when q = (N + 1 - t) / s is, down to a q below 2^64), with an integer w
# >= sqrt N added to each step for the size check, and a Pocklington
# certificate (specs/Pocklington.cry's form) for the last q, its q - 1
# factored by gp. Making the certificate needs gp (PARI/GP 2.12 or later);
# checking it needs only Cryptol.
#
#   python3 scripts/ecpp_cert.py
import ast, math, os, subprocess, sys

N = 6864797660130609714981900799081393217269435300143305409394463459185543183397655394245057746333217197532963996371363321113864768612440380340372808892707005449
SMALL = 2**32

def gp(cmd):
    out = subprocess.run(["gp", "-q", "--default", "parisizemax=2G"], input=cmd + "\n", capture_output=True, text=True, check=True).stdout
    return out.strip()

def factor(m):
    f = ast.literal_eval(gp("print(Vec(factor(%d)~))" % m).replace("~", ""))
    return [(int(p), int(e)) for p, e in f]

def pock(n, out):
    # Appends Pocklington entries (n, a, qs) for the prime n >= 2^32, its large factors first.
    if n < SMALL or any(e[0] == n for e in out):
        return
    qs, f = [], 1
    for p, e in sorted(factor(n - 1), reverse=True):
        if f * f > n:
            break
        pock(p, out)
        qs += [p] * e
        f *= p**e
    assert f * f > n
    a = 2
    while not (pow(a, n - 1, n) == 1 and all(math.gcd(pow(a, (n - 1) // q, n) - 1, n) == 1 for q in set(qs))):
        a += 1
    out.append((n, a, qs))

def main():
    steps = ast.literal_eval(gp("print(primecert(%d))" % N))
    assert steps[0][0] == N
    chain = []
    for n, t, s, a, (x, y) in steps:
        w = math.isqrt(n) + 1
        chain.append((n, t, s, a % n, x % n, y % n, w))
    for (n, t, s, *_), nx in zip(chain, chain[1:]):
        assert (n + 1 - t) % s == 0 and (n + 1 - t) // s == nx[0]
    n, t, s = chain[-1][:3]
    q = (n + 1 - t) // s
    small = []
    pock(q, small)
    assert small and small[-1][0] == q, "the last q is below 2^32: certify it by hand"
    width = max(len(e[2]) for e in small)
    here = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(here, "..", "specs", "P521NCert.cry"), "w") as f:
        f.write("/*\n * An elliptic-curve primality certificate for P-521's group order n\n"
                " * (FIPS 186-5), written by scripts/ecpp_cert.py from PARI/GP's\n"
                " * primecert: %d steps of specs/Ecpp.cry's form (N, t, s, a, x, y, w), the\n"
                " * first N being n and each step's q = (N + 1 - t) / s the next step's N,\n"
                " * and Pocklington certificates (specs/Pocklington.cry's form) down from\n"
                " * the last q. specs/P521Prime.cry checks it (nPrime).\n */\n"
                "module P521NCert where\n\n" % len(chain))
        f.write("nSteps : [%d](Integer, Integer, Integer, Integer, Integer, Integer, Integer)\nnSteps = [\n" % len(chain))
        f.write(",\n".join("    (%d,\n     %d, %d,\n     %d,\n     %d,\n     %d,\n     %d)" % st for st in chain))
        f.write("\n  ]\n\n")
        f.write("nSmall : [%d](Integer, Integer, [%d]Integer)\nnSmall = [\n" % (len(small), width))
        f.write(",\n".join("    (%d, %d, [%s])" % (n, a, ", ".join(str(v) for v in qs + [1] * (width - len(qs)))) for n, a, qs in small))
        f.write("\n  ]\n")
    print("specs/P521NCert.cry: %d steps, last q %d, %d Pocklington entries" % (len(chain), q, len(small)))

main()
