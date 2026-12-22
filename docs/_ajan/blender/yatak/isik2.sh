#!/bin/bash
# büro ışığı bitince yatak odasını 2048 ışıkla yeniden pişirir (pervaz/kartonpiyer lekesi)
cd /root/is/blender; K="^(ISIKLA|ISIK)|Error|line [0-9]"
while ! grep -q ISIK_TAKIM_BITTI buro/isik.log; do sleep 60; done
nice -n 6 v/bin/python isikla.py yatak oda 2048 48 oda,mob,ortu,esya 2>&1 | grep -E "$K" --line-buffered >> yatak/isik2.log
nice -n 6 v/bin/python isikla.py yatak esya 2048 48 oda,mob,ortu,esya 2>&1 | grep -E "$K" --line-buffered >> yatak/isik2.log
echo YATAK2_BITTI >> yatak/isik2.log
