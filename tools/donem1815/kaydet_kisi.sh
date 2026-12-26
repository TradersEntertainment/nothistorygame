#!/bin/bash
# kaydet_kisi.sh "ileti" <ad,ad2..> : oyuna konmus kisileri git'e kaydeder; ortak uc dosyadan yalniz bu adlarin satirlari girer (kismi.py), durus satirlari da oyle
I="$1"; A=$2; K=assets/models/g/kadro; P=C:/oyun/pisir/env/Scripts/python.exe; export PYTHONUTF8=1
S=$("$P" C:/oyun/arac/donem1815/kismi.py $A) || exit 1; for a in ${A//,/ }; do for f in $K/$a.glb $K/$a.glb.import $K/${a}_Color.jpg $K/${a}_Color.jpg.import $K/kumas/$a.json; do S="$S C:/oyun/f2r/$f=$f"; done; done
bash C:/oyun/arac/kaydet_kismi.sh "$I" $S
