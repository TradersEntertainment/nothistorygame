#!/bin/bash
# hizlar.sh <proj> <model,..> <hız..>: yürüyüş ölçümü özeti
P=$1; M=$2; shift 2; cd /root/is/w43
for h in "$@"; do echo "== $h"; ./olc.sh $P yuru $M hiz=$h n=60 | sed -E 's/(walk|run)=[0-9.]+s[^ ]*//g; s/ kare=.*uyluk/ uyluk/;s/gomuk=[^ ]*//;s/ vy=.*klip/ klip/' | cut -c1-190; done
