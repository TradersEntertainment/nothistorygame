#!/bin/bash
# duruslar.sh <proj>: dört modelde altı hızda duruş (kayma, kalçanın basan ayağa uzaklığı ortanca/en çok, en geride)
cd /root/is/w43
for h in 1.1 1.2 1.3 1.4 1.5 1.6; do echo "hiz $h: $(./olc.sh $1 durus asker_yeniceri,nihat2,H:hikmet,biz_erkek4 hiz=$h n=40 | sed -E 's/^KAY43 ([a-z_0-9]*) .*toplam=([^ ]*) enk=([^ ]*) .*(agr=[^ ]* geri=[^ ]*).*/\1 \2 \3 \4 |/' | sed 's#cm/kare##' | tr '\n' ' ')"; done
