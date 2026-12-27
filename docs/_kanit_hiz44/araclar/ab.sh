#!/bin/bash
# ab.sh kit1 kit2 "senaryolar" [kare] : iki kitaplık aynı anda, iki tur (yer değiştirerek); işlemci ms/kişi
S=/tmp/claude-0/s/759067349743/scratchpad; cd ${KOKU:-/home/user/nothistorygame}; G=$S/godot/godot
k() { GDERI_HIZ_KIT=$1 timeout 100 $G --headless --fixed-fps 60 --path . res://tests/_hiz44/hiz.tscn -- sen=$2 n=16 kare=${3:-300} 2>/dev/null | grep "HIZ44 islemci" | sed 's/.*kisi_basi=\([0-9.]*\).*/\1/'; }
for sen in $3; do for t in 1 2; do k $1 $sen $4 > $S/ab_1.txt & k $2 $sen $4 > $S/ab_2.txt; wait; echo "$sen tur$t: $(cat $S/ab_1.txt) → $(cat $S/ab_2.txt)"; done; done
