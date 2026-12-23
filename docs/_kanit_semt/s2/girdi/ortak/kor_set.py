#!/usr/bin/env python3
"""Kör puan seti (KARAR_9): kareleri karıştırıp adsız kopyalar, çapaları (capa/c1..c5) araya koyar. Anahtar setin DIŞINA yazılır.
python kor_set.py <set klasörü> <tohum> <kare.jpg | kare.jpg@KAYIT>…     ad@KAYIT: aynı karenin git kaydındaki eski hâli
python kor_set.py oku <set klasörü> <puan.json>…      puan dosyaları {"k01": 8.0, …}: anahtarla eşler, çapa kaymasını ve en düşük puanları yazar"""
import sys, os, json, random, subprocess, io
from PIL import Image
K = os.path.realpath(os.path.dirname(__file__)+"/.."); CAPA = dict(c1=8.5, c2=8., c3=8., c4=7., c5=3.)
def kur(yer, tohum, kareler):
    os.makedirs(yer, exist_ok=True); L = [f"{K}/capa/{c}.jpg" for c in CAPA]+kareler; random.Random(int(tohum)).shuffle(L); A = {}
    for i, q in enumerate(L, 1):
        yol, _, kayit = q.partition("@"); yol = yol if os.path.isabs(yol) else f"{K}/kareler/{yol}"
        if kayit: im = Image.open(io.BytesIO(subprocess.run(["git", "-C", K, "show", f"{kayit}:./{os.path.relpath(yol, K)}"], check=True, capture_output=True).stdout))
        else: im = Image.open(yol)
        im.convert("RGB").save(f"{yer}/k{i:02d}.jpg", quality=92); A[f"k{i:02d}"] = q if kayit else os.path.basename(yol)[:-4]      # yeniden yazınca dosya bilgisi (tarih, boy) ele vermez
    json.dump(A, open(yer.rstrip("/")+"_anahtar.json", "w"), ensure_ascii=False, indent=0); print(len(A), "kare", yer)
def oku(yer, puanlar):
    A = json.load(open(yer.rstrip("/")+"_anahtar.json")); N = os.environ.get("NOT", "Y"); P = [{k: (v[N] if isinstance(v, dict) else v) for k, v in json.load(open(p)).items()} for p in puanlar]; R = []      # NOT=B karenin bütünü, Y yalnız yapı; çapa hep B
    for k, ad in A.items(): R.append((ad, [p.get(k) for p in P]))
    PB = [json.load(open(p)) for p in puanlar]; PB = [{k: (v["B"] if isinstance(v, dict) else v) for k, v in q.items()} for q in PB]; CP = {ad: [q.get(k) for q in PB] for k, ad in A.items() if ad in CAPA}; R = [(ad, CP.get(ad, p)) for ad, p in R]
    for c, v in CAPA.items():
        for ad, p in R:
            if ad == c: print("çapa", c, v, p, "" if all(x is not None and abs(x-v) <= .5 for x in p) else "KAYDI")
    for ad, p in sorted((r for r in R if r[0] not in CAPA), key=lambda r: min(x if x is not None else 0 for x in r[1])): print("%-52s" % ad, *p, "" if min(x or 0 for x in p) >= 8 else "<8")
if __name__ == "__main__": oku(sys.argv[2], sys.argv[3:]) if sys.argv[1] == "oku" else kur(sys.argv[1], sys.argv[2], sys.argv[3:])
