#!/usr/bin/env python3
"""Parmak yelpazesi onarımı (0.99.144, yeni Fatih): parmaklar ayrık çıksın diye açık elle çizilen modelde bağ pozunda işaret ile
serçe arası 44–47° açık kalıyordu (öbür kadro modellerinde 5–20°). Tripo animasyonlarında parmak izi yok, GDeri/Kavrama
parmakları bağ pozundan yalnız kıvırır (yanlara toplamaz): sarkan el, okurken ve rahat dururken yelpaze gibi açık görünüyordu.
Bu araç bağ pozunda İşaret, Yüzük ve Serçe zincirlerini kök boğumları (Finger1) çevresinde avuç normali ekseninde döndürür;
orta parmak ve başparmak yerinde kalır. Köşeler doğrusal deriyle taşınır, ters bağ matrisleri, yerel dönüşler ve animasyon
izleri avuc_cevir.bag_cevir ile aynı yoldan yazılır.
Açılar avuç düzleminde orta parmağa göre ölçülür (+ işaret tarafı). Hedef: --hedef=I,R,P (derece; varsayılan 2,-3,-6: Nihat2 +2/−4/−7).
Komşu parmakların derisi birbirine girmesin: dönüş, her boğum boyu dilimde en dar yan aralık ≥ ARALIK olana dek küçültülür.
Başparmak da (Thumb1 zinciri, kökü çevresinde en kısa dönüşle) avuç düzleminde orta parmağa göre YAN, avuç normaline doğru
NORMAL derece yöne çevrilir (--basparmak=40,22; Fatih 59/35 idi, öbür modeller ≈ 30/15); ucun işaret parmağı derisine en
yakın uzaklığı BAS_ARALIK'tan küçük kalırsa dönüş küçültülür. --basparmak=0 başparmağa dokunmaz.
Kullanım: parmak_topla.py <girdi.glb> <çıktı.glb> [--hedef=2,-3,-6] [--basparmak=40,22] [--kuru]
Satırlar: PARMAK yan=L|R once=I/R/P yelpaze=.. ; PARMAK yan=.. sonra=.. oran=.. aralik=..; son satır PARMAK TAMAM ya da hata."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from glb import oku, acc, dunyalar
from avuc_cevir import rot, bag_tasi, bag_cevir, dur as _dur

DONEN = ["Index", "Ring", "Pinky"]   # orta parmak yerinde
ARALIK = 0.0008          # m; komşu parmak derileri arasında en az yan boşluk (dilim başına)
DILIM = 0.004            # m; parmak boyu dilimi
BAS_ARALIK = 0.006      # m; başparmak derisinin uç yarısı ile işaret parmağı derisi arasında en az uzaklık
UYE = 0.6                # köşe, bir parmağın zincirine ≥ bu ağırlıkla bağlıysa o parmağındır


def dur(msg):
    _dur(msg, "PARMAK")


def main(argv):
    girdi, cikti = argv[0], argv[1]
    hedef = {"Index": 2.0, "Ring": -3.0, "Pinky": -6.0}
    bas = [40.0, 22.0]
    for a in argv[2:]:
        if a.startswith("--basparmak="):
            bas = [float(x) for x in a[12:].split(",")]
        if a.startswith("--hedef="):
            v = [float(x) for x in a[8:].split(",")]
            hedef = dict(zip(DONEN, v))
    kuru = "--kuru" in argv
    j, b = oku(girdi)
    G, eb = dunyalar(j)
    ix = {n.get("name"): i for i, n in enumerate(j["nodes"])}
    sk = j["skins"][0]
    jt = sk["joints"]
    IBM = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    for k, i in enumerate(jt):
        if np.abs(G[i] @ IBM[k] - np.eye(4)).max() > 1e-3:
            dur("bağ pozu dinlenme pozu değil (%s)" % j["nodes"][i]["name"])
    for i, n in enumerate(j["nodes"]):
        if "mesh" in n and np.abs(G[i] - np.eye(4)).max() > 1e-6:
            dur("ağ düğümü birim değil")
    at = j["meshes"][0]["primitives"][0]["attributes"]
    Jv = acc(j, b, at["JOINTS_0"]).astype(np.int64)
    Wv = acc(j, b, at["WEIGHTS_0"]).astype(np.float64)
    jk = {i: k for k, i in enumerate(jt)}

    def p(nm):
        if nm not in ix:
            dur("kemik yok " + nm)
        return G[ix[nm]][:3, 3]

    def alt(i):
        yield i
        for c in j["nodes"][i].get("children", []):
            yield from alt(c)

    def uyeler(y, f):
        ks = [jk[i] for i in alt(ix[y + f + "1"]) if i in jk]
        w = np.zeros(len(Wv))
        for k in ks:
            w += (Wv * (Jv == k)).sum(1)
        return w >= UYE

    def cerceve(y):
        f0 = p(y + "Middle4") - p(y + "Middle1")
        f0 /= np.linalg.norm(f0)
        k0 = p(y + "Index1") - p(y + "Pinky1")
        k0 -= f0 * (k0 @ f0)
        k0 /= np.linalg.norm(k0)
        return f0, k0, np.cross(f0, k0)         # n × f0 = k0: n çevresinde + dönüş parmağı işaret tarafına çevirir

    def aci(Gx, y, f, f0, k0, n):
        d = Gx[ix[y + f + "4"]][:3, 3] - Gx[ix[y + f + "1"]][:3, 3]
        d -= n * (d @ n)
        return np.degrees(np.arctan2(d @ k0, d @ f0))

    def aralik(P, y, f0, k0, uye):
        # komşu parmak çiftleri (işaret tarafı önce): her boy diliminde A'nın en küçük yanı − B'nin en büyük yanı
        o = p(y + "Middle1")
        u = (P - o) @ f0
        w = (P - o) @ k0
        sira = ["Index", "Middle", "Ring", "Pinky"]
        en = 1.0
        for a_, b_ in zip(sira, sira[1:]):
            A, B = uye[a_], uye[b_]
            lo = max(u[A].min(), u[B].min())
            hi = min(u[A].max(), u[B].max())
            for s0 in np.arange(lo, hi, DILIM):
                ma = A & (u >= s0) & (u < s0 + DILIM)
                mb = B & (u >= s0) & (u < s0 + DILIM)
                if ma.sum() < 3 or mb.sum() < 3:
                    continue
                en = min(en, w[ma].min() - w[mb].max())
        return en

    Rn = {}
    for s in "LR":
        y = s + "_"
        f0, k0, n = cerceve(y)
        once = {f: aci(G, y, f, f0, k0, n) for f in ["Index", "Middle", "Ring", "Pinky"]}
        print("PARMAK yan=%s once=%s yelpaze=%.1f" % (s, "/".join("%+.1f" % (once[f] - once["Middle"]) for f in DONEN),
                                                      once["Index"] - once["Pinky"]))
        uye = {f: uyeler(y, f) for f in ["Index", "Middle", "Ring", "Pinky", "Thumb"]}
        for f in uye:
            if uye[f].sum() < 50:
                dur("parmak derisi az %s%s (%d)" % (y, f, uye[f].sum()))

        P0 = bag_tasi(j, b, G, jt, {})[1]
        bu = uyeler(y, "Thumb")
        t_kok = p(y + "Thumb1")
        t_d = p(y + "Thumb4") - p(y + "Thumb2")
        t_d /= np.linalg.norm(t_d)
        bu_uc = bu & ((P0 - t_kok) @ t_d > 0.5 * ((p(y + "Thumb4") - t_kok) @ t_d))
        sg = np.sign(t_d @ n)

        def bas_aci(Gx):
            d = Gx[ix[y + "Thumb4"]][:3, 3] - Gx[ix[y + "Thumb2"]][:3, 3]
            d /= np.linalg.norm(d)
            return np.degrees(np.arctan2(d @ k0, d @ f0)), np.degrees(np.arcsin(np.clip(d @ n * sg, -1, 1)))

        def bas_uzak(P):
            A, B = P[bu_uc], P[uye["Index"]]
            return min(np.linalg.norm(B - a_, axis=1).min() for a_ in A)

        b_r, b_th = None, 0.0
        if len(bas) == 2:
            a_, e_ = np.radians(bas[0]), np.radians(bas[1])
            tt = np.cos(e_) * (np.cos(a_) * f0 + np.sin(a_) * k0) + np.sin(e_) * sg * n
            b_ax = np.cross(t_d, tt)
            b_th = np.arccos(np.clip(t_d @ tt, -1, 1))
            b_r = b_ax / np.linalg.norm(b_ax)

        def rn_yan(oran, b_oran=1.0):
            r = {}
            if b_r is not None:
                for i in alt(ix[y + "Thumb1"]):
                    r[i] = (rot(b_r, b_th * b_oran), t_kok)
            for f in DONEN:
                d = np.radians((hedef[f] - (once[f] - once["Middle"])) * oran)
                p0 = p(y + f + "1")
                for i in alt(ix[y + f + "1"]):
                    r[i] = (rot(n, d), p0)
            return r

        a0 = aralik(P0, y, f0, k0, uye)
        # en büyük oran (≤ 1) ki aralık ≥ ARALIK ya da (zaten dar başladıysa) başlangıçtan kötü değil
        alt_s, ust_s = 0.0, 1.0
        esik = min(ARALIK, a0)
        if aralik(bag_tasi(j, b, G, jt, rn_yan(1.0))[2], y, f0, k0, uye) >= esik:
            alt_s = 1.0
        else:
            for _ in range(12):
                m = (alt_s + ust_s) / 2
                if aralik(bag_tasi(j, b, G, jt, rn_yan(m))[2], y, f0, k0, uye) >= esik:
                    alt_s = m
                else:
                    ust_s = m
        # başparmak: uç yarısı işaret parmağına BAS_ARALIK'tan yakın olmasın (başta daha yakınsa ondan kötü olmasın)
        b0 = bas_uzak(P0)
        b_esik = min(BAS_ARALIK, b0)
        b_s = 1.0
        if b_r is not None and bas_uzak(bag_tasi(j, b, G, jt, rn_yan(alt_s, 1.0))[2]) < b_esik:
            lo, hi = 0.0, 1.0
            for _ in range(12):
                m = (lo + hi) / 2
                if bas_uzak(bag_tasi(j, b, G, jt, rn_yan(alt_s, m))[2]) >= b_esik:
                    lo = m
                else:
                    hi = m
            b_s = lo
        r = rn_yan(alt_s, b_s)
        G2, _, P2, _, _ = bag_tasi(j, b, G, jt, r)
        print("PARMAK yan=%s basparmak once=%.0f/%.0f sonra=%.0f/%.0f oran=%.2f uc_isaret_once=%.1fmm sonra=%.1fmm" % (
            (s,) + bas_aci(G) + bas_aci(G2) + (b_s, b0 * 1000, bas_uzak(P2) * 1000)))
        sonra = {f: aci(G2, y, f, f0, k0, n) for f in ["Index", "Middle", "Ring", "Pinky"]}
        print("PARMAK yan=%s sonra=%s yelpaze=%.1f oran=%.2f aralik_once=%.1fmm aralik=%.1fmm" % (
            s, "/".join("%+.1f" % (sonra[f] - sonra["Middle"]) for f in DONEN), sonra["Index"] - sonra["Pinky"], alt_s,
            a0 * 1000, aralik(P2, y, f0, k0, uye) * 1000))
        Rn.update(r)
    bag_cevir(j, b, G, eb, jt, sk, Rn, cikti, kuru, "PARMAK")


if __name__ == "__main__":
    main(sys.argv[1:])
