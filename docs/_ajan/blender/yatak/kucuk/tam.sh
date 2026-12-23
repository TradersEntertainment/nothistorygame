#!/bin/bash
# tam.sh <çıkış no> <G1> <G2> : dokular (iki kolda), ardından bütün ışık ve kareler
cd /root/is; G1="$2" G2="$3" ./doku.sh > doku.log 2>&1; exec ./tur.sh $1 - > tur.log 2>&1
