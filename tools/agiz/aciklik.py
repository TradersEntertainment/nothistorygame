#!/usr/bin/env python3
"""G33b AÇIKLIK ölçüsü: yüzlü GLB'ye oyundaki vizem pozu (agiz_ac / agiz_o / agiz_e ağırlıkları, sayfa.py POZ = g_deri_yuz.gd
POZ) uygulanır, önden (0°) yüz boyu (alın–çene) ≈ 400 piksel olacak ölçekte z-tamponlu çizilir. Ölçü: ağız ortasındaki
sütunlarda (dudak genişliğinin orta %20'si) dudaklar arasında GÖRÜNEN ağız içi (perde + diş bandı) pikselinin dikey
uzunluğu (sütunların en çoğu) / yüz boyu pikseli. Bıyık dudağı örterse görünmeyen açıklık sayılmaz.
Yüz boyu (alın–çene): çene ucundan (yuz_boyu).
  python3 tools/agiz/aciklik.py [--kare=<klasör>] [--pozlar=onceki|yeni] ad ...
Satır: ACIKLIK model=<ad> yuz_px=<n> <vizem>=<oran> ... (oran = açıklık / yüz boyu)."""
import os, sys, json
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
import numpy as np
from ortak import yukle, cizdoku, ON, doku, agirlik
from sayfa import uygula, poz_karisim

KOK = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OLCU = os.path.join(KOK, "tools", "yuz", "olcu.json")
YUZ_PX = 400
PENCERE = 160          # ağız çevresi kesiti (piksel)


def yuz_boyu(m, olc):
    """Yüz boyu (alın–çene) kestirimi, model uzayında. Tripo yüzlerinde çene insandan uzun (ağız–çene / göz–ağız
    ortancası 1,15; insanda ≈ 0,8): kaş/göz oranlarıyla kestirim yüzü KÜÇÜK buluyor, oyun karesinde açıklık ölçülenin
    yarısı kadar görünüyordu (Fatih: G33b 1. çekim). Bu yüzden çene ucundan:
      H = (göz − çene ucu) / 0,62       (insan: göz çizgisi alın–çenenin üstten %38'inde)
    çene ucu: Jaw ağırlığı > 0,5, ağız ortasına yan uzaklığı < 0,5 ipd köşelerin en alçağı (dinlenme). Ağız–çene /
    göz–ağız 0,6–1,6 dışında (sakal Jaw ağırlıklı ya da çene ağırlığı eksik) güvenilmez: H = 3,1 × (göz − ağız)
    (çenesi temiz modellerin ortancası: Hikmet 3,0, Tolga2 2,8, Nihat2 3,3, Theodoros 3,2)."""
    ex = m["g31b"]
    ust = ex["dudak_ust"]
    mc = 0.5 * (m["P"][ust[0]] + m["P"][ust[-1]])
    goz_y = float(np.mean([k[1] for k in olc["goz3"]]))
    em = goz_y - mc[1]
    jw = agirlik(m, "Jaw")
    sec = (jw > 0.5) & (np.abs(m["P"][:, 2] - mc[2]) < 0.5 * olc["ipd"])
    ch = mc[1] - m["P"][sec, 1].min() if sec.any() else 0.0
    if 0.6 <= ch / max(em, 1e-6) <= 1.6:
        return (em + ch) / 0.62, mc
    return 3.1 * em, mc


