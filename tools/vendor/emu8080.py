#!/usr/bin/env python3
"""Эмулятор i8080 с тактами Вектора-06Ц для инструментов park-v06c.

Восстановлен 2026-12-07 вместо ~/projects/monty-recomp/tools/emu8080.py (проект удалён).
Интерфейс — тот, которым пользуются tools/*.py:
  cpu.load_image(data, addr); cpu.step(); cpu.maybe_interrupt()
  cpu.cycles (такты Вектора: каждый машинный цикл округлён до 4), cpu.icount
  cpu.in_port(port) -> байт (переопределяется), cpu.out_log.append((port, value)) на OUT
  cpu.rb/wb/mem, cpu.peek_plane(addr) (экран без учёта квазидиска), cpu.kvaz.mem
  регистры a b c d e h l sp pc, флаги fz fs fp fc fac, halted, iff, iff_pend
Квазидиск не моделируется (park выключает его на старте: OUT 10h).
Такты — по vector06js (T4=4, T43=8, T5=8, T433=12, T4333=16, T533=16, T43333=20,
T53333=24, T43335=24).
"""


class _Kvaz:
    def __init__(self, mem):
        self.mem = mem


_PAR = bytes(1 if bin(i).count('1') % 2 == 0 else 0 for i in range(256))

# такты Вектора по опкоду (условные переходы/вызовы/возвраты — без учёта исхода; см. step)
_CYC = [0] * 256
for _op in range(256):
    if 0x40 <= _op <= 0x7f:
        _CYC[_op] = 8                                   # MOV (и HLT)
    elif 0x80 <= _op <= 0xbf:
        _CYC[_op] = 8 if _op & 7 == 6 else 4            # ALU r / ALU M
for _op, _c in {
    0x00: 4, 0x07: 4, 0x0f: 4, 0x17: 4, 0x1f: 4, 0x27: 4, 0x2f: 4, 0x37: 4, 0x3f: 4,
    0x02: 8, 0x12: 8, 0x0a: 8, 0x1a: 8, 0x32: 16, 0x3a: 16, 0x22: 20, 0x2a: 20,
    0xc6: 8, 0xce: 8, 0xd6: 8, 0xde: 8, 0xe6: 8, 0xee: 8, 0xf6: 8, 0xfe: 8,
    0xc3: 12, 0xcd: 24, 0xc9: 12, 0xe9: 8, 0xf9: 8, 0xeb: 4, 0xe3: 24,
    0xd3: 12, 0xdb: 12, 0xf3: 4, 0xfb: 4,
}.items():
    _CYC[_op] = _c
for _i in range(8):
    _CYC[0x06 | _i << 3] = 12 if _i == 6 else 8         # MVI
    _CYC[0x04 | _i << 3] = 12 if _i == 6 else 8         # INR
    _CYC[0x05 | _i << 3] = 12 if _i == 6 else 8         # DCR
    _CYC[0xc2 | _i << 3] = 12                           # Jcc
    _CYC[0xc7 | _i << 3] = 16                           # RST
for _p in range(4):
    _CYC[0x01 | _p << 4] = 12                           # LXI
    _CYC[0x03 | _p << 4] = 8                            # INX
    _CYC[0x0b | _p << 4] = 8                            # DCX
    _CYC[0x09 | _p << 4] = 12                           # DAD
    _CYC[0xc5 | _p << 4] = 16                           # PUSH
    _CYC[0xc1 | _p << 4] = 12                           # POP


