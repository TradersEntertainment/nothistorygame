#!/bin/bash
# tez_kucuk.sh <ad> <argümanlar…>: tezgâh, 640×360 (yalnız sayım)
S=${IST3D_S:?çalışma klasörü}; ad=$1; shift; mkdir -p $S/k/$ad; cd "$(git -C "$(dirname "$(readlink -f "$0")")" rev-parse --show-toplevel)"
timeout 800 xvfb-run -a -s "-screen 0 640x360x24" godot --fixed-fps 30 --path . --resolution 640x360 res://tests/_ist/ist3d_tezgah.tscn -- shots=$S/k/$ad --ist3d=${KIT:-cadde} --ist3d-ara "$@" > $S/k/$ad.log 2>&1
