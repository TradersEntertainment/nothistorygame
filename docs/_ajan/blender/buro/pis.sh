#!/bin/bash
# pis.sh <grup:boy> ... : 4'lü paralel pişirme
cd /root/is/blender; printf "%s\n" "$@" | xargs -P 4 -I{} sh -c 'g=$(echo {}|cut -d: -f1); b=$(echo {}|cut -d: -f2); v/bin/python pisir3.py buro ofis $g $b > buro/log/p_$g.log 2>&1; grep -E "AYIK|NORMAL|^UV|BITTI|Error" buro/log/p_$g.log'
