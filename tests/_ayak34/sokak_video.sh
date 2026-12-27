#!/usr/bin/env bash
# G34 oyun içi sokak figüranı videosu: sokak_video.sh <çıktı kökü> <etiket> <bölüm> [ek argüman…]
# Çıktı: <kök>/video/<etiket>_sokak_<bölüm>.mp4, <kök>/kare/serit_<etiket>_sokak_<bölüm>_<n>.jpg (her izlenen kişi)
# Kareleri sokak.gd yazar (--sokak-kare): --fixed-fps 30 ile her kare 1/30 sn; ısınma ve arama çizimsiz geçer.
# N (kişi, 2), T (kişi başına sn, 4), BEKLE (ısınma sn, 6), COZ (1280x480) ortamdan.
set -u
GODOT="${GODOT:-godot}"
KOK="$1"; ET="$2"; B="$3"; shift 3
N="${N:-2}"; T="${T:-4}"
cd "$(dirname "$0")/../.."
mkdir -p "$KOK/video" "$KOK/kare"
TMP="${TMPDIR:-/tmp}/g34s_${ET}_$B"; mkdir -p "$TMP"; rm -f "$TMP"/k*.jpg
timeout 5400 xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path . --rendering-driver opengl3 --resolution "${COZ:-1280x480}" \
  --fixed-fps 30 res://tests/_ayak34/sokak.tscn -- --sokak="$B" --sokak-n="$N" --sokak-t="$T" --sokak-kare="$TMP" \
  --sokak-bekle="${BEKLE:-6}" "$@" > "$TMP/log.txt" 2>&1
grep -E "SOKAK34|VISAUDIT_ADAY ayak|AUTOTEST" "$TMP/log.txt" | head -20
echo "kare=$(ls "$TMP" | grep -c '^k.*jpg$')"
ffmpeg -loglevel error -y -framerate 30 -i "$TMP/k%05d.jpg" -c:v libx264 -pix_fmt yuv420p -crf 26 "$KOK/video/${ET}_sokak_$B.mp4"
# Her izleme T×30 kare; her izlemenin ortasından bir şerit (12 kare, üçte bir)
for i in $(seq 1 "$N"); do
  bas=$(( (i - 1) * T * 30 + T * 15 - 18 ))
  python3 tests/_ayak34/serit.py "$TMP" "$KOK/kare/serit_${ET}_sokak_${B}_$i.jpg" "$bas" 3 >/dev/null
done
