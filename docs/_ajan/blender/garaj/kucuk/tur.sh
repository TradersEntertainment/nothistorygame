#!/bin/bash
# tur4.sh <çıkış> : bütün resmî kareler; iki koşu yan yana
K=/home/user/nothistorygame/docs/_ajan/blender/garaj/kucuk/kare2.sh; O=$1; mkdir -p $O
( SURE=1500 bash $K $O hikmet > $O/h.log 2>&1; SURE=1500 bash $K $O oyuncu,sol,sag,panel,kapi > $O/a.log 2>&1; [ -f $O/kapi.jpg ] && cp $O/kapi.jpg $O/kapi_kapali.jpg ) &
( DISARI=1 SURE=1500 bash $K $O/acik kapi > $O/b.log 2>&1; [ -n "$SONUKSUZ" ] || SONUK=1 SURE=1500 bash $K $O/sonuk oyuncu,hikmet,sol,sag,panel,kapi > $O/c.log 2>&1 ) &
wait; mv $O/acik/kapi*.jpg $O/kapi.jpg; echo TUR_BITTI >> $O/a.log
