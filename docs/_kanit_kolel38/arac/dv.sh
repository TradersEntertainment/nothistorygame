#!/bin/bash
# dv.sh <ad> <is> : davulcu stüdyosu, 4 an × 4 açı
S=/tmp/claude-0/s/752809200498/scratchpad
SURE=150 bash $S/arac/st.sh kolel $1 "$2" davul_t=${T:-0,1.25,0.5,1.75} n=4 aci=25,-60,60,-110 bil=1 ol=1 bekle=40 > $S/$1.txt 2>&1
cd $S/st; /root/is/venv/bin/python - $1 <<'P'
import sys,glob,re
from PIL import Image
ad=sys.argv[1]
ks=sorted({re.match(rf'(.*)_-?\d+\.jpg',f).group(1) for f in glob.glob(ad+'_*_*.jpg')})
for k in ks:
    ims=[Image.open(f'{k}_{a}.jpg') for a in ('25','-60','60','-110')]
    W=max(i.width for i in ims); H=sum(i.height for i in ims)
    o=Image.new('RGB',(W,H)); y=0
    for i in ims: o.paste(i,(0,y)); y+=i.height
    o.thumbnail((1600,1600)); o.save(k+'_T.jpg',quality=88); print(k+'_T.jpg')
P
echo BITTI
