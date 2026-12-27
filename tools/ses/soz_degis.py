# soz_degis.py <degisen.json> : {"ANAHTAR": ["yeni tr", "yeni en"|""]} -> metin/yN.json'a isler (en, Ingilizce sesler yenilenince kullanilir); sonra: onar.py ANAHTARLAR
import json,glob,sys
D=json.load(open(sys.argv[1],encoding="utf-8")); g=set()
for f in sorted(glob.glob("C:/oyun/ses/metin/y[1-9].json")):
    Y=json.load(open(f,encoding="utf-8")); d=0
    for y in Y:
        if y["k"] in D: y["tr"]=D[y["k"]][0]; d=1; g.add(y["k"]); D[y["k"]][1] and y.update(en=D[y["k"]][1])
    if d: json.dump(Y,open(f,"w",encoding="utf-8"),ensure_ascii=False,indent=0)
print(len(g),"islendi, bulunamayan",sorted(set(D)-g)); print(",".join(sorted(g)))
