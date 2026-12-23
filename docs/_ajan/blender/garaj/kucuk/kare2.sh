#!/bin/bash
# kare2.sh <çıkış dizini> [kamera,kamera] : resmî kareler (floresan sabit). SONUK=1, DISARI=1, KISISIZ=1 geçer.
# Sabit 60 kare/sn + çizimsiz ısınma (ISIN kare): kişinin duruşu oyundaki gibi oturur. Yazılımsal GL'de tek kare saniyeler sürüyor,
# animasyon bir karede saniyelerce atlayıp ara duruşta (ayaklar çapraz) yakalanıyordu.
export CEVRE3D=1 ISIN=${ISIN:-710}; Y=${2:-oyuncu,hikmet,sol,sag,panel,kapi}
cd /root/is/kucukg; YALNIZ=$Y timeout ${SURE:-900} xvfb-run -a -s "-screen 0 1600x900x24" /root/is/gd2/godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 --fixed-fps 60 res://tests/_cevre/garaj_kare2.tscn -- out=$1 2>&1 | grep -aE "^KARE|SCRIPT ERROR|Parse Error|SHADER ERROR|ERROR|yok:|at:" | head -${SATIR:-30}
