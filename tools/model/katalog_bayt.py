"""Katalogların "bayt" alanını GLB'nin gerçek boyuyla eşler (pişmiş kalabalık önbelleğinin tuzu bu sayıdan: model değişip sayı
eski kalırsa oyun eski ağı okur). Yalnız sayılar değişir, dosyanın düzeni kalır.

python tools/model/katalog_bayt.py [--yaz]
"""
import json
import os
import re
import sys

DEPO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")


def main(yazdir):
    fark = 0
    for d, _, dosya in os.walk(os.path.join(DEPO, "assets", "models")):
        for f in dosya:
            if not f.endswith("katalog.json"):
                continue
            yol = os.path.join(d, f)
            s = open(yol, encoding="utf-8").read()
            if not all(isinstance(k, dict) and "bayt" in k for k in json.loads(s).values()):
                continue      # model kataloğu değil (kumas_katalog.json: ad -> özet)
            for ad, k in json.loads(s).items():
                g = os.path.join(DEPO, k["dosya"].replace("res://", ""))
                if not os.path.exists(g):
                    print("GLB yok", k["dosya"])
                    continue
                b = os.path.getsize(g)
                if b != k["bayt"]:
                    fark += 1
                    print(f, ad, k["bayt"], "->", b)
                    m = re.compile(r'"bayt"\s*:\s*(\d+)').search(s, s.index('"%s"' % k["dosya"]))
                    s = s[:m.start(1)] + str(b) + s[m.end(1):]
            for ad, k in json.loads(s).items():      # yanlış satıra yazılmadı
                g = os.path.join(DEPO, k["dosya"].replace("res://", ""))
                assert not os.path.exists(g) or k["bayt"] == os.path.getsize(g), ad
            if yazdir:
                open(yol, "w", encoding="utf-8").write(s)
    print("KATALOGBAYT fark=%d%s" % (fark, " yazildi" if yazdir and fark else ""))


main("--yaz" in sys.argv)
