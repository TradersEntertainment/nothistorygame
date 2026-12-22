#!/bin/bash
# deneme.sh : bütün grupları küçük boyda pişirir (2 işçi) → hızlı oyun içi bakış. Tam boy: tam.sh
cd /root/is/blender; L=/root/is/k0/pis; mkdir -p $L; export ORNEK=1
p() { v/bin/python garaj/pisir3.py $1 $2 > $L/p_$1.log 2>&1; grep -hE "SIKLIK|NORMAL|BITTI|Error" $L/p_$1.log; }
( p esya_sag 2048; p duvar_on 2048; p duvar 1024; p panel 1024; p halka0 512; p halka1 512; p altcita 512 ) &
( p esya_sol 2048; p makine 2048; p zemin 2048; p duvar_sag 1024; p tavan 1024; p kepenk 1024; p afis 1024; p ic 512; p levha 512; p halka2 512; p kol 256 ) &
wait; echo HEPSI
