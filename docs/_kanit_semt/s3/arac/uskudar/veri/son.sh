#!/bin/bash
S=/tmp/claude-0/s/883452612122/scratchpad; cd /home/user/nothistorygame
GODOT=$S/godot/godot SURE=5000 docs/_kanit_semt/s3/arac/kos.sh kamera=docs/_kanit_semt/s3/arac/uskudar/kamera.json out=$S/uskudar/$1 ozel=uskudar,kiz_kulesi isik=$2 kare=$3 sec=uskudar,kiz_kulesi ustune=1 en=${4:-1920} > $S/uskudar/$1_$2.txt 2>&1
