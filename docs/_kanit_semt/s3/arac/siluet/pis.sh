#!/bin/bash
# Pişirme: pis.sh sur 23980 | pis.sh eski 15900. Çalışma klasörü gor.py IS; bir kez: dok.tscn (out=IS), dok_genis.gd (IS), raster.c derle (gcc satırı dosyada)
S=/tmp/claude-0/s/883452612122/scratchpad; cd /home/user/nothistorygame/docs/_kanit_semt/s3/arac/siluet; P="$S/v/bin/python -B"
if [ "$1" = sur ]; then $P sur_kesim.py && $P sec.py "$2"; else $P eski_kesim.py "$2"; fi || exit 1
cd /home/user/nothistorygame && XDG_DATA_HOME=$S/veri_siluet timeout 200 $S/godot/godot --headless --path . -s docs/_kanit_semt/s3/arac/siluet/yaz.gd -- "$1" $S/siluet 2>&1 | grep -a "YAZ\|ERROR\|at:" | head
