#!/bin/bash
# y3_kosu.sh <önek> "<bayraklar>" bölümler… : bölüm autotest'lerini sırayla, ortak kilitten (basiz.sh) koşar. S ortamda verilmeli
: "${S:?S (scratchpad yolu) ver}"
cd "$(dirname "$0")/../../../.." || exit 1
o=$1; f=$2; shift 2; mkdir -p "$S/y3"
for b in "$@"; do
	docs/_kanit_semt/s2/arac/basiz.sh SURE=900 --max-fps 20 -- --chapter=$b --autotest $f > "$S/y3/${o}_$b.log" 2>&1
	echo "exit $?" >> "$S/y3/${o}_$b.log"
done
