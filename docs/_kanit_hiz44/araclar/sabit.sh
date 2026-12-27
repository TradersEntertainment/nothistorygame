#!/bin/bash
# sabit.sh kok : betik sabitlerini dök
S=/tmp/claude-0/s/759067349743/scratchpad; cd ${1:-/home/user/nothistorygame}
timeout 115 $S/godot/godot --headless --path . --script res://tools/hiz/sabit_dok.gd -- cikti=$S/sabit.json $(git ls-files 'scripts/*.gd' | sed 's#^#res://#') > $S/sabit.txt 2>&1; ls -la $S/sabit.json; grep -c "SCRIPT ERROR" $S/sabit.txt
