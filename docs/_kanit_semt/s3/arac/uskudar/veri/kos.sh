#!/bin/bash
# kos.sh <çıktı klasörü> <arg…>
S=/tmp/claude-0/s/883452612122/scratchpad; cd /home/user/nothistorygame; o=$1; shift
GODOT=$S/godot/godot SURE=${SURE:-900} COZ=960x540 docs/_kanit_semt/s3/arac/kos.sh -s res://docs/_kanit_semt/s3/arac/uskudar/hafif.tscn kamera=docs/_kanit_semt/s3/arac/uskudar/kamera.json out=$S/uskudar/$o en=960 "$@" > $S/uskudar/$o.txt 2>&1
grep -E "HAFIF|USKUDAR|KIZ|SCRIPT ERROR|EKSIK|semt/.*:[0-9]" $S/uskudar/$o.txt | head -50
