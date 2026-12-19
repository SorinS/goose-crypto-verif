#!/usr/bin/env python3
# Writes specs/Ed25519Table.cry from goose-crypto's bignum/ed25519.goose:
# ED_BTAB, the multiples of Ed25519's base point that ed_mul_base adds, as
# a Cryptol constant, word for word (3840 64-bit words: entry 8 i + j at
# words 15 (8 i + j) .. + 15, its EdNiels form y + x, y - x, 2 d x y, each
# five 51-bit limbs, least significant first), the source's base point
# (ED_BX, ED_BY, ED_BT), and verification's ED_BNAF and ED_BNAF128 (960
# words each: entry j, (2 j + 1) B and (2 j + 1) 2^128 B, likewise). specs/Ed25519TableCheck.cry checks each
# entry against RFC 8032's point multiplication; proofs/ed25519_mul.saw
# proves ed_mul_base for any table contents.
#
#   scripts/ed25519_table.py [path/to/bignum/ed25519.goose]
#
# The default path is goose's package cache at the version the harnesses
# import (SorinS/goose-crypto@v0.9.9).
import os
import re
import sys

VERSION = 'v0.9.9'


def fe(text, name):
    m = re.search(r'let ' + name + r': Fe = Fe \{ v: \[([0-9, ]+)\] \};', text)
    assert m, name
    v = [int(x) for x in m.group(1).split(',')]
    assert len(v) == 5, name
    return v


def table(text, name, n):
    body = text[text.index('let ' + name + ': u64[' + str(n) + '] = ['):]
    body = body[body.index('[', body.index('=')) + 1:body.index('];')]
    words = [int(w) for w in re.findall(r'[0-9]+', body)]
    assert len(words) == n, (name, len(words))
    assert all(w < 2 ** 64 for w in words)
    return words


def emit(out, cname, words):
    out.append(cname + ' : [' + str(len(words)) + '][64]')
    out.append(cname + ' = [')
    for i in range(0, len(words), 5):
        sep = ',' if i + 5 < len(words) else ''
        out.append('    ' + ', '.join(str(w) for w in words[i:i + 5]) + sep)
    out.append('  ]')


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    home = os.environ.get('GOOSE_HOME', os.path.expanduser('~/.goose'))
    src = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
        home, 'pkg', 'github.com', 'SorinS', 'goose-crypto', VERSION, 'bignum', 'ed25519.goose')
    text = open(src).read()
    words = table(text, 'ED_BTAB', 3840)
    out = []
    out.append('/*')
    out.append(" * goose-crypto's ED_BTAB (bignum/ed25519.goose, " + VERSION + '), written out by')
    out.append(' * scripts/ed25519_table.py: entry 8 i + j (i < 32, j < 8) is meant to be')
    out.append(' * (j + 1) 256^i B as EdNiels (y + x, y - x, 2 d x y), each five 51-bit')
    out.append(' * limbs, least significant first; and the base point B as the source')
    out.append(' * has it (ED_BX, ED_BY, ED_BT = x y); and ED_BNAF and ED_BNAF128, entry j')
    out.append(' * meant to be (2 j + 1) B and (2 j + 1) 2^128 B, likewise.')
    out.append(' * Ed25519GroupCheck.cry checks them against RFC 8032. Do not edit:')
    out.append(' * regenerate.')
    out.append(' */')
    out.append('module Ed25519Table where')
    out.append('')
    for name in ['ED_BX', 'ED_BY', 'ED_BT']:
        cname = 'ed' + name[3:].capitalize()
        out.append(cname + ' : [5][64]')
        out.append(cname + ' = [' + ', '.join(str(x) for x in fe(text, name)) + ']')
        out.append('')
    emit(out, 'edBtab', words)
    out.append('')
    emit(out, 'edBnaf', table(text, 'ED_BNAF', 960))
    out.append('')
    emit(out, 'edBnaf128', table(text, 'ED_BNAF128', 960))
    path = os.path.join(root, 'specs', 'Ed25519Table.cry')
    with open(path, 'w') as f:
        f.write('\n'.join(out) + '\n')
    print(path, len(words), 'words')


if __name__ == '__main__':
    main()
