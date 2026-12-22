#!/bin/bash
# deney.sh <çıkış> <kameralar> [paket ad listesi | -] : paketle (istenirse), küçük projeye al, kare çek
S=/root/is/kucuk/assets/models/g/mekan_b1/sokak
if [ "$3" != "-" ]; then cd /root/is/blender/sokak; /root/is/v/bin/python paket2.py $S $3 2>&1 | grep "BITTI\|rror\|line"; sed -i 's/compress\/high_quality=true/compress\/high_quality=false/' $S/*.import; fi
cp /home/user/nothistorygame/docs/_ajan/blender/sokak/sokak_model_yeni.txt /root/is/kucuk/scripts/level/sokak_model.gd
[ "$3" != "-" ] && (cd /root/is/kucuk; timeout 200 /root/is/gd/godot --headless --import > /root/is/import.log 2>&1)
mkdir -p $1; SURE=${SURE:-110} bash /root/is/arac/kare.sh $1 $2 2>&1 | grep -v "at: \|vsync"
