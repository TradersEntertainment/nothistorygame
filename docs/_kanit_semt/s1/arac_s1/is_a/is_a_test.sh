#!/bin/bash
# is_a_test.sh <bolum> <autotest değeri | -> ... : bölüm testleri sırayla
S=/tmp/claude-0/s/977169568003/scratchpad; B="--semt=hepsi --semt-arsa=1"; [ -n "$BOS" ] && B=""
while [ $# -gt 1 ]; do
  c=$1; v=$2; shift 2; a="--autotest"; [ "$v" != - ] && a="--autotest=$v"
  L=is_a_t${c}_${v}$BOS
  SURE=${SURE:-900} $S/g.sh is_a $L is_a -- --chapter=$c $a $B
  echo "== $c $v :: $(grep -E 'AUTOTEST (PASS|FAIL)|^AUTOTEST' $S/log/$L.txt | tail -1 | cut -c1-200) :: $(tail -1 $S/log/$L.txt)"
  grep -E "SEMTSARAY|SCRIPT ERROR|Parse Error|WARN_|^VISAUDIT|^WALKTHRU|^HELDAUDIT|^ARMAUDIT|^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)|^HAREKETAUDIT|^GORUNMEZZEMIN|^ALETAUDIT|^DONUKAUDIT |^GORUNMEZSINIR" $S/log/$L.txt | awk '!s[$0]++' | cut -c1-240 | head -12
done
