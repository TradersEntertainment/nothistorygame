#!/bin/bash
cd /root/is/blender
printf '%s\n' "mob renk,orm,yayin" "esya renk,yayin" "zemin renk" "oda yayin" | xargs -P 4 -I{} bash -c 'set -- {}; TUR=$2 v/bin/python pisir3.py buro ofis $1 4096 > buro/log/p3_$1.log 2>&1; grep -E "BITTI|Error" buro/log/p3_$1.log'
echo PIS3_BITTI
