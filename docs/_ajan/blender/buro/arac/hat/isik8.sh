#!/bin/bash
# isik8.sh <ad> : tur 6 tam boy ışığın KALANI (isik7.sh 19:14'te durduruldu; biten: zemin 0-1-2, oda 0-1, mob 0). Sonra paket ve altı kare (dn/<ad>k kişisiz, dn/<ad> kişili)
cd /root/is; date -u; T=blender/buro/isik_takim2.sh
(env -u GRUPLU -u HAM YON=2 P=1 IS="oda:1280:40" bash $T 1; env -u GRUPLU -u HAM YON=1,2 P=1 IS="mob:1024:48" bash $T 1) &
(env -u GRUPLU -u HAM P=1 IS="esya:1024:48
duvar:512:64
yer:384:64
kure,cekmece,kurucu,takvim:256:64
cita,damga,kol,saathalka:128:64" bash $T 1) & wait
date -u; echo ISIK8_BITTI; PANO=1 /root/is/tam_A.sh ${1:-t3}
