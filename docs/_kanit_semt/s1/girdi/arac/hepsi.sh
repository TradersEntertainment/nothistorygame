#!/bin/bash
# OOM ile olurse kaldigi yerden (var olan kareler atlanir), en cok 4 deneme; 3 GB'tan az bos bellekte baslamaz
cd /root/is/w23/semt/arac
for i in a b c d; do
  ./kos.sh "$@" > log_$i.txt 2>&1
  grep -q "SEMT BITTI" log_$i.txt && break
  sleep 60
done
