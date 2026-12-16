#!/usr/bin/env python3
"""G34c kör inceleme: şeritleri nötr adla (sNN.jpg) karışık sırada bir dizine kopyalar, anahtarı JSON'a yazar.
Kullanım: kor_hazirla.py <çıktı dizini> <anahtar.json> <tohum> <şerit> [<şerit> ...]"""
import sys, os, json, random, shutil
out, anahtar, tohum = sys.argv[1], sys.argv[2], int(sys.argv[3])
files = sys.argv[4:]
random.Random(tohum).shuffle(files)
os.makedirs(out, exist_ok=True)
key = {}
for i, f in enumerate(files, 1):
    ad = "s%02d.jpg" % i
    shutil.copyfile(f, os.path.join(out, ad))
    key[ad] = os.path.basename(f)
json.dump(key, open(anahtar, "w"), indent=1, ensure_ascii=False)
print(len(files))
