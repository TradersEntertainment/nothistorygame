#!/usr/bin/env bash
# G30b test kuyruğu (tests/_ev29/testler.sh kalıbı). Çıktı: docs/_kanit_hayvan30b/testler/<grup>_<etiket>/
# Kullanım: GODOT=... tests/_hayvan30b/testler.sh <grup> [etiket]
#   sozlesme : sözleşme altılısı (SURSOZLESME, SUROYUN, WALKTHRU, ESYATEST, HALICSONDA, MARMARASONDA) + ayrıştırma
#   bolum    : hayvanlı bölümler bütün çeşitleriyle, --max-fps 20 (etiket kosu1 / kosu2; hayvan0: HAYVAN=0, ×1)
#   zfight   : hayvanlı bölümlerde ZFIGHT (tests/zfight_check.gd)
#   tam      : tests/run_tests.sh dört parça (SHARD 0..3, MAXFPS=20)
# Paket sürerken çalışma ağacında düzenleme YOK (QA dersi tam139).
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
GRUP="${1:-sozlesme}"
ET="${2:-kosu1}"
# G30c: OUT_KOK ile çıktı kökü (varsayılan G30b'ninki)
OUT="${OUT_KOK:-docs/_kanit_hayvan30b/testler}/${GRUP}_${ET}"
mkdir -p "$OUT"
PAR="${PAR:-3}"
SUZ='AUTOTEST|SCRIPT ERROR|Parse Error|VISAUDIT|WALKTHRU|^GORUNMEZZEMIN|^YUKLEMEAUDIT_KESIN |^HAYVAN bayrak'
# Hayvanlı bölümler ve çeşitleri (run_tests.sh'taki çağrılar); İstanbul gezisi ayrı grup (gezi)
KOSULAR=("--chapter=2 --autotest=next" "--chapter=10 --autotest=next" "--chapter=16 --autotest=next" "--chapter=8y --autotest=next")
for v in "" "=perfect" "=chain" "=chainfail" "=red" "=swimshore" "=swimchain"; do KOSULAR+=("--chapter=2 --autotest$v"); done
for v in "" "=fail" "=honest" "=selfie" "=byz" "=retry" "=fez"; do KOSULAR+=("--chapter=10 --autotest$v"); done
for v in "" "=leb" "=late"; do KOSULAR+=("--chapter=16 --autotest$v"); done
for v in "" "=warn" "=dep" "=opened" "=honest" "=hikmet" "=sinerji"; do KOSULAR+=("--chapter=8y --autotest$v"); done
for v in "" "=nophoto" "=hold" "=hold_box" "=hold23" "=hold3" "=warn_notrust" "=hold_lose" "=lighter" "=isidore" "=kasim" "=candle" "=council_ok" "=council_bad"; do KOSULAR+=("--chapter=26 --autotest$v"); done
for v in "" "=nophoto" "=lose" "=turgut" "=turgut_bad"; do KOSULAR+=("--chapter=26o --autotest$v"); done
for v in "" "=leave"; do KOSULAR+=("--chapter=36b --autotest$v"); done
for v in "" "=lose" "=edirne" "=edirne_ok"; do KOSULAR+=("--chapter=28o --autotest$v"); done
for v in "" "=lose"; do KOSULAR+=("--chapter=29 --autotest$v"); done
for v in "" "=late" "=cracked" "=gunner" "=named" "=council_ok" "=council_bad"; do KOSULAR+=("--chapter=32o --autotest$v"); done
for v in "" "=bad"; do KOSULAR+=("--chapter=34o --autotest$v"); done
for v in "" "=slip"; do KOSULAR+=("--chapter=35o --autotest$v"); done
# G30c (DÜZELTME 9-10): kutu öküz (sur seti, 24) ve Dressing atı (camp: 4, 17o) değişti: bu bölümler de (EK30C=0 ile kapalı)
if [ "${EK30C:-1}" = "1" ]; then
  for v in "" "=late" "=niko" "=niko_slow" "=eclipse"; do KOSULAR+=("--chapter=24 --autotest$v"); done
  for v in "" "=slow" "=kadri" "=alone"; do KOSULAR+=("--chapter=17o --autotest$v"); done
  for v in "" "=item" "=caught" "=market" "=chain" "=nofez" "=fall" "=fez" "=wet"; do KOSULAR+=("--chapter=4 --autotest$v"); done
fi
# G30d (DÜZELTME 25): sur setinin gülle arabası ve 28o sürü yerleşimi değişti: _gunners_camp'in girdiği (LandWalls /
# SurSetSahne / World1453 bağlamasıyla sur setini kuran, assault olmayan) ama listede olmayan bölümler, varsayılan çeşit
# (EK30D=0 ile kapalı)
if [ "${EK30D:-1}" = "1" ]; then
  for c in 7 11 12b 20 20o 21 22 22o 25 31o 37o 41o 42b; do KOSULAR+=("--chapter=$c --autotest"); done
fi
if [ "$ET" = "hayvan0" ]; then export HAYVAN=0; fi

