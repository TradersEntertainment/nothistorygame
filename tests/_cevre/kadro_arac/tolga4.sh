#!/bin/bash
# tolga4.sh : yeni Tolga basini dort govdeye takar ve panosunu ceker. Ayarlar burada (kalici kayit).
P=C:/oyun/pisir/env/Scripts/python.exe; export PYTHONUTF8=1 KADRO=C:/oyun/kadro_yeni/yeni27/yuzk/; C=C:/oyun/kadro_yeni/yeni27/cik; mkdir -p $C
B="${ORTAK:-buyut=.90 gobek=.32}"; F="${FES:-fes=1}"
for t in "tolga2 $F" "tolga_fessiz yen=44" "tolga_kaftan $F" "tolga_pijama"; do set -- $t; ad=$1; shift; ( $P C:/oyun/arac/kadro/bas_degis.py $ad tolga_yeni $C/$ad.glb $B "$@" 2>&1 | grep -a "teni\|<-\|Error\|line " | cut -c1-200 ) & done; wait
YUZ=$YUZ bash C:/oyun/arac/kadro/yeni_pano.sh $C/../dort.jpg $C/tolga2.glb:90 $C/tolga_fessiz.glb:90 $C/tolga_kaftan.glb:90 $C/tolga_pijama.glb:90
