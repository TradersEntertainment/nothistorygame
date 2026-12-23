#!/bin/bash
# pisir.sh kiyi|sehir : pişmiş sahneyi yeniler (yalnız ev, ağaç, servi, duman, kıyı ağı değişince; gölgelendirici değişikliği istemez)
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"; L=$(mktemp)
HALIC_PISIR=$1 timeout 280 xvfb-run -a -s "-screen 0 800x600x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 320x180 -- --chapter=18b > $L 2>&1 & P=$!
for i in $(seq 60); do grep -q "pisti" $L && break; sleep 4; done
grep "pisti\|SCRIPT ERROR\|SHADER ERROR" -A2 $L | head -8; sleep 1; kill $P
