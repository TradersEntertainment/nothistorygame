#!/bin/bash
# kor_al.sh <etiket> <cikti> <desen...>: çekimleri kör şerit biçimine çevirir (kod = dizin adı)
D=/root/is/w43/dizi/$1/kare; O=$2; shift 2; a=""
for p in "$@"; do for d in $D/$p; do [ -f $d/meta.json ] && a="$a $(basename $d)=$d"; done; done
/root/is/venv/bin/python3 -I /home/user/nothistorygame/tools/hareket37/kor43.py $O $a
