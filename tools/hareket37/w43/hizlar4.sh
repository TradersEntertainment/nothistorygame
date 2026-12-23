#!/bin/bash
cd /root/is/w43; M=osm_sarikli_er,nihat2,H:hikmet,fatih,biz_kadin,biz_mizrakci,asker_yeniceri
(./hizlar.sh $1 $M 0.55 1.3 > h1.txt & ./hizlar.sh $1 $M 0.9 2.0 > h2.txt & wait); cat h1.txt h2.txt
