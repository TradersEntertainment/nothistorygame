#!/usr/bin/env bash
# G26c test kuyruğu (tests/_mekan26b/testler.sh kalıbı). Kullanım: GODOT=... tests/_sur26c/testler.sh <grup> [etiket]
#   denetim : sözleşme altılısı (SURSOZLESME, SUROYUN, WALKTHRU, ESYATEST, HALICSONDA, MARMARASONDA); ortam geçer
#             (GMODEL_SUR=1 ile model sur bayrağı açık koşu; DÜZELTME 8)
#   bolum   : sur ve mekân bölümleri, bütün çeşitleriyle (tests/run_tests.sh satırlarından), --max-fps 20; PAR paralel;
#             TEMEL=1 yalnız varsayılan çeşit; BOLUMLER="…" liste
#   tam     : tests/run_tests.sh dört parça (SHARD 0..3, SHARDS=4, MAXFPS=20, GDERI=0) paralel
# Çıktı: docs/_kanit_sur26c/testler/<grup>_<etiket>/
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
GRUP="${1:-denetim}"
ET="${2:-kosu1}"
OUT="docs/_kanit_sur26c/testler/${GRUP}_${ET}"
mkdir -p "$OUT"
PAR="${PAR:-3}"
SUZ='AUTOTEST|SCRIPT ERROR|Parse Error|WARN_|VISAUDIT|WALKTHRU|HELDAUDIT|ARMAUDIT|JOURNEY|^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)|^HAREKETAUDIT|^(VISAUDIT|GORUNMEZZEMIN|ALETAUDIT|DONUKAUDIT)(_ADAY)? |^GORUNMEZSINIR |^YUKLEMEAUDIT_(ADAY|KESIN) |^GMODEL ozet|^ZFIGHT|^SURKIT'

