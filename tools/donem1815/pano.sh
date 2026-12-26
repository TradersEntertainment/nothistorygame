#!/bin/bash
# pano.sh <cikti.jpg> <a.glb,b.glb> [gorunusler] [px] [poz] : pano.py'yi dusuk oncelikle kosar, kareleri tek resimde birlestirir (satir = model, sutun = gorunus)
B="C:/Program Files/Blender Foundation/Blender 5.0/blender.exe"; P=C:/oyun/pisir/env/Scripts/python.exe; export PYTHONUTF8=1
nice -n 8 "$B" --background --factory-startup -t 4 --python C:/oyun/arac/donem1815/pano.py -- "$@" 2>&1 | grep -a "Error\|line \|error" | head -20
"$P" - "$1" <<'P'
import sys,os,shutil; from PIL import Image
c=sys.argv[1]; L=open(c+'.liste').read().split('\n'); n=int(L[0]); F=L[1:]; I=[Image.open(f).convert('RGB') for f in F]; w,h=I[0].size
T=Image.new('RGB',(w*n,h*((len(F)+n-1)//n)))
for k,i in enumerate(I): T.paste(i,(w*(k%n),h*(k//n)))
T.save(c,quality=90); os.remove(c+'.liste')
for f in F: os.remove(f)
os.rmdir(os.path.dirname(F[0])); print(c,T.size)
P
