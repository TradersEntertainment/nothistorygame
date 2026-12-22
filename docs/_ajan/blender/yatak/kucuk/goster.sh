#!/bin/bash
# goster.sh <çıkış> <kareler> : yalnız betik/ışık denemesi (paketleme yok, içe aktarma var)
S=/home/user/nothistorygame; P=/root/is/kucuk; cp $S/scripts/level/yatak_model.gd $P/scripts/level/; cp $S/tests/_cevre/yatak_kare.gd $P/tests/_cevre/
cd $P && /root/is/gd/godot --headless --import > /root/is/import.log 2>&1; grep -E "SCRIPT ERROR|Parse Error" /root/is/import.log | head -5
mkdir -p $1; /root/is/kare.sh $1 $2 | grep -E "KARE|SCRIPT"; echo GOSTER_BITTI
