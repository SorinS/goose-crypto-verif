#!/usr/bin/env python3
# Writes specs/Ed25519Table.cry from goose-crypto's bignum/ed25519.goose:
# ED_BTAB, the multiples of Ed25519's base point that ed_mul_base adds, as
# a Cryptol constant, word for word (3840 64-bit words: entry 8 i + j at
# words 15 (8 i + j) .. + 15, its EdNiels form y + x, y - x, 2 d x y, each
# five 51-bit limbs, least significant first), and the source's base
# point (ED_BX, ED_BY, ED_BT). specs/Ed25519TableCheck.cry checks each
# entry against RFC 8032's point multiplication; proofs/ed25519_mul.saw
# proves ed_mul_base for any table contents.
#
#   scripts/ed25519_table.py [path/to/bignum/ed25519.goose]
#
# The default path is goose's package cache at the version the harnesses
# import (SorinS/goose-crypto@v0.9.8).
import os
import re
import sys

VERSION = 'v0.9.8'


def fe(text, name):
    m = re.search(r'let ' + name + r': Fe = Fe \{ v: \[([0-9, ]+)\] \};', text)
    assert m, name
    v = [int(x) for x in m.group(1).split(',')]
    assert len(v) == 5, name
    return v


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    home = os.environ.get('GOOSE_HOME', os.path.expanduser('~/.goose'))
    src = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
        home, 'pkg', 'github.com', 'SorinS', 'goose-crypto', VERSION, 'bignum', 'ed25519.goose')
    text = open(src).read()
    body = text[text.index('let ED_BTAB: u64[3840] = ['):]
    body = body[body.index('[', body.index('=')) + 1:body.index('];')]
    words = [int(w) for w in re.findall(r'[0-9]+', body)]
    assert len(words) == 3840, len(words)
    assert all(w < 2 ** 64 for w in words)
    out = []
    out.append('/*')
    out.append(" * goose-crypto's ED_BTAB (bignum/ed25519.goose, " + VERSION + '), written out by')
    out.append(' * scripts/ed25519_table.py: entry 8 i + j (i < 32, j < 8) is meant to be')
    out.append(' * (j + 1) 256^i B as EdNiels (y + x, y - x, 2 d x y), each five 51-bit')
    out.append(' * limbs, least significant first; and the base point B as the source')
    out.append(' * has it (ED_BX, ED_BY, ED_BT = x y). Ed25519TableCheck.cry checks them')
    out.append(" * against RFC 8032. Do not edit: regenerate.")
    out.append(' */')
    out.append('module Ed25519Table where')
    out.append('')
    for name in ['ED_BX', 'ED_BY', 'ED_BT']:
        cname = 'ed' + name[3:].capitalize()
        out.append(cname + ' : [5][64]')
        out.append(cname + ' = [' + ', '.join(str(x) for x in fe(text, name)) + ']')
        out.append('')
    out.append('edBtab : [3840][64]')
    out.append('edBtab = [')
    for i in range(0, len(words), 5):
        sep = ',' if i + 5 < len(words) else ''
        out.append('    ' + ', '.join(str(w) for w in words[i:i + 5]) + sep)
    out.append('  ]')
    path = os.path.join(root, 'specs', 'Ed25519Table.cry')
    with open(path, 'w') as f:
        f.write('\n'.join(out) + '\n')
    print(path, len(words), 'words')


if __name__ == '__main__':
    main()
