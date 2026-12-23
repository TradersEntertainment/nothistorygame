#!/bin/bash
# bak.sh <çıktı.png> <parça> <kamera> <hedef> [ışık] [ek parça@yer…]
cd "$(dirname "$0")/../../../.."; timeout 60 xvfb-run -a -s "-screen 0 1200x800x24" ${GODOT:-godot} --path . --rendering-driver opengl3 --resolution 1200x800 -s docs/_ajan/blender/lagim/bak.gd -- "$@" 2>&1 | grep -E "SCRIPT|SHADER|Parse" | head
