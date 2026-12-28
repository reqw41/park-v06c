// Стенд вывода на vector06js без окна (этап 0.2, docs/PLAN_KV10.md): бета из записи ввода
// MSX-эталона (golden/rec/<имя>.rec), как tools/stand/beta_steps.py, и замеры по кадрам:
//   темп   — шагов логики (входов в MainGameLoop) на кадр;
//   брак   — пиксели поля, где картинка луча ≠ видеопамять на конец кадра (объект показан
//            не там, наполовину или не показан: мерцание и разрывы, как «брак» в KV).
//   node tools/v06js/flick.js <имя> [rom] [--png каталог --every N]
// Итог — строка JSON в stdout; по шагам — build/v06js/<имя>.flick.txt (кадр шаг брак_пикс).
"use strict";
const fs=require("fs"),vm=require("vm"),path=require("path"),zlib=require("zlib");
const V=process.env.V06||(process.env.HOME+"/projects/vector06js");
const BASE=path.resolve(__dirname,"../..");
const args=process.argv.slice(2);
const NAME=args[0]; const ROM=(args[1]&&!args[1].startsWith("--"))?args[1]:BASE+"/build/park_out.rom";
const opt=k=>{const i=args.indexOf(k);return i>=0?args[i+1]:null;};
const PNG=opt("--png"), EVERY=+(opt("--every")||500);
const AT=(opt("--at")||"").split(",").filter(Boolean).map(Number); let atI=0;   // снимки на первом кадре шага ≥ N
const LSTF=opt("--lst")||BASE+"/build/park_out.lst";
const lst=fs.readFileSync(LSTF,"utf8");
const lab=n=>{const m=lst.match(new RegExp("^\\d+\\+*\\s*([0-9A-F]{4})\\s+(?:[0-9A-F ]+\\s+)?"+n+":","m"));return m?parseInt(m[1],16):-1;};
const MGL=lab("MainGameLoop"), GTSTCK=lab("vec_gtstck"), KROW=0x1088;

// --- запись
const play=new Map(), ldar=[]; let last=1<<30;
for(const ln of fs.readFileSync(BASE+"/golden/rec/"+NAME+".rec","utf8").split("\n")){
  const w=ln.trim().split(/\s+/); if(!w[0]||ln[0]==="#"||w[0]==="scenario")continue;
  if(w[0]==="end"){last=+w[1];continue;}
  const s=+w[0];
  if(w[1]==="A"){ldar.push([s,parseInt(w[2],16),parseInt(w[3],16)]);continue;}
  if(!play.has(s))play.set(s,[]);
  play.get(s).push(w[1]==="K"?["K",+w[2],parseInt(w[3],16)]:["W",parseInt(w[2],16)-0xCC00,parseInt(w[3],16)]);
}
const rom=new Uint8Array(fs.readFileSync(ROM));
const SITE=new Map(); {const pat=[0x3a,0xdb,0x13,0x3c,0x32,0xdb,0x13];const MS=[0x5904,0x5D4B,0x62C2,0x630D,0x6452];const hits=[];
  for(let i=0;i+pat.length<=rom.length;i++){let ok=1;for(let k=0;k<pat.length;k++)if(rom[i+k]!==pat[k]){ok=0;break;}if(ok)hits.push(0x100+i+pat.length);}
  if(hits.length!==5)throw new Error("мест RNG "+hits.length); hits.forEach((a,i)=>SITE.set(a,MS[i]));}

// --- эмулятор
const g={};g.window=g;
function fcx(){return{createImageData:()=>({data:new Uint8ClampedArray(4)}),putImageData(){},getImageData:()=>({data:new Uint8ClampedArray(4)}),drawImage(){},fillRect(){},save(){},restore(){},scale(){},setTransform(){}};}
function fc(){return{width:0,height:0,style:{},getContext:()=>fcx()};}
g.document={createElement:fc,getElementById:fc};g.requestAnimationFrame=()=>0;g.setTimeout=()=>0;g.print=()=>0;
g.console={log(){},debug(){},warn(){},error(){},info(){}};
const ctx=vm.createContext(g);
for(const f of ["i8080-js/i8080_trace.js","i8080-js/i8080_disasm.js","i8080-js/i8080.js","src/fili.js","src/ay.js","src/fd1793.js","src/fddimage.js","src/i8253.js","src/io.js","src/keyboard.js","src/memory.js","src/sound.js","src/tv.js"])
  vm.runInContext(fs.readFileSync(V+"/"+f,"utf8"),ctx,{filename:f});
