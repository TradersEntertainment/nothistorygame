#!/bin/bash
# yarim6.sh <ad> : yarım boy ışık (yeni ağırlıklar), yalnız deneme projesine paket, altı kare kişisiz; sonra out/ içindeki tam boy yerine YENİ tam boy pişecek
cd /root/is; date -u; env -u GRUPLU -u HAM IS="zemin:1024:12
mob:1024:12
oda:1280:12
esya:1024:12
duvar:512:20
yer:384:20
kure,cekmece,kurucu,takvim:256:24
cita,damga,kol,saathalka:128:24" bash blender/buro/isik_takim2.sh 2; date -u; /root/is/kucuk_paket.sh $1
