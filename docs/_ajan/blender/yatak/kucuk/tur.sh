#!/bin/bash
# tur.sh <çıkış no> <doku grupları|-> : dokular (4096) → bütün ışık (2048) → şerit süzgeci → panorama → küçük proje → 7 kare + yakın kareler. Çıktılar /root/is/k<no>, y<no>
cd /root/is/blender/yatak; PY=../v/bin/python; S=zemin,oda,mob,ortu,esya,isikli; rm -f /root/is/tur.son
if [ "$2" != - ]; then $PY disa.py > disa.log 2>&1; i=0; for g in ${2//,/ }; do $PY bake.py $g 4096 2048 > pis_$g.log 2>&1 & i=$((i+1)); [ $((i%2)) = 0 ] && wait; done; wait
[[ ,$2, = *,ortu,* ]] && $PY dl2.py ortu > dl2.log 2>&1; fi
cd ..; PY=v/bin/python; : > yatak/isikla.log
export KAT=${KAT:-1,1,1}; IFS=, read -r K1 K2 K3 <<< "$KAT"
if [ -z "$ISIKSIZ" ]; then export KUME=${KUME:-soguk:14,kose:8,direk:8}; for g in ${GRP:-zemin ortu mob esya}; do $PY isikla.py yatak $g 2048 ${SPP:-18} $S >> yatak/isikla.log 2>&1; done; [ -z "$ODASIZ" ] && KUME=soguk:26,kose:14,direk:14 $PY isikla.py yatak oda 2048 40 $S >> yatak/isikla.log 2>&1; fi
if [ -z "$HAZIR" ]; then $PY harman.py yatak zemin,oda,mob,ortu,esya soguk:$K1,kose:$K2,direk:$K3 > yatak/harman.log 2>&1
$PY serit.py yatak zemin,oda,mob,ortu,esya 2048 > yatak/serit.log 2>&1; PANO=1 $PY pano.py yatak 0.2,1.3,0.1 zemin,oda,mob,ortu,esya 24 1024 > yatak/pano.log 2>&1; fi
cd /root/is; ./oyna.sh /root/is/k$1 > oyna.log 2>&1; ./yakin.sh /root/is/y$1 ${YAK:-a,b,d,e,h,i,j} > yakin.log 2>&1; date -u +%T > tur.son
