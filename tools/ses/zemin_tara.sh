#!/usr/bin/env bash
# zemin_tara.sh <bolum...> : her bolumde ayagin altindaki katilari sayar (bassiz, ayni anda en cok 2). Sonuc C:/oyun/log/zemin/<bolum>_zt.txt, gunluk <bolum>.txt
mkdir -p C:/oyun/log/zemin
printf '%s\n' "$@" | xargs -P 2 -I{} bash -c 'SUZ="SCRIPT ERROR\|at: .*gd\|zemin\|ZT" SURE=235 bash C:/oyun/arac/bassiz_suz.sh res://tests/_cevre/zemin_tara.tscn --izle={} --sn=${SN:-150} > C:/oyun/log/zemin/{}.txt 2>&1; echo "{} $(wc -l < C:/oyun/log/zemin/{}_zt.txt 2>/dev/null)"'
