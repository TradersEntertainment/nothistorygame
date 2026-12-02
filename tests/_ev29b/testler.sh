#!/usr/bin/env bash
# G29b test kuyruğu (tests/_ev29/testler.sh kopyası; DÜZELTME 14). Çıktı: docs/_kanit_ev29b/testler/<grup>_<etiket>/
# Kullanım: GODOT=... tests/_ev29/testler.sh <grup> [etiket]
#   denetim : sözleşme altılısı + CITYCHECK 24/31o + STREET/WALK/FLIGHT/MAPCHECK + ISTBOS (gezi bos=1)
#   bolum   : ev bölümleri çeşitsiz autotest --max-fps 20 (etiket kosu1 / kosu2 / gmodel0: GMODEL=0 eski kit)
#   zfight  : ev bölümlerinde ZFIGHT (tests/zfight_check.gd)
#   tam     : tests/run_tests.sh dört parça (SHARD 0..3, GDERI=0)
#   yukleme : tests/load_time.tscn soğuk + ılık (etiket once: EVMODEL=0 / sonra)
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
GRUP="${1:-denetim}"
ET="${2:-kosu1}"
OUT="docs/_kanit_ev29b/testler/${GRUP}_${ET}"
mkdir -p "$OUT"
PAR="${PAR:-3}"
SUZ='AUTOTEST|SCRIPT ERROR|Parse Error|VISAUDIT|WALKTHRU|^GORUNMEZZEMIN|^YUKLEMEAUDIT_KESIN |^GMODEL ozet|^EV29 v2'
BOLUMLER="6 7 8y 10h 12b 13 17o 21o 23 24 26 27 31o 41o 42b 43o"
if [ "$ET" = "gmodel0" ]; then export GMODEL=0; fi

