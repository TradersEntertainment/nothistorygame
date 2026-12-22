#!/bin/bash
cd /root/is/blender/garaj
for q in "kol 512" "kapi 1024" "halka0 1024" "halka1 1024" "halka2 1024" "zemin 2048 512" "duvar 2048 512" "tavan 1024 256" "duvar_sag 2048 512" "makine 4096 1024" "esya_sol 4096 1024" "esya_sag 4096 1024" "duvar_on_kapali 1024 256"; do
  set -- $q; [ -s out/$1.glb ] && continue
  nice -n 3 ../v/bin/python pisir.py $q 2>&1 | grep -E "^(UV|PIS|BITTI)|Error|error" >> pisir.log
done
echo HEPSI_BITTI >> pisir.log
