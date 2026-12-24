#!/bin/bash
# denet.sh "<bölüm>[=yol]" … : autotest + bütün denetimler, 3 paralel. Çıktı /home/user/is/denet/<ad>.log, özet son satır
cd ${KOK:-/home/user/nothistorygame}; mkdir -p /home/user/is/denet
bir() { cd ${KOK:-/home/user/nothistorygame}; b=${1%%=*}; y=""; [[ "$1" == *=* ]] && y="=${1#*=}"; L=/home/user/is/denet/ch$1.log; t0=$(date +%s)
  timeout 300 godot --headless --path . -- --chapter=$b --autotest$y > $L 2>&1; k=$?
  p=$(grep -c "AUTOTEST PASS" $L); h=$(grep -cE "SCRIPT ERROR|Parse Error|^(VISAUDIT|KAVRAMAAUDIT|WARN_FLY_ITEM|WALKTHRU|ARMAUDIT|HELDAUDIT|HAREKETAUDIT|GORUNMEZZEMIN|ALETAUDIT|DONUKAUDIT|YUKLEMEAUDIT_KESIN|JOURNEY_MISS|JOURNEY_OVERLAP) |WARN_VOID_TELEPORT|WARN_FX_STUCK|^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)" $L)
  echo "$1 $([ $p -gt 0 ] && echo PASS || echo KALDI) hata=$h kod=$k $(( $(date +%s)-t0 ))sn"; [ $h -gt 0 ] && grep -E "SCRIPT ERROR|Parse Error|^(VISAUDIT|KAVRAMAAUDIT|WARN_FLY_ITEM|WALKTHRU|ARMAUDIT|HELDAUDIT|HAREKETAUDIT|GORUNMEZZEMIN|ALETAUDIT|DONUKAUDIT|YUKLEMEAUDIT_KESIN|JOURNEY) |WARN_VOID|WARN_FX|^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)" $L | sort | uniq -c | head -8; }
export -f bir; printf '%s\n' "$@" | xargs -P ${ESLI:-3} -I{} bash -c 'bir {}'; echo "DENET BITTI"
