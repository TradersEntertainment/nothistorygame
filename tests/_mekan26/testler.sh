#!/usr/bin/env bash
# G26 test kuyruğu (docs/_kanit_mekan26/testler/). Kullanım: GODOT=... tests/_mekan26/testler.sh <grup> [etiket]
#   tam     : tests/run_tests.sh dört parça (SHARD 0..3, SHARDS=4, MAXFPS=20) paralel; etiket kosu1 / kosu2
#   mekan   : mekân bölümleri (KARAR 15) çeşitsiz autotest, --max-fps 20; etiket kosu1 / kosu2; PAR paralel (vars. 3)
#   yukleme : tests/load_time.tscn -- --only=chapterX (soğuk + ılık); etiket once / sonra
# Çıktı: docs/_kanit_mekan26/testler/<grup>_<etiket>/
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
GRUP="${1:-mekan}"
ET="${2:-kosu1}"
OUT="docs/_kanit_mekan26/testler/${GRUP}_${ET}"
mkdir -p "$OUT"
PAR="${PAR:-3}"
SUZ='AUTOTEST|SCRIPT ERROR|Parse Error|WARN_|VISAUDIT|WALKTHRU|HELDAUDIT|ARMAUDIT|JOURNEY|^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)|^HAREKETAUDIT|^(VISAUDIT|GORUNMEZZEMIN|ALETAUDIT|DONUKAUDIT)(_ADAY)? |^GORUNMEZSINIR |^YUKLEMEAUDIT_(ADAY|KESIN) |^GMODEL ozet'

if [ "$GRUP" = "tam" ]; then
  for k in 0 1 2 3; do
    ( MAXFPS=20 SHARD=$k SHARDS=4 GODOT="$GODOT" bash tests/run_tests.sh > "$OUT/parca$k.txt" 2>&1; echo "rc=$?" >> "$OUT/parca$k.txt" ) &
  done
  wait
  for k in 0 1 2 3; do
    echo "== parca$k $(tail -1 "$OUT/parca$k.txt") PASS=$(grep -c 'AUTOTEST PASS' "$OUT/parca$k.txt") FAIL=$(grep -c 'AUTOTEST FAIL' "$OUT/parca$k.txt") TIMEOUT=$(grep -c 'AUTOTEST TIMEOUT' "$OUT/parca$k.txt") SCRIPT_ERROR=$(grep -c 'SCRIPT ERROR' "$OUT/parca$k.txt") VISAUDIT=$(grep -c '^VISAUDIT ' "$OUT/parca$k.txt") YUKLEME_KESIN=$(grep -c 'YUKLEMEAUDIT_KESIN' "$OUT/parca$k.txt")"
  done | tee "$OUT/ozet.txt"
fi

if [ "$GRUP" = "mekan" ]; then
  n=0
  for b in 1 3 4 5 8 9 10 10a 11 12 13 14 17 20 21 21o 22 25 26 26o 34o 43o; do
    ( timeout 600 "$GODOT" --headless --max-fps 20 --path . -- --chapter=$b --autotest > "$OUT/c$b.txt" 2>&1
      echo "== $b (rc=$?)" > "$OUT/c$b.ozet"; grep -E "$SUZ" "$OUT/c$b.txt" | awk '!seen[$0]++' | head -40 >> "$OUT/c$b.ozet" ) &
    n=$((n + 1))
    if [ $((n % PAR)) -eq 0 ]; then wait; fi
  done
  wait
  cat "$OUT"/*.ozet > "$OUT/ozet.txt"
  echo "PASS=$(grep -c 'AUTOTEST PASS' "$OUT/ozet.txt") KOSU=22 SCRIPT_ERROR=$(grep -c 'SCRIPT ERROR' "$OUT/ozet.txt") VISAUDIT=$(grep -c '^VISAUDIT ' "$OUT/ozet.txt") YUKLEME_KESIN=$(grep -c 'YUKLEMEAUDIT_KESIN' "$OUT/ozet.txt")" | tee -a "$OUT/ozet.txt"
fi

if [ "$GRUP" = "yukleme" ]; then
  # önce = G-model bayrağı kapalı (bugünkü görünüş, aynı kod), sonra = varsayılan
  if [ "$ET" = "once" ]; then export GMODEL=0; fi
  for b in 3 5 9 10a 12 21o 34o 26; do
    for t in soguk ilik; do
      timeout 900 "$GODOT" --headless --path . res://tests/load_time.tscn -- --only=chapter$b > "$OUT/c${b}_$t.txt" 2>&1
      echo "== $b $t $(grep -E 'LOADTIME|ms' "$OUT/c${b}_$t.txt" | grep -i chapter | tail -1)" >> "$OUT/ozet.txt"
    done
  done
  cat "$OUT/ozet.txt"
fi
