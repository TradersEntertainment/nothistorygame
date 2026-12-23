#!/bin/bash
# kayma5.sh <cikti> <proj1> <proj2> [n]: iki kopyada ayak_kayma'yı yan yana koşar
cd /root/is/w43; mkdir -p den/$1
for i in $(seq 1 ${4:-2}); do for p in $2 $3; do ( cd $p; timeout 300 /root/is/godot/godot --headless --path . res://tests/_karakter/ayak_kayma.tscn > ../den/$1/$p$i.txt 2>&1 ) & done; wait; for p in $2 $3; do echo "$p$i $(grep -h "AYAKKAYMA .* v=\|SONUC" den/$1/$p$i.txt | sed 's/AYAKKAYMA //;s/ katman1.*en_cok_kayma=/=/;s/SONUC //' | grep "v=0.9\|hata" | tr '\n' '|')"; done; done
