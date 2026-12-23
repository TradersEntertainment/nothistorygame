cd /home/user/nothistorygame; S=/tmp/claude-0/s/545219986531/scratchpad
timeout 110 $S/godot/godot --headless --path . -s $S/y4/dok.gd -- "$@" > $S/y4/dok.log 2>&1; grep "S2\|rror.*kiyi\|SCRIPT ERROR: [^C]\|s2_kiyi.gd:[1-9]" $S/y4/dok.log | head -20
