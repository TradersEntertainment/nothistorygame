#!/bin/bash
# yt.sh <proj> <etiket> <env> <kip> <model>
cd /root/is; env $3 ./s43.sh /root/is/$1 yt_$2 kip=$4 modeller=H:hikmet,nihat2,asker_yeniceri,biz_kadin2 aci=90 yumusak=8 yt=$5
echo "== $2 $5 $(grep -a YT43 log/s43_yt_$2.txt | tail -1 | cut -d' ' -f3-)"
