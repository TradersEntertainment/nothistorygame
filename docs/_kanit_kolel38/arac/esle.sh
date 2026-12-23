#!/bin/bash
# esle.sh <proj>: depodaki degisen betikleri deneme kopyasina kopyalar (hud.gd haric)
cd /home/user/nothistorygame
(git diff --name-only 868cf57e9 -- scripts tests tools shaders assets; git ls-files -o --exclude-standard scripts tests/_k38 | grep '\.\(gd\|tscn\)$') | sort -u | grep -v 'ui/hud.gd\|\.import$\|\.uid$' | while read f; do
 [ -f "$f" ] && { mkdir -p /root/is/p/$1/$(dirname $f); cmp -s "$f" "/root/is/p/$1/$f" || { cp "$f" "/root/is/p/$1/$f"; echo "$f"; }; }; done
