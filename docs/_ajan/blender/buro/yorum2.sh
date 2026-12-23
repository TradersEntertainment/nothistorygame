#!/bin/bash
# yorum2.sh <ad> <agirlik.json> [kamera,..] : grup ışığını karıştırır, kendi küçük projesine yazar, kareleri /root/is/v_<ad>/ dizinine çeker (~1 dk)
A=$1; W=$2; KAM=${3:-oyuncu,giris,pencere,masa,dolap,geri}; K=/root/is/kucuk_$A; cd /root/is
[ -d $K ] || cp -r kucuk $K
rsync -a kucuk/scripts/ $K/scripts/ 2>/dev/null || cp -r kucuk/scripts $K/; cp kucuk/tests/_buro2/kare.gd $K/tests/_buro2/
HED=$K/assets/models/g/mekan_b1/buro/ OUTSUZ=1 blender/v/bin/python blender/buro/karis.py $W | grep -E "rror|KARIS"
(cd $K && timeout 300 /root/is/gd/godot --headless --import > /root/is/import_$A.log 2>&1); KUCUK=$K SURE=280 ./kare.sh /root/is/v_$A yalniz=$KAM | grep -v "^KARE"; blender/v/bin/python olc.py /root/is/v_$A $KAM
