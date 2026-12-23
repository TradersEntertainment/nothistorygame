#!/bin/bash
# tez.sh <çıktı adı> <ek argümanlar…>: tezgâh karesi
S=${IST3D_S:?çalışma klasörü}; ad=$1; shift; mkdir -p $S/k/$ad
cd "$(git -C "$(dirname "$(readlink -f "$0")")" rev-parse --show-toplevel)"
timeout 1700 xvfb-run -a -s "-screen 0 1920x1080x24" godot --fixed-fps 30 --path . --resolution 1920x1080 res://tests/_ist/ist3d_tezgah.tscn -- shots=$S/k/$ad --ist3d=${KIT:-cadde} --ist3d-ara "$@" > $S/k/$ad.log 2>&1
grep -E "T10|TEZGAH|IST3D |SHADER|SCRIPT ERROR" $S/k/$ad.log | cut -c1-240 | head -40
python3 $S/yuzde.py $S/k/$ad/*.jpg
