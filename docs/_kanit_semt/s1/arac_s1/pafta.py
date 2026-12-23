#!/usr/bin/env python3
"""pafta.py <çıktı> <genişlik> <sütun> <kareler…>: göz için pafta (ad yazılı)"""
import sys
from PIL import Image, ImageDraw
c,w,k=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); L=sys.argv[4:]
ims=[]
for f in L:
    a=Image.open(f).convert('RGB'); a=a.resize((w,int(a.height*w/a.width))); ImageDraw.Draw(a).text((6,4),f.split('/')[-2]+'/'+f.split('/')[-1][:-4],fill=(255,255,0),stroke_width=2,stroke_fill=(0,0,0)); ims.append(a)
h=max(a.height for a in ims); r=(len(ims)+k-1)//k; p=Image.new('RGB',(k*w+(k-1)*4,r*h+(r-1)*4))
for i,a in enumerate(ims): p.paste(a,((i%k)*(w+4),(i//k)*(h+4)))
p.save(c,quality=90)
