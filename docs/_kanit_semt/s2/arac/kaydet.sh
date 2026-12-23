#!/bin/bash
# Kullanım: IZGARA=… PARCA=… PYTHONPATH=… arac/kaydet.sh ileti.txt yol …   Yer dosyaları yalnız kayıttaki parçalarla yazılır, kaydedilir, gönderilir; sonra yerel (tam) hâli geri üretilir.
set -e
cd "$(dirname "$0")/../../../.."
KAYIT=1 python3 docs/_kanit_semt/s2/arac/yer_yaz.py | tail -2
ILETI="$1"; shift
git add scripts/world/ist/semt/yer_s2a.gd scripts/world/ist/semt/yer_s2b.gd "$@"
git commit -q -F "$ILETI"
for i in 1 2 3 4; do git push -q -u origin wip/semt-halic && break; sleep $((i * 4)); done
python3 docs/_kanit_semt/s2/arac/yer_yaz.py > /dev/null
git log --oneline -1; git status --short | head -5
