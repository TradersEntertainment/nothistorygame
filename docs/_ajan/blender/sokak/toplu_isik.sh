#!/bin/bash
# toplu_isik.sh <spp> <boy çarpanı> [süzgeç] : bütün yerlerin ışığını iki süreçte (ikişer iş parçacığı) pişirir; isik.log
cd /root/is/blender/sokak; L=$(/root/is/v/bin/python -c "
import sys; sys.path[0:0]=['/root/is/blender/sokak']
import yerlesim2 as Y, re
l=[y['isik'] for y in Y.Y if y['isik'] and re.search(sys.argv[1],y['isik'])]; l.sort(key=lambda a: -([y for y in Y.Y if y['isik']==a][0]['ad'][:4] in ('bina','ceph'))); print(','.join(l[0::2])); print(','.join(l[1::2]))" "${3:-.}")
i=0; for g in $L; do (IPLIK=2 /root/is/v/bin/python pisir_isik.py $g $1 $2 2>&1 | grep --line-buffered "^ISIK\|rror\|HATA\|line" >> isik.log) & done; wait; echo "TOPLU ISIK BITTI $*" >> isik.log
