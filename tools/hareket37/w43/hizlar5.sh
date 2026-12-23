#!/bin/bash
# hizlar5.sh <proj>: düz yürüyüş (altı model, dört hız) ve koşudan/yavaştan geçiş ölçüsü
cd /root/is/w43
for h in 0.55 0.9 1.3 2.0; do echo "hiz $h: $(./olc.sh $1 yuru asker_yeniceri,nihat2,H:hikmet,biz_erkek4,urban,biz_mizrakci hiz=$h n=40 | sed -E 's/^KAY43 ([a-z_0-9]*) .*toplam=([^ ]*) enk=([^ ]*) .*diz=([^ ]*) .*(cift=[^ ]* hic=[^ ]*).*/\1 \2 \3 diz\4 \5 |/' | sed 's#cm/kare##' | tr '\n' ' ')"; done
