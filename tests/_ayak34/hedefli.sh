#!/usr/bin/env bash
# G34 hedefli testler: verilen bölümler (varsayılan görev listesi) TEKRAR kez, --autotest, --max-fps 20, PAR paralel.
# Her koşu: AUTOTEST PASS, "^VISAUDIT " (kesin) 0, "^KAVRAMAAUDIT " 0, SCRIPT ERROR 0, WALKTHRU 0 (run_tests.sh'in
# düşürdüğü sınıflar). Kullanım: GODOT=... [TEKRAR=2] [PAR=3] [EKORTAM="GDERI=0"] tests/_ayak34/hedefli.sh <çıktı> [bölüm…]
set -u
GODOT="${GODOT:-godot}"
OUT="$1"; shift
cd "$(dirname "$0")/../.."
mkdir -p "$OUT"
CH="${*:-1 3 8y 9 10a 12 12b 13 17 20 23 24 26 31o 43o}"
L=""
for t in $(seq 1 "${TEKRAR:-2}"); do for c in $CH; do L="$L $c:$t"; done; done
export GODOT OUT
printf '%s\n' $L | xargs -P "${PAR:-3}" -n 1 tests/_ayak34/hedefli_bir.sh
