#!/bin/bash
# kur.sh : küçük Godot projesi (/root/is/kucuk): gerçek betikler + yatak, sokak, garaj
S=/home/user/nothistorygame; P=/root/is/kucuk; mkdir -p $P/assets/models/g/mekan_b1 $P/assets/models/g/kadro $P/tests/_cevre; cd $S || exit 1
cp project.godot icon.svg* $P/; cp -r scripts i18n scenes $P/; for d in fonts shaders ui data anim textures; do [ -d assets/$d ] && cp -r assets/$d $P/assets/; done
for m in yatak sokak garaj; do mkdir -p $P/assets/models/g/mekan_b1/$m; cp -r assets/models/g/mekan_b1/$m/. $P/assets/models/g/mekan_b1/$m/; done
cp assets/models/g/*.json $P/assets/models/g/ 2>/dev/null; cp tests/_cevre/yatak_kare.* $P/tests/_cevre/
sed -i 's#^run/main_scene=.*#run/main_scene="res://tests/_cevre/yatak_kare.tscn"#; s/import_etc2_astc=true/import_etc2_astc=false/' $P/project.godot
sed -i 's#^compress/mode=2#compress/mode=3#' $P/assets/models/g/mekan_b1/*/*.exr.import
cd $P && time /root/is/gd/godot --headless --import > /root/is/import.log 2>&1; echo KUR_BITTI
