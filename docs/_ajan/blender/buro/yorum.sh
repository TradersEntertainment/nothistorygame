#!/bin/bash
# yorum.sh <bölen> <yorum...> : her ışık yorumunu pişirir, paketler, kareleri /root/is/v_<yorum>/ dizinine çeker
B=$1; shift; T=$(date +%s); G=oda,zemin,duvar,mob,esya,yer
for v in "$@"; do
 cd /root/is/blender; export YORUM=$v; P=2 ./buro/isik_takim2.sh $B | grep -E "rror"; TEPE=6 v/bin/python pano.py buro 0,1.5,2.2 $G 16 2>&1 | grep -E "rror"
 /root/is/tam_paket.sh | tail -2; SURE=280 /root/is/kare.sh /root/is/v_$v yalniz=${KAM:-oyuncu,giris,pencere,masa,dolap,geri} | grep -v KARE; echo "== YORUM $v $(( $(date +%s)-T ))"; python3 /root/is/olc.py /root/is/v_$v
done; echo YORUM_BITTI
