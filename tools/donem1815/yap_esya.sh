#!/bin/bash
# yap_esya.sh <betik.py> <ad[,ad2]> [koken] [--koy] : esya betigini Blender'da kosar (acilim + pisirme), boyar, D:/oyun_gecici/donem1815/<ad>.glb yazar
B="C:/Program Files/Blender Foundation/Blender 5.0/blender.exe"; P=C:/oyun/pisir/env/Scripts/python.exe; export PYTHONUTF8=1; G=D:/oyun_gecici/donem1815; A=(${2//,/ }); N=(); for a in "${A[@]}"; do N+=("$G/$a.npz"); done
nice -n 8 "$B" --background --factory-startup -t 4 --python C:/oyun/arac/donem1815/$1 -- "${N[@]}" 2>&1 | grep -a "^NE\|Error\|line " | head -20
for a in "${A[@]}"; do [ -f $G/$a.npz ] || { echo "YOK $a.npz (yukaridaki hataya bak)"; continue; }; "$P" C:/oyun/arac/donem1815/boya.py $G/$a.npz $G/$a.glb $([ "$3" != --koy ] && echo "$3"); done
[[ " $* " != *" --koy "* ]] || { "$P" C:/oyun/arac/donem1815/koy.py esya "${A[@]}" && bash C:/oyun/arac/ice_hemen.sh; }      # --koy: oyuna koyar (once panosuna bak)
