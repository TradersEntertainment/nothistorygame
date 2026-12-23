#!/bin/bash
# olay.sh <proj> <etiket> <bolum[:cesit]>... : hareket olayı taraması (iki şerit, 60 kare/sn sabit; FPS43 ile değişir)
export P=/root/is/w43/$1 O=/root/is/w43/olay/$2; shift 2; mkdir -p $O; export FPS43=${FPS43:-60}
bir(){ bc=$1; c=${bc%%:*}; v=""; [ "$bc" != "$c" ] && v="=${bc#*:}"; ad=$(echo $bc|tr ':' '_'); cd $P
 PACE=1 OLAYSURE=${SURE:-60} OLAY43=${OLAY43:-1} timeout ${TO:-400} /root/is/godot/godot --headless --fixed-fps $FPS43 --path . -- --chapter=$c --autotest$v > $O/$ad.log 2>&1
 echo "$bc $(grep 'OLAY43 TOPLAM' $O/$ad.log) pass=$(grep -c 'AUTOTEST PASS' $O/$ad.log) err=$(grep -c 'SCRIPT ERROR' $O/$ad.log)"; }
export -f bir; printf '%s\n' "$@" | xargs -P ${LN:-2} -I{} bash -c 'bir {}'
