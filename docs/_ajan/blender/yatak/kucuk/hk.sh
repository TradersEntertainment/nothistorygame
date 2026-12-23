#!/bin/bash
# hk.sh <çıkış> <kareler> : yalnız betik (yatak_model.gd) denemesi; içe aktarma yok
S=/home/user/nothistorygame; P=/root/is/kucuk; cp $S/scripts/level/yatak_model.gd $S/scripts/level/mekan_model.gd $P/scripts/level/; cp $S/tests/_cevre/yatak_kare.gd $P/tests/_cevre/
mkdir -p $1; /root/is/kare.sh $1 $2 | grep -vE "get_width"; echo HK_BITTI
