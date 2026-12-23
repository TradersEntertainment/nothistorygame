#!/bin/bash
# kuyruk.sh [bekle_pid bekle_küme] : $S/kuyruk dosyasındaki satırları (küme boy spp) sırayla pişirir, paketler; dosya sonradan düzenlenebilir
S=${S:-/tmp/f1}; cd /root/is/blender/toplar
if [ -n "$1" ]; then tail --pid=$1 -f /dev/null; python3 ord_paket.py $2 >> $S/pis_$2.log 2>&1; echo "$2 $(date -u +%H:%M) $(tail -1 $S/pis_$2.log | cut -c1-120)"; fi
while [ -s $S/kuyruk ]; do
  read -r k b s < $S/kuyruk; sed -i 1d $S/kuyruk; t=$(date +%s); echo "BASLA $k $(date -u +%H:%M)"
  timeout 3400 python3 pisir.py $k $b $s > $S/pis_$k.log 2>&1; c=$?; python3 ord_paket.py $k >> $S/pis_$k.log 2>&1; echo "$k cikis=$c $(( $(date +%s)-t ))sn $(tail -1 $S/pis_$k.log | cut -c1-120)"
done
echo KUYRUK_BITTI
