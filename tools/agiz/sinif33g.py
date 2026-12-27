#!/usr/bin/env python3
"""G33g AĞIZ İÇİ SINIF ÇİZİMİ (numpy z-tampon, oyundaki poz dönüşümü): her pikselin hangi ağ parçası olduğu renkle —
deri gri, rulo üst turuncu / alt sarı, cep üst mavi / alt camgöbeği, dil eflatun, diş beyaz. Ağız içinde hangi
yüzeyin görüldüğünü (dil görünüyor mu, alt yüzey ne) bulmak için.
  python3 tools/agiz/sinif33g.py <çıktı.png> [--yol=GLB] [--aci=0,20] [--pozlar=A,E,O] ad"""
import os, sys, json
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
import numpy as np
from PIL import Image, ImageDraw
from ortak import yukle, cizdoku, ON, rot_y, agirlik
from sayfa import uygula, poz_karisim

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
SP = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "statik_poz.json")))
RENK = {"deri": (0.55, 0.55, 0.55), "kesik": (0.9, 0.1, 0.1), "kesik2": (0.5, 0.15, 0.6), "rulo_u": (1.0, 0.55, 0.1), "rulo_a": (1.0, 0.95, 0.2), "cep_u": (0.2, 0.3, 1.0),
        "cep_a": (0.1, 0.9, 0.9), "dil": (0.9, 0.2, 0.9), "dis": (1, 1, 1)}


def siniflar(m):
    g = m["g31b"]; I = m["I"]
    n = len(I)
    s = np.array(["deri"] * n, dtype=object)
    kes = np.array(sorted(set(g["dudak_ust"]) | set(g["dudak_alt"])))
    ek0 = g["rulo_tri"][0]
    k1 = np.isin(I[:ek0], kes).any(1)
    s[:ek0][k1] = "kesik"
    v1 = np.unique(I[:ek0][k1])
    k2 = np.isin(I[:ek0], v1).any(1) & ~k1
    s[:ek0][k2] = "kesik2"
    jw = agirlik(m, "Jaw")
    if "DudakAlt" in m["adlar"]:
        jw = jw + agirlik(m, "DudakAlt")
    alt = jw[I].mean(1) > 0.5
    a, b = g["perde_tri"]; s[a:b] = np.where(alt[a:b], "cep_a", "cep_u")
    a, b = g["rulo_tri"]; s[a:b] = np.where(alt[a:b], "rulo_a", "rulo_u")
    if g.get("dil_tri"):
        a, b = g["dil_tri"]; s[a:b] = "dil"
    a, b = g["dis_tri"]; s[a:b] = "dis"
    return s


def main():
    a = [x for x in sys.argv[1:] if not x.startswith("--")]
    opt = dict(x[2:].split("=", 1) for x in sys.argv[1:] if x.startswith("--"))
    out, ad = a[0], a[1]
    o = json.load(open(OLCU))[ad]
    m = yukle(ad, opt.get("yol"))
    s = siniflar(m)
    renk = np.array([RENK[x] for x in s], np.float32)
    ipd = float(o["ipd"])
    ust = m["g31b"]["dudak_ust"]
    mc = 0.5 * (m["P"][ust[0]] + m["P"][ust[-1]])
    ko = float(o.get("kose_o", 1.0)); ke = float(o.get("kose_e", 1.0)); ca = float(o.get("cene_a", 0.8))
    satir = []
    for aci in [float(x) for x in opt.get("aci", "0,20").split(",")]:
        R = ON @ rot_y(aci).T
        q = mc @ R.T
        kare = []
        for p in opt.get("pozlar", "A,E,I,O,U").split(","):
            sp = SP[p]
            ag = {"agiz_ac": float(sp[0]) * ca, "agiz_o": float(sp[1]) * ko, "agiz_e": float(sp[2]) * ke}
            P2 = uygula(m, poz_karisim(ad, o, ag))
            img, _, _ = cizdoku(P2, m["I"], m["UV"], np.zeros((2, 2, 3), np.uint8), R, (q[0], q[1] - 0.05 * ipd), 0.9 * ipd, boy=int(opt.get("boy", "300")),
                                isik=True, renk_tri=renk)
            im = Image.fromarray(img)
            ImageDraw.Draw(im).text((4, 4), "%s %s %d" % (ad, p, aci), fill=(255, 255, 0))
            kare.append(np.asarray(im))
        satir.append(np.concatenate(kare, 1))
    Image.fromarray(np.concatenate(satir, 0)).save(out)
    print("SINIF", out)


if __name__ == "__main__":
    main()
