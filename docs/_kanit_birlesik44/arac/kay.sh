#!/bin/bash
# kay.sh <proj>... : serit43 kipleri, KAY43 karsilastirmasi (6 model)
cd /root/is; M=modeller=H:hikmet,nihat2,fatih,asker_yeniceri,urban,biz_kadin2
is=(); for p in "$@"; do for k in "yuru hiz=1.3" "yuru hiz=2.0" "kalkis hiz=1.3" "durus hiz=1.3" "durus hiz=2.6" "don aci=90 yumusak=8" "don aci=170 yumusak=8" "kos hiz=2.8" "donyuru aci=140 hiz=1.3" "yavasla hiz=2.6 v1=1.2"; do is+=("$p|$k"); done; done
printf '%s\n' "${is[@]}" | xargs -P ${KOSUT:-2} -I{} bash -c 'x="{}"; p=${x%%|*}; k=${x#*|}; e=kay_${p}_$(echo $k | tr " =." "___"); /root/is/s43.sh /root/is/$p $e kip=$k '$M
