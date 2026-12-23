# kor.py <tur> <kare dizini> <kareler,> [önceki kare dizini kareler,] → $S/e/<tur>_<a|b>/NN.jpg, anahtar $S/e/<tur>_<a|b>.json
import sys, random, os, json, shutil
S=os.environ.get("S","/tmp/f1"); t,d,k=sys.argv[1:4]; ek=sys.argv[4:6]
C="/home/user/nothistorygame/docs/_kanit_f1/girdi/capa/"
for e in "ab":
    L=[("yeni:"+q,f"{d}/{q}.jpg") for q in k.split(",")]+[(f"c{i}",f"{C}c{i}.jpg") for i in range(1,6)]
    if ek: L+=[("eski:"+q,f"{ek[0]}/{q}.jpg") for q in ek[1].split(",")]
    random.Random(t+e+"f1").shuffle(L); o=f"{S}/e/{t}_{e}"; os.makedirs(o,exist_ok=True); A={}
    for i,(ad,y) in enumerate(L): shutil.copy(y,f"{o}/{i+1:02d}.jpg"); A[f"{i+1:02d}"]=ad
    json.dump(A,open(f"{S}/e/{t}_{e}.json","w")); print(o,len(L))
