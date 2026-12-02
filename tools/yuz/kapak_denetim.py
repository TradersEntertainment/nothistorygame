#!/usr/bin/env python3
"""G31 KARAR 2 / G31b DÜZELTME 11: göz kapağı geometri denetimi. Yüzlü GLB'de kapak tam kapalıyken önden çizilir; göz kutusunun
(göz ortası ± 0,2 ipd yatay, ± 0,08 ipd dikey) en az %70'i kapak üçgenleriyle örtülmeli (önde görünür). Geçen modelde
olcu.json "kapak_ok" = true (oyunda kırpma açık); geçmeyende kırpma yok.
G31b kavis ölçüsü: kapalı kapağın orta sırası (orta sütun) göz yüzeyinin ≥ 0,03 ipd önünde ("kavis"); renk farkı
(kapak ortalaması ↔ göz üstü deri) G31c'de motor içi KAPAKTEST'te (DÜZELTME 8); burada kavis ve örtü kapak_ok koşulu.
Kullanım: kapak_denetim.py [ad...]"""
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
    if not any(olc.get("kapak") or [None]):
        return None
    P2 = uygula(m, kemik_matris(ad, olc, POZ["goz_kirp"]))
    sonuc = []
    for kn in ("Kapak_R", "Kapak_L"):
        bi = m["adlar"].index(kn)
        kv = np.nonzero((m["W"] * (m["J"] == bi)).sum(1) > 0.5)[0]
        if len(kv) == 0:
            sonuc.append(0.0); continue
        kt = set(np.nonzero(np.isin(m["I"], kv).any(1))[0].tolist())
        ex_ = m.get("g31b") or {}
        if "kapak_tri" in ex_:
            # G31b: kapak üçgenleri dosyada işaretli (orta sıranın Kapak payı 0,5: ağırlık eşiği üst yarıyı saymazdı)
            a_, b_ = ex_["kapak_tri"]
            kt = {t for t in range(a_, b_) if np.isin(m["I"][t], kv).any() or (m["W"][m["I"][t]] * (m["J"][m["I"][t]] == bi)).sum(1).max() > 0.2}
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
    # kavis: orta sıra orta köşe, kapak üçgenleri olmadan çizilen göz yüzeyinin önünde mi
    kavis = []
    ex = m.get("g31b") or {}
    a, b = ex.get("kapak_tri", [0, 0])
    gov = np.ones(len(m["I"]), bool); gov[a:b] = False
    for vi in ex.get("kapak_orta", []):
        if vi < 0:
            kavis.append(None); continue
        q = P2[vi] @ ON.T
        ol = 0.2 * olc["ipd"]
        sel = np.linalg.norm(m["P"] - P2[vi], axis=1) < 1.0 * olc["ipd"]
        tri = np.nonzero(sel[m["I"]].any(1) & gov)[0]
        _, tid, _, zb = cizdoku(m["P"], m["I"][tri], m["UV"], np.zeros((4, 4, 3), np.uint8), ON, (q[0], q[1]), ol, boy=64, isik=False, zdon=True)
        z = zb[32, 32]
        kavis.append(None if tid[32, 32] < 0 else round(float((q[2] - z) / olc["ipd"]), 3))
    return sonuc, kavis


if __name__ == "__main__":
    olc = json.load(open(OLCU))
    adlar = sys.argv[1:] or sorted(a for a, r in olc.items() if r.get("yuz"))
    for ad in adlar:
        r = olc.get(ad, {})
        if not r.get("yuz"):
            continue
        s = denetle(ad, r)
        if s is None:
            r["kapak_ok"] = False
            print("KAPAK %s kapak yok (%s)" % (ad, "; ".join(str(k.get("neden", "")) for k in r.get("kapak_bilgi") or [])))
            continue
        s, kavis = s
        dE = [k.get("dE") for k in r.get("kapak_bilgi") or []]
        nedenler = []
        if min(s) < 0.7:
            nedenler.append("örtü")
        if any(k is None or k < 0.03 for k in kavis):
            nedenler.append("kavis")
        # G31c (DÜZELTME 8): araç içi doku ΔE'si kusuru yakalamıyordu; renk ölçütü motor içi çizilmiş karede
        # (tests/_yuz31/yuz_kapak_olc.gd KAPAKTEST: ΔE ≤ 6, L ≤ 8, kenar ≤ %10, kirpik ≤ 2 px). Burada yalnız bilgi.
        if (r.get("tasma_arac") or [0, 0, 0])[2] > 0:
            nedenler.append("taşma")
        ok = not nedenler
        r["kapak_ok"] = ok; r["kapak_ortu"] = [round(x, 2) for x in s]; r["kapak_kavis"] = kavis
        r["kapak_red"] = ",".join(nedenler)
        print("KAPAK %s ortu=%s kavis=%s dE=%s ok=%s%s" % (ad, r["kapak_ortu"], kavis, dE, ok, "" if ok else " neden=" + r["kapak_red"]))
    json.dump(olc, open(OLCU, "w"), ensure_ascii=False, indent=1, sort_keys=True)
