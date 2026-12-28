#!/usr/bin/env python3
"""Гейт антилавины: массовые смерти/переходы, детектор улёта PC в данные."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "vendor"))
from emu8080 import I8080
BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
kbd=[0xff]*8; sel=[0xff]
cpu=I8080(); cpu.load_image(open(os.path.join(BASE,"build/park_out.rom"),"rb").read(),0x100); cpu.pc=0x100
def in_port(port):
    if port==0x02:
        v=0xff
        for r in range(8):
            if not (sel[0]>>r)&1: v&=kbd[r]
        return v
    return 0xff
cpu.in_port=in_port
class OutHook(list):
    def append(self,item):
        if item[0]==0x03: sel[0]=item[1]
cpu.out_log=OutHook()
FRAME=59904
def run(n,presses=()):
    f=0; nxt=((cpu.cycles//FRAME)+1)*FRAME
    while f<n:
        p=cpu.pc
        if 0x1400<=p<0x1800 or (p<0x30 and p not in (0x08, 0x10)):   # RST8/16 = jp spr_punch_de/hl
            print("УЛЁТ pc=%04x сцена=%d" % (p, cpu.rb(0x1454))); sys.exit(1)
        cpu.step()
        if cpu.cycles>=nxt:
            nxt+=FRAME; f+=1
            for r in range(8): kbd[r]=0xff
            for row,mask in presses: kbd[row]&=~mask
            cpu.maybe_interrupt()
run(360,[(2,0x08)]); run(1050)
for step in range(300):
    ph=cpu.rb(0x1400); wm=cpu.rb(0x1538)
    if ph==11 and wm==0: run(10,[(0,0x40)])
    else: run(50)
    if cpu.rb(0x1400)==8:
        run(200,[(2,0x08)]); run(600)
print("СМОУК СМЕРТЕЙ: ✓ (300 шагов без улётов)")
