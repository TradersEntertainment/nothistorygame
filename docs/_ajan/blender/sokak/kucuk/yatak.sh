#!/bin/bash
until grep -q "DAL BITTI" /root/is/w/dal.log; do sleep 3; done
exec > /root/is/w/yatak.log 2>&1; mkdir -p /root/is/w/yatak; cd /root/is/kucuk_dal
SAHNE=res://tests/_cevre/yatak_kare.tscn SURE=900 bash /root/is/arac/kare_dal.sh /root/is/w/yatak 3,8,9; echo "YATAK BITTI $(date -u +%H:%M)"
