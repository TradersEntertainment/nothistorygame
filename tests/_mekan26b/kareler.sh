#!/usr/bin/env bash
# G26b kanıt kareleri (docs/_kanit_mekan26b/kare/<bolge>/<onek><bolum>_<ad>.jpg). Bakışlar tests/_mekan26b/bakislar.tsv ("|" ayraçlı).
# Kullanım: GODOT=... tests/_mekan26b/kareler.sh [onek=g26b_] [bolumler="9 12 …"]   (GMODEL=0 / GDERI=1 ortamı geçer)
# Anıtlar: tests/_ist/gmodel24_kare.tscn (v2 şehri; göz hizası ve 3/4 tepeden) → kare/anit/.
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
ONEK="${1:-g26b_}"
SEC="${2:-}"
while IFS='|' read -r bolge bolum bak hed beb ek; do
  case "$bolge" in "#"*|"") continue;; esac
  if [ -n "$SEC" ] && ! echo " $SEC " | grep -q " $bolum "; then continue; fi
  OUT="docs/_kanit_mekan26b/kare/$bolge"
  mkdir -p "$OUT"
  timeout 1500 xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1600x900 \
    res://tests/_mekan26b/kare.tscn -- bolum="$bolum" pace=1 shots="$OUT" bas="${BAS:-60}" onek="$ONEK" bakislar="$bak" \
    hedef="$hed" bebek="$beb" $ek > "$OUT/log_${ONEK}${bolum}.txt" 2>&1
  grep -E "M26KARE |SCRIPT ERROR" "$OUT/log_${ONEK}${bolum}.txt" | head -12
done < tests/_mekan26b/bakislar.tsv
if [ -z "$SEC" ] || echo " $SEC " | grep -q " anit "; then
  mkdir -p docs/_kanit_mekan26b/kare/anit
  timeout 1500 xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1600x900 \
    res://tests/_ist/gmodel24_kare.tscn -- shots=docs/_kanit_mekan26b/kare/anit \
    ids=tekfur,ayasofya,aya_irini,bukoleon,polyeuktos,kopru,konstantin,sergios > docs/_kanit_mekan26b/kare/anit/log.txt 2>&1
  ls docs/_kanit_mekan26b/kare/anit | grep -c png
fi