def olc_poz(m, olc, agirliklar, kare=None, tex=None):
    """→ (görünür açıklık oranı, geometrik dudak aralığı oranı, görünür diş pikseli)"""
    ex = m["g31b"]
    H, mc = yuz_boyu(m, olc)
    ust = np.array(ex["dudak_ust"]); alt = np.array(ex["dudak_alt"])
    P2 = uygula(m, poz_karisim(m["ad"], olc, agirliklar)) if agirliklar else m["P"]
    R = ON
    ol = H * (PENCERE / 2) / YUZ_PX
    q = mc @ R.T
    merkez = (q[0], q[1] - 0.15 * ol)
    sinif = np.zeros(len(m["I"]), np.int8)
    a, b = ex["perde_tri"]; sinif[a:b] = 1
    a, b = ex["dis_tri"]; sinif[a:b] = 2
    Q = P2 @ R.T
    tx = (Q[m["I"], 0] - merkez[0]) / ol; ty = (Q[m["I"], 1] - merkez[1]) / ol
    tri = np.nonzero((tx.max(1) > -1.05) & (tx.min(1) < 1.05) & (ty.max(1) > -1.05) & (ty.min(1) < 1.05))[0]
    Is = m["I"][tri]
    img, tid, _ = cizdoku(P2, Is, m["UV"], tex if tex is not None else np.zeros((2, 2, 3), np.uint8), R, merkez, ol,
                          boy=PENCERE, isik=True, vc=m["C"] if tex is not None else None)
    sc = np.where(tid >= 0, sinif[tri][np.maximum(tid, 0)], -1)
    # ağız ortası sütunları: dudak köşelerinin izdüşümü arası orta %20
    sx = (Q[:, 0] - merkez[0]) / ol * (PENCERE / 2) + PENCERE / 2
    xa, xb = sorted([sx[ust[0]], sx[ust[-1]]])
    c0 = int(round(xa + 0.4 * (xb - xa))); c1 = int(round(xa + 0.6 * (xb - xa)))
    c0 = max(c0, 0); c1 = min(max(c1, c0 + 1), PENCERE - 1)
    ic = (sc >= 1)
    px = int(ic[:, c0:c1 + 1].sum(0).max()) if c1 >= c0 else 0
    # geometrik: dudak yolu ortalarının dikey aralığı
    um = ust[len(ust) // 2]; am = alt[len(alt) // 2]
    geo = max(0.0, (Q[um, 1] - Q[am, 1])) / H
    if kare is not None:
        kare.append(img)
    return px / YUZ_PX, geo, int((sc == 2).sum())


# Oyundaki vizem pozlarının ağırlıkları (dinlenmiş, vurgulu tek ünlü; zarf açık). onceki: G33 (lip_sync.gd POZ, eğri
# ((x−0,03)/0,97)^0,5, × AGIZ_EN 0,6 × AGIZ_SINIR 0,8). yeni: g_deri_yuz_veri.gd cene_a × LipSync.statik_poz (aynı
# tablo burada: STATIK, lip_sync.gd ile eşit tutulur, tests/_agiz33b/birim.gd doğrular).
ONCEKI = {
    "A": {"agiz_ac": 0.48, "agiz_e": 0.25},
    "E": {"agiz_ac": 0.361, "agiz_e": 0.6},
    "I": {"agiz_ac": 0.271, "agiz_e": 0.85},
    "O": {"agiz_ac": 0.368, "agiz_o": 0.8},
    "U": {"agiz_ac": 0.271, "agiz_o": 1.0},
    "ORTA": {"agiz_ac": 0.2125, "agiz_e": 0.185},
    "MBP": {},
}


def yeni_pozlar(olc):
    st = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "statik_poz.json")))
    ca = float(olc.get("cene_a", 1.0))
    ko = float(olc.get("kose_o", 1.0)); ke = float(olc.get("kose_e", 1.0))
    out = {}
    for v, (j, o, e) in st.items():
        out[v] = {"agiz_ac": j * ca, "agiz_o": o * ko, "agiz_e": e * ke}
    return out


def main():
    kare_dir = None; kip = "yeni"; adlar = []; ham = False
    for a in sys.argv[1:]:
        if a.startswith("--kare="):
            kare_dir = a[7:]
        elif a.startswith("--pozlar="):
            kip = a[9:]
        elif a == "--ham":
            ham = True
        else:
            adlar.append(a)
    olc = json.load(open(OLCU))
    for ad in adlar:
        o = olc[ad]
        m = yukle(ad)
        if not m["g31b"].get("perde_tri"):
            print("ACIKLIK model=%s HATA perde_yok" % ad); continue
        tex = doku(m) if kare_dir else None
        H, _ = yuz_boyu(m, o)
        if ham:
            pozlar = {"ac%.2f" % x: {"agiz_ac": x} for x in (0.25, 0.5, 0.75, 1.0)}
        else:
            pozlar = ONCEKI if kip == "onceki" else yeni_pozlar(o)
        kareler = []
        sat = []
        for v, ag in pozlar.items():
            r, g, d = olc_poz(m, o, ag, kareler if kare_dir else None, tex)
            sat.append("%s=%.3f(g%.3f,d%d)" % (v, r, g, d))
        print("ACIKLIK model=%s kip=%s yuz_m=%.4f %s" % (ad, "ham" if ham else kip, H, " ".join(sat)), flush=True)
        if kare_dir:
            from PIL import Image
            os.makedirs(kare_dir, exist_ok=True)
            Image.fromarray(np.concatenate(kareler, 1)).save(os.path.join(kare_dir, "%s_%s.png" % (ad, "ham" if ham else kip)))


if __name__ == "__main__":
    main()
