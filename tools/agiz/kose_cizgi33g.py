#!/usr/bin/env python3
"""G33g KÖŞE ÇİZGİSİ TARAMASI (figüran2 = osm_ulema: kapalıya yakın ağızda sol köşede ince beyaz çizgi). YUZTASMA'nın
(tasma_denetim) tanımı aynı (görünür diş/perde pikseli, izdüşürülmüş dudak çokgeninin dışında) ama: daha ince ızgara
(BOY 512, 1 px ≈ 0,006 ipd), oyundaki küçük açı (0, ±8, ±15, ±22, ±30°) ve kapalıya yakın konuşma/kıpırtı/sohbet pozları
(çene 0,02–0,25 × cene_a, geniş 0,7, gülümse 0,35, yuvarlak 0,7). Dudak çokgenine 1 px pay (genişletme) yine verilir.
Ayrıca DİŞ pikseli (yalnız 252) ayrı sayılır (beyaz çizgi).
  python3 tools/agiz/kose_cizgi33g.py [--is=N] [--yol=<klasör>] [--kare=<klasör>] [ad ...]
Satır: KOSECIZGI model=<ad> dis=<px> perde=<px> en_kotu=<poz@açı>; son: KOSECIZGI_TOPLAM"""
import os, sys, json
from multiprocessing import Pool
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import binary_dilation
from ortak import yukle, cizdoku, ON, rot_y
from sayfa import uygula, poz_karisim

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
POZ = {"dinlenme": {}, "kip03": {"agiz_ac": 0.03}, "kip10": {"agiz_ac": 0.10},
       "soh15e": {"agiz_ac": 0.15, "agiz_e": 0.7}, "soh25e": {"agiz_ac": 0.25, "agiz_e": 0.7},
       "soh20g": {"agiz_ac": 0.20, "gulumse": 0.35}, "gul35": {"gulumse": 0.35},
       "soh25o": {"agiz_ac": 0.25, "agiz_o": 0.7}, "orta": {"agiz_ac": 0.196, "agiz_e": 0.121}}
ACI = [0, 8, -8, 15, -15, 22, -22, 30, -30]
BOY = 512
YOL = None
KARE = None


def bir(ad):
    o = json.load(open(OLCU))[ad]
    m = yukle(ad, os.path.join(YOL, ad + ".glb") if YOL else None)
    ex = m["g31b"]
    if "perde_tri" not in ex or "dis_tri" not in ex:
        return ad, 0, 0, "-"
    ipd = float(o["ipd"])
    sinif = np.zeros(len(m["I"]), np.int8)
    a, b = ex["perde_tri"]; sinif[a:b] = 1
    if ex.get("rulo_tri"):
        a, b = ex["rulo_tri"]; sinif[a:b] = 1
    a, b = ex["dis_tri"]; sinif[a:b] = 2
    ust = np.array(ex["dudak_ust"]); alt = np.array(ex["dudak_alt"])
    mc = 0.5 * (m["P"][ust[0]] + m["P"][ust[-1]])
    ko = float(o.get("kose_o", 1.0)); ke = float(o.get("kose_e", 1.0)); ca = float(o.get("cene_a", 0.8))
    top_d = top_p = 0; en = (0, "-"); kare = []
    for pz, ag in POZ.items():
        ag = {k: (x * ko if k == "agiz_o" else x * ke if k == "agiz_e" else x * ca if k == "agiz_ac" else x) for k, x in ag.items()}
        P2 = uygula(m, poz_karisim(ad, o, ag))
        for aci in ACI:
            R = ON @ rot_y(aci).T
            q = mc @ R.T
            ol = 1.2 * ipd
            Qa = P2 @ R.T
            vx = (Qa[:, 0] - q[0]) / ol; vy = (Qa[:, 1] - q[1]) / ol
            tx = vx[m["I"]]; ty = vy[m["I"]]
            tri = np.nonzero((tx.max(1) > -1.05) & (tx.min(1) < 1.05) & (ty.max(1) > -1.05) & (ty.min(1) < 1.05))[0]
            Is = m["I"][tri]; sn = sinif[tri]
            _, tid, _ = cizdoku(P2, Is, m["UV"], np.zeros((2, 2, 3), np.uint8), R, (q[0], q[1]), ol, boy=BOY, isik=False)
            sc = np.where(tid >= 0, sn[np.maximum(tid, 0)], -1)
            sx = (Qa[:, 0] - q[0]) / ol * (BOY / 2) + BOY / 2
            sy = BOY / 2 - (Qa[:, 1] - q[1]) / ol * (BOY / 2)
            cok = [(sx[i], sy[i]) for i in ust] + [(sx[i], sy[i]) for i in alt[::-1]]
            im = Image.new("L", (BOY, BOY), 0)
            ImageDraw.Draw(im).polygon(cok, fill=1, outline=1)
            poli = binary_dilation(np.asarray(im) > 0, iterations=1)
            nd = int(((sc == 2) & ~poli).sum()); npd = int(((sc == 1) & ~poli).sum())
            top_d += nd; top_p += npd
            if nd + npd > en[0]:
                en = (nd + npd, "%s@%d" % (pz, aci))
                if KARE:
                    img = np.full((BOY, BOY, 3), 40, np.uint8)
                    img[tid >= 0] = (150, 150, 150)
                    img[sc == 1] = (200, 40, 40); img[sc == 2] = (240, 240, 240)
                    img[(sc >= 1) & ~poli] = (255, 255, 0)
                    kare = [img]
    if KARE and kare:
        os.makedirs(KARE, exist_ok=True)
        Image.fromarray(kare[0]).save(os.path.join(KARE, "%s_kose.png" % ad))
    return ad, top_d, top_p, en[1]


if __name__ == "__main__":
    isci = next((int(a[5:]) for a in sys.argv[1:] if a.startswith("--is=")), 2)
    YOL = next((a[6:] for a in sys.argv[1:] if a.startswith("--yol=")), None)
    KARE = next((a[7:] for a in sys.argv[1:] if a.startswith("--kare=")), None)
    adlar = [a for a in sys.argv[1:] if not a.startswith("--")]
    olc = json.load(open(OLCU))
    adlar = adlar or sorted(a for a, r in olc.items() if r.get("yuz") and r.get("g33c"))
    td = tp = 0
    with Pool(isci) as pl:
        for ad, d, p, en in pl.imap(bir, adlar):
            td += d; tp += p
            print("KOSECIZGI model=%s dis=%d perde=%d en_kotu=%s" % (ad, d, p, en), flush=True)
    print("KOSECIZGI_TOPLAM model=%d dis=%d perde=%d" % (len(adlar), td, tp))
