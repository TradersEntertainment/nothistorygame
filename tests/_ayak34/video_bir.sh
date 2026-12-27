#!/usr/bin/env bash
# video.sh'in tek işi: video_bir.sh <durum:kisi>
dk="$1"; ad="${dk/:/_}"
avi="$TMP/$ad.avi"
timeout 600 xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1600x600 \
  --write-movie "$avi" --fixed-fps 30 res://tests/_ayak34/sahne.tscn -- --g34="$dk" > "$TMP/$ad.log" 2>&1
ffmpeg -loglevel error -y -i "$avi" -c:v libx264 -pix_fmt yuv420p -crf 26 "$KOK/video/${ET}_$ad.mp4"
kd="$TMP/k_$ad"; mkdir -p "$kd"; rm -f "$kd"/k*.jpg
ffmpeg -loglevel error -y -i "$avi" -q:v 3 "$kd/k%04d.jpg"
# Şeridin başı (kare, 30 fps): durumun asıl anı (kalkış ve duruş ayrı şerit)
d="${dk%%:*}"
case "$d" in
  kalkis) python3 tests/_ayak34/serit.py "$kd" "$KOK/kare/serit_${ET}_${ad}_kalkis.jpg" 30 3 >/dev/null
          python3 tests/_ayak34/serit.py "$kd" "$KOK/kare/serit_${ET}_${ad}_durus.jpg" 90 3 >/dev/null ;;
  donus) python3 tests/_ayak34/serit.py "$kd" "$KOK/kare/serit_${ET}_$ad.jpg" 33 3 >/dev/null ;;
  yavas) python3 tests/_ayak34/serit.py "$kd" "$KOK/kare/serit_${ET}_$ad.jpg" 75 3 >/dev/null ;;
  konus|tasi) python3 tests/_ayak34/serit.py "$kd" "$KOK/kare/serit_${ET}_$ad.jpg" 36 3 >/dev/null ;;
  inis) python3 tests/_ayak34/serit.py "$kd" "$KOK/kare/serit_${ET}_$ad.jpg" 72 3 >/dev/null ;;
  *) python3 tests/_ayak34/serit.py "$kd" "$KOK/kare/serit_${ET}_$ad.jpg" 55 3 >/dev/null ;;
esac
rm -f "$avi"
echo "$ET $dk $(grep -c 'ayak_kayma' "$TMP/$ad.log") kayma, $(grep -c 'ayak_havada\|ayak_gomuk' "$TMP/$ad.log") havada/gomuk"
