#!/usr/bin/env python3
"""G31 KARAR 2: göz kapağı yaması geometri denetimi. Yüzlü GLB'de kapak tam kapalıyken önden çizilir; göz kutusunun
(göz ortası ± 0,2 ipd yatay, ± 0,08 ipd dikey) en az %70'i kapak üçgenleriyle örtülmeli (önde görünür). Geçen modelde
olcu.json "kapak_ok" = true (oyunda kırpma açık); geçmeyende kırpma yok. Kullanım: kapak_denetim.py [ad...]"""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle, doku, cizdoku, ON, agirlik, KADRO
from sayfa import uygula, kemik_matris, POZ

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")


def denetle(ad, olc):
    m = yukle(ad)
    if "Kapak_R" not in m["adlar"]:
        return None
    P2 = uygula(m, kemik_matris(ad, olc, POZ["goz_kirp"]))
    sonuc = []
    for kn in ("Kapak_R", "Kapak_L"):
        bi = m["adlar"].index(kn)
        kv = np.nonzero((m["W"] * (m["J"] == bi)).sum(1) > 0.5)[0]
        if len(kv) == 0:
            sonuc.append(0.0); continue
        kt = set(np.nonzero(np.isin(m["I"], kv).any(1))[0].tolist())
        # göz ortası: kapak dönme ekseni önündeki yüzey (kemik konumu + r yatay); kapak kenarı ortalamasından
        ipd = olc["ipd"]
        c = m["bag"][bi][:3, 3] + np.array([0.55 * ipd, 0, 0])
        q = c @ ON.T
        boy = 128
        ol = 0.3 * ipd
        sel = np.linalg.norm(m["P"] - c, axis=1) < 1.2 * ipd
        tri = np.nonzero(sel[m["I"]].any(1))[0]
        _, tid, _ = cizdoku(P2, m["I"][tri], m["UV"], np.zeros((4, 4, 3), np.uint8), ON, (q[0], q[1] - 0.0 * ipd), ol, boy=boy, isik=False)
        g = np.where(tid >= 0, tri[np.maximum(tid, 0)], -1)
        # göz kutusu: ±0,2 ipd yatay, gözün ortası kapak alt kenarına yakın (kapanınca kenarın ortası)
        px = lambda v: int(v / ol * boy / 2 + boy / 2)
        x0, x1 = px(-0.2 * ipd), px(0.2 * ipd)
        y0, y1 = px(-0.08 * ipd), px(0.08 * ipd)
        # göz ortası kapalı kenar ile üst kenar arası: kapak kenarlarının dikey ortası
        kutu = g[y0:y1, x0:x1]
        ort = np.isin(kutu, list(kt)).mean() if kutu.size else 0.0
        sonuc.append(float(ort))
    return sonuc


if __name__ == "__main__":
    olc = json.load(open(OLCU))
    adlar = sys.argv[1:] or sorted(a for a, r in olc.items() if r.get("yuz"))
    for ad in adlar:
        r = olc.get(ad, {})
        if not r.get("yuz"):
            continue
        s = denetle(ad, r)
        if s is None:
            print("KAPAK %s glb yüzsüz" % ad); continue
        ok = min(s) >= 0.7
        r["kapak_ok"] = ok; r["kapak_ortu"] = [round(x, 2) for x in s]
        print("KAPAK %s ortu=%s ok=%s" % (ad, r["kapak_ortu"], ok))
    json.dump(olc, open(OLCU, "w"), ensure_ascii=False, indent=1, sort_keys=True)
