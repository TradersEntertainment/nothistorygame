#!/usr/bin/env bash
# G24 test kuyruğu (docs/_kanit_gmodel24/testler/). Kullanım: GODOT=... tests/_ist/gmodel24_testler.sh <grup> [etiket]
#   bolum   : hub ve şehir bölümleri (--max-fps 20), çeşitleriyle; etiket: kosu1 / kosu2 (×2). PAR paralel (vars. 3)
#   denetim : CITYCHECK 24/31o, STREETCHECK, WALKCHECK, FLIGHTCHECK, MAPCHECK, sözleşme altılısı, menü dönüşü
#   kare    : eşlenen her anıtın yakın karesi (önce GMODEL=0 / sonra), gece
# Çıktı: docs/_kanit_gmodel24/testler/<grup>_<etiket>/*.txt ve ozet.txt (süzülmüş satırlar)
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
GRUP="${1:-bolum}"
ET="${2:-kosu1}"
OUT="docs/_kanit_gmodel24/testler/${GRUP}_${ET}"
mkdir -p "$OUT"
PAR="${PAR:-3}"
SUZ='AUTOTEST|SCRIPT ERROR|Parse Error|WARN_|VISAUDIT|WALKTHRU|HELDAUDIT|ARMAUDIT|JOURNEY|^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)|^HAREKETAUDIT|^(VISAUDIT|GORUNMEZZEMIN|ALETAUDIT|DONUKAUDIT)(_ADAY)? |^GORUNMEZSINIR |^YUKLEMEAUDIT_(ADAY|KESIN) |^GMODEL ozet|ISTBAGLAMA temizle'

kos_bolum() {   # $1 = bölüm, $2 = çeşit (=x ya da boş)
  local ad="c$1${2//=/_}"
  timeout 600 "$GODOT" --headless --max-fps 20 --path . -- --chapter=$1 --autotest$2 > "$OUT/$ad.txt" 2>&1
  local rc=$?
  { echo "== $1 $2 (rc=$rc)"; grep -E "$SUZ" "$OUT/$ad.txt" | awk '!seen[$0]++' | head -40; } > "$OUT/$ad.ozet"
}

if [ "$GRUP" = "bolum" ]; then
  LISTE=()
  for v in "" "=byz" "=byzmistake" "=byzfail" "=byzclimb" "=byzgive"; do LISTE+=("6|$v"); done
  for v in "" "=tea" "=lost" "=form" "=wall" "=wallkeep" "=byz" "=byzniko" "=byzcell" "=fez"; do LISTE+=("7|$v"); done
  for v in "" "=shame" "=save" "=save1" "=honest" "=open" "=pass"; do LISTE+=("10h|$v"); done
  for v in "" "=arrest" "=escape" "=persuade" "=help" "=helpwall" "=lost" "=fired" "=hikmet" "=niko"; do LISTE+=("11|$v"); done
  for v in "" "=lie" "=year" "=d2" "=d3"; do LISTE+=("12b|$v"); done
  for v in "" "=city"; do LISTE+=("13|$v"); done
  for v in "" "=creative" "=pass" "=singed" "=letter" "=osm"; do LISTE+=("23|$v"); done
  for v in "" "=late" "=niko" "=niko_slow" "=eclipse"; do LISTE+=("24|$v"); done
  for v in "" "=late" "=petrion_ok" "=petrion_bad"; do LISTE+=("31o|$v"); done
  for v in "" "=bad" "=miss" "=dive"; do LISTE+=("43o|$v"); done
  for v in "" "=leave" "=isidore" "=brig" "=brig_flee" "=toll" "=toll_take"; do LISTE+=("27|$v"); done
  for v in "" "=warn"; do LISTE+=("8y|$v"); done
  n=0
  for e in "${LISTE[@]}"; do
    kos_bolum "${e%%|*}" "${e#*|}" &
    n=$((n + 1))
    if [ $((n % PAR)) -eq 0 ]; then wait; fi
  done
  wait
  cat "$OUT"/*.ozet > "$OUT/ozet.txt"
  echo "PASS=$(grep -c 'AUTOTEST PASS' "$OUT/ozet.txt") KOSU=${#LISTE[@]} SCRIPT_ERROR=$(grep -c 'SCRIPT ERROR' "$OUT/ozet.txt") VISAUDIT=$(grep -c '^VISAUDIT ' "$OUT/ozet.txt") YUKLEME_KESIN=$(grep -c 'YUKLEMEAUDIT_KESIN' "$OUT/ozet.txt")" | tee -a "$OUT/ozet.txt"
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
  MR_AFTER=60 t menu24 "$GODOT" --headless --path . res://tests/menu_return.tscn -- --chapter=24 &
  MR_AFTER=60 t menu31o "$GODOT" --headless --path . res://tests/menu_return.tscn -- --chapter=31o &
  wait
  grep -hE "SURSOZLESME|SUROYUN|WALKTHRU OZET|ESYATEST|HALICSONDA OZET|MARMARASONDA OZET|CITYCHECK|STREETCHECK|WALKCHECK|FLIGHTCHECK|MAPCHECK|MENURETURN|MR_|SCRIPT ERROR|GMODEL ozet" "$OUT"/*.txt | grep -v "^==" | awk '!seen[$0]++' >> "$OUT/ozet.txt"
  cat "$OUT/ozet.txt"
fi
