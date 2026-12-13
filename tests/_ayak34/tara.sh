#!/usr/bin/env bash
# G34 AYAKKAYMA taraması: tests/run_tests.sh'in bölüm listesindeki her bölüm bir kez (--autotest, --max-fps 20),
# 4 paralel. Kullanım: GODOT=... tests/_ayak34/tara.sh <çıktı dizini> [bölüm ...]
# Her bölümün günlüğü <dizin>/<bolum>.log; özet tests/_ayak34/tablo.py ile.
set -u
GODOT="${GODOT:-godot}"
OUT="$1"; shift
cd "$(dirname "$0")/../.."
mkdir -p "$OUT"
if [ $# -gt 0 ]; then
  CH="$*"
else
  CH="1 $(LIST=1 GODOT=true bash tests/run_tests.sh 2>/dev/null | grep '^RUN' | grep -o -- '--chapter=[0-9a-z]*' | sed 's/--chapter=//' | sort -u | tr '\n' ' ')"
fi
export GODOT OUT
printf '%s\n' $CH | xargs -P "${PAR:-4}" -n 1 tests/_ayak34/bir.sh
