#!/bin/bash
# tur6.sh <çıkış> : kişisiz yedi kare (puan için) + kişili oyuncu/hikmet (yalnız kendi denetimim)
K=/home/user/nothistorygame/docs/_ajan/blender/garaj/kucuk/kare2.sh; O=$1; mkdir -p $O
( KISISIZ=1 ISIN=60 SURE=1500 bash $K $O oyuncu,hikmet,sol,sag,panel,kapi > $O/a.log 2>&1 ) &
( DISARI=1 KISISIZ=1 ISIN=60 SURE=1500 bash $K $O/acik kapi > $O/b.log 2>&1; SURE=1500 bash $K $O/kisili oyuncu,hikmet > $O/h.log 2>&1 ) &
wait; cd $O; for f in *_bos.jpg; do mv $f ${f%_bos.jpg}.jpg; done; mv kapi.jpg kapi_kapali.jpg; mv acik/kapi*.jpg kapi.jpg; echo TUR_BITTI >> $O/a.log
grep -l "Failed loading" $O/*.log | sed "s/^/YUKLENMEYEN KAYNAK: /" | tee -a $O/a.log
