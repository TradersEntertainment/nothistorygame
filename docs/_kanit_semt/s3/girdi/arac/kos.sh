#!/bin/bash
export XDG_DATA_HOME=/root/is/w23/semt/arac/veri
exec flock /root/is/w23/duru/k4 choom -n 1000 -- nice -n 5 timeout 7000 xvfb-run -a -s '-screen 0 960x540x24' /root/is/godot/godot --path /home/user/nothistorygame --rendering-driver opengl3 --audio-driver Dummy --resolution 960x540 /root/is/w23/semt/arac/semt_kare.tscn -- liste=${LISTE:-/root/is/w23/semt/arac/liste.txt} out=${CIKTI:-/root/is/w23/semt/kare} "$@"
