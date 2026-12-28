#!/bin/sh
# Сборка: build/park_out.rom, проверки и копия в rom/. Ассемблер — Sjasm 0.39
# (в PATH как sjasm или путь в переменной SJASM).
set -e
cd "$(dirname "$0")"
mkdir -p build
"${SJASM:-sjasm}" -s disasm/park.asm build/park_out.rom build/park_out.lst
PY="${PYTHON:-python3}"
"$PY" tools/pack_gfx.py
for t in sound joy title holes deaths; do "$PY" tools/smoke_$t.py; done
cp build/park_out.rom rom/AthleticLand-v06c.rom
echo "готово: rom/AthleticLand-v06c.rom"
