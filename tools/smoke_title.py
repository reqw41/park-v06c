#!/usr/bin/env python3
"""Смоук титула + инвариант адреса цвета.

Ловит регресс «радуга в логотипе» (с 08.12 — Athletic Land, заставки KONAMI нет): PGT база 0x2000, цвет = паттерн+0xC000
(= склад в плане 3 @E000). Ошибочный +0xE0 читает байты паттерна как цвет.
"""
import os
import re
import sys
from collections import Counter

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "vendor"))
from emu8080 import I8080

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROM = os.environ.get("PARK_ROM", os.path.join(BASE, "build/park_out.rom"))
FRAME = 59904


def pat_de(tile, third):
    """Как vtr_body: DE = 0x2000 + third*0x800 + tile*8."""
    a = ((tile << 3) | (tile >> 5)) & 0xff
    d, e = a, a & 0xf8
    d = (d - e) & 0xff
    d = (d + ((third << 3) & 0xff) + 0x20) & 0xff
    return (d << 8) | e


def col_base(de, add):
    return ((((de >> 8) + add) & 0xff) << 8) | (de & 0xff)


def col_bytes(cpu, de, add):
    b = col_base(de, add)
    return bytes(cpu.rb(b + i) for i in range(8))


def nt_y_top(ty):
    """Экранный Y верха тайла (как vtr_body: +0x18, cpl, 255-lo)."""
    third, row8 = ty // 8, (ty % 8) * 8
    a = (third * 0x40 + 0x18 + row8) & 0xff
    return 255 - ((~a) & 0xff)


def main():
    kbd = [0xff] * 8
    sel = [0xff]
    cpu = I8080()
    cpu.load_image(open(ROM, "rb").read(), 0x100)
    cpu.pc = 0x100

    def in_port(port):
        if port == 0x02:
            v = 0xff
            for r in range(8):
                if not (sel[0] >> r) & 1:
                    v &= kbd[r]
            return v
        return 0xff

    cpu.in_port = in_port

    class OH(list):
        def append(self, item):
            if item[0] == 0x03:
                sel[0] = item[1]

    cpu.out_log = OH()

    def run(n):
        f = 0
        nxt = ((cpu.cycles // FRAME) + 1) * FRAME
        while f < n:
            cpu.step()
            if cpu.cycles >= nxt:
                nxt += FRAME
                f += 1
                for r in range(8):
                    kbd[r] = 0xff
                cpu.maybe_interrupt()

    ok = True

    # --- 1) Инвариант: +0xC0 → план 3; +0xE0 — другой адрес ---
    for third in range(3):
        for tile in (0x02, 0x60, 0xAB):
            de = pat_de(tile, third)
            hc = ((de >> 8) + 0xC0) & 0xff
            he = ((de >> 8) + 0xE0) & 0xff
            if not (0xE0 <= hc <= 0xF7):
                print("✗ цвет +0xC0 не в E000..F7xx: tile=%02X th=%d DE=%04X H=%02X"
                      % (tile, third, de, hc))
                ok = False
            if hc == he:
                print("✗ +0xC0 и +0xE0 совпали: tile=%02X th=%d" % (tile, third))
                ok = False
    if ok:
        print("✓ инвариант адреса цвета (PGT@0x2000 ⇒ +0xC000 → E000)")

    # --- 2) Титул: логотип есть, на экране не радуга ---
    run(250)
    logo = []
    for ty in range(24):
        for col in range(32):
            t = cpu.rb(0x3800 + (ty // 8) * 0x100 + (ty % 8) * 32 + col)
            if 3 <= ty <= 7 and 0x40 <= t <= 0x63:   # логотип Athletic Land (KONAMI снята)
                logo.append((ty, col, t))
    if len(logo) < 8:
        print("✗ титул: мало тайлов логотипа 40-63 (%d)" % len(logo))
        ok = False
    else:
        print("✓ титул: %d клеток логотипа 40-63" % len(logo))

    # На логотипе +0xE0 должен давать ДРУГИЕ байты, чем +0xC0 (иначе тест слепой)
    differ = 0
    for ty, col, t in logo[:12]:
        de = pat_de(t, ty // 8)
        if col_bytes(cpu, de, 0xC0) != col_bytes(cpu, de, 0xE0):
            differ += 1
    if differ < 4:
        print("✗ контроль +C0/+E0: слишком похожи (%d/12) — инвариант не ловит регресс"
              % differ)
        ok = False
    else:
        print("✓ контроль: +0xE0 ≠ +0xC0 на логотипе (%d/12)" % differ)

    codes = Counter()
    for ty, col, t in logo:
        y0 = nt_y_top(ty)
        for r in range(8):
            y = y0 + r
            if not (0 <= y < 256):
                continue
            row = 255 - y
            p = [cpu.peek_plane(0x8000 + n * 0x2000 + (col << 8 | row))
                 for n in range(3)]
            for bit in range(8):
                m = 0x80 >> bit
                code = 0
                for n, b in enumerate(p):
                    if b & m:
                        code |= 1 << n
                codes[code] += 1
    nonzero = sorted(c for c in codes if c)
    print("  коды в логотипе:", nonzero)
    if len(nonzero) >= 5:
        print("✗ радуга в логотипе: %d ненулевых кодов" % len(nonzero))
        ok = False
    elif not nonzero:
        print("✗ логотип не нарисован (все коды 0)")
        ok = False
    else:
        print("✓ логотип без радуги (%d цвет(ов) поверх чёрного)" % len(nonzero))

    # --- 3) исходники: vtr_chk_full / vtr_row — add a,0xc0 (не 0xe0) ---
    for rel, label in (
        ("disasm/src/_sndvec.asm", "vtr_chk_full"),
        ("disasm/src/_scene_build.asm", "vtr_row"),
    ):
        path = os.path.join(BASE, rel)
        if not os.path.isfile(path):
            print("? нет %s" % rel)
            continue
        src = open(path, errors="replace").read()
        m = re.search(
            r"%s:.*?(?:\n[^\n]*){0,8}?add a,\s*(0x[0-9a-fA-F]+)" % label,
            src,
        )
        if not m:
            print("? %s: add не найден в %s" % (label, rel))
            continue
        imm = m.group(1).lower()
        if imm != "0xc0":
            print("✗ %s (%s): add a,%s (нужно 0xc0)" % (label, rel, imm))
            ok = False
        else:
            print("✓ %s: add a,0xc0" % label)

    if not ok:
        print("СМОУК TITLE: ✗")
        return 1
    print("СМОУК TITLE: ✓")
    return 0


if __name__ == "__main__":
    sys.exit(main())
