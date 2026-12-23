# korset.py <ad> <yeni dizin> <eski dizin> [tohum] : iki eleştirmenlik karışık adsız set (yeni 6 + eski 6 + çapa c1,c2,c4) -> /root/is/<ad>{a,b}/NN.jpg, anahtar /root/is/w/<ad>.json
import sys, os, json, random
from PIL import Image
ad, y, e = sys.argv[1:4]; R = random.Random(int(sys.argv[4]) if len(sys.argv) > 4 else None)
K = ("oyuncu","giris","pencere","masa","dolap","geri"); D = "/root/is/dn/"; A = {}
L = [(f"yeni:{k}", f"{D}{y}/{k}.png") for k in K] + ([(f"eski:{k}", f"{D}{e}/{k}.png") for k in K] if e != "-" else []) + [(f"capa:{c}", f"/root/is/capa/{c}.jpg") for c in ("c1","c2","c4")]
for s in "ab":
    o = f"/root/is/{ad}{s}"; os.makedirs(o); M = L[:]; R.shuffle(M); A[ad+s] = {}
    for i, (n, p) in enumerate(M, 1): Image.open(p).convert("RGB").resize((1600,900), Image.LANCZOS).save(f"{o}/{i:02d}.jpg", quality=93, exif=b""); A[ad+s][f"{i:02d}"] = n
json.dump(A, open(f"/root/is/w/{ad}.json","w")); print(ad, len(L))
