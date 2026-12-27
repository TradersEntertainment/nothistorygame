#!/bin/bash
# ci.sh <proj> <etiket> <bolum:cesit>... : run_tests.sh kurallariyla bassiz autotest, KOSUT (ontanim 3) ayni anda
P=$1; E=$2; shift 2
export P E O=/root/is/log/$E; mkdir -p "$O"
bir() {
  bc=$1; c=${bc%%:*}; v=""; [ "$bc" != "$c" ] && v="=${bc#*:}"
  ad=$(echo "$bc" | tr ':' '_'); t0=$(date +%s); L="$O/$ad.log"
  cd "$P"; timeout ${SURE:-420} /root/godot/Godot_v4.4.1-stable_linux.x86_64 --headless ${MAXFPS:+--max-fps $MAXFPS} --path . -- --chapter=$c --autotest$v > "$L" 2>&1
  rc=$?
  pass=$(grep -c "AUTOTEST PASS" "$L"); err=$(grep -c "SCRIPT ERROR" "$L"); kv=$(grep -c "^KAVRAMAAUDIT " "$L")
  dus=$(grep -cE "WARN_FX_STUCK|^WARN_FLY_ITEM |^VISAUDIT |WARN_VOID_TELEPORT|^WALKTHRU |^ARMAUDIT |^HELDAUDIT |^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)|^HAREKETAUDIT |^JOURNEY_MISS|^JOURNEY_OVERLAP|^(GORUNMEZZEMIN|ALETAUDIT|DONUKAUDIT) |^YUKLEMEAUDIT_KESIN " "$L")
  wr=$(grep -c "was removed" "$L")
  echo "$(date +%H:%M) $bc rc=$rc pass=$pass err=$err kavrama=$kv digerdus=$dus removed=$wr sn=$(( $(date +%s) - t0 ))" | tee -a "$O/ozet.txt"
}
export -f bir
printf '%s\n' "$@" | xargs -P ${KOSUT:-3} -I{} bash -c 'bir {}'
