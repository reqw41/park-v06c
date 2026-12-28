#!/bin/sh
# Эталоны MSX-оригинала по шагам логики (docs/GOLDEN.md). Образец — mgear-v06c/tools/golden.sh.
#   tools/golden.sh rec   [сценарий...]  openMSX по сценарию tools/openmsx/scn/<имя>.tcl ->
#                                         запись golden/rec/<имя>.rec (в git)
#   tools/golden.sh play  [сценарий...]  стенд tools/stand/probe.js из записи -> build/golden/,
#                                         сверка с openMSX из той же записи (ОЗУ до/после, VRAM+VDP+PSG)
#   tools/golden.sh gates [сценарий...]  ворота: сценарий повторяется побайтно, openMSX из записи
#                                         повторяет её, стенд = openMSX
#   tools/golden.sh init                  снять golden/msx_init.txt (состояние на входе в картридж)
#   tools/golden.sh beta  [сценарий...]  бета (build/park_out.rom) из записи -> сверка логики с
#                                         openMSX (указатели — по соответствию), темп беты
# Без имён — все сценарии, параллельно (PK_JOBS, по умолчанию число ядер).
set -e; cd "$(dirname "$0")/.."
cmd=${1:-gates}; [ $# -gt 0 ] && shift
names="$*"; [ "$cmd" = _one ] || [ -n "$names" ] || names=$(ls tools/openmsx/scn/*.tcl | sed 's|.*/||; s|\.tcl$||' | grep -vx lib)
G=build/golden; O=$G/omsx; mkdir -p golden/rec $O
ROM=$(ls ref/msx_orig/*GoodMSX*.rom)
JOBS=${PK_JOBS:-$(sysctl -n hw.ncpu 2>/dev/null || nproc)}
export G O ROM
SKIP="--skip E380-E4FF"   # дно стека: туда пишет обработчик прерывания C-BIOS (у стенда его нет)

# openMSX: $1 имя, $2 режим (scn|rec), $3 источник, $4 куда запись, остальное — снимки
omsx() {
  if [ "$2" = scn ]; then src="PK_SCN=$3"; else src="PK_REC=$3"; fi
  env $src PK_REC_OUT=$4 $5 openmsx -machine C-BIOS_MSX1_EU -command 'set renderer none' \
    -cart "$ROM" -romtype Normal -script tools/openmsx/golden.tcl 2>&1 | grep -v '^$' | sed "s|^|$1: |"
}
rec_one() { omsx "$1" scn tools/openmsx/scn/$1.tcl golden/rec/$1.rec; }
play_one() {
  n=$1; r=0
  omsx "$n" rec golden/rec/$n.rec $O/$n.rec3 "PK_PRE=$O/$n.pre PK_POST=$O/$n.post PK_VID=$O/$n.vid" >/dev/null
  PK_REC=golden/rec/$n.rec PK_COVER=$G/$n.cov PK_PRE=$G/$n.pre PK_POST=$G/$n.post PK_VID=$G/$n.vid \
    node tools/stand/probe.js | grep '⚠' | sed "s|^|$n: |" || true
  for k in pre post; do python3 tools/stand/step_cmp.py ram $G/$n.$k $O/$n.$k $SKIP; done > $G/$n.cmp || r=1
  python3 tools/stand/step_cmp.py vid $G/$n.vid $O/$n.vid >> $G/$n.cmp || r=1
  rm -f $G/$n.vid $O/$n.vid; gzip -nf $G/$n.pre $G/$n.post $O/$n.pre $O/$n.post
  if [ $r = 0 ]; then echo "$n: ✅ стенд = openMSX, шагов $(tail -1 golden/rec/$n.rec | cut -d' ' -f2)"
  else echo "$n: ❌ стенд ≠ openMSX ($G/$n.cmp)"; sed "s|^|$n:   |" $G/$n.cmp; fi
  return $r
}
gate_one() {
  n=$1; r=0
  [ -f golden/rec/$n.rec ] || { echo "$n: ❌ нет записи golden/rec/$n.rec (tools/golden.sh rec $n)"; return 1; }
  omsx "$n" scn tools/openmsx/scn/$n.tcl $G/$n.rec2 >/dev/null
  cmp -s golden/rec/$n.rec $G/$n.rec2 && echo "$n: ✅ сценарий повторяется побайтно" || { echo "$n: ❌ сценарий дал другую запись"; r=1; }
  play_one "$n" || r=1
  grep -v '^#' golden/rec/$n.rec > $G/$n.rec1
  grep -v '^#' $O/$n.rec3 | diff -q - $G/$n.rec1 >/dev/null && echo "$n: ✅ openMSX из записи = запись" || { echo "$n: ❌ openMSX из записи разошёлся"; r=1; }
  return $r
}
beta_one() {
  n=$1
  [ -f $O/$n.pre.gz ] || play_one "$n" >/dev/null
  PK_FRAMES=$G/$n.bframes python3 tools/stand/beta_steps.py golden/rec/$n.rec $G/$n.bpre $G/$n.bpost | sed "s|^|$n: |"
  python3 tools/stand/beta_cmp.py $G/$n.bpre $O/$n.pre --quiet | sed "s|^|$n: |"
  gzip -nf $G/$n.bpre $G/$n.bpost
}
run() { f=$1; shift; printf '%s\n' "$@" | xargs -P "$JOBS" -I{} tools/golden.sh _one $f {}; }

case $cmd in
  _one)  set +e; "$@" ;;
  init)  PK_INIT=golden/msx_init.txt openmsx -machine C-BIOS_MSX1_EU -command 'set renderer none' \
           -cart "$ROM" -romtype Normal -script tools/openmsx/golden.tcl; echo "golden/msx_init.txt" ;;
  rec)   run rec_one $names; for n in $names; do echo "$n: $(grep -Ec '^[0-9]+ K ' golden/rec/$n.rec) K, $(grep -Ec '^[0-9]+ W ' golden/rec/$n.rec) W, $(grep -Ec '^[0-9]+ A ' golden/rec/$n.rec) A, $(tail -1 golden/rec/$n.rec)"; done ;;
  play)  run play_one $names ;;
  beta)  run beta_one $names 2>&1 | tee $G/beta.log; ! grep -q 'логика: расходится' $G/beta.log && echo "бета: логика = оригинал ✅" || { echo "бета: логика ≠ оригинал ❌"; exit 1; } ;;
  gates) run gate_one $names 2>&1 | tee $G/gates.log; ! grep -q '❌' $G/gates.log && echo "ворота эталонов: ✅" || { echo "ворота эталонов: ❌"; exit 1; } ;;
  *) echo "команда: init | rec | play | gates | beta"; exit 2 ;;
esac
