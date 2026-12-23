#!/bin/bash
# dizi43.sh <proj> <etiket> <bolum[:cesit]> <kim> [saniye]: oyun içi yan şeritler (tam gövde + diz altı)
P=/root/is/w43/$1; O=/root/is/w43/dizi/$2; B=$3; KIM=$4; SURE=${5:-280}
c=${B%%:*}; v=""; [ "$B" != "$c" ] && v="=${B#*:}"; ad=$(echo $B|tr ':' '_'); mkdir -p $O; cd $P
L=$O/log_$ad.txt
DIZI_ZAMAN=kare DIZI_MESAFE=${DIZI_MESAFE:-15} DIZI_AN=${DIZI_AN:-yuru,dur,don,is,bos,konus} PACE=1 YAKINDIZI=$O DIZI_BOLUM=$ad DIZI_KIM=$KIM DIZI_ACI=${DIZI_ACI:-tamyan,ayakyan} DIZI_BOY=${DIZI_BOY:-560x420} \
 timeout $SURE xvfb-run -a -s "-screen 0 640x360x24" /root/is/godot/godot --path . --rendering-driver opengl3 --resolution 320x180 --fixed-fps 60 \
 -- --chapter=$c --autotest$v > $L 2>&1
echo "$B kod=$? pass=$(grep -c 'AUTOTEST PASS' $L) err=$(grep -c 'SCRIPT ERROR' $L) removed=$(grep -c 'was removed' $L) dizi=$(grep -c '^YAKINDIZI bitti' $L)"
grep "^YAKINDIZI bitti\|^YAKINDIZI iptal" $L | cut -c1-150
/root/is/venv/bin/python3 -I tools/hareket37/serit.py $O $ad > /dev/null
