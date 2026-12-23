#!/bin/bash
exec > /root/is/w/dal.log 2>&1; cd /root/is/kucuk_dal; timeout 1500 /root/is/gd/godot --headless --import > /root/is/import_dal.log 2>&1; echo "ICE $(date -u +%H:%M)"
mkdir -p /root/is/w/dal; SURE=900 bash /root/is/arac/kare_dal.sh /root/is/w/dal sokak,ac_a,cadde; echo "DAL BITTI $(date -u +%H:%M)"
