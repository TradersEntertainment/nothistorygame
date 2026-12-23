#!/bin/bash
# tur6b.sh : televizyon ekranı, bakkal üstü oda, eczane haçı; ışıkları ve zemin
cd /root/is/blender/sokak; echo "T6B $(date -u +%H:%M)" >> tam.log
(IPLIK=2 bash toplu_doku.sh 2048 bina5) & (IPLIK=2 bash toplu_doku.sh 2048 bina1 bina3) & wait
echo "T6B DOKU $(date -u +%H:%M)" >> tam.log
