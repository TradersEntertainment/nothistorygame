#!/bin/bash
# uret.sh <ham dizin> [parça…]: parçaları 4 kolda üretir, .res'e paketler (ORNEK: Cycles örneği)
cd "$(dirname "$0")"; h=$1; shift; l=("$@"); [ ${#l[@]} -eq 0 ] && l=($(python3 -c "
import kit,sys; sys.modules['kit']=kit
import yerler; print(*kit.PARCA)" 2>/dev/null))
for j in 0 1 2 3; do s=(); for ((i=j;i<${#l[@]};i+=4)); do s+=("${l[i]}"); done; [ ${#s[@]} -gt 0 ] && python3 kit.py "$h" "${s[@]}" 2>&1 | grep -E "köşe|Error|error|line" & done; wait
${GODOT:-godot} --headless --path ../../../.. -s docs/_ajan/blender/lagim/paketle.gd -- "$h" res://assets/models/g/lagim3 "${l[@]}" 2>&1 | grep -E "lod|ERROR"
