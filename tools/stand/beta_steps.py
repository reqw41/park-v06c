#!/usr/bin/env python3
"""Бета (Вектор, i8080) по записи ввода MSX-эталона: снимки ОЗУ игры по шагам логики.

ОЗУ беты 1400h–18FFh = ОЗУ MSX E000h–E4FFh (сдвиг CC00h), снимки того же формата, что у
tools/openmsx/golden.tcl и стенда, — сверяются tools/stand/step_cmp.py (docs/GOLDEN.md §6).

Шаг = вызов MainGameLoop из INT_Handler (адреса — из build/park_out.lst).
Ввод: функция беты «ряд клавиатуры MSX» (1088h, A = значение порта AAh) отдаёт ряд из
записи; джойстик (vec_gtstck) — ничего не нажато, как у openMSX (PSG рег. 14 = BFh).
LD A,R оригинала бета заменила счётчиком 13DBh (5 мест) — после него A берётся из записи.

  beta_steps.py запись.rec pre.bin post.bin [rom]
PK_FRAMES=файл — номер кадра на входе в каждый шаг (темп).
"""
import os, re, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'vendor'))
from emu8080 import I8080

BASE = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
rec, fpre, fpost = sys.argv[1:4]
ROM = sys.argv[4] if len(sys.argv) > 4 else os.path.join(BASE, 'build/park_out.rom')
LST = os.path.join(BASE, 'build/park_out.lst')
SHIFT = 0xCC00          # MSX E000h -> бета 1400h
FRAME = 59904

lab, call_ret = {}, None
for ln in open(LST, encoding='utf-8', errors='replace'):
    m = re.match(r'^\S+\s+([0-9A-F]{4})\s+(?:[0-9A-F ]+\s+)?(\w+):', ln)
    if m: lab[m.group(2)] = int(m.group(1), 16)
    m = re.match(r'^\S+\s+([0-9A-F]{4})\s+CD [0-9A-F]{2} [0-9A-F]{2}\s+call MainGameLoop', ln)
    if m: call_ret = int(m.group(1), 16) + 3
MGL, GTSTCK, KROW = lab['MainGameLoop'], lab['vec_gtstck'], 0x1088
# PK_SNDSTEP=1: doSOUND раз на шаг логики (как у MSX: в обработчике перед шагом), а не каждый кадр
SNDSTEP = os.environ.get('PK_SNDSTEP') == '1'
DOSOUND = lab['doSOUND']
in_snd = False
assert call_ret, 'нет call MainGameLoop в листинге'

rom = open(ROM, 'rb').read()
RNG = []
pat = bytes.fromhex('3adb133c32db13')
i = rom.find(pat)
while i >= 0:
    RNG.append(0x100 + i + len(pat)); i = rom.find(pat, i + 1)
assert len(RNG) == 5, f'мест счётчика случайности {len(RNG)} (ждали 5)'
# порядок мест RNG беты = порядок мест LD A,R оригинала (5904h, 5D4Bh, 62C2h, 630Dh, 6452h)
MSX_LDAR = [0x5904, 0x5D4B, 0x62C2, 0x630D, 0x6452]
SITE = dict(zip(sorted(RNG), MSX_LDAR))

play, ldar, last = {}, [], 1 << 30
for ln in open(rec, encoding='utf-8'):
    w = ln.split()
    if not w or ln[0] == '#' or w[0] == 'scenario': continue
    if w[0] == 'end': last = int(w[1]); continue
    s, op = int(w[0]), w[1]
    if op == 'A': ldar.append((s, int(w[2], 16), int(w[3], 16))); continue
    play.setdefault(s, []).append((op, int(w[2], 16) if op == 'W' else int(w[2]), int(w[3], 16)))

cpu = I8080(); cpu.load_image(rom, 0x100); cpu.pc = 0x100
mat = [0] * 11
cpu.out_log = type('N', (list,), {'append': lambda s, i: None})()
cpu.in_port = lambda p: 0xff
pre, post = open(fpre, 'wb'), open(fpost, 'wb')
fstep = open(os.environ['PK_FRAMES'], 'w') if os.environ.get('PK_FRAMES') else None
snap = lambda: bytes(cpu.mem[0x1400:0x1900])
t = li = 0; frames = 0; nxt = FRAME; bad = None
while True:
    pc = cpu.pc
    if SNDSTEP and pc == MGL and not in_snd:
        in_snd = True; cpu.push(MGL); cpu.pc = DOSOUND; continue
    if SNDSTEP and pc == DOSOUND and not in_snd:
        cpu.pc = cpu.pop(); continue
    if pc == MGL:
        in_snd = False
        t += 1
        if t > last: t -= 1; break
        for op, x, y in play.get(t, ()):
            if op == 'K': mat[x] = y
            else: cpu.wb(x - SHIFT, y)
        pre.write(snap())
        if fstep: fstep.write(f'{t} {frames}\n')
    elif pc == call_ret and t:
        post.write(snap())
    elif pc == KROW:
        r = cpu.a & 15
        cpu.a = (~mat[r]) & 0xff if r < 11 else 0xff
        cpu.pc = cpu.pop(); cpu.cycles += 12; continue
    elif pc == GTSTCK:
        cpu.a = 0; cpu.pc = cpu.pop(); cpu.cycles += 12; continue
    elif pc in SITE:
        e = ldar[li] if li < len(ldar) else None
        if not e or e[0] != t or e[1] != SITE[pc]:
            bad = f'случайность в {pc:04x} (= {SITE[pc]:04x} MSX) на шаге {t}: в записи {e}'
            break
        cpu.a = e[2]; li += 1
    cpu.step()
    if cpu.cycles >= nxt:
        nxt += FRAME; frames += 1
        cpu.maybe_interrupt()
    if frames > last * 4 + 2000:
        bad = f'стоим: шаг {t}, кадров {frames}'; break
pre.close(); post.close()
if fstep: fstep.close()
if bad: print('⚠ ' + bad)
print(f'бета: шагов {t}, кадров {frames}, кадров на шаг {frames / max(t, 1):.2f}')
