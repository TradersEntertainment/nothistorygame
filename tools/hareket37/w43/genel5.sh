#!/bin/bash
# genel5.sh <proj>: öteki hareketlerin kayması (toplam cm, en çok cm/kare)
cd /root/is/w43; M=asker_yeniceri,nihat2,H:hikmet,biz_erkek4,urban,saniye
s() { sed -E 's/^KAY43 ([a-z_0-9]*) .*toplam=([^ ]*) enk=([^ ]*) gomuk=([^ ]*) .*/\1 \2 \3 g\4 |/;s#cm/kare##' | tr '\n' ' '; }
g() { local ad=$1; shift; echo "$ad: $(./olc.sh $P "$@" | s)"; }
P=$1
g don90 don $M aci=90 n=30; g don180 don $M aci=180 n=40; g donyum don $M aci=120 yumusak=6 n=40
g kose90 kose $M hiz=1.2 aci=90 n=50; g kose45 kose $M hiz=1.4 aci=45 n=50
g kos26 kos $M hiz=2.6 n=40; g kos34 kos $M hiz=3.4 n=40
g itki itki $M hiz=0.9 aci=180 n=40; g egil egil $M n=40; g duregil duregil $M hiz=1.2 n=50; g devriye devriye $M n=40
