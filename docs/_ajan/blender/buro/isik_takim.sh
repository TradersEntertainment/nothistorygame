#!/bin/bash
# isik_takim.sh : büro ışığı (RNM); sahne hep tam
cd /root/is/blender; S=oda,mob,esya,cita,cekmece,damga,kol,saathalka,takvim,kurucu,dosya,kapsul,kure; K="^(ISIKLA|ISIK)|Error|line [0-9]"
nice -n 6 v/bin/python isikla.py buro oda 2048 40 $S 2>&1 | grep -E "$K" --line-buffered >> buro/isik.log
nice -n 6 v/bin/python isikla.py buro mob,esya 1024 48 $S 2>&1 | grep -E "$K" --line-buffered >> buro/isik.log
nice -n 6 v/bin/python isikla.py buro cita,cekmece,damga,kol,saathalka,takvim,kurucu,dosya,kapsul,kure 256 48 $S 2>&1 | grep -E "$K" --line-buffered >> buro/isik.log
echo ISIK_TAKIM_BITTI >> buro/isik.log
