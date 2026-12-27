#!/usr/bin/env python3
"""G33e ÜNLÜ BOŞLUĞU DOLGUSU (vizem çizelgesi sonrası; çizelge/zarf kökü).

Kök (Fatih 43o "Edepli": ağız 0,53–0,99 sn kapalıya yakın, ~0,2 sn gecikme): zorlamalı hizalayıcı (hmm.py) bazı satırlarda
UZUN bir ünsüze (burada p, 0,53–1,00 sn) sesli, yüksek bir ünlü parçasını yutuyor; hizala.py uzun m/b/p'yi en sessiz
pencerede kapatıp önünü/arkasını ORTA yapıyor. Oyunda ORTA'nın çenesi UNSUZ_TAVAN (0,15) ile sınırlı: ses yüksekken
(0,66–0,73 sn, satır tepesinin −5 dB'i) ağız kapalıya yakın kalıyor. Aynı kök başka satırlarda da var (tarama: satır
sayısı ve süre rapora yazılır).

Kural (satır başına, sesten: hmm.ozellik enerji + seslilik): ünlü OLMAYAN ardışık vizem öbeği (ORTA/DIS/F/KAPALI) ya da
DINLENME aralığı UZUN (≥ OBEK_EN_AZ sn) ise içindeki YÜKSEK (e ≥ ESIK dB) ve SESLİ (seslilik ≥ SES_ESIK) ardışık kareler
(≥ KOS_EN_AZ sn) yutulmuş ünlüdür: o aralığa en yakın ünlü anahtar karesinin vizemi konur (bitişte öbeğin o andaki vizemi
geri gelir). KAPALI aralığının (m/b/p tam kapanma) içi dokunulmaz. Kısa ünsüzler (normal hece) değişmez.

Kullanım: dolgu33e.py <giriş vizem_<dil>.bin> <çıkış .bin> [--dil tr] [--is 4] [--rapor dosya]"""
import os, sys, struct
from concurrent.futures import ProcessPoolExecutor
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hizala as H
import hmm as M

OBEK_EN_AZ = 0.15
ESIK = -11.0
SES_ESIK = 0.45
KOS_EN_AZ = 0.04
UNLU = set(H.UNLU_VZ)


