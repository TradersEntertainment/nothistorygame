#!/bin/bash
# asker.sh <ad> [--boya] [--koy] : asker_tablo.py satirindan kadro kisisi uretir (D:/oyun_gecici/donem1815/<ad>.glb) ve panosunu ceker (C:/oyun/kare/donem1815/<ad>_pano.jpg)
#   --boya: Blender adimini atla (yalniz renk/doku degisti)      GOR=on,yuz.. : pano gorunusleri   --koy: sonunda oyuna koyar (koy.py + ice_hemen.sh); panoya bakmadan kullanma
B="C:/Program Files/Blender Foundation/Blender 5.0/blender.exe"; P=C:/oyun/pisir/env/Scripts/python.exe; export PYTHONUTF8=1; D=C:/oyun/arac/donem1815; a=$1; cd $D
if [[ " $* " != *" --boya "* ]]; then "$P" $D/asker_on.py $a || exit 1; nice -n 8 "$B" --background --factory-startup -t 4 --python $D/asker_bl.py -- $a 2>&1 | grep -a "^NE\|Error\|line " | head -20; fi
"$P" $D/asker_boya.py $a || exit 1
bash $D/pano.sh C:/oyun/kare/donem1815/${a}_pano.jpg D:/oyun_gecici/donem1815/$a.glb ${GOR:-on,capraz,yan,arka,arkacapraz,ust,yuz,yuzyan} ${PX:-560}
[[ " $* " != *" --koy "* ]] || { "$P" $D/koy.py kisi $a && bash C:/oyun/arac/ice_hemen.sh; }
