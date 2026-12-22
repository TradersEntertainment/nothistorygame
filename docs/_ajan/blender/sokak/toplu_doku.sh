#!/bin/bash
# toplu_doku.sh <boy> <grup...> : dokuları sırayla pişirir (arka planda)
cd /root/is/blender/sokak; b=$1; shift; for g in "$@"; do /root/is/v/bin/python doku.py $g $b 2>&1 | grep --line-buffered "NORMAL\|UV \|BITTI\|rror\|line" >> doku.log; done; echo "TOPLU BITTI $*" >> doku.log
