#!/bin/bash
# on.sh <spp> <en> <kam> <kam> ... : her kamera ayrı süreç, 2'li
cd /root/is/blender; S=$1; E=$2; shift 2
printf "%s\n" "$@" | xargs -P 2 -I{} sh -c "timeout 280 v/bin/python buro/bak2.py $S $E {} 2>&1 | grep -E 'KURUL|KARE|Error|line [0-9]'"
