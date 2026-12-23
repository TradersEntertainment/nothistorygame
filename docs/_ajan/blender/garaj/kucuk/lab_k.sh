#!/bin/bash
# k.sh '<json gövdesi>' [bekleme sn] : komutu verir, bitmesini bekler
n=$(date +%s%N | cut -c4-15); echo "{\"no\":$n,$1}" > /root/is/lab/k.tmp; mv /root/is/lab/k.tmp /root/is/lab/komut.json
for i in $(seq 1 $(( ${2:-100}*2 ))); do grep -q "LAB BITTI $n" /root/is/lab/lab.log && break; sleep 0.5; done; grep -aE "LAB KARE|ERROR|error" /root/is/lab/lab.log | tail -${3:-3} | cut -c1-200
