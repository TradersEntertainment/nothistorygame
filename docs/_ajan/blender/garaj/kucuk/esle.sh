#!/bin/bash
# esle.sh <paket klasörü> : yeni garaj dosyalarını ve betikleri küçük projeye koyar, içe aktarır (EXR sıkıştırmasız: yalnız deneme)
S=/home/user/nothistorygame; P=/root/is/kucukg; G=$P/assets/models/g/mekan_b1/garaj; mkdir -p $G; for f in $G/*; do case $f in *.import) ;; *) [ -f $1/$(basename $f) ] || rm $f;; esac; done; for f in $1/*; do case $f in *.import) ;; *) cmp -s $f $G/$(basename $f) || cp $f $G/;; esac; done; for f in $1/*.import; do h=$G/$(basename $f); [ -f $h ] || cp $f $h; done; for f in $G/*.import; do [ -f "${f%.import}" ] || rm $f; done
for f in $(grep -l '^valid=false' $G/*.import); do cp $1/$(basename $f) $f 2>/dev/null || rm $f; sed -i '/^valid=false/d' $f; done      # yarım kopyadan "geçersiz" damgalanan dosya bir daha içe aktarılmıyordu
sed -i 's#^compress/mode=2#compress/mode=3#' $G/*.exr.import; cp -ru $S/scripts/. $P/scripts/; cp $S/docs/_ajan/blender/garaj/kucuk/*.{gd,tscn} $P/tests/_cevre/
cd $P && timeout 550 /root/is/gd2/godot --headless --import > /root/is/import_g.log 2>&1; echo ESLENDI $?; grep -E "SCRIPT ERROR|Parse Error" /root/is/import_g.log | head; grep -l '^valid=false' $G/*.import | sed 's/^/GECERSIZ /'
