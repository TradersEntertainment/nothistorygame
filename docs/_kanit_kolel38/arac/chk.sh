#!/bin/bash
# chk.sh <proj> betik...: ayrıştırma
cd /root/is/p/$1; shift; for f in "$@"; do timeout 60 /root/is/godot/godot --headless --path . --check-only --script res://scripts/$f.gd 2>&1 | grep -A2 "Parse Error" | head -4; done; echo BAKILDI
