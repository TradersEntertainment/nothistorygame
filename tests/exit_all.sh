#!/bin/bash
# EXITCHECK: dünyayı kullanan her bölümde oyun alanının dışına yürünebiliyor mu (ikişer paralel).
#   GODOT=... bash tests/exit_all.sh [bölüm ...]
GODOT=${GODOT:-godot}
cd "$(dirname "$0")/.."; source tests/bolumler.sh
# Dünyayı kullanmayan bölümler (eski listede de yoktu) dışında hepsi
CHS=${@:-$(bolumler 1 2 3 4 5 8 10a 10l 12 14 15 21o 33o 34o 35o)}
fail=0
out=$(printf "%s\n" $CHS | xargs -P ${PAR:-2} -I{} sh -c "timeout 500 \"$GODOT\" --headless --path . -- --chapter={} --exitcheck 2>&1 | grep -E 'EXITCHECK chapter|SCRIPT ERROR' | head -2 || echo 'EXITCHECK chapter={} TIMEOUT FAIL'")
echo "$out" | sort
echo "$out" | grep -q "FAIL\|SCRIPT ERROR" && fail=1
echo "EXITALL $([ $fail = 0 ] && echo PASS || echo FAIL)"
exit $fail
