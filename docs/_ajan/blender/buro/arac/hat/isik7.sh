#!/bin/bash
# tur 6 tam boy: mob dokusu (yeni UV) ile öbür parçaların ışığı birlikte; mob ışığı dokudan sonra. sonra gölge, paket, kareler
cd /root/is; date -u
(cd blender; TUR=renk,orm,normal,yayin v/bin/python pisir3.py buro ofis mob 4096 > buro/log/p19_mob.log 2>&1; grep -HE "BITTI|Error|GEOM|UV" buro/log/p19_mob.log | tail -4; GG=mob /root/is/sira3.sh; echo MOB_DOKU; date -u; env -u GRUPLU -u HAM IS="mob:1024:48" P=1 bash buro/isik_takim2.sh 1) &
(env -u GRUPLU -u HAM P=1 IS="zemin:1024:48
oda:1280:40
esya:1024:48
duvar:512:64
yer:384:64
kure,cekmece,kurucu,takvim:256:64
cita,damga,kol,saathalka:128:64" bash blender/buro/isik_takim2.sh 1) & wait
date -u; echo ISIK7_BITTI; PANO=1 /root/is/tam_A.sh ${1:-t3}
