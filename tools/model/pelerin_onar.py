#!/usr/bin/env python3
"""pelerin_onar.py <girdi.glb> <cikti.glb> [--kol] [--kuru]
--kol: kol kuralı da (yalnız pelerin gibi omuza atılmış giysi; yenli kaftanda geniş yen kolun altında sarkar, kola bağlı
kalmalı). Varsayılan yalnız el kuralı.
Omuzdan pelerin gibi dökülen dış kaftanın kol kemiklerinden kurtarılması. Fatih (0.99.144, Tripo ile yeniden üretilen
model): çizimde dış kaftan omuzlara atılmış, kollar yeşil iç yenlerle önden çıkıyor. Tripo'nun deri bağlaması T-pozda
kolun altında sarkan kaftan köşelerini üst kol / ön kol kemiklerine bağlamış (kol ekseninden 0,12 m'den uzak, kola
bağlı köşe: sol 572, sağ 463; sağlam Nihat2/Halil2'de 0). Kol inince kaftanın yanları kolla birlikte dönüp yırtılıyor,
sivri parçalar dışarı çıkıyordu.
  Köşe: bu yanın üst kol + ön kol payı > 0,02, el + parmak payı < 0,3. Kol ekseni = omuz → dirsek → bilek kırık çizgisi;
  köşenin eksene uzaklığı d. Kolun ALTINDA sarkan köşe (eksenden aşağı) için d 0,06 → 0,10'da, öbür yönlerde 0,10 → 0,14'te
  köşenin ağırlığı yumuşakça (smoothstep) gövde ağırlığına geçer. Gövde ağırlığı = kola hiç bağlı olmayan (iki kolun bütün
  zinciri < 0,02) en yakın 6 köşenin uzaklıkla ağırlıklı ortalaması (kaftanın kendisi ya da altındaki gövde; bacak payı
  da gelir, etek kuralları oyunda ayrıca çalışır). Aynı kural el + parmak payına: el ekseninden (bilek → orta parmak ucu)
  0,06 → 0,10'da (Fatih'in sol etek ucu 0,2-0,5 m aşağıda L_Hand'e bağlıydı). En büyük 4 pay kalır, toplam 1. Konumlar, ağ, animasyonlar aynen;
  dikiş kopyaları aynı ağırlığı alır (denetlenir). Erişimciler yerinde yazılır."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from glb import oku, acc, yaz, dunyalar
from el_onar import yerinde

KOL = ("Upperarm", "Forearm")
EL = ("Hand", "Thumb", "Index", "Middle", "Ring", "Pinky", "Avuc")
ALT = (0.04, 0.07)
YAN = (0.07, 0.10)
EL_R = (0.06, 0.10)    # el ekseninden (bilek → orta parmak ucu)
KOMSU = 6


def smooth(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)


def segment(X, a, c):
    ab = c - a
    t = np.clip(((X - a) @ ab) / max(ab @ ab, 1e-12), 0.0, 1.0)
    q = a[None] + t[:, None] * ab[None]
    return np.linalg.norm(X - q, axis=1), X - q


def main(argv):
    girdi, cikti = argv[0], argv[1]
    kuru = "--kuru" in argv
    kol_kurali = "--kol" in argv
    from scipy.spatial import cKDTree
    j, b = oku(girdi)
    assert len(j["meshes"]) == 1 and len(j["meshes"][0]["primitives"]) == 1
    pr = j["meshes"][0]["primitives"][0]
    V0 = acc(j, b, pr["attributes"]["POSITION"]).astype(float)
    jt = j["accessors"][pr["attributes"]["JOINTS_0"]]["componentType"]
    J = acc(j, b, pr["attributes"]["JOINTS_0"]).astype(int)
    W = acc(j, b, pr["attributes"]["WEIGHTS_0"]).astype(float)
    assert j["accessors"][pr["attributes"]["WEIGHTS_0"]]["componentType"] == 5126
    sk = j["skins"][0]
    ad = [j["nodes"][x]["name"] for x in sk["joints"]]
    nb = len(ad)
    D, _ = dunyalar(j)
    ibm = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    S = np.array([D[x] @ ibm[k] for k, x in enumerate(sk["joints"])])
    Vh = np.c_[V0, np.ones(len(V0))]
    V = np.zeros((len(V0), 3))
    for c in range(4):
        V += W[:, c:c + 1] * np.einsum("nij,nj->ni", S[J[:, c]], Vh)[:, :3]
    P = {a: D[x][:3, 3] for a, x in zip(ad, sk["joints"])}
    Y = np.zeros((len(V), nb))
    for c in range(4):
        np.add.at(Y, (np.arange(len(V)), J[:, c]), W[:, c])
    kol_tum = [k for k, a in enumerate(ad) if a[:2] in ("L_", "R_") and any(s in a for s in KOL + EL)]
    donor = np.nonzero(Y[:, kol_tum].sum(1) < 0.02)[0]
    agac = cKDTree(V[donor])
    Yn = Y.copy()
    say = {}
    for y in ("L_", "R_"):
        if y + "Upperarm" not in P or y + "Forearm" not in P or y + "Hand" not in P:
            print("PELERIN %s kemik yok, atlandi" % y)
            continue
        kol = [k for k, a in enumerate(ad) if a.startswith(y) and any(s in a for s in KOL)]
        el = [k for k, a in enumerate(ad) if a.startswith(y) and any(s in a for s in EL)]
        kw = Y[:, kol].sum(1)
        ew = Y[:, el].sum(1)
        d1, o1 = segment(V, P[y + "Upperarm"], P[y + "Forearm"])
        d2, o2 = segment(V, P[y + "Forearm"], P[y + "Hand"])
        d = np.minimum(d1, d2)
        o = np.where((d1 <= d2)[:, None], o1, o2)
        alt = o[:, 1] < -0.6 * d
        r0 = np.where(alt, ALT[0], YAN[0]); r1 = np.where(alt, ALT[1], YAN[1])
        f = np.where((kw > 0.02) & (ew < 0.3) & kol_kurali, smooth((d - r0) / (r1 - r0)), 0.0)
        # el/parmak payı elden uzak köşede (Fatih: sol etek ucu 0,2-0,5 m aşağıda L_Hand'e bağlıydı; Tripo v1 bağlaması)
        orta = sorted([a for a in P if a.startswith(y + "Middle")])
        uc = P[orta[-1]] if orta else P[y + "Hand"]
        dh, _ = segment(V, P[y + "Hand"], uc)
        fe = np.where(ew > 0.02, smooth((dh - EL_R[0]) / (EL_R[1] - EL_R[0])), 0.0)
        f = np.maximum(f, fe)
        aday = np.nonzero(f > 1e-3)[0]
        if len(aday) == 0:
            say[y] = 0
            continue
        uz, ix = agac.query(V[aday], k=KOMSU)
        g = 1.0 / np.maximum(uz, 1e-4)
        g /= g.sum(1, keepdims=True)
        hedef = np.einsum("nk,nkb->nb", g, Y[donor[ix]])
        Yn[aday] = (1 - f[aday, None]) * Y[aday] + f[aday, None] * hedef
        say[y] = len(aday)
        print("PELERIN %s aday=%d tam=%d el_kaynakli=%d" % (y, len(aday), int((f[aday] > 0.999).sum()), int((fe[aday] > 1e-3).sum())))
    # dikiş kopyaları (aynı konum) tek ağırlık: değişen grubun bütün üyeleri grubun ortalamasını alır
    _, grp = np.unique(np.round(V0, 6), axis=0, return_inverse=True)
    grp = grp.ravel()
    deg = np.nonzero(np.abs(Yn - Y).max(1) > 1e-9)[0]
    for gi in np.unique(grp[deg]):
        uy = np.nonzero(grp == gi)[0]
        if len(uy) > 1:
            Yn[uy] = Yn[uy].mean(0)
    Jn, Wn = J.copy(), W.copy()
    deg = np.nonzero(np.abs(Yn - Y).max(1) > 1e-9)[0]
    for i in deg:
        en = np.argsort(-Yn[i])[:4]
        w = Yn[i, en]; w = np.where(w > 1e-6, w, 0.0)
        Jn[i] = en; Wn[i] = w / w.sum()
    fark = 0
    for gi in np.unique(grp[deg]):
        uy = np.nonzero(grp == gi)[0]
        a0 = {int(x): w for x, w in zip(Jn[uy[0]], Wn[uy[0]]) if w > 1e-7}
        for i in uy[1:]:
            ai = {int(x): w for x, w in zip(Jn[i], Wn[i]) if w > 1e-7}
            if set(ai) != set(a0) or max(abs(ai[k] - a0[k]) for k in a0) > 1e-4:
                fark += 1
    print("PELERIN dikis_farki=%d degisen=%d" % (fark, len(deg)))
    if kuru:
        return 0
    yerinde(j, b, pr["attributes"]["JOINTS_0"], Jn.astype(np.uint16 if jt == 5123 else np.uint8))
    yerinde(j, b, pr["attributes"]["WEIGHTS_0"], Wn.astype(np.float32))
    gecici = cikti + ".gecici"
    yaz(gecici, j, b)
    j2, b2 = oku(gecici)
    p2 = j2["meshes"][0]["primitives"][0]
    W2 = acc(j2, b2, p2["attributes"]["WEIGHTS_0"]).astype(float)
    V2 = acc(j2, b2, p2["attributes"]["POSITION"]).astype(float)
    toplam = np.abs(W2.sum(1) - 1).max()
    print("PELERIN agirlik_toplam_sapma=%.1e konum_farki=%.1e" % (toplam, np.abs(V2 - V0).max()))
    if toplam > 1e-4 or not np.isfinite(W2).all() or np.abs(V2 - V0).max() > 1e-6 or fark:
        os.remove(gecici)
        print("PELERIN HATA cikti tutarsiz, yazilmadi")
        return 2
    os.replace(gecici, cikti)
    print("PELERIN TAMAM")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
