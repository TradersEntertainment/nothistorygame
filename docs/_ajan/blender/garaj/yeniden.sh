#!/bin/bash
cd /root/is/blender/garaj
for q in "makine 4096 1024" "esya_sag 4096 1024"; do
  set -- $q; nice -n 3 ../v/bin/python pisir.py $q 2>&1 | grep -E "^(UV|PIS|BITTI)|Error|error" >> pisir2.log
done
rm -f /root/is/blender/garaj/out/makine_gi.exr.ham /root/is/blender/garaj/out/esya_sag_gi.exr.ham   # ham GI yeni pişti, eskisi geçersiz
nice -n 3 ../v/bin/python gi_temiz.py >> pisir2.log 2>&1
echo HEPSI_BITTI >> pisir2.log
