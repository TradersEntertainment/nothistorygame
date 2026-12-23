"""juri.py <tur> <kare dizini…>: iki eleştirmen için karışık adlı klasör ve gizli anahtar"""
import sys,random,json,glob,os
from PIL import Image
t=sys.argv[1]; S=os.environ["S"]; K=["giris","tunel","yuz","karsi","masa","osmanli","sorgu"]
src={}
for d in sys.argv[2:]:
    for k in K:
        if os.path.exists(f"{d}/{k}.png"): src[k]=f"{d}/{k}.png"
for i in range(1,6): src[f"c{i}"]=f"/home/user/nothistorygame/docs/_kanit_f3/girdi/capa/c{i}.jpg"
for e in "ab":
    r=random.Random(f"{t}{e}"); o=f"{S}/juri/{t}_{e}"; os.makedirs(o,exist_ok=True); l=list(src); r.shuffle(l); ad={}
    for i,k in enumerate(l): n=f"g{i+1:02d}"; ad[n]=k; Image.open(src[k]).convert("RGB").save(f"{o}/{n}.jpg",quality=93)
    json.dump(ad,open(f"{S}/juri/{t}_{e}.json","w")); print(o,len(l))