if [ "$GRUP" = "sozlesme" ]; then
  t() { local ad="$1"; shift; timeout 1500 "$@" > "$OUT/$ad.txt" 2>&1; echo "== $ad rc=$?" >> "$OUT/ozet.txt"; }
  t parse "$GODOT" --headless --path . res://tests/parse_check.tscn &
  t sursozlesme "$GODOT" --headless --path . res://tests/_ist/sur_sozlesme.tscn &
  t suroyun "$GODOT" --headless --path . res://tests/_ist/sur_oyun_denetim.tscn &
  wait
  t walkthru "$GODOT" --headless --path . res://tests/_ist/sur_oyun_yuru.tscn &
  t esyatest "$GODOT" --headless --path . res://tests/_ist/esya_fizik.tscn &
  t halicsonda "$GODOT" --headless --path . res://tests/_ist/tasima11_halic_sonda.tscn &
  wait
  t marmarasonda "$GODOT" --headless --path . res://tests/_ist/tur14_marmara_sonda.tscn
  grep -hE "PARSECHECK|SURSOZLESME (PASS|FAIL)|SUROYUN nokta|WALKTHRU OZET|ESYATEST (PASS|FAIL)|HALICSONDA OZET|MARMARASONDA OZET|SCRIPT ERROR" "$OUT"/*.txt | awk '!seen[$0]++' >> "$OUT/ozet.txt"
  cat "$OUT/ozet.txt"
fi

if [ "$GRUP" = "bolum" ]; then
  n=0
  i=0
  # G30d: KOSU_BAS/KOSU_SON (1'den, dahil) ile kuyruğun bir dilimi (uzun kuyruk birkaç parçada)
  KB="${KOSU_BAS:-1}"
  KS="${KOSU_SON:-100000}"
  for k in "${KOSULAR[@]}"; do
    i=$((i + 1))
    if [ "$i" -lt "$KB" ] || [ "$i" -gt "$KS" ]; then continue; fi
    ( timeout 1200 "$GODOT" --headless --max-fps 20 --path . -- $k > "$OUT/k$i.txt" 2>&1
      echo "== $k (rc=$?)" > "$OUT/k$i.ozet"; grep -E "$SUZ" "$OUT/k$i.txt" | awk '!seen[$0]++' | head -40 >> "$OUT/k$i.ozet" ) &
    n=$((n + 1))
    if [ $((n % PAR)) -eq 0 ]; then wait; fi
  done
  wait
  cat $(ls "$OUT"/k*.ozet | sort -V) > "$OUT/ozet.txt"
  echo "PASS=$(grep -c 'AUTOTEST PASS' "$OUT/ozet.txt") KOSU=${#KOSULAR[@]} FAIL=$(grep -c 'AUTOTEST FAIL' "$OUT/ozet.txt") TIMEOUT=$(grep -c 'AUTOTEST TIMEOUT' "$OUT/ozet.txt") SCRIPT_ERROR=$(grep -c 'SCRIPT ERROR' "$OUT/ozet.txt") VISAUDIT=$(grep -c '^VISAUDIT ' "$OUT/ozet.txt") VISAUDIT_ADAY=$(grep -c '^VISAUDIT_ADAY ' "$OUT/ozet.txt")" | tee -a "$OUT/ozet.txt"
fi

if [ "$GRUP" = "gezi" ]; then
  # İstanbul gezisi (yaşam katmanı: koyun, at): sahip listesi, xvfb
  mkdir -p "$OUT/gezi"
  timeout 2400 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_ist/gezi.tscn -- liste=tests/_ist/gezi_sahip.txt shots="$OUT/gezi" > "$OUT/gezi.txt" 2>&1
  echo "== gezi rc=$?" >> "$OUT/ozet.txt"
  grep -E "SCRIPT ERROR|GEZI|BOS " "$OUT/gezi.txt" | awk '!seen[$0]++' | tail -20 >> "$OUT/ozet.txt"
  cat "$OUT/ozet.txt"
fi

if [ "$GRUP" = "zfight" ]; then
  for b in 2 4 10 16 17o 24 26 28o 35o 20o 41o; do
    timeout 900 "$GODOT" --headless --path . -s tests/zfight_check.gd -- res://scenes/chapter$b.tscn > "$OUT/z$b.txt" 2>&1
    echo "== $b rc=$? ZFIGHT_satir=$(grep -c '^ZFIGHT' "$OUT/z$b.txt")" >> "$OUT/ozet.txt"
  done
  cat "$OUT/ozet.txt"
fi

if [ "$GRUP" = "tam" ]; then
  for k in 0 1 2 3; do
    ( MAXFPS=20 SHARD=$k SHARDS=4 GODOT="$GODOT" bash tests/run_tests.sh > "$OUT/parca$k.txt" 2>&1; echo "rc=$?" >> "$OUT/parca$k.txt" ) &
  done
  wait
  for k in 0 1 2 3; do
    echo "== parca$k $(tail -1 "$OUT/parca$k.txt") PASS=$(grep -c 'AUTOTEST PASS' "$OUT/parca$k.txt") FAIL=$(grep -c 'AUTOTEST FAIL' "$OUT/parca$k.txt") TIMEOUT=$(grep -c 'AUTOTEST TIMEOUT' "$OUT/parca$k.txt") SCRIPT_ERROR=$(grep -c 'SCRIPT ERROR' "$OUT/parca$k.txt") VISAUDIT=$(grep -c '^VISAUDIT ' "$OUT/parca$k.txt") ZFIGHT=$(grep -c '^ZFIGHT' "$OUT/parca$k.txt")"
  done | tee "$OUT/ozet.txt"
fi