if [ "$GRUP" = "denetim" ]; then
  t() { local ad="$1"; shift; timeout 1500 "$@" > "$OUT/$ad.txt" 2>&1; echo "== $ad rc=$?" >> "$OUT/ozet.txt"; }
  : > "$OUT/ozet.txt"
  t sursozlesme "$GODOT" --headless --path . res://tests/_ist/sur_sozlesme.tscn &
  t suroyun "$GODOT" --headless --path . res://tests/_ist/sur_oyun_denetim.tscn &
  t walkthru "$GODOT" --headless --path . res://tests/_ist/sur_oyun_yuru.tscn &
  wait
  t esyatest "$GODOT" --headless --path . res://tests/_ist/esya_fizik.tscn &
  t halicsonda "$GODOT" --headless --path . res://tests/_ist/tasima11_halic_sonda.tscn &
  t marmarasonda "$GODOT" --headless --path . res://tests/_ist/tur14_marmara_sonda.tscn &
  wait
  grep -hE "SURSOZLESME (PASS|FAIL)|SUROYUN nokta|WALKTHRU OZET|ESYATEST (PASS|FAIL)|HALICSONDA OZET|MARMARASONDA OZET|SCRIPT ERROR|SURKIT" "$OUT"/*.txt | awk '!seen[$0]++' >> "$OUT/ozet.txt"
  cat "$OUT/ozet.txt"
fi

if [ "$GRUP" = "bolum" ]; then
  # bölüm listesi: BOLUMLER ortamı (boşlukla) ya da varsayılan sur + mekân bölümleri (görev G26c "Testler", DÜZELTME 14)
  BL="${BOLUMLER:-0 6 7 8y 10h 12b 13 17 17o 18b 19 19o 20 20o 21 21o 22 22o 23 24 25 26 26o 27 28o 29 29o 30 30o 31o 32o 33o 34o 36b 37o 38o 41o 42b 43o 3 9 10a 12}"
  : > "$OUT/liste.txt"
  for b in $BL; do
    # çeşitler run_tests.sh'in o bölüm satırından ("for v in ... ; do run --chapter=B --autotest$v")
    satir=$(grep -E "^for v in .*run --chapter=$b --autotest\\\$v" tests/run_tests.sh | head -1)
    if [ "${TEMEL:-0}" = "1" ]; then satir=""; fi      # TEMEL=1: yalnız varsayılan çeşit
    if [ -n "$satir" ]; then
      for v in $(echo "$satir" | sed -E 's/^for v in (.*); do run.*/\1/' | tr -d '"'); do echo "$b $v" >> "$OUT/liste.txt"; done
      if echo "$satir" | grep -q 'in ""'; then echo "$b -" >> "$OUT/liste.txt"; fi
    else
      echo "$b -" >> "$OUT/liste.txt"
    fi
  done
  sort -u "$OUT/liste.txt" -o "$OUT/liste.txt"
  n=0
  while read -r b v; do
    at="--autotest"
    ad="c$b"
    if [ "$v" != "-" ]; then at="--autotest$v"; ad="c${b}_${v#=}"; fi
    ( timeout 900 "$GODOT" --headless --max-fps 20 --path . -- --chapter=$b $at > "$OUT/$ad.txt" 2>&1
      echo "== $b $v (rc=$?)" > "$OUT/$ad.ozet"; grep -E "$SUZ" "$OUT/$ad.txt" | awk '!seen[$0]++' | head -40 >> "$OUT/$ad.ozet" ) &
    n=$((n + 1))
    if [ $((n % PAR)) -eq 0 ]; then wait; fi
  done < "$OUT/liste.txt"
  wait
  cat "$OUT"/*.ozet > "$OUT/ozet.txt"
  echo "KOSU=$(wc -l < "$OUT/liste.txt") PASS=$(grep -c 'AUTOTEST PASS' "$OUT/ozet.txt") FAIL=$(grep -c 'AUTOTEST FAIL' "$OUT/ozet.txt") TIMEOUT=$(grep -c 'AUTOTEST TIMEOUT' "$OUT/ozet.txt") SCRIPT_ERROR=$(grep -c 'SCRIPT ERROR' "$OUT/ozet.txt") VISAUDIT=$(grep -c '^VISAUDIT ' "$OUT/ozet.txt") WALKTHRU_HATA=$(grep -cE '^WALKTHRU (TAKILMA|DUSME)' "$OUT/ozet.txt") GORUNMEZZEMIN=$(grep -c '^GORUNMEZZEMIN ' "$OUT/ozet.txt") YUKLEME_KESIN=$(grep -c 'YUKLEMEAUDIT_KESIN' "$OUT/ozet.txt")" | tee -a "$OUT/ozet.txt"
fi

if [ "$GRUP" = "tam" ]; then
  for k in 0 1 2 3; do
    ( GDERI=0 MAXFPS=20 SHARD=$k SHARDS=4 GODOT="$GODOT" bash tests/run_tests.sh > "$OUT/parca$k.txt" 2>&1; echo "rc=$?" >> "$OUT/parca$k.txt" ) &
  done
  wait
  for k in 0 1 2 3; do
    echo "== parca$k $(tail -1 "$OUT/parca$k.txt") PASS=$(grep -c 'AUTOTEST PASS' "$OUT/parca$k.txt") FAIL=$(grep -c 'AUTOTEST FAIL' "$OUT/parca$k.txt") TIMEOUT=$(grep -c 'AUTOTEST TIMEOUT' "$OUT/parca$k.txt") SCRIPT_ERROR=$(grep -c 'SCRIPT ERROR' "$OUT/parca$k.txt") VISAUDIT=$(grep -c '^VISAUDIT ' "$OUT/parca$k.txt") ZFIGHT=$(grep -c '^ZFIGHT ' "$OUT/parca$k.txt") YUKLEME_KESIN=$(grep -c 'YUKLEMEAUDIT_KESIN' "$OUT/parca$k.txt")"
  done | tee "$OUT/ozet.txt"
fi
