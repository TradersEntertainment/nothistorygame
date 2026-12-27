#!/usr/bin/env python3
"""G33g ÇEVRİMDIŞI AĞIZ ÖNİZLEMESİ (Godot'suz, numpy z-tampon): kadro modeli dokusu + COLOR_0 ile, oyundaki poz dönüşümüyle
(sayfa.py uygula/poz_karisim; çene × cene_a, köşe × kose_o/kose_e) vizem ve sohbet pozlarında ağız ortalı kareler.
  python3 tools/agiz/onizle33g.py <çıktı.png> [--yol=GLB] [--aci=0,30] [--olcek=1.4] ad
Pozlar: dinlenme, A, E, I, O, U, M, sohbet küçük (0,15 + geniş 0,7), sohbet+gülümseme (0,2 + gülümse 0,35)."""
import os, sys, json
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
import numpy as np
from PIL import Image, ImageDraw
from ortak import yukle, doku, cizdoku, ON, rot_y
import sayfa
from sayfa import uygula, poz_karisim

# deneme: POZ_DEGIS='{"agiz_o": {"DudakUst": {"t": [0.17, 0.0, 0.0]}}}' (sayfa.POZ'a kemik başına yazılır)
if os.environ.get("POZ_DEGIS"):
    for k_, v_ in json.loads(os.environ["POZ_DEGIS"]).items():
        sayfa.POZ.setdefault(k_, {}).update(v_)

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
SP = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "statik_poz.json")))
POZLAR = [("dinlenme", {}), ("A", "A"), ("E", "E"), ("I", "I"), ("O", "O"),
          ("U", "U"), ("M", {"agiz_m": 1.0}), ("soh_k", {"agiz_ac": 0.15, "agiz_e": 0.7}),
          ("soh_g", {"agiz_ac": 0.2, "gulumse": 0.35}), ("soh_o", {"agiz_ac": 0.3, "agiz_o": 0.7})]


def poz_ag(ad, o, p):
    if isinstance(p, str):
        sp = SP[p]
        ag = {"agiz_ac": float(sp[0]), "agiz_o": float(sp[1]), "agiz_e": float(sp[2])}
    else:
        ag = dict(p)
    ko = float(o.get("kose_o", 1.0)); ke = float(o.get("kose_e", 1.0)); ca = float(o.get("cene_a", 0.8))
    out = {}
    for k, x in ag.items():
        out[k] = x * ko if k == "agiz_o" else x * ke if k == "agiz_e" else x * ca if k == "agiz_ac" else x
    return out


def main():
    a = [x for x in sys.argv[1:] if not x.startswith("--")]
    opt = dict(x[2:].split("=", 1) for x in sys.argv[1:] if x.startswith("--"))
    out, ad = a[0], a[1]
    o = json.load(open(OLCU))[ad]
    m = yukle(ad, opt.get("yol"))
    tex = doku(m)
    ipd = float(o["ipd"])
    g = m["g31b"]
    ust = g["dudak_ust"]
    mc = 0.5 * (m["P"][ust[0]] + m["P"][ust[-1]])
    acilar = [float(x) for x in opt.get("aci", "0,30").split(",")]
    olc = float(opt.get("olcek", "1.4"))
    boy = int(opt.get("boy", "220"))
    satir = []
    for aci in acilar:
        R = ON @ rot_y(aci).T
        q = mc @ R.T
        kare = []
        for ad_p, p in POZLAR:
            P2 = uygula(m, poz_karisim(ad, o, poz_ag(ad, o, p)))
            img, _, _ = cizdoku(P2, m["I"], m["UV"], tex, R, (q[0], q[1] + 0.1 * ipd), olc * ipd, boy=boy, isik=True, vc=m["C"])
            im = Image.fromarray(img)
            ImageDraw.Draw(im).text((4, 4), "%s %d" % (ad_p, aci), fill=(255, 255, 0))
            kare.append(np.asarray(im))
        satir.append(np.concatenate(kare, 1))
    Image.fromarray(np.concatenate(satir, 0)).save(out)
    print("ONIZLE", out)


if __name__ == "__main__":
    main()
