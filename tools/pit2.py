"""Канал 2 ВИ53 для смоуков на emu8080: режим 2, счёт вниз 1,5 МГц (такт ЦП / 2).
Игра в режиме AY считает по нему кадры (fr_poll) — без таймера она стоит."""

class Pit2:
    def __init__(self, cpu):
        self.cpu = cpu; self.start = None; self.period = 0x10000
        self.latch = None; self.rd_hi = False; self.wr_lo = None

    def count(self):
        if self.start is None: return 0
        return (self.period - ((self.cpu.cycles - self.start) // 2) % self.period) & 0xffff

    def out(self, port, val):
        if port == 0x08 and (val >> 6) == 2:
            if val & 0x30 == 0:
                if self.latch is None: self.latch = self.count(); self.rd_hi = False
            else:
                self.start = None; self.latch = None; self.rd_hi = False; self.wr_lo = None
        elif port == 0x09:
            if self.wr_lo is None: self.wr_lo = val
            else:
                self.period = (self.wr_lo | val << 8) or 0x10000
                self.wr_lo = None; self.start = self.cpu.cycles

    def read(self):
        v = self.count() if self.latch is None else self.latch
        if self.rd_hi: self.rd_hi = False; self.latch = None; return v >> 8
        self.rd_hi = True; return v & 0xff
