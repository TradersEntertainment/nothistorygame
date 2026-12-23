#!/bin/bash
# test.sh <etiket> <koşu>...   koşu: "6" ya da "6=byz"; 3'er paralel, headless
cd ${DIZIN:-/home/user/nothistorygame}; T=$1; shift; O=${S:-/tmp/f1}/t_$T; mkdir -p "$O"
bir() { n=${1%%=*}; v=""; [ "$1" != "$n" ] && v="=${1#*=}"; f="$O/${1/=/_}.log"; s=$(date +%s); timeout 420 godot --headless --path . -- --chapter=$n --autotest$v > "$f" 2>&1; c=$?; e=$(( $(date +%s)-s )); echo "$1 cikis=$c ${e}sn PASS=$(grep -ac 'PASS' "$f") FAIL=$(grep -ac 'FAIL' "$f") SE=$(grep -ac 'SCRIPT ERROR' "$f") $(grep -aE 'AUDIT' "$f" | grep -avE 'AUDIT:? (PASS|OK)' | tail -2 | cut -c1-140 | tr '\n' '|')"; }
export -f bir; export O; printf '%s\n' "$@" | xargs -P ${PAR:-3} -I{} bash -c 'bir {}'
echo TEST_BITTI
