#!/usr/bin/env python3
"""G33: model başına vizem köşe çarpanı (olcu.json kose_o / kose_e / G33b kose_g: açık ağızda gülümseme → g_deri_yuz_veri.gd → g_deri_yuz.gd agiz_o × kose_o, agiz_e × kose_e).
Vizem pozlarında (tasma_denetim.py POZLAR vz_*, agiz_o, agiz_e) köşe ötelemesi (agiz_o / agiz_e) perde/diş taşmasına
piksel EKLİYORSA köşe çarpanı (yuvarlak ve geniş ayrı) en büyük {1, 0.8, 0.6, 0.45, 0.3, 0.15, 0} değerine iner: ilgili pozlarda köşenin eklediği taşma toplamı ≤
KOSE_PAY (G33d; G33c: hiç ekleme). Köşesiz taşma çenenin kendisinden gelir (tabandaki konuşmada da vardı): ayrı raporlanır.
  python3 tools/agiz/kose_sinir.py [--is=N] [--yaz] ad...     (--yaz: olcu.json'a kose_o/kose_e yazılır; sonra tools/yuz/veri.py)
Satır: KOSESINIR model=<ad> kose_o=<k> kose_e=<k> kosesiz=<piksel> kalan=<piksel>"""
import json, os, sys
from multiprocessing import Pool
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import tasma_denetim as TD  # noqa: E402

ADIM = [1.0, 0.8, 0.6, 0.45, 0.3, 0.15, 0.0]
# G33c: köşe çarpanı önden ve 3/4 (0°, ±45°) taşmayla seçilir. Profilde (±90°) dudak hacmi olan açık ağızda dudaklar
# arasındaki çentikte ağız içi arka plana değer (gerçek ağız görünüşü; YUZTASMA'da ayrıca raporlanır); köşe her
# kıpırdadığında birkaç piksel değiştiği için O/E köşesini sıfırlıyordu (156 modelin 106'sında geniş köşe 0)
# G33d: YUZTASMA profil maddesi yeni tanımla (tasma_denetim.py: ağız içi, iç gizli yüzün + dudak dış hattının siluetinin
# dışına çıkarsa taşma; dudak aralığından görünen iç taşma değil): köşe çarpanı yine bütün açılardan seçilir.
KOSE_ACILAR = [int(a) for a in os.environ.get("KOSE_ACILAR", "0,45,-45,90,-90").split(",")]
# G33d: köşenin eklediği taşma için pay (model başına, ilgili bütün pozların toplamı, piksel). G33c "hiç ekleme" kuralı
# 1–6 piksellik kıpırtıda (dudak çokgeninin 1 px dışına düşen tek cep pikseli) Fatih'in O köşesini 0,15'e, geniş köşesini
# 0'a indiriyordu: O/U oyunda yuvarlak okunmuyordu. Pay küçük; YUZTASMA toplamı ayrıca denetlenir.
KOSE_PAY = int(os.environ.get("KOSE_PAY", "6"))
VZ = [p for p in TD.POZLAR if p.startswith("vz_")] + ["agiz_o", "agiz_e"]


def _olc(olc, pz, ko, ke, kg=1.0):
    """pz pozu, köşe çarpanları (yuvarlak ko, geniş ke, G33b: konuşurken gülümseme kg) ile: piksel"""
    o = dict(olc)
    o["kose_o"] = ko
    o["kose_e"] = ke
    o["kose_g"] = kg
    d = os.environ.get("KOSE_GLB_DIZIN", "")       # G33d: henüz yerine konmamış GLB'ler (araç çıktısı dizini)
    yol = os.path.join(d, o["_ad"] + ".glb") if d and os.path.exists(os.path.join(d, o["_ad"] + ".glb")) else None
    s = TD.denetle(o["_ad"], o, yol=yol, secim=[(pz, a) for a in KOSE_ACILAR])
    return 0 if s is None else s[0] + s[1]


def bir(ad):
    olc = dict(json.load(open(TD.OLCU))[ad])
    olc["_ad"] = ad
    taban = {pz: _olc(olc, pz, 0.0, 0.0) for pz in VZ}       # köşesiz: yalnız çene (ve ifade)
    sec = {}
    for tur in ("agiz_o", "agiz_e"):
        pozlar = [pz for pz in VZ if TD.POZLAR[pz].get(tur, 0.0) > 0.0]
        sec[tur] = 0.0
        for k in ADIM[:-1]:
            ekl = [max(_olc(olc, pz, k if tur == "agiz_o" else 0.0, k if tur == "agiz_e" else 0.0) - taban[pz], 0)
                   for pz in pozlar]
            if sum(ekl) <= KOSE_PAY:
                sec[tur] = k
                break
    # G33b: açık ağızda gülümseme köşesi (vz_ACIK+gulumse): gülümsemesiz A'nın taşmasını aşmayan en büyük çarpan
    kg = 1.0
    pg = [pz for pz in VZ if TD.POZLAR[pz].get("gulumse", 0.0) > 0.0]
    if pg:
        tg = {pz: _olc(olc, "vz_ACIK", sec["agiz_o"], sec["agiz_e"]) for pz in pg}
        kg = 0.0
        for k in ADIM[:-1]:
            if sum(max(_olc(olc, pz, sec["agiz_o"], sec["agiz_e"], k) - tg[pz], 0) for pz in pg) <= KOSE_PAY:
                kg = k
                break
    sec["gulumse"] = kg
    kalan = sum(_olc(olc, pz, sec["agiz_o"], sec["agiz_e"], kg) for pz in VZ)
    return ad, sec["agiz_o"], sec["agiz_e"], kg, sum(taban.values()), kalan, {p: v for p, v in taban.items() if v}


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
        for ad, ko, ke, kg, kosesiz, kalan, tb in pl.imap(bir, adlar):
            sonuc[ad] = (ko, ke, kg)
            print("KOSESINIR model=%s kose_o=%.2f kose_e=%.2f kose_g=%.2f kosesiz=%d kalan=%d %s" % (ad, ko, ke, kg, kosesiz, kalan,
                  " ".join("%s=%d" % kv for kv in tb.items())), flush=True)
    if yaz:
        olc = json.load(open(TD.OLCU))
        for ad, (ko, ke, kg) in sonuc.items():
            olc[ad].pop("kose_sinir", None)
            for anah, k in (("kose_o", ko), ("kose_e", ke), ("kose_g", kg)):
                if k >= 1.0:
                    olc[ad].pop(anah, None)
                else:
                    olc[ad][anah] = k
        json.dump(olc, open(TD.OLCU, "w"), ensure_ascii=False, indent=1, sort_keys=True)
        print("KOSESINIR yazildi model=%d" % len(sonuc))


if __name__ == "__main__":
    main()