const memory=new ctx.Memory(),keyboard=new ctx.Keyboard(),timer=new ctx.I8253(),ay=new ctx.AY(),
      floppy=new(ctx.Floppy().FD1793)(),io=new ctx.IO(keyboard,timer,memory,ay,floppy);
const cpu=new ctx.I8080(memory,io),tape={advance(){},sample:0,reset(){}},v=new ctx.Vector06c(cpu,memory,io,ay,tape);
const W=576,H=288; v.bmp=new Uint32Array(W*H);v.displayFrame=()=>{};v.dbg=null;
memory.init_from_array(rom,0x100);memory.detach_boot&&memory.detach_boot();
cpu.pc=0x100;cpu.sp=0xc300;cpu.iff=false;
const wr=(a,x)=>memory.write(a&0xffff,x&0xff,false);
// --acc файл: карта доступа (бит0 исполнение, бит1 чтение, бит2 запись) по 64К, OR с файлом
const ACC=opt("--acc"); const acc=ACC?(fs.existsSync(ACC)?new Uint8Array(fs.readFileSync(ACC)):new Uint8Array(0x10000)):null;
// PK_WHO=lo-hi (hex): какие PC читают/пишут диапазон -> build/v06js/<имя>.who.txt
const WHO=(process.env.PK_WHO||"").split("-").map(x=>parseInt(x,16)); const who=new Map();
const WSTEP=new Map(); if(WHO.length===2){const R=memory.read.bind(memory),Wm=memory.write.bind(memory);
  memory.read=(a,st)=>{if(!st&&a>=WHO[0]&&a<=WHO[1]){const k="R "+cpu.pc.toString(16);who.set(k,(who.get(k)||0)+1);}return R(a,st);};
  memory.write=(a,x,st)=>{if(a>=WHO[0]&&a<=WHO[1]){const k=(st?"S ":"W ")+cpu.pc.toString(16);who.set(k,(who.get(k)||0)+1); if(!st){const ph=memory.bytes[memory.tobank(0x1400)];WSTEP.set(ph,(WSTEP.get(ph)||0)+1);}}return Wm(a,x,st);};}
const WWL=[]; if(process.env.PK_WW){const [c0,c1,l0,l1,sc]=process.env.PK_WW.split(",").map(x=>parseInt(x,16)); const Wm=memory.write.bind(memory);
  memory.write=(a,x,st)=>{if(!st&&a>=0x8000&&a<0xe000){const col=(a>>8)&31, lo=a&255; if(col>=c0&&col<=c1&&lo>=l0&&lo<=l1&&memory.bytes[memory.tobank(0x1454)]===sc&&WWL.length<4000) WWL.push([frames_,v.between,cpu.pc,a,x]);} return Wm(a,x,st);};}
if(acc){const R=memory.read.bind(memory),Wm=memory.write.bind(memory);
  memory.read=(a,st)=>{acc[a&0xffff]|=2;return R(a,st);};
  memory.write=(a,x,st)=>{acc[a&0xffff]|=4;return Wm(a,x,st);};}

