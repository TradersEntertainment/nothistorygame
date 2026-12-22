#!/usr/bin/env python3
"""agizR tur 3 (C ölçüsü): O/U açıklığının ağız köşelerine göre YANA KAYMASI. kose_ou.py D'si (|Al − Ar| / A) açıklığın
KENDİ sınır kutusu ortasına göre ölçülür: yana kaymış ama kendi içinde simetrik açıklık D ≈ 0 verir (kör inceleme tur 1–2:
hikmet yakın "K 0,97'de yuvarlama yana kaymış, çarpık"; r2 D ,039). Burada ek olarak
  K = (açıklık sınır kutusu ortası − iki dudak köşesinin izdüşüm ortası) / köşe arası izdüşüm genişliği   (işaretli)
ve kapsam = açıklığın yatay eni / köşe arası (yana dönük açıklık daralması). Açılar 0, ±14, ±28, ±40 (yakın kamera 0,25 rad +
baş dönüşü). Kullanım: python3 -I tests/_agizR/kose_kayma.py <model> <on,ic> [<on,ic> ...]   (taban 0.16,-0.26 kendiliğinden)"""
import json, os, sys
K0 = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402
import kose_ou as KO  # noqa: E402
from ortak import yukle, doku, cizdoku, ON, rot_y  # noqa: E402
from sayfa import uygula, poz_karisim  # noqa: E402

ACI = (0, 14, -14, 28, -28, 40, -40)


def olc(ad, o, m, tex, pz, aci, boy=300):
    g = m["g31b"]; ipd = float(o["ipd"])
    ust = np.array(g["dudak_ust"]); alt = np.array(g["dudak_alt"])
    mc = 0.5 * (m["P"][ust[len(ust) // 2]] + m["P"][alt[len(alt) // 2]])
    deri = int(g.get("rulo_tri", [len(m["I"])])[0])
    P2 = uygula(m, poz_karisim(ad, o, KO.poz_ag(o, pz)))
    R = ON @ rot_y(aci).T; q = mc @ R.T; olcek = 0.75 * ipd
    merkez = (q[0], q[1] + 0.05 * ipd)
    img, tid, _ = cizdoku(P2, m["I"], m["UV"], tex, R, merkez, olcek, boy=boy, isik=True, vc=m["C"])
    a = KO.aciklik(tid, deri)
    dud = np.concatenate([ust, alt])
    Q = P2[dud] @ R.T
    sx = (Q[:, 0] - merkez[0]) / olcek * (boy / 2) + boy / 2
    kl, kr = sx.min(), sx.max()
    ys, xs = np.nonzero(tid >= deri)
    if len(xs) < 5:
        return a["D"], 0.0, 0.0
    cx = 0.5 * (xs.min() + xs.max())
    return a["D"], (cx - 0.5 * (kl + kr)) / max(kr - kl, 1e-6), (xs.max() - xs.min() + 1) / max(kr - kl, 1e-6)


def main():
    ad = sys.argv[1]
    ciftler = [KO.TABAN] + [tuple(float(v) for v in s.split(",")) for s in sys.argv[2:]]
    olc0 = dict(json.load(open(KO.TD.OLCU))[ad])
    m = yukle(ad); tex = doku(m)
    for on, ic in ciftler:
        o = KO.kur(olc0, on, ic)
        sat = []
        kmax = 0.0
        for pz in ("O", "U"):
            for a in ACI:
                d, k, kap = olc(ad, o, m, tex, pz, a)
                sat.append("%s%+d D=%.3f K=%+.3f kap=%.2f" % (pz, a, d, k, kap))
                if a:
                    kmax = max(kmax, abs(k))
        print("KAYMA model=%s on=%.2f ic=%.2f Kmax=%.3f | %s" % (ad, on, ic, kmax, " | ".join(sat)))


if __name__ == "__main__":
    main()