def dolgu(kar, e, ses):
    """kar [(t, vz, g)] → (yeni kar, eklenen [(t0, t1, vz)])"""
    A = M.ADIM; o = M.WIN / 2 / M.SR
    T = len(e)
    sure = T * A
    n = len(kar)
    son = [kar[i + 1][0] if i + 1 < n else sure for i in range(n)]
    # öbekler
    obek = []
    i = 0
    while i < n:
        vz = kar[i][1]
        if vz in UNLU:
            i += 1; continue
        if vz == H.DINLENME:
            if i + 1 < n:     # satır sonu dinlenmesi hariç
                obek.append((i, i))
            i += 1; continue
        j = i
        while j + 1 < n and kar[j + 1][1] not in UNLU and kar[j + 1][1] != H.DINLENME:
            j += 1
        obek.append((i, j)); i = j + 1
    yuksek = (e >= ESIK) & (ses >= SES_ESIK)
    unlu_k = [(kar[k][0], son[k], kar[k][1]) for k in range(n) if kar[k][1] in UNLU]
    ek = []
    for a, b in obek:
        t0, t1 = kar[a][0], son[b]
        if t1 - t0 < OBEK_EN_AZ:
            continue
        kapali = [(kar[k][0], son[k]) for k in range(a, b + 1) if kar[k][1] == H.KAPALI]
        f0 = max(0, int(np.ceil((t0 - o) / A))); f1 = min(T, int(np.floor((t1 - o) / A)))
        if f1 <= f0:
            continue
        y = yuksek[f0:f1].copy()
        for ka, kb in kapali:
            ia = max(0, int((ka - o) / A) - f0); ib = min(len(y), int(np.ceil((kb - o) / A)) - f0)
            if ib > ia:
                y[ia:ib] = False
        k = 0
        while k < len(y):
            if not y[k]:
                k += 1; continue
            m = k
            while m < len(y) and y[m]:
                m += 1
            if (m - k) * A >= KOS_EN_AZ - 1e-9:
                ta = (f0 + k) * A + o; tb = min((f0 + m) * A + o, t1)
                tc = 0.5 * (ta + tb)
                if unlu_k:
                    dist = [max(u0 - tc, tc - u1, 0.0) for u0, u1, _ in unlu_k]
                    vz = unlu_k[int(np.argmin(dist))][2]
                else:
                    vz = H.ACIK
                g = int(np.clip((float(np.max(e[f0 + k:f0 + m])) + 24.0) / 24.0, 0.15, 1.0) * 255)
                ek.append((ta, tb, vz, g))
            k = m
    if not ek:
        return kar, []
    yeni = list(kar)
    ts = [t for t, _, _ in kar]
    for ta, tb, vz, g in ek:
        # tb'de geri gelecek vizem: kar'da tb'den önceki son kare (asıl çizelge)
        idx = int(np.searchsorted(ts, tb, side="right")) - 1
        geri = kar[idx]
        yeni.append((ta, vz, g))
        if idx + 1 >= n or kar[idx + 1][0] > tb + 1e-6:
            yeni.append((tb, geri[1], geri[2]))
    # aynı anda iki kare: eklenen önce gelir (sonraki eşleşme); kararlı sıra
    yeni.sort(key=lambda x: x[0])
    # ardışık aynı zaman: sonuncusu kalsın
    out = []
    for x in yeni:
        if out and abs(out[-1][0] - x[0]) < 1e-6:
            out[-1] = x
        else:
            out.append(x)
    return out, [(ta, tb, vz) for ta, tb, vz, _ in ek]


def _is(a):
    an, kar, dil = a
    try:
        x = H.ses_oku(H.ses_yolu(an, dil))
        F, e = M.ozellik(x)
        ses = F[:, 13] / 3.0
        yeni, ek = dolgu(kar, e, ses)
        return an, yeni, ek, ""
    except Exception as ex:   # noqa: BLE001
        return an, kar, [], repr(ex)


def main(argv):
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("giris"); ap.add_argument("cikis")
    ap.add_argument("--dil", default="tr"); ap.add_argument("--is", dest="isci", type=int, default=4)
    ap.add_argument("--rapor", default="")
    ap.add_argument("--yalniz", default="")
    a = ap.parse_args(argv)
    d, zms = H.ikili_oku(a.giris)
    anahtar = sorted(d) if not a.yalniz else a.yalniz.split(",")
    sonuc = {}
    hata = []
    satir = 0; sure = 0.0; adet = 0
    rap = []
    with ProcessPoolExecutor(a.isci) as ex:
        for an, yeni, ek, h in ex.map(_is, [(k, d[k][0], a.dil) for k in anahtar], chunksize=16):
            if h:
                hata.append((an, h))
            sonuc[an] = yeni
            if ek:
                satir += 1; adet += len(ek); sure += sum(tb - ta for ta, tb, _ in ek)
                rap.append("%s %s" % (an, " ".join("%.2f-%.2f:%s" % (ta, tb, H.VZ_AD[v][:3]) for ta, tb, v in ek)))
    kay = [(k, sonuc.get(k, d[k][0]), d[k][1]) for k in sorted(d)]
    H.ikili_yaz(a.cikis, kay)
    ozet = "DOLGU33E dil=%s satir=%d/%d ek=%d sure=%.1f sn hata=%d" % (a.dil, satir, len(anahtar), adet, sure, len(hata))
    print(ozet)
    for an, h in hata[:10]:
        print("  HATA", an, h)
    if a.rapor:
        open(a.rapor, "w", encoding="utf-8").write(ozet + "\n" + "\n".join(rap) + "\n")


if __name__ == "__main__":
    main(sys.argv[1:])
