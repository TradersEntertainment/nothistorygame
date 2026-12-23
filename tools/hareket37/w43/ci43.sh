#!/bin/bash
# ci43.sh <proj> <etiket> <bolum[:cesit]>... : iki şeritte başsız autotest (run_tests.sh kuralları)
P=/root/is/w43/$1; O=/root/is/w43/ci/$2; shift 2; mkdir -p $O; cd $P
bir(){ bc=$1; c=${bc%%:*}; v=""; [ "$bc" != "$c" ] && v="=${bc#*:}"; ad=$(echo $bc|tr ':' '_'); t0=$(date +%s); L=$O/$ad.log
 timeout 420 /root/is/godot/godot --headless --path . -- --chapter=$c --autotest$v > $L 2>&1; rc=$?
 dus=$(grep -cE "WARN_FX_STUCK|^WARN_FLY_ITEM |^VISAUDIT |WARN_VOID_TELEPORT|^WALKTHRU |^ARMAUDIT |^HELDAUDIT |^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)|^HAREKETAUDIT |^JOURNEY_MISS|^JOURNEY_OVERLAP|^(GORUNMEZZEMIN|ALETAUDIT|DONUKAUDIT) |^YUKLEMEAUDIT_KESIN " $L)
 echo "$bc rc=$rc pass=$(grep -c 'AUTOTEST PASS' $L) err=$(grep -c 'SCRIPT ERROR' $L) kavrama=$(grep -c '^KAVRAMAAUDIT ' $L) digerdus=$dus yer34=$(grep -c '^YER34H' $L) sn=$(( $(date +%s)-t0 ))" | tee -a $O/ozet.txt; }
export -f bir; export O
printf '%s\n' "$@" | xargs -P 2 -I{} bash -c 'bir {}'
