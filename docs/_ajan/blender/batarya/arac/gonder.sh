#!/bin/bash
# gonder.sh "ileti" (kendi atıf satırlarını iletiye ekle) : yalnız önceden eklenmiş (git add) dosyaları kaydeder ve wip/batarya40'a gönderir
cd /home/user/nothistorygame
git commit -q -m "$1" || exit 1
for i in 1 2 3 4; do git push -u origin wip/batarya40 2>&1 | tail -2 && break; sleep $((2**i)); done
git fetch -q origin wip/batarya40; git status -sb | head -1; ls docs/_kanit_batarya40/ | grep GOZ
