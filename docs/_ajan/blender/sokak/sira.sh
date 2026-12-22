#!/bin/bash
# sira.sh : kuyruktaki doku işlerini (kuyruk.txt: "<grup> <boy>") bitene dek sırayla yapar
cd /root/is/blender/sokak; while read -r g b; do [ -z "$g" ] && continue; /root/is/v/bin/python doku.py $g $b 2>&1 | grep --line-buffered "NORMAL\|BITTI\|rror\|line" >> doku.log; done < ${1:-kuyruk.txt}; echo "KUYRUK BITTI $1" >> doku.log
