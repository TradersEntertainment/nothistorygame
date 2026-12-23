#!/bin/bash
# kucuk_paket.sh <ad> : out/ -> yalnız kucuk_A (depo değişmez), kareler dn/<ad>
K=/root/is/kucuk_A/assets/models/g/mekan_b1/buro; cd /root/is/blender; unset ISIKSIZ
TEPE=0 SIK=1.1 v/bin/python pano.py buro 0,1.5,2.2 oda,zemin,duvar,mob,esya,yer 48 2>&1 | grep -E "rror|PANO"; v/bin/python /home/user/nothistorygame/docs/_ajan/blender/buro/arac/koridor_ton.py buro/out/koridor_pano.exr /root/is/kucuk_A/tests/_buro2/koridor.exr
export HED=/root/is/kucuk_A/assets/models/g/mekan_b1/
v/bin/python paket.py buro 2>&1 | grep -E "PAKET|rror" | tail -4; v/bin/python golge_govde.py buro mob:bos,esya:bos 2>&1 | grep -E "GOLGE|rror"; sed -i 's#^compress/mode=2#compress/mode=3#' $K/*.exr.import
cp /home/user/nothistorygame/scripts/level/{buro_kisi,bureau}.gd /root/is/kucuk_A/scripts/level/; cp /home/user/nothistorygame/assets/shaders/{time_window_ofis,buro_huzme}.gdshader /root/is/kucuk_A/assets/shaders/
cd /root/is/kucuk_A && timeout 900 /root/is/gd/godot --headless --import > /root/is/import_A.log 2>&1; grep -cE "ERROR" /root/is/import_A.log
cd /root/is; KUCUK=/root/is/kucuk_A SURE=580 ./kare.sh /root/is/dn/$1 kisisiz=1 | grep -v ^KARE; echo KUCUK_BITTI; date -u
