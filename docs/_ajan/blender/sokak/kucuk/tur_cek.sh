#!/bin/bash
# tur_cek.sh <çıkış> : puanlı kareler; yolcu her karede kendi yerinde donuk
export SYHIZ=0 SURE=900; mkdir -p $1
cp /home/user/nothistorygame/scripts/level/sokak_model.gd /root/is/kucuk_g/scripts/level/
(SYOLCU=23.503 bash /root/is/arac/kare_g.sh $1 sokak; SYOLCU=31.828 bash /root/is/arac/kare_g.sh $1 cadde) & (SYOLCU=33.49 bash /root/is/arac/kare_g.sh $1 ${2:-ac_a,karsi}) & wait; echo "CEK BITTI $(date -u +%H:%M)"
