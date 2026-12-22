#!/bin/bash
# oyna.sh <çıkış> [YALNIZ] : pişen çıktıyı küçük projeye paketle + içe aktar + kare
S=/home/user/nothistorygame; P=/root/is/kucuk
cp $S/scripts/level/yatak_model.gd $P/scripts/level/; cp $S/tests/_cevre/yatak_kare.gd $P/tests/_cevre/
if [ -z "$YALNIZKARE" ]; then
cd /root/is/blender/yatak; HED=$P/assets/models/g/mekan_b1/ ../v/bin/python ../paket.py ${PAK:-yatak} 2>&1 | grep -E "PAKET|Error"
sed -i 's#generate_lods=true#generate_lods=false#' $P/assets/models/g/mekan_b1/yatak/*.glb.import
sed -i "s#compress/high_quality=false#compress/high_quality=true#" $P/assets/models/g/mekan_b1/yatak/oda_{renk,kabart}.jpg.import; [ -n "$BC6H" ] && sed -i "s#^compress/mode=3#compress/mode=2#" $P/assets/models/g/mekan_b1/yatak/*.exr.import
cd $P && /root/is/gd/godot --headless --import > /root/is/import.log 2>&1; grep -E "SCRIPT ERROR|Parse Error" /root/is/import.log | head; fi
mkdir -p $1; /root/is/kare.sh $1 ${2:-1,2,3,4,5,6,7}
