#!/bin/bash
# kur.sh : garajın küçük Godot projesi (/root/is/kucukg): gerçek betikler + yalnız garajın, Hikmet'in ve eşyaların modelleri (~1-2 dk)
S=/home/user/nothistorygame; P=/root/is/kucukg; mkdir -p $P/assets/models/g/{mekan_b1,kadro,esya,istanbul2026} $P/assets/art $P/tests/_cevre; cd $S || exit 1
cp project.godot icon.svg* $P/; cp -r scripts i18n scenes $P/; for d in fonts shaders ui data anim textures; do cp -r assets/$d $P/assets/; done
cp -r assets/art/posters $P/assets/art/
cp assets/models/g/*.json $P/assets/models/g/; cp assets/models/g/kadro/hikmet.* assets/models/g/kadro/hikmet_[A-Z0-9]* assets/models/g/kadro/kadro_katalog.json $P/assets/models/g/kadro/ 2>/dev/null
cp assets/models/g/istanbul2026/istanbul2026_alet_panosu* $P/assets/models/g/istanbul2026/
for m in telefon cakmak_kirmizi tarih_kitabi leblebi_kesesi powerbank koli_bandi termos_kirmizi selfie_kamerali kolonya; do cp assets/models/g/esya/esya_$m* $P/assets/models/g/esya/; done
cp assets/models/hikmet.glb* $P/assets/models/
rm -rf $P/assets/models/g/mekan_b1/garaj; cp -r assets/models/g/mekan_b1/garaj $P/assets/models/g/mekan_b1/
[ -n "$SOKAK" ] && cp -r assets/models/g/mekan_b1/sokak $P/assets/models/g/mekan_b1/
cp tests/_cevre/{garaj_kare.gd,garaj_kare.tscn,kod_bas.gd}* $P/tests/_cevre/; cp docs/_ajan/blender/garaj/kucuk/*.{gd,tscn} $P/tests/_cevre/ 2>/dev/null
sed -i 's#^run/main_scene=.*#run/main_scene="res://tests/_cevre/garaj_kare.tscn"#; s/import_etc2_astc=true/import_etc2_astc=false/' $P/project.godot
# yalnız denemede: EXR'ler sıkıştırılmadan (BPTC dakikalar sürüyor); teslim edilen .import'lar değişmez
sed -i 's#^compress/mode=2#compress/mode=3#' $P/assets/models/g/mekan_b1/*/*.exr.import
cd $P && timeout ${SURE:-550} /root/is/gd2/godot --headless --import > /root/is/import_g.log 2>&1; echo KURULDU $?