class I8080:
    def __init__(self):
        self.mem = bytearray(0x10000)
        self.kvaz = _Kvaz(self.mem)
        self.a = self.b = self.c = self.d = self.e = self.h = self.l = 0
        self.sp = self.pc = 0
        self.fz = self.fs = self.fp = self.fc = self.fac = 0
        self.halted = False
        self.iff = 0
        self.iff_pend = 0
        self.cycles = 0
        self.icount = 0
        self.out_log = []
        self.wb_addr = None
        self.in_port = lambda port: 0xff

    # --- память ---
    def load_image(self, data, addr):
        self.mem[addr:addr + len(data)] = data

    def rb(self, a):
        return self.mem[a & 0xffff]

    def wb(self, a, v):
        self.mem[a & 0xffff] = v & 0xff

    def peek_plane(self, a):
        return self.mem[a & 0xffff]

    def _f16(self):
        m = self.mem; pc = self.pc
        v = m[pc] | m[(pc + 1) & 0xffff] << 8
        self.pc = (pc + 2) & 0xffff
        return v

    def push(self, v):
        sp = (self.sp - 1) & 0xffff; self.mem[sp] = (v >> 8) & 0xff
        sp = (sp - 1) & 0xffff; self.mem[sp] = v & 0xff
        self.sp = sp

    def pop(self):
        m = self.mem; sp = self.sp
        v = m[sp] | m[(sp + 1) & 0xffff] << 8
        self.sp = (sp + 2) & 0xffff
        return v

    # --- регистры по номеру 0..7 = B C D E H L M A ---
    def reg(self, i):
        if i == 0: return self.b
        if i == 1: return self.c
        if i == 2: return self.d
        if i == 3: return self.e
        if i == 4: return self.h
        if i == 5: return self.l
        if i == 6: return self.mem[self.h << 8 | self.l]
        return self.a

    def setreg(self, i, v):
        v &= 0xff
        if i == 0: self.b = v
        elif i == 1: self.c = v
        elif i == 2: self.d = v
        elif i == 3: self.e = v
        elif i == 4: self.h = v
        elif i == 5: self.l = v
        elif i == 6: self.mem[self.h << 8 | self.l] = v
        else: self.a = v

    def get_psw(self):
        f = 0x02 | self.fc | self.fp << 2 | self.fac << 4 | self.fz << 6 | self.fs << 7
        return self.a << 8 | f

    def set_psw(self, v):
        self.a = (v >> 8) & 0xff; f = v & 0xff
        self.fc = f & 1; self.fp = (f >> 2) & 1; self.fac = (f >> 4) & 1
        self.fz = (f >> 6) & 1; self.fs = (f >> 7) & 1

    def _szp(self, v):
        self.fz = 1 if v == 0 else 0
        self.fs = v >> 7
        self.fp = _PAR[v]

    def _alu(self, grp, v):
        a = self.a
        if grp == 0 or grp == 1:                         # ADD / ADC
            cy = self.fc if grp == 1 else 0
            r = a + v + cy
            self.fac = 1 if (a & 0xf) + (v & 0xf) + cy > 0xf else 0
            self.fc = r >> 8; r &= 0xff; self.a = r; self._szp(r)
        elif grp == 2 or grp == 3 or grp == 7:           # SUB / SBB / CMP
            cy = self.fc if grp == 3 else 0
            r = a - v - cy
            self.fac = 0 if (a & 0xf) - (v & 0xf) - cy < 0 else 1
            self.fc = 1 if r < 0 else 0; r &= 0xff
            if grp != 7: self.a = r
            self._szp(r)
        elif grp == 4:                                   # ANA
            self.fac = 1 if (a | v) & 0x08 else 0
            r = a & v; self.a = r; self.fc = 0; self._szp(r)
        elif grp == 5:                                   # XRA
            r = a ^ v; self.a = r; self.fc = 0; self.fac = 0; self._szp(r)
        else:                                            # ORA
            r = a | v; self.a = r; self.fc = 0; self.fac = 0; self._szp(r)

    def _cond(self, cc):
        if cc == 0: return not self.fz
        if cc == 1: return self.fz
        if cc == 2: return not self.fc
        if cc == 3: return self.fc
        if cc == 4: return not self.fp
        if cc == 5: return self.fp
        if cc == 6: return not self.fs
        return self.fs

    # --- прерывание (RST 7 на Векторе) ---
    def maybe_interrupt(self):
        if self.iff and not self.iff_pend:
            self.iff = 0
            self.halted = False
            self.push(self.pc)
            self.pc = 0x38
            self.cycles += 16
            return True
        return False

    def step(self):
        if self.iff_pend:
            self.iff_pend -= 1
            if not self.iff_pend:
                self.iff = 1
        if self.halted:
            self.cycles += 4
            return
        m = self.mem
        op = m[self.pc]; self.pc = (self.pc + 1) & 0xffff
        self.icount += 1
        cyc = _CYC[op]
        if 0x40 <= op <= 0x7f:
            if op == 0x76:
                self.halted = True                            # HLT: PC уже за ним
            else:
                self.setreg((op >> 3) & 7, self.reg(op & 7))
        elif 0x80 <= op <= 0xbf:
            self._alu((op >> 3) & 7, self.reg(op & 7))
        else:
            lo = op & 7
            if lo == 6 and op < 0x40:                     # MVI
                v = m[self.pc]; self.pc = (self.pc + 1) & 0xffff
                self.setreg(op >> 3, v)
            elif lo == 4 and op < 0x40:                   # INR
                i = op >> 3; v = (self.reg(i) + 1) & 0xff
                self.fac = 1 if v & 0xf == 0 else 0
                self.setreg(i, v); self._szp(v)
            elif lo == 5 and op < 0x40:                   # DCR
                i = op >> 3; o = self.reg(i); v = (o - 1) & 0xff
                self.fac = 0 if o & 0xf == 0 else 1
                self.setreg(i, v); self._szp(v)
            elif op < 0x40:
                self._misc(op)
            else:
                cyc = self._high(op, cyc)
        self.cycles += cyc

    def _misc(self, op):
        m = self.mem
        if op == 0x00: return
        p = op >> 4
        k = op & 0x0f
        if k == 1:
            v = self._f16()
            if p == 0: self.b, self.c = v >> 8, v & 0xff
            elif p == 1: self.d, self.e = v >> 8, v & 0xff
            elif p == 2: self.h, self.l = v >> 8, v & 0xff
            else: self.sp = v
            return
        if k == 3 or k == 0x0b:
            dlt = 1 if k == 3 else -1
            if p == 0: v = ((self.b << 8 | self.c) + dlt) & 0xffff; self.b, self.c = v >> 8, v & 0xff
            elif p == 1: v = ((self.d << 8 | self.e) + dlt) & 0xffff; self.d, self.e = v >> 8, v & 0xff
            elif p == 2: v = ((self.h << 8 | self.l) + dlt) & 0xffff; self.h, self.l = v >> 8, v & 0xff
            else: self.sp = (self.sp + dlt) & 0xffff
            return
        if k == 9:
            s = (self.b << 8 | self.c, self.d << 8 | self.e, self.h << 8 | self.l, self.sp)[p]
            r = (self.h << 8 | self.l) + s
            self.fc = r >> 16; r &= 0xffff; self.h, self.l = r >> 8, r & 0xff
            return
        if op == 0x02: m[self.b << 8 | self.c] = self.a; return
        if op == 0x12: m[self.d << 8 | self.e] = self.a; return
        if op == 0x0a: self.a = m[self.b << 8 | self.c]; return
        if op == 0x1a: self.a = m[self.d << 8 | self.e]; return
        if op == 0x32: m[self._f16()] = self.a; return
        if op == 0x3a: self.a = m[self._f16()]; return
        if op == 0x22: a = self._f16(); m[a] = self.l; m[(a + 1) & 0xffff] = self.h; return
        if op == 0x2a: a = self._f16(); self.l = m[a]; self.h = m[(a + 1) & 0xffff]; return
        if op == 0x07: self.fc = self.a >> 7; self.a = ((self.a << 1) | self.fc) & 0xff; return
        if op == 0x0f: self.fc = self.a & 1; self.a = (self.a >> 1) | (self.fc << 7); return
        if op == 0x17: nc = self.a >> 7; self.a = ((self.a << 1) | self.fc) & 0xff; self.fc = nc; return
        if op == 0x1f: nc = self.a & 1; self.a = (self.a >> 1) | (self.fc << 7); self.fc = nc; return
        if op == 0x27:
            a = self.a; add = 0; c = self.fc
            if (a & 0x0f) > 9 or self.fac: add |= 0x06
            if (a >> 4) > 9 or c or ((a >> 4) >= 9 and (a & 0x0f) > 9): add |= 0x60; c = 1
            self.fac = 1 if (a & 0x0f) + (add & 0x0f) > 0x0f else 0
            self.a = (a + add) & 0xff; self.fc = c; self._szp(self.a); return
        if op == 0x2f: self.a ^= 0xff; return
        if op == 0x37: self.fc = 1; return
        if op == 0x3f: self.fc ^= 1; return
        # недокументированные NOP 08 10 18 20 28 30 38
        return

    def _high(self, op, cyc):
        m = self.mem
        lo = op & 7
        cc = (op >> 3) & 7
        if lo == 2:                                       # Jcc
            t = self._f16()
            if self._cond(cc): self.pc = t
            return cyc
        if lo == 4:                                       # Ccc
            t = self._f16()
            if self._cond(cc): self.push(self.pc); self.pc = t; return 24
            return 16
        if lo == 0:                                       # Rcc
            if self._cond(cc): self.pc = self.pop(); return 16
            return 8
        if lo == 7:                                       # RST
            self.push(self.pc); self.pc = cc * 8; return cyc
        if lo == 6:                                       # ALU imm
            v = m[self.pc]; self.pc = (self.pc + 1) & 0xffff
            self._alu(cc, v); return cyc
        if op == 0xc3 or op == 0xcb: self.pc = self._f16(); return 12
        if op == 0xcd or op in (0xdd, 0xed, 0xfd):
            t = self._f16(); self.push(self.pc); self.pc = t; return 24
        if op == 0xc9 or op == 0xd9: self.pc = self.pop(); return 12
        if op == 0xc5: self.push(self.b << 8 | self.c); return cyc
        if op == 0xd5: self.push(self.d << 8 | self.e); return cyc
        if op == 0xe5: self.push(self.h << 8 | self.l); return cyc
        if op == 0xf5: self.push(self.get_psw()); return cyc
        if op == 0xc1: v = self.pop(); self.b, self.c = v >> 8, v & 0xff; return cyc
        if op == 0xd1: v = self.pop(); self.d, self.e = v >> 8, v & 0xff; return cyc
        if op == 0xe1: v = self.pop(); self.h, self.l = v >> 8, v & 0xff; return cyc
        if op == 0xf1: self.set_psw(self.pop()); return cyc
        if op == 0xeb: self.h, self.d = self.d, self.h; self.l, self.e = self.e, self.l; return cyc
        if op == 0xe3:
            sp = self.sp; t = m[sp] | m[(sp + 1) & 0xffff] << 8
            m[sp] = self.l; m[(sp + 1) & 0xffff] = self.h; self.h, self.l = t >> 8, t & 0xff
            return cyc
        if op == 0xf9: self.sp = self.h << 8 | self.l; return cyc
        if op == 0xe9: self.pc = self.h << 8 | self.l; return cyc
        if op == 0xd3:
            p = m[self.pc]; self.pc = (self.pc + 1) & 0xffff
            self.out_log.append((p, self.a)); return cyc
        if op == 0xdb:
            p = m[self.pc]; self.pc = (self.pc + 1) & 0xffff
            self.a = self.in_port(p) & 0xff; return cyc
        if op == 0xf3: self.iff = 0; self.iff_pend = 0; return cyc
        if op == 0xfb: self.iff_pend = 1 if not self.iff else 0; return cyc
        raise RuntimeError(f"неизвестный опкод {op:#04x} на pc={(self.pc - 1) & 0xffff:#06x}")
