#!/usr/bin/env python3
"""Смоук звукового тракта: AY-env и no-AY-env; схема KV: УС — музыка вкл/выкл (эффекты
остаются), ВК — пауза (шаги и звук стоят), АР2 в паузе — выход на титул; сцена и герой."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "vendor"))
from emu8080 import I8080
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pit2 import Pit2
BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def make(rom_path, have_ay):
    kbd=[0xff]*8; sel=[0xff]; us=[0xff]
    st={"reg":0, "data":{}, "ay":0, "vi":0, "mus":0, "us":us}
    cpu=I8080(); cpu.load_image(open(rom_path,"rb").read(),0x100); cpu.pc=0x100
    pit=Pit2(cpu)
    def in_port(port):
        if port==0x09: return pit.read()
        if port==0x02:
            v=0xff
            for r in range(8):
                if not (sel[0]>>r)&1: v&=kbd[r]
            return v
        if port==0x01: return us[0]
        if have_ay and port in (0x14,0x15):
            return st["data"].get(st["reg"],0)
        return 0xff
    cpu.in_port=in_port
    class OutHook(list):
        def append(self,item):
            p,val=item
            if p in (0x08,0x09): pit.out(p,val)
            if p==0x03: sel[0]=val
            elif p==0x15: st["reg"]=val&0x0f
            elif p==0x14:
                st["data"][st["reg"]]=val; st["ay"]+=1
                r=st["reg"]
                if 8<=r<=10 and val&15 and cpu.rb(0x1412+10*(r-8))&0x80: st["mus"]+=1
            elif p in (0x0a,0x0b) or (p==0x08 and val&0x30 and (val>>6)!=2): st["vi"]+=1
            # канал 2 (порт 09h, слова C0h–FFh в 08h) и защёлки — часы луча героя, не музыка
    cpu.out_log=OutHook()
    return cpu,kbd,st

def run(cpu,kbd,st,n,presses=(),usk=False):
    FRAME=59904; f=0; nxt=((cpu.cycles//FRAME)+1)*FRAME
    while f<n:
        cpu.step()
        if cpu.cycles>=nxt:
            nxt+=FRAME; f+=1
            for r in range(8): kbd[r]=0xff
            for row,mask in presses: kbd[row]&=~mask
            st["us"][0]=0xbf if usk else 0xff
            cpu.maybe_interrupt()

def counters(st): a,v=st["ay"],st["vi"]; st["ay"]=0; st["vi"]=0; return a,v

rom = os.path.join(BASE,"build/park_out.rom")
ok = True

for env in (True, False):
    cpu,kbd,st = make(rom, env)
    run(cpu,kbd,st,360,[(2,0x08)]); run(cpu,kbd,st,1100)
    a,v = counters(st)
    print("[env %s] старт: AY=%d ВИ53=%d" % ("AY" if env else "no-AY", a, v))
    if env and not (a>300 and v<10): ok=False          # AY играет
    if not env and not (v>50 and a<50): ok=False       # ВИ53 играет
if True:
    # схема KV на AY: УС / ВК / АР2
    cpu,kbd,st = make(rom, True)
    run(cpu,kbd,st,360,[(2,0x08)]); run(cpu,kbd,st,700)
    st["mus"]=0; run(cpu,kbd,st,300); m0=st["mus"]
    run(cpu,kbd,st,3,usk=True); st["mus"]=0; counters(st); run(cpu,kbd,st,300); m1=st["mus"]; a1,_=counters(st)
    run(cpu,kbd,st,3,usk=True); st["mus"]=0; run(cpu,kbd,st,300); m2=st["mus"]
    print("  УС: громких нот музыки %d -> выкл %d (записей AY %d) -> вкл %d" % (m0,m1,a1,m2))
    if not (m0>0 and m1==0 and a1>0 and m2>0): ok=False
    t0=cpu.rb(0x1403); run(cpu,kbd,st,3,[(0,0x04)]); counters(st); run(cpu,kbd,st,100)
    t1=cpu.rb(0x1403); a,v=counters(st)
    print("  ВК пауза: шагов за 100 кадров %d, AY=%d" % ((t1-t0)&255, a))
    if (t1-t0)&255>4 or a>0: ok=False
    run(cpu,kbd,st,3,[(1,0x04)]); run(cpu,kbd,st,10); ph=cpu.rb(0x1400); run(cpu,kbd,st,400); ph2=cpu.rb(0x1400)
    print("  АР2 в паузе: шаг ML %d, через 400 кадров %d, g_Flags %02X" % (ph,ph2,cpu.rb(0x1402)))
    if not (ph<=1 and 1<=ph2<=7 and not cpu.rb(0x1402)&0x40): ok=False

# сцена строится в цвете и герой управляем (пиксель-паритет с монохромным
# оригиналом невозможен с введения цветного рендера)
cpu,kbd,st = make(rom, True)
run(cpu,kbd,st,360,[(2,0x08)]); run(cpu,kbd,st,1100)
nz = [sum(1 for off in range(0x2000) if cpu.peek_plane(0x8000+p*0x2000+off)) for p in range(4)]
print("ненулевые байты планов:", nz)
if not (nz[0]>300 and nz[1]>300): ok=False   # 2+2: фон в планах 0-1
x0=cpu.rb(0x1535); run(cpu,kbd,st,60,[(0,0x40)]); x1=cpu.rb(0x1535)
print("герой: X %d -> %d" % (x0,x1))
if x1<=x0: ok=False
print("СМОУК:", "✓" if ok else "✗")
sys.exit(0 if ok else 1)
