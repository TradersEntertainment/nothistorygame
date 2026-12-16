#!/usr/bin/env bash
# G34d: taban kopyası: scripts/ ve tests/ <commit>'ten (anlık, tests/_ayak34c/kopya.sh ANLIK=1), üstüne çalışma ağacının
# ölçü araçları (tests/_ayak34d, tests/_ayak34, tests/_ayak34c): iki sürüm AYNI araçla ölçülür. Özyinelemeli rm/cp yok (tar).
# Kullanım: tests/_ayak34d/kopya.sh <commit> <yeni kopya dizini>
set -eu
C="$1"; D="$2"
K="$(cd "$(dirname "$0")/../.." && pwd)"
ANLIK=1 bash "$K/tests/_ayak34c/kopya.sh" "$C" "$D"
tar -C "$K" -cf - tests/_ayak34d tests/_ayak34 tests/_ayak34c | tar -C "$D" -xf -
echo "araçlar çalışma ağacından -> $D"