// --vram файл: на входе в шаг t (= после шага t-1) карта имён 3800h (768) + паттерны 2000h (6144)
//   + склад цветов E000h (6144) — сверка карт тайлов и цветов с MSX (tools/stand/tile_cmp.py)
// --shots каталог: на шагах из --at ещё и экран: планы 8000h–FFFFh, палитра (16×u32), прокрутка,
//   нарисованный список спрайтов XS (0D00h, 128 байт)
const VRAMF=opt("--vram"), SHOTS=opt("--shots"); const vfd=VRAMF?fs.openSync(VRAMF,"w"):null;
const AT_SET=new Set(AT);
const mrd=(a,n)=>{const b=Buffer.alloc(n);for(let i=0;i<n;i++)b[i]=memory.bytes[memory.tobank((a+i)&0xffff)];return b;};
function vdump(){
  if(vfd&&t>=2) fs.writeSync(vfd,Buffer.concat([mrd(0x3800,768),mrd(0x2000,6144),mrd(0xE000,6144)]));
  if(SHOTS&&AT_SET.has(t-1)){ fs.mkdirSync(SHOTS,{recursive:true});
    const pal=v.filler?v.filler.palette:io.Palette, pb=Buffer.alloc(64); for(let i=0;i<16;i++)pb.writeUInt32LE(pal[i]>>>0,i*4);
    fs.writeFileSync(`${SHOTS}/s${t-1}.bin`,Buffer.concat([mrd(0x8000,0x8000),pb,Buffer.from([io.ScrollStart()&255]),mrd(0x0D00,128)])); }
}
// --sndsync: на входе в шаг каналы звука E00Fh–E02Dh берутся из снимка MSX «до шага»
//   (build/golden/omsx/<имя>.pre.gz): фаза 15 ждёт канал звука, а звук беты свой — без этого
//   tour расходится с оригиналом после первого конца этапа (docs/GOLDEN.md §6)
const SNDS=args.includes("--sndsync")?zlib.gunzipSync(fs.readFileSync(`${BASE}/build/golden/omsx/${NAME}.pre.gz`)):null;
const mat=new Uint8Array(11); let t=0, li=0, bad=null, desync=null;
// PK_HX=1: перекладка героя — старт (такт кадра) и длительность (такты Вектора), итог в stderr
const HXG=lab("hxf_go"), HXE=(()=>{const m=lst.match(/^\d+\+*\s*([0-9A-F]{4})\s+(?:[0-9A-F ]+\s+)?\s*call hx_frame/m);return m?parseInt(m[1],16)+3:-1;})();
const BADR=[]; const HXDO=lab('hx_doit'), HXBW=lab('hx_bw'); var HXT0=-1,HXEST=0,HXSP=0,HXRA=-1; const HXTL=[]; const HXRAM=new Map(); const CNTA=new Map((process.env.PK_CNT||'').split(',').filter(Boolean).map(n=>[lab(n),n])); const CNTM=new Map(); var ISRS=-1,ISRF=0; const ISRH=new Map(); const ISRP=new Map(); const ISRT=[]; var IPL=-1,IPB=0; const LONGF=[]; const STF=[]; const TRM=new Map(); var TRL=-1,TRB=0; const RFE=[]; const [RF0,RF1]=(process.env.PK_RF||'0-0').split('-').map(Number); const RPUT=lab('l61bc'); const WMH=new Map(); const PHF=new Map(); var PHP=0,PHL=-1; const IVTF=[]; const XSPAR=lab('xs_par'); const IVT2=lab('int_vector_target'); const IRQB=1; const TSC=new Map(); var TPN=0; const DOSND=lab('doSOUND'); let sndN=0; const SNDH=new Map(), SNDG=new Map(); let sndRun=0; const SNDGAP=new Map(); const HXGL=lab('hx_gall'), HP0=new Map(), HP1=new Map(), HS0=new Set(), HS1=new Set(), HDX=new Map(); const HXS=[], HXK=new Map(), PCH=new Map(); let lastEI=0, inISR=0; const SVG=lab('sv_gret'); const lab0=n=>SVG; const EIH=new Map(); const IVT=lab('int_vector_target'); const RING=new Array(1024).fill(0); let ri=0, RDONE=0; const TRAP=lab("spr_punch_hl");
const HXP=process.env.PK_HXP?process.env.PK_HXP.split(",").map(n=>[n,lab(n)]):[]; const HXPT=new Map(); let hxpLast=null; let hx0=null, hxF=0;
v.check_breakpoint=()=>{
  const pc=cpu.pc; if(acc)acc[pc]|=1;
  if(process.env.PK_PCH&&frames>+process.env.PK_PCH){PCH.set(pc,(PCH.get(pc)||0)+1);}
  if(false){RING[ri++&1023]=pc|(cpu.sp<<16); if(pc===TRAP&&!RDONE){RDONE=1;const L2=[...lst.matchAll(/^\d+\+*\s*([0-9A-F]{4})\s+(?:[0-9A-F ]+\s+)?([A-Za-z_]\w*):/gm)].map(m=>[parseInt(m[1],16),m[2]]).sort((a,b)=>a[0]-b[0]); const nm=pc=>{let r='?';for(const [a,n] of L2){if(a<=pc)r=n;else break;}return r;}; const out=[];for(let k=ri-1000;k<ri;k++){const x=RING[k&1023];out.push((x&0xffff).toString(16)+' '+nm(x&0xffff)+' sp='+(x>>>16).toString(16));} console.error(out.join("\n"));process.exit(0);}}
  if(process.env.PK_EI){ if(memory.bytes[memory.tobank(pc)]===0xfb) lastEI=pc; if(pc===IVT){ if(inISR) EIH.set(lastEI,(EIH.get(lastEI)||0)+1); inISR=1;} if(pc===0x0e58||pc===lab0('sv_gret')) inISR=0; }
  if(process.env.PK_HXPAT && pc===HXGL){const m=a=>memory.bytes[memory.tobank(a)]; const e=i=>[m(0x3b00+i*4),m(0x3b01+i*4),m(0x3b02+i*4),m(0x3b03+i*4)];
    const [a,b,c,d]=[e(4),e(5),e(6),e(7)]; const k0=`${a[2]},${b[2]}|${a[3]&15},${b[3]&15}`, k1=`${c[2]},${d[2]}|${c[3]&15},${d[3]&15}`;
    HP0.set(k0,(HP0.get(k0)||0)+1); HP1.set(k1,(HP1.get(k1)||0)+1); HS0.add(k0+'s'+(a[1]&7)); HS1.add(k1+'s'+(c[1]&7)); HDX.set(((c[1]-a[1])&255), (HDX.get((c[1]-a[1])&255)||0)+1);}
  if(process.env.PK_ISR){ if(pc===IVT){ ISRS=v.between; ISRF=frames_; } if(ISRS>=0 && memory.bytes[memory.tobank(0x1400)]===11 && frames_===+process.env.PK_ISRT) ISRT.push([v.between,pc]); if((process.env.PK_ALLP? true : process.env.PK_DOITP? HXT0>=0 : ISRS>=0) && memory.bytes[memory.tobank(0x1400)]===11){ if(IPL>=0){const d=v.between-IPB; if(d>0&&d<200) ISRP.set(IPL,(ISRP.get(IPL)||0)+d);} IPL=pc; IPB=v.between;} else IPL=-1; if((pc===0x0e58||pc===SVG) && ISRS>=0 && memory.bytes[memory.tobank(0x1400)]!==11) ISRS=-1; if((pc===0x0e58||pc===SVG) && ISRS>=0){ const par=memory.bytes[memory.tobank(XSPAR)]; const len=(frames_-ISRF)*59904+v.between-ISRS; const k=par+':'+Math.floor(len/5000)*5; if(len>60000&&LONGF.length<20)LONGF.push(ISRF); ISRH.set(k,(ISRH.get(k)||0)+1); ISRS=-1;} if(pc===MGL && memory.bytes[memory.tobank(0x1400)]===11){ STF.push(frames_); } if(pc===IVT && memory.bytes[memory.tobank(0x1400)]===11){ IVTF.push(frames_); } }
  if(process.env.PK_CNT && CNTA.has(pc) && memory.bytes[memory.tobank(0x1400)]===11){const k=CNTA.get(pc); CNTM.set(k,(CNTM.get(k)||0)+1);}
  if(process.env.PK_HXT){ if(pc===HXDO){HXT0=frames_*59904+v.between; HXSP=cpu.sp; HXRA=memory.bytes[memory.tobank(cpu.sp)]|(memory.bytes[memory.tobank(cpu.sp+1)]<<8); const m=a=>memory.bytes[memory.tobank(a)]; HXEST=m(HXBW)|(m(HXBW+1)<<8);} if(pc===HXRA && cpu.sp===((HXSP+2)&0xffff) && HXT0>=0){const d=frames_*59904+v.between-HXT0; HXTL.push([d,HXEST*2]); HXRAM.set(HXRA,(HXRAM.get(HXRA)||[]).concat([d])); HXT0=-1;} }
  if(process.env.PK_TRF){const [a,b]=process.env.PK_TRF.split('-').map(Number); if(frames_>=a&&frames_<=b){ if(TRL>=0){const d=v.between-TRB; if(d>0&&d<200) TRM.set(TRL,(TRM.get(TRL)||0)+d);} TRL=pc; TRB=v.between;} }
  if(pc===DOSND) sndN++;
  if(process.env.PK_WW && pc===IVT2 && memory.bytes[memory.tobank(0x1454)]===11 && WWL.length<4000) WWL.push([frames_,v.between,pc,0,0]);
  if(HXP.length){ for(const [n,a] of HXP) if(pc===a){ const now=frames*59904+v.between; if(hxpLast){const k=hxpLast[0]+">"+n; const o=HXPT.get(k)||[0,0]; o[0]+=now-hxpLast[1]; o[1]++; HXPT.set(k,o);} hxpLast=[n,now]; } }
  if(process.env.PK_HX){ if(pc===HXG){hx0=v.between;hxF=frames; const e=[];for(let i=0;i<16;i++)e.push(memory.bytes[memory.tobank(0x3b10+i)]); const k=`v${+(e[0]<0xbf&&(e[3]&15)>1)}${+(e[4]<0xbf&&(e[7]&15)>1)}${+(e[8]<0xbf&&(e[11]&15)>1)}${+(e[12]<0xbf&&(e[15]&15)>1)} y45=${e[4]-e[0]} y46=${e[8]-e[0]} y67=${e[12]-e[8]} x45=${e[5]-e[1]} x46=${e[9]-e[1]} x67=${e[13]-e[9]}`; HXK.set(k,(HXK.get(k)||0)+1);} else if(pc===HXE&&hx0!==null){HXS.push([hx0,(frames-hxF)*59904+v.between-hx0]);hx0=null;} }
  if(process.env.PK_RF && t>=RF0 && t<=RF1){ if(pc===HXDO){const m=a=>memory.bytes[memory.tobank(a)]; RFE.push(`  кадр ${frames_} такт ${v.between} шаг ${t} перекладка ${ISRS>=0?'ISR':'main'} герой Y,X=${m(0x0d10)},${m(0x0d11)} новый=${m(0x3b10)},${m(0x3b11)}`);} if(pc===MGL) RFE.push(`кадр ${frames_} такт ${v.between} ШАГ ${t+1}`); if(pc===RPUT) RFE.push(`  кадр ${frames_} такт ${v.between} верёвка PutRect шаг ${t}`);}
  if(pc===MGL && process.env.PK_WM){const m=a=>memory.bytes[memory.tobank(a)]; if(m(0x1556)&2){const k=m(0x1400)+'/'+m(0x1454)+'/'+m(0x1538); WMH.set(k,(WMH.get(k)||[0,t])); WMH.get(k)[0]++;}}
  if(pc===MGL){ if(process.env.PK_PH){const ph=memory.bytes[memory.tobank(0x1400)]; if(PHL>=0){const e=PHF.get(PHP)||[0,0]; e[0]++; e[1]+=frames_-PHL; PHF.set(PHP,e);} PHP=ph; PHL=frames_;} t++; if(t<=last+1)vdump(); for(const [op,x,y] of play.get(t)||[]){ if(op==="K")mat[x]=y; else wr(x,y);}
    if(SNDS&&t<=last){ for(let i=0x0F;i<=0x2D;i++) wr(0x1400+i,SNDS[(t-1)*0x500+i]);
      // контроль синхронности: шаг главного цикла, сцена, X героя = MSX «до шага»
      for(const i of [0x00,0x54,0x135]) if(!desync&&memory.bytes[memory.tobank(0x1400+i)]!==SNDS[(t-1)*0x500+i]) desync=`шаг ${t}: E${(i).toString(16).padStart(3,"0")} бета ${memory.bytes[memory.tobank(0x1400+i)]} MSX ${SNDS[(t-1)*0x500+i]}`; } }
  else if(pc===KROW){ const r=cpu.a()&15; cpu.set_a(r<11?(~mat[r])&0xff:0xff); cpu.pc=cpu.pop(); }
  else if(pc===GTSTCK){ cpu.set_a(0); cpu.pc=cpu.pop(); }
  else if(SITE.has(pc)){ const e=ldar[li];
    if(!e||e[0]!==t||e[1]!==SITE.get(pc)){ if(!bad)bad=`случайность ${pc.toString(16)} шаг ${t}: в записи ${e}`; }
    else { cpu.set_a(e[2]); li++; } }
  return false;
};

