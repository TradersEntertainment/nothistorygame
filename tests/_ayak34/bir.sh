#!/usr/bin/env bash
# Tek bölüm (tara.sh çağırır): bir.sh <bölüm> ; GODOT, OUT ortamdan
c="$1"
if [ "$c" = "1" ]; then a="--autotest"; else a="--chapter=$c --autotest"; fi
timeout 300 "$GODOT" --headless --max-fps 20 --path . -- $a ${EKARG:-} > "$OUT/$c.log" 2>&1
echo "$c $(grep -c 'ayak_kayma\|ayak_havada\|ayak_gomuk' "$OUT/$c.log") $(grep -o 'AUTOTEST [A-Z]*' "$OUT/$c.log" | head -1)"
