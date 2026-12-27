# Fatih (21 yasinda, 1453) modelinin tarifi. tum.sh N : 1 = atlastan basla, 2 = bicimden, 3 = yalniz boya; ardindan oyuna.sh oyuna koyar.
# Calisma yeri D:/oyun_gecici/FATIH; asil model (boyanmamis) D:/oyun_gecici/yedek_gece28/FATIH/kadro_fatih.glb, silinmisse git show 70dfc5dfc:assets/models/g/kadro/fatih.glb
P=C:/oyun/pisir/env/Scripts/python.exe; Y=/d/oyun_gecici/FATIH; A=/c/oyun/ot/tests/_cevre/kadro_arac; mkdir -p $Y; [ "$(pwd -P)" = $Y ] || cp $A/fatih/*.py $A/fatih/*.sh $A/desen.py $Y/; cd $Y; export PYTHONUTF8=1; set -e
if [ "$1" = 1 ]; then rm -f harita1.npz; $P adim1.py 2>&1 | grep -v Deprec; fi
if [ "$1" -le 2 ]; then $P adim2.py; fi
if [ "$1" -le 3 ]; then $P govde.py; fi
$P fyuz.py; $P bak.py
for k in yuz boy; do $P ciz.py yeni.glb C:/oyun/kare/gece28/FATIH/z_bl_$k.jpg - $k 2>&1 | grep -i "error" || true; done
