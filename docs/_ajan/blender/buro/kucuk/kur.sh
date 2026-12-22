#!/bin/bash
# kur.sh : küçük Godot projesi (/root/is/kucuk): gerçek betikler + yalnız büronun ve Nihat'ın modelleri. Tam oyun içe aktarması gerekmez (~1 dk).
S=/home/user/nothistorygame; P=/root/is/kucuk; mkdir -p $P/assets/models/g/mekan_b1 $P/assets/models/g/kadro $P/tests/_buro2; cd $S || exit 1
cp project.godot icon.svg* $P/; cp -r scripts i18n scenes $P/; for d in fonts shaders ui data anim textures; do cp -r assets/$d $P/assets/; done
cp -r assets/models/g/mekan_b1/buro $P/assets/models/g/mekan_b1/; cp assets/models/g/kadro/nihat* assets/models/g/kadro/kadro_katalog.json $P/assets/models/g/kadro/; cp assets/models/g/*.json $P/assets/models/g/
cp docs/_ajan/blender/buro/kucuk/{buro_oda.gd,kare.gd,kare.tscn} $P/tests/_buro2/; cp docs/_ajan/blender/buro/kucuk/kare.sh /root/is/
sed -i 's#^run/main_scene=.*#run/main_scene="res://tests/_buro2/kare.tscn"#; s/import_etc2_astc=true/import_etc2_astc=false/' $P/project.godot
# yalnız denemede: EXR'ler sıkıştırılmadan (BPTC sıkıştırması dakikalar sürüyor); teslim edilen .import'lar değişmez
sed -i 's#^compress/mode=2#compress/mode=3#' $P/assets/models/g/mekan_b1/buro/*.exr.import
cd $P && /root/is/gd/godot --headless --import > /root/is/import.log 2>&1
