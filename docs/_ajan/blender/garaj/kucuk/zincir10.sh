#!/bin/bash
cd /root/is/blender; T=garaj/tam.sh; P="v/bin/python garaj/isikla3.py"; rm -f /root/is/k0/isik6_bitti
( ORNEK=3 bash $T esya_sag 4096 > /root/is/k0/ag9a.log 2>&1 ) &
( ORNEK=3 bash $T esya_sol 4096 zemin 4096 > /root/is/k0/ag9b.log 2>&1 ) &
wait
( $P esya_sag 1024 16 > /root/is/k0/is6b.log 2>&1 ) &
( $P esya_sol,zemin 1024 16 > /root/is/k0/is6d.log 2>&1 ) &
wait; $P duvar_sag 512 28 > /root/is/k0/is6c.log 2>&1; echo ISIK6 BITTI > /root/is/k0/isik6_bitti
bash /root/is/k0/paketle6.sh; echo ZINCIR10 BITTI
