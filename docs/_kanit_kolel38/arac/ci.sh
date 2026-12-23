#!/bin/bash
# ci.sh <proj> <etiket> <bolum:cesit>... (başsız autotest)
P=/root/is/p/$1; O=/tmp/claude-0/s/752809200498/scratchpad/ci/$2; shift 2; mkdir -p $O; cd $P
for bc in "$@"; do
  c=${bc%%:*}; v=""; [ "$bc" != "$c" ] && v="=${bc#*:}"; v=${v%%@*}; ad=$(echo "$bc" | tr ':' '_'); t0=$(date +%s); L=$O/$ad.log; c=${c%%@*}
  bash /tmp/claude-0/s/752809200498/scratchpad/arac/yer.sh 900
  timeout 420 /root/is/godot/godot --headless --path . -- --chapter=$c --autotest$v > $L 2>&1; rc=$?
  dus=$(grep -cE "WARN_FX_STUCK|^WARN_FLY_ITEM |^VISAUDIT |WARN_VOID_TELEPORT|^WALKTHRU |^ARMAUDIT |^HELDAUDIT |^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)|^HAREKETAUDIT |^JOURNEY_MISS|^JOURNEY_OVERLAP|^(GORUNMEZZEMIN|ALETAUDIT|DONUKAUDIT) |^YUKLEMEAUDIT_KESIN " $L)
  echo "$bc rc=$rc pass=$(grep -c 'AUTOTEST PASS' $L) err=$(grep -c 'SCRIPT ERROR' $L) kavrama=$(grep -c '^KAVRAMAAUDIT ' $L) digerdus=$dus sn=$(( $(date +%s) - t0 ))" | tee -a $O/ozet.txt
done
