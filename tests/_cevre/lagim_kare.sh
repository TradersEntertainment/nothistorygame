#!/bin/bash
# lagim_kare.sh <çıktı dizini> [yalniz=...] [ek=1]   (GODOT: Godot 4.4.1 yolu)
cd "$(dirname "$0")/../.."
G=${GODOT:-godot}
o=$1; shift
mkdir -p "$o"
timeout ${SURE:-600} xvfb-run -a -s "-screen 0 1600x900x24" "$G" --path . --rendering-driver opengl3 --resolution 1600x900 tests/_cevre/lagim_kare.tscn -- out="$o" "$@" > "$o/kayit.txt" 2>&1
grep -E "KARE|SCRIPT ERROR|SHADER ERROR|ERROR: .*lagim" "$o/kayit.txt" | head -40
