#!/bin/bash
# dene_paket.sh [ad,ad] : pişenleri küçük projeye paketler (EXR sıkıştırmasız), içe aktarır
cd /root/is/blender; export HED=/root/is/kucuk/assets/models/g/mekan_b1/; v/bin/python paket.py buro${1:+:$1} 2>&1 | grep -E "PAKET|Error"
sed -i 's#^compress/mode=2#compress/mode=3#' $HED/buro/*.exr.import
v/bin/python golge_govde.py buro ${G:-mob:bos,esya:bos} 2>&1 | grep -E "GOLGE|Error"
cd /root/is/kucuk && cp /home/user/nothistorygame/scripts/level/{bureau,buro_model,buro_kisi,mekan_model,yatak_model}.gd scripts/level/ && timeout 500 /root/is/gd/godot --headless --import > /root/is/import.log 2>&1; grep -cE "ERROR" /root/is/import.log
