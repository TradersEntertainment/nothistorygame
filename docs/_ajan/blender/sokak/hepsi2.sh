#!/bin/bash
# hepsi2.sh <spp> <boy çarpanı> <yansıma eni> <yansıma spp> : bütün ışık + zemin + yansıma (arka planda)
cd /root/is/blender/sokak; ./toplu_isik.sh $1 $2 '^(?!zemin)'; /root/is/v/bin/python pisir_isik.py zemin $(($1*2)) $2 2>&1 | grep "^ISIK\|rror" >> isik.log; /root/is/v/bin/python yansi2.py $3 $4 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo HEPSI2 BITTI >> isik.log
