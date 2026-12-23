#!/bin/bash
# yukbak.sh <ad>: beş yük, iki açı → st/<ad>.jpg
S=/tmp/claude-0/s/752809200498/scratchpad
SURE=100 bash $S/arac/st.sh jest $1 "biz_mizrakci+basket+${HZ:-0},biz_erkek+earth+${HZ:-0},biz_kesis+sack+${HZ:-0},biz_erkek+barrel+${HZ:-0},hamal+plank+${HZ:-0}" aci=${ACI:-30,-75} n=1 bekle=60 uzak=${UZ:-2.0} bak=1.1 ol=1 > $S/st/$1.txt
grep "STOLC kare=0\|SCRIPT\|Parse" $S/st/$1.txt
/root/is/venv/bin/python -I - $1 ${ACI:-30,-75} <<'P'
import sys
from PIL import Image
S='/tmp/claude-0/s/752809200498/scratchpad/st/'; ad=sys.argv[1]; A=sys.argv[2].split(',')
K=['biz_mizrakci_basket','biz_erkek_earth','biz_kesis_sack','biz_erkek_barrel','hamal_plank']
c=Image.new('RGB',(5*380,len(A)*380))
for i,k in enumerate(K):
    for r,a in enumerate(A): c.paste(Image.open(f'{S}{ad}_{k}_{a}.jpg').crop((0,0,480,480)).resize((380,380)),(i*380,r*380))
c.save(S+ad+'.jpg',quality=88)
P
