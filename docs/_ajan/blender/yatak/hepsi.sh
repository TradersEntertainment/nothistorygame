#!/bin/bash
cd /root/is/blender/yatak
for q in "oda 4096 1024 96" "mob 2048 1024 96" "esya 2048 1024 96" "telefon 256 64 4" "terlik 512 64 4"; do
  set -- $q; [ -s out/$1.glb ] && continue
  nice -n 3 ../v/bin/python bake.py $q 2>&1 | grep -E "^(UV|PIS|ISIK|BITTI)|Error|error|line" --line-buffered >> pisir.log
done
echo HEPSI_BITTI >> pisir.log
