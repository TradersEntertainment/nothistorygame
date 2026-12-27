#!/bin/bash
# liste.sh etiket [kok]  : sınama listesi, 4'er koşu; GDERI_HIZ_KIT verilirse yerel yolla. Çıktı $S/liste_<etiket>/
S=/tmp/claude-0/s/759067349743/scratchpad; G=$S/godot/godot; O=$S/liste_$1; mkdir -p $O; cd ${2:-/home/user/nothistorygame}
k() { local ad=$1 t=$2; shift 2; local b=$(date +%s); timeout $t $G --headless "$@" > $O/$ad.txt 2>&1; echo "$ad çıkış=$? $(( $(date +%s)-b ))s SCRIPT_ERROR=$(grep -c 'SCRIPT ERROR' $O/$ad.txt) $(grep -E 'AUTOTEST|SONUC|PARSECHECK|KLIPDONGU|KLIP_DONGU' $O/$ad.txt | tail -1 | cut -c1-150) $(grep -c 'HIZ yerel yol açık' $O/$ad.txt)Y $(grep -c 'HIZ yerel:' $O/$ad.txt)H"; }
export -f k; export G O
J=${J:-4}
cat <<L | xargs -P $J -I{} bash -c 'k {}'
b43o 560 --fixed-fps 60 --path . -- --chapter=43o --autotest
b26 1500 --fixed-fps 60 --path . -- --chapter=26 --autotest
b13 560 --fixed-fps 60 --path . -- --chapter=13 --autotest=city
klip_dongu 560 --fixed-fps 60 --path . res://tests/_karakter/klip_dongu.tscn
b10a 560 --fixed-fps 60 --path . -- --chapter=10a --autotest
b3 560 --fixed-fps 60 --path . -- --chapter=3 --autotest
el_esya 560 --fixed-fps 60 --path . res://tests/_karakter/el_esya.tscn
b12 560 --fixed-fps 60 --path . -- --chapter=12 --autotest=nihat
ayak 560 --fixed-fps 60 --path . res://tests/_karakter/ayak_kayma.tscn
parse 200 --path . res://tests/parse_check.tscn
L
echo BITTI
