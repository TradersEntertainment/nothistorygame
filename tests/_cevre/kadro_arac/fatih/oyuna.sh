# oyuna.sh : yeni.glb'yi (gercek agziyla) oyuna koyar, goz ve yuz verisini yeniler, ice aktarir
bash D:/oyun_gecici/FATIH/ag.sh || exit 1
cd /c/oyun/ot; export PYTHONUTF8=1 YUZ_KADRO=C:/oyun/f2r/assets/models/g/kadro; P=C:/oyun/pisir/env/Scripts/python.exe; K=C:/oyun/kare/gece28/FATIH
$P D:/oyun_gecici/FATIH/koy.py --yaz && $P tools/yuz/veri.py && $P tools/yuz/goz_kapak.py yaz $K/z_kapak fatih && $P tools/yuz/goz_bak.py yaz $K/z_bak fatih && bash C:/oyun/arac/ice_hemen.sh
