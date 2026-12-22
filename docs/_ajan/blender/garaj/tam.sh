#!/bin/bash
# tam.sh [grup boy …] : tam boy pişirme (2 işçi, ORNEK=3). Günlük /root/is/k0/pis/t_<grup>.log. Işık ayrı: isikla3.py
cd /root/is/blender; L=/root/is/k0/pis; mkdir -p $L; export ORNEK=${ORNEK:-3}
p() { v/bin/python garaj/pisir3.py $1 $2 > $L/t_$1.log 2>&1; grep -hE "SIKLIK|NORMAL|BITTI|Error" $L/t_$1.log; }
if [ $# -gt 0 ]; then while [ $# -gt 0 ]; do p $1 $2; shift 2; done; echo HEPSI; exit; fi
( p esya_sag 4096; p duvar_on 4096; p panel 2048; ORNEK=12 p halka0 1024; ORNEK=12 p halka1 1024; p altcita 1024; p ayna 1024; p duvar_sag 2048 ) &
( p esya_sol 4096; p makine 4096; p zemin 4096; p kepenk 2048; ORNEK=12 p halka2 1024; p duvar 4096; p tavan 2048; p afis 2048; p ic 1024; p levha 1024; p kol 512 ) &
wait; echo HEPSI
