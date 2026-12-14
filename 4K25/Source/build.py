"""Recreate ASTRA using the standard library. No compiler or network is used.

The optimizer's decisions are stored in plan.txt. This writer
targets one small, final Brotli meta-block with ASCII input and 3 literal trees.
Reference: RFC 7932 sections 3-7 and 9. Code words are emitted MSB-first.
"""
from itertools import groupby
from pathlib import Path
import argparse
import hashlib
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
LAUNCHER = b'#!/bin/zsh\ntail +3 $0|brotli -d|zsh;exit\n'
INSERT = [0,0,0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,7,8,9,10,12,14,24]
COPY = [0]*8 + [1,1,2,2,3,3,4,4,5,5,6,7,8,9,10,24]
RANGES = [(0,0),(0,1),(0,0),(0,1),(1,0),(1,1),(0,2),(2,0),(1,2),(2,1),(2,2)]
ORDER = [1,2,3,4,0,5,17,6,16,7,8,9,10,11,12,13,14,15]
DEPTHS = [(2,0),(4,7),(3,3),(2,2),(2,1),(4,15)]


class Bits:
    def __init__(self):
        self.value = self.count = 0

    def put(self, width, value):
        if not 0 <= value < (1 << width):
            raise ValueError('Field does not fit')
        self.value |= value << self.count
        self.count += width

    def finish(self):
        return self.value.to_bytes((self.count + 7) // 8, 'little')


def canonical(lengths):
    code, table = 0, {}
    for depth in range(1, 16):
        code *= 2
        for symbol, length in enumerate(lengths):
            if length == depth:
                word = format(code, '0%db' % depth)
                table[symbol] = depth, int(word[::-1], 2)
                code += 1
    if code != 32768:
        raise ValueError('Incomplete prefix tree')
    return table


def write_tree(out, description):
    meta, tokens = description.split('|')
    widths = list(map(int, meta.strip()))
    table = canonical(widths)
    skip = 0 if widths[1] or widths[2] else 2 if widths[3] else 3
    out.put(2, skip)
    last = max(i for i, symbol in enumerate(ORDER) if widths[symbol])
    for symbol in ORDER[skip:last + 1]:
        out.put(*DEPTHS[widths[symbol]])

    lengths, prev, run, prior = [], 8, 0, None
    for token in tokens.split():
        if token.isdigit():
            n = int(token)
            out.put(*table[n])
            lengths.append(n)
            if n:
                prev = n
            run, prior = 0, None
            continue
        symbol, bits, value = (16, 2, prev) if token[0] == 'r' else (17, 3, 0)
        extra = int(token[1:])
        out.put(*table[symbol])
        out.put(bits, extra)
        if prior != symbol:
            run = 0
        new = 3 + extra + (((run - 2) << bits) if run else 0)
        lengths.extend([value] * (new - run))
        run, prior = new, symbol
    return canonical(lengths)


def write_map(out, groups):
    # Three literal trees, zero runs of 2-3 entries, no move-to-front step.
    out.put(1, 1)
    out.put(3, 1)
    out.put(1, 0)
    out.put(1, 1)
    out.put(4, 0)
    out.put(2, 1)
    out.put(2, 2)
    for symbol in (1, 2, 3):
        out.put(2, symbol)
    table = canonical([0, 1, 2, 2])
    for group, values in groupby(groups):
        count = len(list(values))
        if group:
            for _ in range(count):
                out.put(*table[group + 1])
        else:
            while count:
                n = min(count, 3)
                out.put(*table[1])
                out.put(1, n - 2)
                count -= n
    out.put(1, 0)
    out.put(1, 0)  # One distance tree.


def context(source, i):
    # ASCII subset of the UTF-8 context model.
    a = chr(source[i-1]) if i else chr(0)
    b = chr(source[i-2]) if i > 1 else chr(0)
    classes = ('', '\t\n\r', ' ', r'!#$&*+-/?@\^_`|~', '"\'', '%', '(<[{', ')>]}',
               ',:;', '.', '=', '0123456789', 'AEIOU', 'BCDFGHJKLMNPQRSTVWXYZ',
               'aeiou', 'bcdfghjklmnpqrstvwxyz')
    hi = next((k for k, members in enumerate(classes) if a in members), 0)
    lo = 0 if b <= ' ' else 3 if b.islower() else 2 if b.isalnum() else 1
    return hi * 4 + lo


def extra_bits(out, base, widths, index, value):
    start = base + sum(1 << k for k in widths[:index])
    out.put(widths[index], value - start if value is not None else 0)


def encode(source, plan):
    rows = [s for s in plan.splitlines() if s and not s.startswith('#')]
    groups = list(map(int, rows[0]))
    out = Bits()
    out.put(1, 0)  # 16-bit window.
    out.put(4, 1)  # Final, nonempty, four length nibbles.
    out.put(16, len(source) - 1)
    out.put(9, 0)  # One block type per alphabet. No direct or postfix codes.
    out.put(2, 2)
    write_map(out, groups)
    tables = [write_tree(out, row) for row in rows[1:6]]

    pos = 0
    for row in rows[6:]:
        count, copied, length, distance, symbol, cmd = map(int, row.split())
        out.put(*tables[3][cmd])
        ins, match = RANGES[cmd // 64]
        extra_bits(out, 0, INSERT, ins * 8 + cmd // 8 % 8, count)
        extra_bits(out, 2, COPY, match * 8 + cmd % 8, length if copied else None)
        for i in range(pos, pos + count):
            tree = groups[context(source, i)]
            out.put(*tables[tree][source[i]])
        if symbol >= 0:
            out.put(*tables[4][symbol])
            if symbol >= 16:
                width = 1 + (symbol - 16) // 2
                out.put(width, distance + 3 - ((2 + (symbol & 1)) << width))
        pos += count + copied
    if pos != len(source):
        raise ValueError('Source length differs from plan')
    return out.finish()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--stdout', action='store_true', help='emit the rebuilt .command')
    args = parser.parse_args()
    directory = ROOT
    source = (directory / 'source.zsh').read_bytes()
    plan = (directory / 'plan.txt').read_text(encoding='ascii')
    data = encode(source, plan)
    decoded = subprocess.check_output(['brotli', '-d'], input=data)
    if decoded != source:
        raise SystemExit('Source changed. This packing plan only applies to the supplied source.')
    binary = LAUNCHER + data
    if args.stdout:
        sys.stdout.buffer.write(binary)
    else:
        if binary != (ROOT.parent / 'ASTRA.command').read_bytes():
            raise SystemExit('Rebuild mismatch')
        print('ASTRA', len(binary), 'bytes', hashlib.sha256(binary).hexdigest())


if __name__ == '__main__':
    main()
