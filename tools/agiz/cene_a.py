#!/usr/bin/env python3
"""G33b: model başına cene_a (vizem A'nın tam çene ağırlığı). A pozunda (agiz_ac = cene_a, agiz_e = statik A geniş ×
kose_e) yakın karede görünen dudak arası / yüz boyu HEDEF (0,078) olsun: tam çenede ölçülür, doğrusal kestirilir, bir kez
düzeltilir; [0,35, 1] aralığı (tam çene modelin tasarım sınırı: cep/diş geometrisi bunun için kuruldu).
Sonuç tools/yuz/olcu.json "cene_a" ve "aciklik_tam" (tam çenede oran); ardından tools/yuz/veri.py koşulmalı.
  python3 tools/agiz/cene_a.py [--is=N] [ad...]"""
import os, sys, json
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import aciklik as A  # noqa: E402
from ortak import yukle  # noqa: E402

HEDEF = 0.125     # G33d-2: stilize açıklık (A ≤ 0,13 yüz boyu; ana oturum kararı: tablo yalnız alt sınır)
ST = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "statik_poz.json")))


def bir(ad):
    olc = json.load(open(A.OLCU))[ad]
    m = yukle(ad)
    if not m["g31b"].get("perde_tri"):
        return ad, None, None
    e = ST["A"][2] * float(olc.get("kose_e", 1.0))
    tam, _, _ = A.olc_poz(m, olc, {"agiz_ac": 1.0, "agiz_e": e})
    if tam <= 0:
        return ad, 1.0, 0.0
    ca = min(max(HEDEF / tam, 0.35), 1.0)
    r, _, _ = A.olc_poz(m, olc, {"agiz_ac": ca, "agiz_e": e})
    if r > 0 and ca < 1.0:
        ca = min(max(ca * HEDEF / r, 0.35), 1.0)
    return ad, round(ca, 3), round(tam, 4)


def main():
    isci = 4; adlar = []
    for a in sys.argv[1:]:
        if a.startswith("--is="):
            isci = int(a[5:])
        else:
            adlar.append(a)
    olc = json.load(open(A.OLCU))
    adlar = adlar or sorted(a for a, r in olc.items() if r.get("yuz"))
    with Pool(isci) as pl:
        sonuc = pl.map(bir, adlar)
    olc = json.load(open(A.OLCU))
    for ad, ca, tam in sonuc:
        if ca is None:
            print("CENE_A model=%s perde_yok" % ad); continue
        olc[ad]["cene_a"] = ca; olc[ad]["aciklik_tam"] = tam
        print("CENE_A model=%s cene_a=%.3f tam=%.4f%s" % (ad, ca, tam, " (tam çene yetmiyor)" if ca >= 1.0 and tam < HEDEF else ""))
    json.dump(olc, open(A.OLCU, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
