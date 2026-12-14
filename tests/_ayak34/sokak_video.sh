#!/usr/bin/env bash
# G34 oyun içi sokak figüranı videosu: sokak_video.sh <çıktı kökü> <etiket> <bölüm> [ek argüman…]
# Çıktı: <kök>/video/<etiket>_sokak_<bölüm>.mp4, <kök>/kare/serit_<etiket>_sokak_<bölüm>_<n>.jpg (her izlenen kişi)
# Kareleri sokak.gd yazar (--sokak-kare): --fixed-fps 30 ile her kare 1/30 sn; ısınma ve arama çizimsiz geçer.
set -u
GODOT="${GODOT:-godot}"
KOK="$1"; ET="$2"; B="$3"; shift 3
cd "$(dirname "$0")/../.."
mkdir -p "$KOK/video" "$KOK/kare"
TMP="${TMPDIR:-/tmp}/g34s_${ET}_$B"; mkdir -p "$TMP"; rm -f "$TMP"/k*.jpg
timeout 2400 xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1600x600 \
  --fixed-fps 30 res://tests/_ayak34/sokak.tscn -- --sokak="$B" --sokak-n=3 --sokak-t=5 --sokak-kare="$TMP" --sokak-bekle="${BEKLE:-6}" "$@" > "$TMP/log.txt" 2>&1
grep -E "SOKAK34|VISAUDIT_ADAY ayak" "$TMP/log.txt" | head -20
ffmpeg -loglevel error -y -framerate 30 -i "$TMP/k%05d.jpg" -c:v libx264 -pix_fmt yuv420p -crf 26 "$KOK/video/${ET}_sokak_$B.mp4"
# Her izleme 150 kare (5 sn × 30); her izlemenin ortasından bir şerit (12 kare, üçte bir)
for i in 1 2 3; do
  bas=$(( (i - 1) * 150 + 55 ))
  python3 tests/_ayak34/serit.py "$TMP" "$KOK/kare/serit_${ET}_sokak_${B}_$i.jpg" "$bas" 3 >/dev/null
done
