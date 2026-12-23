#!/bin/bash
# yer.sh [sn]: aynı anda en çok 2 oyun koşusu; yer açılana dek bekler
for i in $(seq 1 ${1:-100}); do n=$(ps -eo comm,args | awk '$1=="godot" && !/xvfb/' | wc -l); [ $n -lt 2 ] && exit 0; sleep 1; done; { echo YER_YOK; exit 1; }
