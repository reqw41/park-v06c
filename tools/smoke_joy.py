#!/usr/bin/env python3
"""Смоук джойстика: (A) старт FIRE -> 1P (режим клавиатуры, джойстик подмешан): движение+прыжок;
(C) джойстик «П» (порт 06) и старт пробелом;
(B) старт «3» -> keyboard: клавиши работают И джойстик работает (vec_joy)."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "vendor"))
from emu8080 import I8080
BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROM = os.environ.get("PARK_ROM", os.path.join(BASE, "build/park_out.rom"))

def session():
    kbd=[0xff]*8; sel=[0xff]; joy=[0xff]; joyp=[0xff]
    cpu=I8080(); cpu.load_image(open(ROM,"rb").read(),0x100); cpu.pc=0x100
    def in_port(port):
        if port==0x02:
            v=0xff
            for r in range(8):
                if not (sel[0]>>r)&1: v&=kbd[r]
            return v
        if port==0x0e: return joy[0]
        if port==0x06: return joyp[0]
        return 0xff
    cpu.in_port=in_port
    class OutHook(list):
        def append(self,item):
            if item[0]==0x03: sel[0]=item[1]
    cpu.out_log=OutHook()
    FRAME=59904
    def run(n,presses=(),j=0xff,jp=0xff):
        joy[0]=j; joyp[0]=jp
        f=0; nxt=((cpu.cycles//FRAME)+1)*FRAME
        while f<n:
            cpu.step()
            if cpu.cycles>=nxt:
                nxt+=FRAME; f+=1
                for r in range(8): kbd[r]=0xff
                for row,mask in presses: kbd[row]&=~mask
                cpu.maybe_interrupt()
    return cpu, run

ok=True
# A: старт с кнопки джойстика
cpu,run = session()
run(320); ph0=cpu.rb(0x1400)
run(15,j=0xbf); run(400); ph1=cpu.rb(0x1400)
print("[A] фаза %d -> %d после FIRE (старт)" % (ph0,ph1))
if ph1==ph0: ok=False
run(700)
x0=cpu.rb(0x1535); run(90,j=0xfe); x1=cpu.rb(0x1535)
print("[A] joy-вправо: X %d -> %d" % (x0,x1))
if x1<=x0: ok=False
wm=None
for _ in range(15):
    run(1,j=0xbf)
    if cpu.rb(0x1538)==1: wm=1; break
print("[A] joy-FIRE: прыжок =", wm)
if wm!=1: ok=False
# B: старт «3», keyboard-режим
cpu,run = session()
run(360,[(2,0x08)]); run(1100)
x0=cpu.rb(0x1535); run(60,[(0,0x40)]); x1=cpu.rb(0x1535)
print("[B] клавиша-вправо: X %d -> %d" % (x0,x1))
if x1<=x0: ok=False
x2=x1; run(60,j=0xfe); x3=cpu.rb(0x1535)
print("[B] joy-вправо (через vec_joy): X %d -> %d" % (x2,x3))
if x3<=x2: ok=False
# C: старт пробелом, движение и прыжок джойстиком «П»
cpu,run = session()
run(320); ph0=cpu.rb(0x1400)
run(15,[(7,0x80)]); run(1100); ph1=cpu.rb(0x1400)
print("[C] фаза %d -> %d после пробела (старт)" % (ph0,ph1))
if ph1==ph0: ok=False
x0=cpu.rb(0x1535); run(60,jp=0xfe); x1=cpu.rb(0x1535)
print("[C] «П»-вправо: X %d -> %d" % (x0,x1))
if x1<=x0: ok=False
print("СМОУК ДЖОЙСТИКА:", "✓" if ok else "✗")
sys.exit(0 if ok else 1)
