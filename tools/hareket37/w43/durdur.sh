#!/bin/bash
# Yalnız kapi.sh (bu oturumun çekim sırası) ve onun alt süreçleri
for k in $(pgrep -f "^/bin/bash ./kapi.sh"); do
  d=$(pgrep -P $k); kill $k; for x in $d; do t=$(pgrep -P $x); kill $x; for y in $t; do for z in $(pgrep -P $y); do for g in $(pgrep -P $z); do grep -q godot /proc/$g/comm 2>/dev/null && kill $g; done; done; done; done
done