// --- картинка видеопамяти на конец кадра (как idealBmp KV), только поле 256×256
function ideal(out){
  const pal=v.filler?v.filler.palette:io.Palette, bytes=memory.bytes, VS=io.ScrollStart();
  for(let r=0;r<256;r++){ const lo=(VS-r)&255, sy=r+16;
    for(let col=0;col<32;col++){ const a=0x8000+col*256+lo;
      const p0=bytes[memory.tobank(a)],p1=bytes[memory.tobank(a+0x2000)],p2=bytes[memory.tobank(a+0x4000)],p3=bytes[memory.tobank(a+0x6000)];
      for(let b=7;b>=0;b--){ const idx=((p0>>b)&1)<<3|((p1>>b)&1)<<2|((p2>>b)&1)<<1|((p3>>b)&1);
        const sx=(col*8+(7-b))*2+32; out[sy*W+sx]=out[sy*W+sx+1]=pal[idx]; } } } }
function png(u32,out){
  const crcT=[];for(let n=0;n<256;n++){let c=n;for(let k=0;k<8;k++)c=c&1?0xEDB88320^(c>>>1):c>>>1;crcT[n]=c>>>0;}
  const crc=b=>{let c=0xffffffff;for(const x of b)c=crcT[(c^x)&0xff]^(c>>>8);return (c^0xffffffff)>>>0;};
  const chunk=(ty,d)=>{const l=Buffer.alloc(4);l.writeUInt32BE(d.length);const tt=Buffer.concat([Buffer.from(ty),d]);const c=Buffer.alloc(4);c.writeUInt32BE(crc(tt));return Buffer.concat([l,tt,c]);};
  const raw=Buffer.alloc(H*(W*3+1));for(let y=0;y<H;y++)for(let x=0;x<W;x++){const c=u32[y*W+x]>>>0,o=y*(W*3+1)+1+x*3;raw[o]=c&255;raw[o+1]=(c>>8)&255;raw[o+2]=(c>>16)&255;}
  const ih=Buffer.alloc(13);ih.writeUInt32BE(W,0);ih.writeUInt32BE(H,4);ih[8]=8;ih[9]=2;
  fs.writeFileSync(out,Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk("IHDR",ih),chunk("IDAT",zlib.deflateSync(raw)),chunk("IEND",Buffer.alloc(0))]));}

