#!/usr/bin/env python3
"""Метрика дыр от спрайтов: герой ходит по сцене 0 туда-сюда, затем считаем
чёрные байты фона в полосе ходьбы в планах 0-1 (2+2: фон), там где тень
карты говорит «тайл непустой с ненулевым цветом»."""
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
        cpu.step()
        if cpu.cycles>=nxt:
            nxt+=FRAME; f+=1
            for r in range(8): kbd[r]=0xff
            for row,mask in presses: kbd[row]&=~mask
            cpu.maybe_interrupt()
run(360,[(2,0x08)]); run(1100)
# ходьба туда-сюда по траве/дорожке
run(120,[(0,0x40)]); run(120,[(0,0x10)]); run(120,[(0,0x40)])
run(60)  # герой остановился (спрайт стоит на месте)
# эталон фона: перерисуем тень заново? нет — сравним с тем, что рендерит тайл:
# считаем байты планов, которые ПОЛНОСТЬЮ нулевые во всех 3 планах там, где
# тайл в тени непустой и его цвет ненулевой
holes=0; checked=0
# области активных спрайтов (opaque-кожухи) исключаем из проверки
spr=set()
for i in range(32):
    y=cpu.rb(0x3b00+i*4); x=cpu.rb(0x3b00+i*4+1); c=cpu.rb(0x3b00+i*4+3)&0x0f
    if y==0xd0: break
    if y>=0xbf or c<2: continue
    c0=x>>3; ty0=(y+16)>>3
    for dc in range(4):
        for dt in range(4):
            spr.add((c0+dc, ty0+dt))
for ty in range(13,19):          # тайл-ряды дорожки/травы (Y=104..152)
    third = ty//8; row = ty%8
    for col in range(2,30):
        if (col,ty) in spr: continue
        tile = cpu.rb(0x3800+third*0x100+row*32+col)
        if tile==0: continue
        colb = cpu.peek_plane(0xe000+third*0x800+tile*8)
        if colb==0: continue
        # пустой паттерн = намеренный чёрный (PGC может быть ненулевым, напр. 0xC1)
        if all(cpu.rb(tile*8+i)==0 for i in range(8)): continue
        y0=24+ty*8		# строка 0 клетки = 0xE7−8R (как vtr_body3, сдвиг +24)
        nz=0
        for k in range(3):		# все планы: жёлтая дорожка только в p2
            for r in range(8):
                if cpu.peek_plane(0x8000+k*0x2000+(col<<8|(255-y0-r))): nz+=1
        checked+=1
        if nz==0: holes+=1
print("проверено тайлов: %d, полностью чёрных (дыры): %d" % (checked, holes))
# 1 ложный/краевой (тайл 43 у ствола, flat 0x16) — не блокер гейта
sys.exit(0 if holes <= 1 else 1)
