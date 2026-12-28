#!/usr/bin/env python3
"""Графика игры (4B0A–53F9 беты) -> ZX0 -> блок gz_data в disasm/src/_gfx_data.asm.

Без ключей — проверить, что в исходнике лежит именно сжатый disasm/data/gfx_block.bin;
--write — записать поток заново (после правки gfx_block.bin). Копию лиц жизней
(face_f4pat, 32 байта со смещения 890h) при её правке менять в исходнике вручную.
Упаковщик — tools/zx0 (Einar Saukas, BSD-3), собирается во временную папку.
"""
import os, re, subprocess, sys, tempfile
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = R + '/disasm/src/_gfx_data.asm'
BIN = R + '/disasm/data/gfx_block.bin'
with tempfile.TemporaryDirectory() as t:
    c = [f'{R}/tools/zx0/{n}.c' for n in ('zx0', 'compress', 'optimize', 'memory')]
    subprocess.run(['/usr/bin/cc', '-O2', '-o', t + '/zx0', *c], check=True)
    subprocess.run([t + '/zx0', '-f', '-c', BIN, t + '/o'], check=True, stdout=subprocess.DEVNULL)
    z = open(t + '/o', 'rb').read()
s = open(SRC).read()
m = re.search(r'gz_data:\n((?:\tdb [^\n]*\n)+)', s)
old = bytes(int(x, 16) for x in re.findall(r'0x([0-9a-f]{2})', m[1]))
print(f'{os.path.getsize(BIN)} -> {len(z)} байт;', 'в исходнике то же' if old == z else 'в исходнике ДРУГОЕ')
if '--write' in sys.argv:
    d = ''.join('\tdb ' + ','.join('0x%02x' % v for v in z[i:i + 16]) + '\n' for i in range(0, len(z), 16))
    open(SRC, 'w').write(s[:m.start(1)] + d + s[m.end(1):])
elif old != z:
    sys.exit(1)
