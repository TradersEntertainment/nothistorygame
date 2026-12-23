#!/bin/bash
# sira.sh <bekle_pid|0> <satır...>: "proj|etiket|bolum|kim|an|sure|yan"
cd /root/is/w43; B=$1; shift
while [ $B != 0 ] && kill -0 $B 2>/dev/null; do sleep 3; done
for s in "$@"; do IFS='|' read p e b k a t y <<< "$s"; mkdir -p dizi/$e; ( [ -n "$y" ] && export DIZI_YAN=$y; DIZI_AN=$a ./dizi43.sh $p $e $b "$k" $t ); done
