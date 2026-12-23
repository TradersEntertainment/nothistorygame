#!/bin/bash
# canli.sh : açık kalan deneme sahnesini başlatır (günlük /root/is/canli/log)
mkdir -p /root/is/canli; rm -f /root/is/canli/komut.json; cp /home/user/nothistorygame/docs/_ajan/blender/sokak/kucuk/canli.* /root/is/kucuk_g/tests/_cevre/; cp /home/user/nothistorygame/scripts/level/sokak_model.gd /root/is/kucuk_g/scripts/level/
cd /root/is/kucuk_g && CEVRE3D=1 DISARI=1 exec xvfb-run -a -s "-screen 0 1600x900x24" /root/is/gd/godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 res://tests/_cevre/canli.tscn > /root/is/canli/log 2>&1
