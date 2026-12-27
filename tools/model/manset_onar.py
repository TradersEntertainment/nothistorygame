#!/usr/bin/env python3
"""manset_onar.py <girdi.glb> <cikti.glb> [--yan L_,R_] [--tavan 0.3] [--yumusat N] [--kuru]
Manşet (yen ucu) köşeleri el kemiğine fazla bağlıysa el bükülünce manşet elle birlikte çekilir ve bileğin altında ayrı bir
yaprak gibi katlanır. Nihat2 (0.99.144 inceleme 11, "manşet elin altında ayrı sarkıyor"): sol manşetin köşelerinde el payı
0,34-0,83; temiz sağ manşette 0,02-0,38.
Bilek bandındaki (el kemiği kökünden ön kol ekseni boyunca -BAND_GERI..+BAND_ILERI m) KUMAŞ köşelerinin el tarafı payı
(Hand + parmak zincirleri) tavana indirilir; artan pay ön kol bükülme kemiğine (ForearmTwist02, yoksa Forearm) geçer.
Kumaş/ten ayrımı dokudan: köşeye değen üçgenlerin (üçgen ortası UV) ten rengi olmayanlarının oranı. Ten köşeleri (el
derisi), bandın dışı, ağ, köşe sırası ve animasyonlar aynen kalır; dikiş kopyaları (aynı konum) aynı ağırlığı alır.
--yumusat N: bandın kumaş köşeleri (dikiş kopyaları tek düğüm) N tur Taubin (0,5 / -0,53) ile ağ komşularına göre
yumuşatılır, bandın kenarı ve ten köşeleri yerinde kalır; yumuşayan köşelerin ve komşularının normalleri yeniden
hesaplanır. Nihat2'nin sol manşeti modelde katlı (dinlenme pozunda da bileğin altında beyaz yaprak + iç karanlık).
Erişimciler yerinde yazılır (dosya boyu değişmez)."""
import sys, os, io
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from glb import oku, acc, yaz, dunyalar
from el_onar import yerinde

PARMAK = ["Thumb", "Index", "Middle", "Ring", "Pinky", "Avuc"]
BAND_GERI = 0.04
BAND_ILERI = 0.04
TAVAN_KARISIK = 0.35  # kumaşla ten sınırındaki köşeler (üçgenlerinin en az %40'ı kumaş): manşet ucu elin üstüne
#                       taşıyorsa (Nihat2 sol) ucu da ön kolla gitsin, gerilme ten tarafında kalsın
KARISIK_ORAN = 0.4


def ten_mi(c):
    # ten: kırmızı yeşilden belirgin yüksek (açık ten 244,181,146; gölgeli 118,69,52). Sıcak ışıklı beyaz gömlek
    # (218,201,173) ve gri/kara kumaş ten değil.
    r, g, b = float(c[0]), float(c[1]), float(c[2])
    return r - g > 35.0 and r - b > 50.0


