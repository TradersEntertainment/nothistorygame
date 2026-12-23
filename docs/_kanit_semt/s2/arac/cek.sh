#!/bin/bash
# Kullanım: BOY=1920x1080 GODOT=/yol/godot VERI=/yol/veri arac/cek.sh grup=v2 out=/yol isik=gunduz sec=petrion …   (kamera varsayılanı s2/kamera.json)
KOK="$(cd "$(dirname "$0")/../../../.." && pwd)"; BOY="${BOY:-960x540}"
export XDG_DATA_HOME="${VERI:?}"
exec flock "$VERI/ekran.kilit" timeout "${SURE:-3000}" xvfb-run -a -s "-screen 0 ${BOY}x24" "${GODOT:?}" --path "$KOK" --rendering-driver opengl3 --audio-driver Dummy --resolution "$BOY" res://docs/_kanit_semt/s2/arac/cek.tscn -- kamera="$KOK/docs/_kanit_semt/s2/kamera.json" "$@"