fs.mkdirSync(BASE+"/build/v06js",{recursive:true}); if(PNG)fs.mkdirSync(PNG,{recursive:true});
const per=[]; const id=new Uint32Array(W*H); const idp=new Uint32Array(W*H); let tearF=0, tearPx=0, tearG=0;
var frames_=0; let frames=0, badFrames=0, badPx=0, gameFrames=0, gameBad=0, gamePx=0;
const MAXF=last*8+3000;
while(t<=last && frames<MAXF && !bad){
  v.oneInterrupt(true); frames++; frames_=frames;
  ideal(id); let n=0;
  let rmin=999,rmax=-1;for(let r=0;r<256;r++){const o=(r+16)*W+32;for(let x=0;x<512;x+=2)if(v.bmp[o+x]!==id[o+x]){n++;if(r<rmin)rmin=r;if(r>rmax)rmax=r;}}
  if(process.env.PK_BAD&&n){const ph0=memory.bytes[memory.tobank(0x1400)]; if(ph0===11){const hy=memory.bytes[memory.tobank(0x0d10)]; BADR.push([rmin,rmax,n,hy]);}}
  const ph=memory.bytes[memory.tobank(0x1400)], game=(ph===11||ph===7);   // игра и демо
if(process.env.PK_SND){const k=sndN; (game?SNDG:SNDH).set(k,((game?SNDG:SNDH).get(k)||0)+1); if(game){ if(k===0) sndRun++; else { if(sndRun) SNDGAP.set(sndRun,(SNDGAP.get(sndRun)||0)+1); sndRun=0; } } } sndN=0;
  let tn=0; if(n){for(let r=0;r<256;r++){const o=(r+16)*W+32;for(let x=0;x<512;x+=2){const b=v.bmp[o+x];if(b!==id[o+x]&&b!==idp[o+x])tn++;}}}
  if(tn){tearF++;tearPx+=tn; const ph1=memory.bytes[memory.tobank(0x1400)]; if(ph1===11||ph1===7){tearG++; const sc=memory.bytes[memory.tobank(0x1454)]; TSC.set(sc,(TSC.get(sc)||0)+tn); if(process.env.PK_TEARPNG && sc==+process.env.PK_TEARSC && (TPN=(TPN||0)+1)<=+(process.env.PK_TEARN||4)){png(v.bmp,`${process.env.PK_TEARPNG}/t${frames}_beam.png`);png(id,`${process.env.PK_TEARPNG}/t${frames}_mem.png`);png(idp,`${process.env.PK_TEARPNG}/t${frames}_prev.png`);}}} idp.set(id);
  if(n){badFrames++;badPx+=n;} if(game){gameFrames++; if(n){gameBad++;gamePx+=n;}}
  per.push(`${frames} ${t} ${ph} ${n}`);
  if(PNG && AT.length){ while(atI<AT.length && t>=AT[atI]){png(v.bmp,`${PNG}/s${AT[atI]}_beam.png`);png(id,`${PNG}/s${AT[atI]}_mem.png`);atI++;} }
  else if(PNG && frames%EVERY===0){png(v.bmp,`${PNG}/f${frames}_beam.png`);png(id,`${PNG}/f${frames}_mem.png`);}
}
if(acc)fs.writeFileSync(ACC,acc);
if(process.env.PK_WW){const L2=[...lst.matchAll(/^\d+\+*\s*([0-9A-F]{4})\s+(?:[0-9A-F ]+\s+)?([A-Za-z_]\w*):/gm)].map(m=>[parseInt(m[1],16),m[2]]).sort((a,b)=>a[0]-b[0]); const nm=pc=>{let r='?';for(const [a,n] of L2){if(a<=pc)r=n;else break;}return r;}; fs.writeFileSync(process.env.PK_WWOUT, WWL.map(([f,b,pc,a,x])=>`${f} ${b} ${nm(pc)} ${a.toString(16)} ${x.toString(16)}`).join('\n'));}
if(process.env.PK_ISR){ console.error('ISR (чётность:тыс.тактов):', JSON.stringify([...ISRH].sort((a,b)=>a[0]<b[0]?-1:1))); const h=new Map(); for(let i=1;i<STF.length;i++){const d=STF[i]-STF[i-1]; h.set(d,(h.get(d)||0)+1);} {const L2=[...lst.matchAll(/^\d+\+*\s*([0-9A-F]{4})\s+(?:[0-9A-F ]+\s+)?([A-Za-z_]\w*):/gm)].map(m=>[parseInt(m[1],16),m[2]]).sort((a,b)=>a[0]-b[0]); const nm=pc=>{let r='?';for(const [a,n] of L2){if(a<=pc)r=n;else break;}return r;}; const g=new Map(); let T=0; for(const [pc,n] of ISRP){const k=nm(pc); g.set(k,(g.get(k)||0)+n); T+=n;} {let pr='';const o=[];for(const [b,pc] of ISRT){const k=nm(pc); if(k!==pr){o.push(b+' '+k+' '+pc.toString(16));pr=k;}} require('fs').writeFileSync(BASE+'/build/v06js/isrt.txt',o.join('\n'));} console.error('ISR по меткам (тактов, % и тыс. на кадр вывода):', [...g].sort((a,b)=>b[1]-a[1]).slice(0,30).map(([k,n])=>k+' '+(100*n/T).toFixed(1)+'/'+(n/(CNTM.get(process.env.PK_PER||'xs_frame')||1)/1000).toFixed(1)).join(', '));}
 console.error('длинные:',LONGF.join(','));{const h=new Map(); for(let i=1;i<IVTF.length;i++){const d=IVTF[i]-IVTF[i-1]; h.set(d,(h.get(d)||0)+1);} console.error('кадров между прерываниями:', JSON.stringify([...h].sort((a,b)=>a[0]-b[0])));} console.error('кадров между шагами:', JSON.stringify([...h].sort((a,b)=>a[0]-b[0]))); }
