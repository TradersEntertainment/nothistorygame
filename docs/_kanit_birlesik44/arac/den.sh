#!/bin/bash
# den.sh <proj> <etiket> <sahne> : karakter denetim sahnesi
cd $1; t0=$(date +%s)
timeout 550 /root/godot/Godot_v4.4.1-stable_linux.x86_64 --headless --fixed-fps 60 --path . res://$3 -- --gderi=1 > /root/is/log/den_$2.txt 2>&1
echo "$2 rc=$? sn=$(( $(date +%s)-t0 )) err=$(grep -c 'SCRIPT ERROR' /root/is/log/den_$2.txt) $(grep -aE 'SONUC|^PARSECHECK' /root/is/log/den_$2.txt | tail -1 | cut -c1-260)"; grep -a "HATA" /root/is/log/den_$2.txt | head -12 | cut -c1-260
