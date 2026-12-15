#!/usr/bin/env bash
# hedefli.sh'in tek koşusu: hedefli_bir.sh <bölüm:tekrar>
c="${1%%:*}"; t="${1##*:}"
if [ "$c" = "1" ]; then a="--autotest"; else a="--chapter=$c --autotest"; fi
f="$OUT/${c}_$t.log"
env ${EKORTAM:-} timeout 300 "$GODOT" --headless --max-fps 20 --path . -- $a > "$f" 2>&1
p=$(grep -c "AUTOTEST PASS" "$f"); v=$(grep -c "^VISAUDIT " "$f"); k=$(grep -c "^KAVRAMAAUDIT " "$f")
e=$(grep -c "SCRIPT ERROR" "$f"); w=$(grep -c "^WALKTHRU " "$f")
s="FAIL"; [ "$p" -ge 1 ] && [ "$v" -eq 0 ] && [ "$k" -eq 0 ] && [ "$e" -eq 0 ] && [ "$w" -eq 0 ] && s="ok"
echo "HEDEFLI $s bolum=$c tekrar=$t pass=$p visaudit=$v kavrama=$k script_error=$e walkthru=$w"
