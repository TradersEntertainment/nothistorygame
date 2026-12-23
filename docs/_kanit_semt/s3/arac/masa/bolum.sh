#!/bin/bash
# bolum.sh <kopya> <çıktı> <bayraklar|-> koşu… : run_tests.sh'ın run() süzgeci AYNEN, üç şerit, bayraklarla. koşu: "7" ya da "7=wall"
S=/tmp/claude-0/s/883452612122/scratchpad; K=$1; O=$2; B=$3; shift 3; [ "$B" = "-" ] && B=""; mkdir -p $O; cd $S/$K || exit 1
sed -n '/^run() {/,/^}/p' tests/run_tests.sh > $O/_run.sh
bir() { local c=${1%%=*} v=""; [[ "$1" == *=* ]] && v="=${1#*=}"; local ad=${1//=/_}; export GODOT=/tmp/claude-0/s/883452612122/scratchpad/godot/godot XDG_DATA_HOME=/tmp/claude-0/s/883452612122/scratchpad/veri_b_$ad; fail=0; _run_n=0; . $O/_run.sh; local t=$(date +%s); run --chapter=$c --autotest$v $B > $O/$ad.txt 2>&1; echo "$([ $fail = 0 ] && echo GECTI || echo KALDI) $1 sn=$(( $(date +%s)-t )) $(grep -E 'AUTOTEST' $O/$ad.txt | tail -1 | cut -c1-120)"; }
export -f bir; export O B
printf '%s\n' "$@" | xargs -P ${SERIT:-3} -I{} bash -c 'bir {}' | tee $O/ozet.txt
