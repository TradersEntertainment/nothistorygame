#!/bin/bash
# kapi.sh <etiket> <satır...>: "bolum|kim|an|sure" sıra ile
cd /root/is/w43; ET=$1; shift
for s in "$@"; do IFS='|' read b k a t <<< "$s"; DIZI_AN=$a ./dizi43.sh a $ET $b "$k" $t; done
