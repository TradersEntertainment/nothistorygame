#!/usr/bin/env python3
"""G33b TURUNCU DUDAK KÖKÜ ölçüsü. Ağız çevresindeki deri köşelerinin (oyundaki kural: cep (COLOR_0 alfa 253/254)
merkezine uzaklığı < 2 × cep yarıçapı, cep merkezinin 0,5 yarıçap gerisinden önde, cep/diş değil) köşe normali geriye
(−X, başın içine) bakıyorsa: kişi ışığa sırtını verdiğinde (gün batımı, meşale) toon ışıkta yalnız bu yüzey aydınlanır.
Önden (0°) dokulu çizim, ışık arkadan-yukarıdan, toon eşik: ağız çevresinde (ağız ortası ± 0,35 yüz boyu) aydınlık piksel
sayısı, normal düzeltmesi (g_deri_yuz.gd agiz_ic NORMAL_DUZELT: geriye bakan normal ön eksene göre yansıtılır) önce|sonra.
  python3 tools/agiz/turuncu.py [--kare=<png>] [ad...]
Satır: TURUNCU model=<ad> geri_normal=<köşe> isikli_once=<piksel> isikli_sonra=<piksel>"""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import aciklik as A
from ortak import yukle, cizdoku, ON, doku

L = np.array([-0.7, 0.45, 0.3]); L /= np.linalg.norm(L)


def duzelt_maske(m):
    C = m["C"]; P = m["P"]; N = m["N"]
    a = np.round(C[:, 3] * 255).astype(int)
    cep = (a == 253) | (a == 254)
    if not cep.any():
        return np.zeros(len(P), bool)
    mrk = P[cep].mean(0)
    r = max(np.linalg.norm(P[cep] - mrk, axis=1).max() * 2.0, 0.001)
    aday = ((a <= 200) | (a == 255)) & (np.linalg.norm(P - mrk, axis=1) < r)
    return aday & (N[:, 0] < 0.0) & (P[:, 0] > mrk[0] - r * 0.5) & (np.abs(P[:, 1] - mrk[1]) < r * 0.2)


def isikli(m, N, H, mc, tex, boy=200):
    q = mc @ ON.T; ol = H * 0.35
    img, tid, bar = cizdoku(m["P"], m["I"], m["UV"], tex, ON, (q[0], q[1]), ol, boy=boy, isik=False, vc=m["C"])
    I = m["I"]; msk = tid >= 0; t = tid[msk]; b = bar[msk]
    n = N[I[t, 0]] * b[:, :1] + N[I[t, 1]] * b[:, 1:2] + N[I[t, 2]] * b[:, 2:3]
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    acik = n @ L > 0.0
    lam = acik.astype(float) * 0.75 + 0.25
    f = img.astype(float); f[msk] = f[msk] * lam[:, None] * np.array([1.2, 0.85, 0.6])
    say = np.zeros(msk.shape, bool); say[msk] = acik
    # yalnız yüzün ön ortası (yanak/kulak kenarı silüet ışığı sayılmaz): orta %60 sütun
    say[:, :int(boy * 0.2)] = False; say[:, int(boy * 0.8):] = False
    return int(say.sum()), np.clip(f, 0, 255).astype(np.uint8)


def main():
    kare = None; adlar = []
    for a in sys.argv[1:]:
        if a.startswith("--kare="):
            kare = a[7:]
        else:
            adlar.append(a)
    olc = json.load(open(A.OLCU))
    adlar = adlar or sorted(a for a, r in olc.items() if r.get("yuz"))
    sat = []; top0 = top1 = 0
    for ad in adlar:
        m = yukle(ad)
        if not m["g31b"].get("perde_tri"):
            continue
        H, mc = A.yuz_boyu(m, olc[ad])
        tex = doku(m)
        s = duzelt_maske(m)
        N1 = m["N"].copy(); N1[s, 0] *= -1
        a0, i0 = isikli(m, m["N"], H, mc, tex)
        a1, i1 = isikli(m, N1, H, mc, tex)
        top0 += a0; top1 += a1
        print("TURUNCU model=%s geri_normal=%d isikli_once=%d isikli_sonra=%d" % (ad, int(s.sum()), a0, a1), flush=True)
        if kare:
            sat.append(np.concatenate([i0, i1], 1))
    print("TURUNCU_TOPLAM model=%d isikli_once=%d isikli_sonra=%d" % (len(adlar), top0, top1))
    if kare and sat:
        from PIL import Image
        Image.fromarray(np.concatenate(sat, 0)).save(kare)


if __name__ == "__main__":
    main()
