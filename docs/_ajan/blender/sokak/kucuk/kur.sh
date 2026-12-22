#!/bin/bash
# kur.sh : küçük Godot projesi (/root/is/kucuk): gerçek betikler + garaj, sokak, yatak modelleri ve Hikmet
S=/home/user/nothistorygame; P=/root/is/kucuk; mkdir -p $P/assets/models/g/mekan_b1 $P/assets/models/g/kadro $P/tests/_cevre; cd $S || exit 1
cp project.godot icon.svg* $P/; cp -r scripts i18n scenes $P/; for d in fonts shaders ui data anim textures art; do cp -r assets/$d $P/assets/; done
cp -r assets/models/g/mekan_b1/{garaj,sokak,yatak} $P/assets/models/g/mekan_b1/; cp assets/models/g/kadro/hikmet* assets/models/g/kadro/kadro_katalog.json $P/assets/models/g/kadro/ ; cp assets/models/g/*.json $P/assets/models/g/
cp tests/_cevre/* $P/tests/_cevre/
sed -i 's#^run/main_scene=.*#run/main_scene="res://tests/_cevre/garaj_kare.tscn"#; s/import_etc2_astc=true/import_etc2_astc=false/' $P/project.godot
# yalnız denemede: EXR'ler sıkıştırılmadan (BPTC sıkıştırması dakikalar sürüyor); teslim edilen .import'lar değişmez
sed -i 's#^compress/mode=2#compress/mode=3#' $P/assets/models/g/mekan_b1/*/*.exr.import
cd $P && time /root/is/gd/godot --headless --import > /root/is/import.log 2>&1; tail -5 /root/is/import.log
