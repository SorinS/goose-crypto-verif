#!/usr/bin/env python3
# Writes specs/P256Table.cry from goose-crypto's bignum/p256_table.goose:
# P256_G_TABLE, the multiples of P-256's base point that fx_mul_base_p256
# adds, as a Cryptol constant, word for word (11008 64-bit words: entry
# 32 i + j at words 8 (32 i + j) .. + 8, x's four limbs then y's, each in
# Montgomery form, least significant first). specs/P256TableCheck.cry
# checks each entry against cryptol-specs' P-256; proofs/p256_mul.saw
# gives the constant to the C as the table's contents.
#
#   scripts/p256_table.py [path/to/bignum/p256_table.goose]
#
# The default path is goose's package cache at the version the harnesses
# import (SorinS/goose-crypto@v0.9.9).
import os
import re
import sys

VERSION = 'v0.9.9'

def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    home = os.environ.get('GOOSE_HOME', os.path.expanduser('~/.goose'))
    src = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
        home, 'pkg', 'github.com', 'SorinS', 'goose-crypto', VERSION, 'bignum', 'p256_table.goose')
    text = open(src).read()
    body = text[text.index('let P256_G_TABLE: u64[11008] = ['):]
    body = body[body.index('[') + 1:body.index('];')]
    words = re.findall(r'0x[0-9a-fA-F]{16}', body)
    assert len(words) == 11008, len(words)
    out = []
    out.append('/*')
    out.append(" * goose-crypto's P256_G_TABLE (bignum/p256_table.goose, " + VERSION + '), written')
    out.append(' * out by scripts/p256_table.py: entry 32 i + j (i < 43, j < 32) is meant')
    out.append(' * to be (j + 1) 2^(6 i) G, affine, x then y, each in Montgomery form as')
    out.append(' * four 64-bit limbs, least significant first. P256TableCheck.cry checks')
    out.append(" * that it is; proofs/p256_mul.saw gives it to the C as the table's")
    out.append(' * contents. Do not edit: regenerate.')
    out.append(' */')
    out.append('module P256Table where')
    out.append('')
    out.append('p256GTable : [11008][64]')
    out.append('p256GTable = [')
    for i in range(0, len(words), 4):
        sep = ',' if i + 4 < len(words) else ''
        out.append('    ' + ', '.join(w.lower() for w in words[i:i + 4]) + sep)
    out.append('  ]')
    path = os.path.join(root, 'specs', 'P256Table.cry')
    with open(path, 'w') as f:
        f.write('\n'.join(out) + '\n')
    print(path, len(words), 'words')

main()
