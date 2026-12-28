// Темп беты на vector06js (без окна): шагов логики (входов в MainGameLoop) за N кадров без ввода.
//   node tools/v06js/tempo.js [кадров] [rom]
"use strict";
const fs=require("fs"),vm=require("vm"),path=require("path");
const V=process.env.V06||(process.env.HOME+"/projects/vector06js");
const BASE=path.resolve(__dirname,"../..");
const N=+(process.argv[2]||3000), ROM=process.argv[3]||BASE+"/build/park_out.rom";
const lst=fs.readFileSync(BASE+"/build/park_out.lst","utf8");
const MGL=parseInt(lst.match(/^\S+\s+([0-9A-F]{4})\s+MainGameLoop:/m)[1],16);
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
v.bmp=new Uint32Array(576*288);v.displayFrame=()=>{};v.dbg=null;
let steps=0;v.check_breakpoint=()=>{if(cpu.pc===MGL)steps++;return false;};
memory.init_from_array(new Uint8Array(fs.readFileSync(ROM)),0x100);memory.detach_boot&&memory.detach_boot();
cpu.pc=0x100;cpu.sp=0xc300;cpu.iff=false;
for(let i=0;i<N;i++)v.oneInterrupt(false);
console.error(`vector06js: кадров ${N}, шагов логики ${steps}, кадров на шаг ${(N/Math.max(steps,1)).toFixed(2)}`);
