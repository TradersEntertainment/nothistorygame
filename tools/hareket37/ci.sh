#!/bin/bash
# ci.sh <proj|aproj> <etiket> <bolum:cesit>...: tests/run_tests.sh run() kurallarıyla başsız autotest (sırayla, tek Godot).
# Çıktı /root/is/w19/mv3/ci/<etiket>/<bolum_cesit>.log ve özet satırı ci/<etiket>/ozet.txt
P=/root/is/w19/mv3/$1; E=$2; shift 2
O=/root/is/w19/mv3/ci/$E; mkdir -p "$O"
cd "$P" || exit 1
for bc in "$@"; do
  c=${bc%%:*}; v=""; [ "$bc" != "$c" ] && v="=${bc#*:}"
  ad=$(echo "$bc" | tr ':' '_')
  t0=$(date +%s)
  timeout 300 /root/is/godot/godot --headless --path . -- --chapter=$c --autotest$v > "$O/$ad.log" 2>&1
  rc=$?
  L="$O/$ad.log"
  pass=$(grep -c "AUTOTEST PASS" "$L"); err=$(grep -c "SCRIPT ERROR" "$L"); kv=$(grep -c "^KAVRAMAAUDIT " "$L")
  dus=$(grep -cE "WARN_FX_STUCK|^WARN_FLY_ITEM |^VISAUDIT |WARN_VOID_TELEPORT|^WALKTHRU |^ARMAUDIT |^HELDAUDIT |^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)|^HAREKETAUDIT |^JOURNEY_MISS|^JOURNEY_OVERLAP|^(GORUNMEZZEMIN|ALETAUDIT|DONUKAUDIT) |^YUKLEMEAUDIT_KESIN " "$L")
  echo "$bc rc=$rc pass=$pass err=$err kavrama=$kv digerdus=$dus sn=$(( $(date +%s) - t0 ))" | tee -a "$O/ozet.txt"
done
