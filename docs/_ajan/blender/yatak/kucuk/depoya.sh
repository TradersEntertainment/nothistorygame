#!/bin/bash
# depoya.sh : pişen çıktıyı oyunun assets klasörüne paketler; yeni dosyaların .import'u küçük projeden gelir
D=/home/user/nothistorygame/assets/models/g/mekan_b1/yatak; K=/root/is/kucuk/assets/models/g/mekan_b1/yatak
cd /root/is/blender/yatak; HED=/home/user/nothistorygame/assets/models/g/mekan_b1/ ../v/bin/python ../paket.py yatak 2>&1 | grep -E "PAKET|Error"
rm -f $D/{esya,mob,oda}_isik.exr $D/{esya,mob,oda}_isik.exr.import      # üç yönlü ışıktan önceki tek katman: hiçbir betik okumuyor
for f in $D/*; do case $f in *.import) ;; *) b=$(basename $f); [ -f $f.import ] || cp $K/$b.import $f.import;; esac; done
sed -i 's#generate_lods=true#generate_lods=false#' $D/*.glb.import
sed -i 's#compress/high_quality=false#compress/high_quality=true#' $D/oda_{renk,kabart}.jpg.import
for f in $D/*.import; do [ -f ${f%.import} ] || echo "SAHIPSIZ $f"; done
echo TOPLAM_MB $(( $(cat $(ls $D/* | grep -v import) | wc -c)/1000000 ))
