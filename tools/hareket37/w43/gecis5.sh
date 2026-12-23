#!/bin/bash
# gecis5.sh <proj>: geçiş anları (yavaş kalkış, dönüp yürüme, koşudan yürüyüşe iniş): kayma, uc = parmak ucunda asılı, ikitop
cd /root/is/w43
M=asker_yeniceri,nihat2,H:hikmet,biz_erkek4,urban,biz_mizrakci
s() { sed -E 's/^KAY43 ([a-z_0-9]*) .*toplam=([^ ]*) enk=([^ ]*) .*(uc=[^ ]*) (ikitop=[^ ]*).*/\1 \2 \3 \4 \5 |/;s#cm/kare##' | tr '\n' ' '; }
for h in 0.4 0.5 0.7 1.3; do echo "kalkis $h: $(./olc.sh $1 kalkis $M hiz=$h n=40 | s)"; done
for a in 90 143; do echo "donyuru $a: $(./olc.sh $1 donyuru $M hiz=1.2 aci=$a n=40 bas=2 | s)"; done
for h in 2.4 3.2; do echo "yavasla $h: $(./olc.sh $1 yavasla $M hiz=$h n=60 bas=3 | s)"; done
