#!/usr/bin/env python3
"""G33c KESİK ↔ BOYALI DUDAK ölçüsü. Yüzlü GLB'nin kesik çizgisi (g31b dudak_ust köşeleri, dinlenme) dokudaki boyalı dudak
alanıyla karşılaştırılır (tools/yuz/agiz3.py dudak_cizgi: önden ışınla sütun başına renk profili; deri ekleri hariç).
Ağız ortası sütunlarında (|u| < 0,6):
  sapma   : |kesik − boyalı kırmızı alanın ortası| / boyalı kalınlık (0 = tam ortadan, 0,5 = kırmızının kenarında)
  koyu    : |kesik − koyu çizgi| / ipd
  kirmizi : boyalı kırmızı bulundu mu (bıyık/sakal örtüyorsa hayır: sapma ölçülmez)
Satır: KESIK model=<ad> kirmizi=<0|1> sapma_ort=<..> sapma_en=<..> koyu_ort=<..> (ipd)
Kullanım: kesik_olc.py [--yol=<dizin>] ad ...   (--yol: <dizin>/<ad>.glb; yoksa assets/models/g/kadro)"""
import os, sys, json
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
import numpy as np
from ortak import yukle, doku, agirlik
import agiz3 as A3

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")


def olc(ad, yol=None):
    m = yukle(ad, yol)
    o = json.load(open(OLCU))[ad]
    ex = m["g31b"]
    ipd = o["ipd"]
    ust = np.array(ex["dudak_ust"])
    A = [np.array(p) for p in o["agiz3"]]
    if A[0][2] < A[2][2]:
        A = [A[2], A[1], A[0]]
    zm = 0.5 * (A[0][2] + A[2][2]); W = 0.5 * abs(A[0][2] - A[2][2])
    # deri üçgenleri (ek alanlar hariç)
    at = np.zeros(len(m["I"]), bool)
    for k in ("perde_tri", "dis_tri", "kapak_tri", "rulo_tri", "dil_tri"):
        if k in ex:
            at[ex[k][0]:ex[k][1]] = True
    m0 = dict(P=m["P"], I=m["I"], UV=m["UV"])
    tm = m["P"][m["I"]].mean(1)
    wh = agirlik(m, "Head")
    for k in ("Jaw", "Agiz_R", "Agiz_L", "DudakUst", "DudakAlt"):
        if k in m["adlar"]:
            wh = wh + agirlik(m, k)
    aday = np.nonzero(~at & (np.abs(tm[:, 2] - zm) < 1.7 * W + 0.1 * ipd) & (np.abs(tm[:, 1] - A[1][1]) < 0.8 * ipd)
                      & (wh[m["I"]].min(1) >= 0.3))[0]
    def hedef_y(z):
        t = (z - zm) / max(W, 1e-6)
        yk = 0.5 * (A[0][1] + A[2][1])
        return A[1][1] + (yk - A[1][1]) * t * t
    from yuz import doku_filtre
    tex = doku(m)
    dc = A3.dudak_cizgi(m0, aday, doku_filtre(tex), A, zm, W, ipd, hedef_y)
    # kesik çizgisi (z → y) dinlenmede
    Pk = m["P"][ust]
    sr = np.argsort(Pk[:, 2])
    us = dc["u"]
    zs = zm + us * W
    yk = np.interp(zs, Pk[sr, 2], Pk[sr, 1])
    Y0 = dc["Y0"][0]
    yk_rel = yk - Y0
    orta = np.abs(us) < 0.6
    koyu = np.abs(yk_rel - dc["y_k"])[orta] / ipd
    if dc["kirmizi"]:
        ok = orta & np.isfinite(dc["y_ust"]) & np.isfinite(dc["y_alt"])
        kal = np.maximum(dc["y_ust"] - dc["y_alt"], 1e-9)
        sap = np.abs(yk_rel - 0.5 * (dc["y_ust"] + dc["y_alt"])) / kal
        sap = sap[ok]
    else:
        sap = np.array([np.nan])
    return dict(kirmizi=int(dc["kirmizi"]), sapma_ort=float(np.nanmean(sap)) if np.isfinite(sap).any() else float("nan"),
                sapma_en=float(np.nanmax(sap)) if np.isfinite(sap).any() else float("nan"), koyu_ort=float(np.mean(koyu)))


if __name__ == "__main__":
    yol = None
    adlar = []
    for a in sys.argv[1:]:
        if a.startswith("--yol="):
            yol = a[6:]
        else:
            adlar.append(a)
    for ad in adlar:
        r = olc(ad, os.path.join(yol, ad + ".glb") if yol else None)
        print("KESIK model=%s kirmizi=%d sapma_ort=%.3f sapma_en=%.3f koyu_ort=%.3f" % (ad, r["kirmizi"], r["sapma_ort"],
              r["sapma_en"], r["koyu_ort"]), flush=True)
