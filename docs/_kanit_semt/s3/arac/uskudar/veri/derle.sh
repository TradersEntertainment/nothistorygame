#!/bin/bash
# sözdizimi denetimi: başsız, sahnesiz
cd /home/user/nothistorygame; for f in "$@"; do timeout 100 /tmp/claude-0/s/883452612122/scratchpad/godot/godot --headless --path . --check-only --script "$f" 2>&1 | grep -E "ERROR|at:" | head -8; done; echo derleme bitti