if(process.env.PK_CNT) console.error('счёт:',JSON.stringify([...CNTM]));
if(process.env.PK_HXT){ const r=HXTL.map(([d,e])=>e/d).sort((a,b)=>a-b); const q=x=>r[Math.floor(x*(r.length-1))].toFixed(2); const ds=HXTL.map(x=>x[0]).sort((a,b)=>a-b); for(const [ra,l] of HXRAM){l.sort((a,b)=>a-b); console.error('возврат',ra.toString(16),'раз',l.length,'медиана',l[l.length>>1]);} console.error('перекладок',HXTL.length,'тактов медиана',ds[ds.length>>1],'макс',ds[ds.length-1],'оценка/факт мин',q(0),'10%',q(0.1),'медиана',q(0.5),'90%',q(0.9)); }
if(process.env.PK_PH) console.error('по фазам [фаза, шагов, кадров, кадров/шаг]:', JSON.stringify([...PHF].sort((a,b)=>a[0]-b[0]).map(([p,[n,f]])=>[p,n,f,+(f/n).toFixed(2)])));
if(process.env.PK_WM) console.error('верёвка (фаза/сцена/WalkMode: шагов, первый шаг):', JSON.stringify([...WMH]));
if(process.env.PK_RF) require('fs').writeFileSync(BASE+'/build/v06js/rope.txt',RFE.join('\n'));
if(process.env.PK_TRF){const L2=[...lst.matchAll(/^\d+\+*\s*([0-9A-F]{4})\s+(?:[0-9A-F ]+\s+)?([A-Za-z_]\w*):/gm)].map(m=>[parseInt(m[1],16),m[2]]).sort((a,b)=>a[0]-b[0]); const nm=pc=>{let r='?';for(const [a,n] of L2){if(a<=pc)r=n;else break;}return r;}; const g=new Map(); let T=0; for(const [pc,n] of TRM){const k=nm(pc); g.set(k,(g.get(k)||0)+n); T+=n;} console.error('кадры '+process.env.PK_TRF+' тактов '+T+':', [...g].sort((a,b)=>b[1]-a[1]).slice(0,40).map(([k,n])=>k+' '+(n/1000).toFixed(1)).join(', '));}
if(process.env.PK_TSC){console.error('разрыв по сценам (пикс):',JSON.stringify([...TSC].sort((a,b)=>b[1]-a[1]).slice(0,15)));}
if(process.env.PK_SND){console.error('тиков звука за кадр (игра/демо):',JSON.stringify([...SNDG].sort()),' прочее:',JSON.stringify([...SNDH].sort()),' серии пропусков:',JSON.stringify([...SNDGAP].sort((a,b)=>a[0]-b[0])));}
if(process.env.PK_HXPAT){console.error('ВЕРХ', JSON.stringify([...HP0].sort((a,b)=>b[1]-a[1])), 'пар со сдвигом', HS0.size); console.error('НИЗ', JSON.stringify([...HP1].sort((a,b)=>b[1]-a[1])), 'пар со сдвигом', HS1.size); console.error('dX', JSON.stringify([...HDX]));}
if(process.env.PK_BAD){const h=new Map();for(const [a,b,n,hy] of BADR){const k=`дельта верха к герою ${Math.floor((a-((hy+73)&255))/4)*4} высота ${Math.floor((b-a)/8)*8}`;h.set(k,(h.get(k)||0)+1);} for(const [k,c] of [...h].sort((a,b)=>b[1]-a[1]).slice(0,20)) console.error(k,c);}
if(process.env.PK_EI){const L2=[...lst.matchAll(/^\d+\+*\s*([0-9A-F]{4})\s+(?:[0-9A-F ]+\s+)?([A-Za-z_]\w*):/gm)].map(m=>[parseInt(m[1],16),m[2]]).sort((a,b)=>a[0]-b[0]); const nm=pc=>{let r='?';for(const [a,n] of L2){if(a<=pc)r=n;else break;}return r;}; for(const [k,c] of EIH) console.error('ei перед ISR', k.toString(16), nm(k), c);}
if(process.env.PK_PCH){const L2=[...lst.matchAll(/^\d+\+*\s*([0-9A-F]{4})\s+(?:[0-9A-F ]+\s+)?([A-Za-z_]\w*):/gm)].map(m=>[parseInt(m[1],16),m[2]]).sort((a,b)=>a[0]-b[0]); const nm=pc=>{let r='?';for(const [a,n] of L2){if(a<=pc)r=n;else break;}return r;}; for(const [k,c] of [...PCH].sort((a,b)=>b[1]-a[1]).slice(0,15)) console.error(k.toString(16),nm(k),c);}
if(HXP.length) for(const [k,[t,c]] of [...HXPT].sort((a,b)=>b[1][0]-a[1][0]).slice(0,30)) console.error(`${k}: раз ${c}, в среднем ${(t/c).toFixed(0)} тактов`);
if(process.env.PK_HX&&HXS.length){const q=(a,p)=>a[Math.min(a.length-1,Math.floor(p*a.length))];const d=HXS.map(x=>x[1]).sort((a,b)=>a-b),st=HXS.map(x=>x[0]).sort((a,b)=>a-b);
  console.error([...HXK].sort((a,b)=>b[1]-a[1]).slice(0,25).map(x=>x.join(' : ')).join('\n')); console.error(`перекладок героя ${HXS.length}: длительность p10 ${q(d,.1)} p50 ${q(d,.5)} p90 ${q(d,.9)} макс ${d[d.length-1]}; старт p50 ${q(st,.5)} p90 ${q(st,.9)}`);}
