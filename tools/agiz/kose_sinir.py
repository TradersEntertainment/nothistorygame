#!/usr/bin/env python3
"""G33: model başına vizem köşe çarpanı (olcu.json "kose_sinir" → g_deri_yuz_veri.gd "kose" → g_deri_yuz.gd agiz_o/agiz_e ×).
Vizem pozlarında (tasma_denetim.py POZLAR vz_*, agiz_o, agiz_e) köşe ötelemesi (agiz_o / agiz_e) perde/diş taşmasına
piksel EKLİYORSA köşe çarpanı en büyük {1, 0.8, 0.6, 0.45, 0.3, 0.15, 0} değerine iner: her pozda taşma ≤ aynı pozun
köşesiz (yalnız çene) taşması. Köşesiz taşma çenenin kendisinden gelir (tabandaki konuşmada da vardı): ayrı raporlanır.
  python3 tools/agiz/kose_sinir.py [--is=N] [--yaz] ad...     (--yaz: olcu.json'a kose_sinir yazılır; sonra tools/yuz/veri.py)
Satır: KOSESINIR model=<ad> kose=<k> kosesiz=<piksel> kalan=<piksel>"""
import json, os, sys
from multiprocessing import Pool
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import tasma_denetim as TD  # noqa: E402

ADIM = [1.0, 0.8, 0.6, 0.45, 0.3, 0.15, 0.0]
VZ = [p for p in TD.POZLAR if p.startswith("vz_")] + ["agiz_o", "agiz_e"]


def _olc(olc, pz, k):
    """pz pozu, köşe çarpanı k ile: piksel"""
    o = dict(olc)
    o["kose_sinir"] = k
    s = TD.denetle(o["_ad"], o, secim=[(pz, a) for a in TD.ACILAR])
    return 0 if s is None else s[0] + s[1]


def bir(ad):
    olc = dict(json.load(open(TD.OLCU))[ad])
    olc["_ad"] = ad
    taban = {pz: _olc(olc, pz, 0.0) for pz in VZ}           # köşesiz: yalnız çene (ve ifade)
    secilen = 0.0
    kalan = sum(taban.values())
    for k in ADIM:
        if k == 0.0:
            break
        top = 0
        ok = True
        for pz in VZ:
            v = _olc(olc, pz, k)
            top += v
            if v > taban[pz]:
                ok = False
                break
        if ok:
            secilen, kalan = k, top
            break
    return ad, secilen, sum(taban.values()), kalan, {p: v for p, v in taban.items() if v}


def main():
    isci = 2
    yaz = False
    adlar = []
    for a in sys.argv[1:]:
        if a.startswith("--is="):
            isci = int(a[5:])
        elif a == "--yaz":
            yaz = True
        else:
            adlar.append(a)
    sonuc = {}
    with Pool(isci) as pl:
        for ad, k, kosesiz, kalan, tb in pl.imap(bir, adlar):
            sonuc[ad] = k
            print("KOSESINIR model=%s kose=%.2f kosesiz=%d kalan=%d %s" % (ad, k, kosesiz, kalan,
                  " ".join("%s=%d" % kv for kv in tb.items())), flush=True)
    if yaz:
        olc = json.load(open(TD.OLCU))
        for ad, k in sonuc.items():
            if k >= 1.0:
                olc[ad].pop("kose_sinir", None)
            else:
                olc[ad]["kose_sinir"] = k
        json.dump(olc, open(TD.OLCU, "w"), ensure_ascii=False, indent=1, sort_keys=True)
        print("KOSESINIR yazildi model=%d" % len(sonuc))


if __name__ == "__main__":
    main()