if [ "$GRUP" = "bolum" ]; then
  n=0
  for b in $BOLUMLER; do
    ( timeout 1200 "$GODOT" --headless --max-fps 20 --path . -- --chapter=$b --autotest > "$OUT/c$b.txt" 2>&1
      echo "== $b (rc=$?)" > "$OUT/c$b.ozet"; grep -E "$SUZ" "$OUT/c$b.txt" | awk '!seen[$0]++' | head -40 >> "$OUT/c$b.ozet" ) &
    n=$((n + 1))
    if [ $((n % PAR)) -eq 0 ]; then wait; fi
  done
  wait
  cat "$OUT"/*.ozet > "$OUT/ozet.txt"
  echo "PASS=$(grep -c 'AUTOTEST PASS' "$OUT/ozet.txt") KOSU=$(echo $BOLUMLER | wc -w) FAIL=$(grep -c 'AUTOTEST FAIL' "$OUT/ozet.txt") TIMEOUT=$(grep -c 'AUTOTEST TIMEOUT' "$OUT/ozet.txt") SCRIPT_ERROR=$(grep -c 'SCRIPT ERROR' "$OUT/ozet.txt") VISAUDIT=$(grep -c '^VISAUDIT ' "$OUT/ozet.txt") YUKLEME_KESIN=$(grep -c 'YUKLEMEAUDIT_KESIN' "$OUT/ozet.txt")" | tee -a "$OUT/ozet.txt"
fi

if [ "$GRUP" = "sonda" ]; then
  # DÜZELTME 14 sırası: eğme tablosu → sonda (ev29_sonda.json yalnız sonda aracıyla) → ılık ölçüm
  timeout 3000 "$GODOT" --headless --path . res://tests/_ev29b/sonda.tscn > "$OUT/sonda.txt" 2>&1
  grep -E "EV29BSONDA_OZET|SCRIPT ERROR" "$OUT/sonda.txt" | tee "$OUT/ozet.txt"
fi

if [ "$GRUP" = "zfight" ]; then
  for b in 6 13 23 24 27 31o; do
    timeout 900 "$GODOT" --headless --path . -s tests/zfight_check.gd -- res://scenes/chapter$b.tscn > "$OUT/z$b.txt" 2>&1
    echo "== $b rc=$? ZFIGHT_satir=$(grep -c '^ZFIGHT' "$OUT/z$b.txt")" >> "$OUT/ozet.txt"
  done
  cat "$OUT/ozet.txt"
fi

if [ "$GRUP" = "tam" ]; then
  for k in 0 1 2 3; do
    ( GDERI=${GDERI:-0} MAXFPS=20 SHARD=$k SHARDS=4 GODOT="$GODOT" bash tests/run_tests.sh > "$OUT/parca$k.txt" 2>&1; echo "rc=$?" >> "$OUT/parca$k.txt" ) &
  done
  wait
  for k in 0 1 2 3; do
    echo "== parca$k $(tail -1 "$OUT/parca$k.txt") PASS=$(grep -c 'AUTOTEST PASS' "$OUT/parca$k.txt") FAIL=$(grep -c 'AUTOTEST FAIL' "$OUT/parca$k.txt") TIMEOUT=$(grep -c 'AUTOTEST TIMEOUT' "$OUT/parca$k.txt") SCRIPT_ERROR=$(grep -c 'SCRIPT ERROR' "$OUT/parca$k.txt") VISAUDIT=$(grep -c '^VISAUDIT ' "$OUT/parca$k.txt") YUKLEME_KESIN=$(grep -c 'YUKLEMEAUDIT_KESIN' "$OUT/parca$k.txt")"
  done | tee "$OUT/ozet.txt"
fi

if [ "$GRUP" = "yukleme" ]; then
  # once: model katmanı kapalı (EVMODEL=0, G29 sonu görünüşü); sonra: kural kipi (DÜZELTME 7: EVMODEL=1 değil)
  if [ "$ET" = "once" ]; then export EVMODEL=0; else unset EVMODEL; fi
  for b in 13 23 24 31o; do
    for t in soguk ilik; do
      timeout 900 "$GODOT" --headless --path . res://tests/load_time.tscn -- --only=chapter$b > "$OUT/c${b}_$t.txt" 2>&1
      echo "== $b $t $(grep -E '^LOADTIME' "$OUT/c${b}_$t.txt" | tail -1) $(grep -E '^EV29 v2 etkin' "$OUT/c${b}_$t.txt" | tail -1 | cut -c1-60)" >> "$OUT/ozet.txt"
    done
  done
  cat "$OUT/ozet.txt"
fi

if [ "$GRUP" = "denetim" ]; then
  t() { local ad="$1"; shift; timeout 1500 "$@" > "$OUT/$ad.txt" 2>&1; echo "== $ad rc=$?" >> "$OUT/ozet.txt"; }
  t sursozlesme "$GODOT" --headless --path . res://tests/_ist/sur_sozlesme.tscn &
  t suroyun "$GODOT" --headless --path . res://tests/_ist/sur_oyun_denetim.tscn &
  t walkthru "$GODOT" --headless --path . res://tests/_ist/sur_oyun_yuru.tscn &
  wait
  t esyatest "$GODOT" --headless --path . res://tests/_ist/esya_fizik.tscn &
  t halicsonda "$GODOT" --headless --path . res://tests/_ist/tasima11_halic_sonda.tscn &
  t marmarasonda "$GODOT" --headless --path . res://tests/_ist/tur14_marmara_sonda.tscn &
  wait
  CITYCHECK_CH=24 t citycheck24 "$GODOT" --headless --path . res://tests/city_check.tscn &
  CITYCHECK_CH=31o t citycheck31o "$GODOT" --headless --path . res://tests/city_check.tscn &
  t streetcheck "$GODOT" --headless --path . res://tests/street_check.tscn &
  wait
  t walkcheck "$GODOT" --headless --path . res://tests/walk_check.tscn &
  t flightcheck "$GODOT" --headless --path . res://tests/flight_check.tscn &
  t mapcheck "$GODOT" --headless --path . res://tests/map_check.tscn &
  wait
  t birlik xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_ist/birlik_denetim.tscn
  mkdir -p "$OUT/gezi"
  t istbos xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_ist/gezi.tscn -- liste=tests/_ist/gezi_sahip.txt shots="$OUT/gezi" bos=1
  grep -hE "SURSOZLESME|SUROYUN|WALKTHRU OZET|ESYATEST|HALICSONDA OZET|MARMARASONDA OZET|CITYCHECK|STREETCHECK|WALKCHECK|FLIGHTCHECK|MAPCHECK|ISTBOS|BOS |BIRLIK|SCRIPT ERROR|GMODEL ozet|EV29 v2" "$OUT"/*.txt | grep -v "^==" | awk '!seen[$0]++' >> "$OUT/ozet.txt"
  cat "$OUT/ozet.txt"
fi
