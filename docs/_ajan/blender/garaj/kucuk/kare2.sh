#!/bin/bash
# kare2.sh <çıkış dizini> [kamera,kamera] : garaj_kare2 (floresan sabit). Kameralar iki süreçte. SONUK=1, DISARI=1, KISISIZ=1 geçer.
export CEVRE3D=1; Y=${2:-oyuncu,hikmet,sol,sag,panel,kapi}; IFS=, read -ra A <<< "$Y"; n=${#A[@]}; y1=""; y2=""; for ((i=0;i<n;i++)); do if ((i%2)); then y2+="${A[i]},"; else y1+="${A[i]},"; fi; done
cd /root/is/kucukg; for y in "${y1%,}" "${y2%,}"; do [ -z "$y" ] && continue; YALNIZ=$y timeout ${SURE:-560} xvfb-run -a -s "-screen 0 1600x900x24" /root/is/gd2/godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 res://tests/_cevre/garaj_kare2.tscn -- out=$1 2>&1 | grep -E "^KARE|SCRIPT ERROR|Parse Error|SHADER ERROR|ERROR|yok:|at:" | head -${SATIR:-30} & done; wait
