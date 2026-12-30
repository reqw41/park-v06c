#!/bin/sh
# Сборка: build/park_out.rom и русская build/park_ru.rom, проверки и копии в rom/. Ассемблер — Sjasm 0.39
# (в PATH как sjasm или путь в переменной SJASM).
set -e
cd "$(dirname "$0")"
mkdir -p build
"${SJASM:-sjasm}" -s disasm/park.asm build/park_out.rom build/park_out.lst
"${SJASM:-sjasm}" disasm/park_ru.asm build/park_ru.rom build/park_ru.lst
PY="${PYTHON:-python3}"
"$PY" tools/pack_gfx.py
for t in sound joy title holes deaths; do "$PY" tools/smoke_$t.py; done
cp build/park_out.rom rom/AthleticLand-v06c.rom
cp build/park_ru.rom rom/LegkayaAtletika-v06c.rom
echo "готово: rom/AthleticLand-v06c.rom, rom/LegkayaAtletika-v06c.rom"
