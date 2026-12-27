#!/bin/bash
# resim.sh ad args... : iki yolun karelerini çizip kıyaslar
S=/tmp/claude-0/s/759067349743/scratchpad; cd /home/user/nothistorygame; ad=$1; shift; mkdir -p $S/res/$ad/e $S/res/$ad/y
k() { timeout ${SN:-900} xvfb-run -a -s "-screen 0 1280x720x24" $S/godot/godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/_hiz44/hiz.tscn -- "${@:2}" mod=kare dosya=$S/res/$ad/$1 > $S/res/$ad/$1.txt 2>&1; }
export GDERI_HIZ_KIT=$KIT  # iki yol da kitaplığı yükler: nesne kimlikleri aynı kalsın
GDERI_HIZ0=1 k e "$@"
k y "$@"
grep -c "HIZ yerel yol açık" $S/res/$ad/y.txt; grep -h "OpenGL\|SCRIPT ERROR" $S/res/$ad/*.txt | sort | uniq -c | cut -c1-150
python3 tests/_hiz44/kare_kiyas.py $S/res/$ad/e $S/res/$ad/y