def main(argv):
    girdi, cikti = argv[0], argv[1]
    yanlar = ["L_", "R_"]
    if "--yan" in argv:
        yanlar = argv[argv.index("--yan") + 1].split(",")
    tavan = float(argv[argv.index("--tavan") + 1]) if "--tavan" in argv else 0.3
    kuru = "--kuru" in argv
    yumusat = int(argv[argv.index("--yumusat") + 1]) if "--yumusat" in argv else 0
    j, b = oku(girdi)
    assert len(j["meshes"]) == 1 and len(j["meshes"][0]["primitives"]) == 1
    pr = j["meshes"][0]["primitives"][0]
    V = acc(j, b, pr["attributes"]["POSITION"]).astype(float)
    UV = acc(j, b, pr["attributes"]["TEXCOORD_0"]).astype(float)
    IX = acc(j, b, pr["indices"]).astype(int).reshape(-1, 3)
    jt = j["accessors"][pr["attributes"]["JOINTS_0"]]["componentType"]
    J = acc(j, b, pr["attributes"]["JOINTS_0"]).astype(int)
    W = acc(j, b, pr["attributes"]["WEIGHTS_0"]).astype(float)
    assert j["accessors"][pr["attributes"]["WEIGHTS_0"]]["componentType"] == 5126
    sk = j["skins"][0]
    ad = [j["nodes"][x]["name"] for x in sk["joints"]]
    ki = {a: k for k, a in enumerate(ad)}
    ibm = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    B = {a: np.linalg.inv(ibm[k]) for k, a in enumerate(ad)}
    # doku: üçgen ortası UV'den renk
    mat = j["materials"][pr["material"]]
    ti = mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    im = j["images"][j["textures"][ti]["source"]]
    if "bufferView" in im:
        bv = j["bufferViews"][im["bufferView"]]
        o = bv.get("byteOffset", 0)
        doku = Image.open(io.BytesIO(bytes(b[o:o + bv["byteLength"]])))
    else:
        doku = Image.open(os.path.join(os.path.dirname(girdi), im["uri"]))
    px = np.array(doku.convert("RGB"))
    h_, w_ = px.shape[:2]
    uvc = UV[IX].mean(1)
    renk = px[np.clip((uvc[:, 1] * h_).astype(int), 0, h_ - 1), np.clip((uvc[:, 0] * w_).astype(int), 0, w_ - 1)]
    kumas_u = np.array([not ten_mi(c) for c in renk])
    # konum grupları (dikiş kopyaları)
    _, grp = np.unique(np.round(V, 6), axis=0, return_inverse=True)
    grp = grp.ravel()
    ng = grp.max() + 1
    say = np.zeros(ng)
    kum = np.zeros(ng)
    for k in range(3):
        np.add.at(say, grp[IX[:, k]], 1.0)
        np.add.at(kum, grp[IX[:, k]], kumas_u.astype(float))
    oran_g = np.where(say > 0, kum / np.maximum(say, 1), 0.0)
    Jn, Wn = J.copy(), W.copy()
    Vg = np.zeros((ng, 3))
    Vg[grp] = V
    komsu = [set() for _ in range(ng)]
    for tri in IX:
        g3 = grp[tri]
        for a_, b_ in ((0, 1), (1, 2), (2, 0)):
            if g3[a_] != g3[b_]:
                komsu[g3[a_]].add(g3[b_])
                komsu[g3[b_]].add(g3[a_])
    bolge = set()
    for y in yanlar:
        el = y + "Hand"
        on = y + "ForearmTwist02" if (y + "ForearmTwist02") in ki else y + "Forearm"
        eltaraf = [ki[a] for a in ad if a.startswith(y) and (a == el or any(a.startswith(y + p) for p in PARMAK))]
        kol = eltaraf + [ki[a] for a in ad if a.startswith(y + "Forearm")]
        bilek = B[el][:3, 3]
        dirsek = B[y + "Forearm"][:3, 3]
        ax = (bilek - dirsek) / np.linalg.norm(bilek - dirsek)
        t = (V - bilek) @ ax
        kw = (np.isin(J, kol) * W).sum(1)
        pay = (np.isin(J, eltaraf) * W).sum(1)
        aday = np.nonzero((t > -BAND_GERI) & (t < BAND_ILERI) & (kw > 0.5))[0]
        degisen, once, sonra = 0, [], []
        for i in aday:
            fr = oran_g[grp[i]]
            if fr >= 0.999:
                cap = tavan
            elif fr >= KARISIK_ORAN - 1e-9:
                cap = TAVAN_KARISIK
            else:
                continue
            if pay[i] <= cap + 1e-6:
                continue
            d = {}
            for jj, ww in zip(J[i], W[i]):
                if ww <= 1e-7:
                    continue
                jj = int(jj)
                if jj in eltaraf:
                    ww *= cap / pay[i]
                d[jj] = d.get(jj, 0.0) + ww
            d[ki[on]] = d.get(ki[on], 0.0) + (pay[i] - cap)
            en = sorted(d.items(), key=lambda x: -x[1])[:4]
            tw = sum(w for _, w in en)
            Jn[i] = [x for x, _ in en] + [0] * (4 - len(en))
            Wn[i] = [w / tw for _, w in en] + [0.0] * (4 - len(en))
            once.append(pay[i])
            sonra.append(float(sum(w for x, w in zip(Jn[i], Wn[i]) if x in eltaraf)))
            degisen += 1
        if yumusat:
            yb = [int(grp[i]) for i in aday if oran_g[grp[i]] >= KARISIK_ORAN - 1e-9 and -0.03 < t[i] < 0.03]
            bolge.update(yb)
        print("MANSETONAR %s band_kose=%d kumas=%d degisen=%d el_payi_once_max=%.2f ort=%.2f sonra_max=%.2f" % (
            y, len(aday), int((oran_g[grp[aday]] >= KARISIK_ORAN - 1e-9).sum()), degisen, max(once or [0]), float(np.mean(once or [0])),
            max(sonra or [0])))
    Vn = V.copy()
    NR = acc(j, b, pr["attributes"]["NORMAL"]).astype(float)
    Nn = NR.copy()
    if yumusat and bolge:
        bl = sorted(bolge)
        G0 = Vg.copy()
        for _ in range(yumusat):
            for lam in (0.5, -0.53):
                yeni = Vg.copy()
                for g in bl:
                    if komsu[g]:
                        yeni[g] = Vg[g] + lam * (Vg[list(komsu[g])].mean(0) - Vg[g])
                Vg = yeni
        Vn = Vg[grp]
        # normaller: yumuşayan düğümler ve komşuları
        etk = set(bl)
        for g in bl:
            etk |= komsu[g]
        P0, P1, P2 = Vn[IX[:, 0]], Vn[IX[:, 1]], Vn[IX[:, 2]]
        fn = np.cross(P1 - P0, P2 - P0)
        gn = np.zeros((ng, 3))
        for k in range(3):
            np.add.at(gn, grp[IX[:, k]], fn)
        for i in np.nonzero(np.isin(grp, list(etk)))[0]:
            n_ = gn[grp[i]]
            if np.linalg.norm(n_) > 1e-12:
                Nn[i] = n_ / np.linalg.norm(n_)
        kay = np.linalg.norm(Vg - G0, axis=1)
        print("MANSETONAR yumusat tur=%d dugum=%d kayma_max=%.4f ort=%.4f normal=%d" % (
            yumusat, len(bl), kay.max(), kay[bl].mean(), int(np.isin(grp, list(etk)).sum())))
    # dikiş kopyaları aynı ağırlığı almalı
    fark = 0
    for g in np.unique(grp[np.nonzero((Jn != J).any(1) | (np.abs(Wn - W) > 1e-9).any(1))[0]]):
        uy = np.nonzero(grp == g)[0]
        a0 = {int(x): w for x, w in zip(Jn[uy[0]], Wn[uy[0]]) if w > 1e-7}
        for i in uy[1:]:
            ai = {int(x): w for x, w in zip(Jn[i], Wn[i]) if w > 1e-7}
            if set(ai) != set(a0) or max(abs(ai[k] - a0[k]) for k in a0) > 1e-5:
                fark += 1
    print("MANSETONAR dikis_farki=%d" % fark)
    if kuru:
        return 0
    yerinde(j, b, pr["attributes"]["JOINTS_0"], Jn.astype(np.uint16 if jt == 5123 else np.uint8))
    yerinde(j, b, pr["attributes"]["WEIGHTS_0"], Wn.astype(np.float32))
    if yumusat:
        yerinde(j, b, pr["attributes"]["POSITION"], Vn.astype(np.float32))
        yerinde(j, b, pr["attributes"]["NORMAL"], Nn.astype(np.float32))
        pa = j["accessors"][pr["attributes"]["POSITION"]]
        pa["min"] = [float(x) for x in Vn.min(0)]
        pa["max"] = [float(x) for x in Vn.max(0)]
    gecici = cikti + ".gecici"
    yaz(gecici, j, b)
    j2, b2 = oku(gecici)
    p2 = j2["meshes"][0]["primitives"][0]
    W2 = acc(j2, b2, p2["attributes"]["WEIGHTS_0"]).astype(float)
    V2 = acc(j2, b2, p2["attributes"]["POSITION"]).astype(float)
    toplam = np.abs(W2.sum(1) - 1).max()
    print("MANSETONAR agirlik_toplam_sapma=%.1e konum_farki=%.1e" % (toplam, np.abs(V2 - Vn).max()))
    if toplam > 1e-4 or not np.isfinite(W2).all() or np.abs(V2 - Vn).max() > 1e-6 or fark:
        os.remove(gecici)
        print("MANSETONAR HATA cikti tutarsiz, yazilmadi")
        return 2
    os.replace(gecici, cikti)
    print("MANSETONAR TAMAM")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
