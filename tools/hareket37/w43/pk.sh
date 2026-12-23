#!/bin/bash
# pk.sh <ad>: g_deri derleniyor mu
cd /root/is/w43/$1; timeout 100 /root/is/godot/godot --headless --path . --check-only --script res://scripts/npc/g_deri.gd 2>&1 | grep -A1 "SCRIPT ERROR" | head
