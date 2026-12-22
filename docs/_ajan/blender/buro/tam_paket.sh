#!/bin/bash
# tam_paket.sh : pişenleri depoya paketler, sonra küçük projeye kopyalar ve içe aktarır
cd /root/is/blender; unset HED; v/bin/python paket.py buro${1:+:$1} 2>&1 | grep -E "PAKET|Error"; v/bin/python golge_govde.py buro ${G:-mob:bos,esya:bos} 2>&1 | grep -E "GOLGE|Error"
D=/home/user/nothistorygame/assets/models/g/mekan_b1/buro; K=/root/is/kucuk/assets/models/g/mekan_b1/buro
for f in $(ls $D | grep -v '\.import$'); do cmp -s $D/$f $K/$f || cp $D/$f $K/$f; done; for f in $D/*.import; do b=$(basename $f); [ -f $K/$b ] || cp $f $K/$b; done; sed -i 's#^compress/mode=2#compress/mode=3#' $K/*.exr.import
cp /home/user/nothistorygame/scripts/level/{bureau,buro_model,buro_kisi,mekan_model,yatak_model}.gd /root/is/kucuk/scripts/level/
cd /root/is/kucuk && timeout 560 /root/is/gd/godot --headless --import > /root/is/import.log 2>&1; grep -cE "ERROR" /root/is/import.log; du -sm $D