if(vfd)fs.closeSync(vfd);
if(WSTEP.size)console.error("записи по фазам",JSON.stringify([...WSTEP]));
if(who.size)fs.writeFileSync(`${BASE}/build/v06js/${NAME}.who.txt`,[...who].sort((a,b)=>b[1]-a[1]).map(([k,c])=>k+" "+c).join("\n")+"\n");
fs.writeFileSync(`${BASE}/build/v06js/${NAME}.flick.txt`,"# кадр шаг фаза брак_пикс\n"+per.join("\n")+"\n");
const res={сценарий:NAME,шагов:Math.min(t,last),кадров:frames,кадров_на_шаг:+(frames/Math.max(1,Math.min(t,last))).toFixed(2),
  брак_кадров_проц:+(100*badFrames/frames).toFixed(2),брак_пикс:badPx,
  игра_кадров:gameFrames,игра_брак_проц:+(100*gameBad/Math.max(1,gameFrames)).toFixed(2),игра_брак_пикс:gamePx, разрыв_кадров:tearF, разрыв_игра_проц:+(100*tearG/Math.max(1,gameFrames)).toFixed(2), разрыв_пикс:tearPx};
if(bad)res.ошибка=bad;
if(SNDS)res.рассинхрон=desync||"нет";
console.log(JSON.stringify(res));
