#!/bin/bash
# tur.sh <klasör> <grup no…>: ekranlı kareler, grup grup (kilit aralarda bırakılır)
S=/tmp/claude-0/s/977169568003/scratchpad; T=$1; shift
G[0]=hipodrom_g1,hipodrom_g2,hipodrom_t60,buyuk_saray_g1,buyuk_saray_g2,buyuk_saray_t60
G[1]=mese_carsisi_g1,mese_carsisi_g2,mese_carsisi_t60,konstantin_g1,konstantin_g2,konstantin_t60
G[2]=tauri_g1,tauri_g2,tauri_t60,philadelphion_g1,philadelphion_g2,philadelphion_t60
G[3]=mese_orta_g1,mese_orta_g2,mese_orta_t60,amastrianon_g1,amastrianon_g2,amastrianon_t60
mkdir -p $S/kare/is_d/$T
for g in "$@"; do SURE=420 $S/k.sh is_d is_d_${T}_$g 960x540 kamera=$S/is_d_kam.json out=$S/kare/is_d/$T --semt=hepsi --semt-arsa=1 sec=${G[$g]} $EK; done
