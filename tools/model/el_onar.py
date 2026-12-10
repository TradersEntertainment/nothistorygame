#!/usr/bin/env python3
"""el_onar.py <girdi.glb> <cikti.glb> [--yan R_,L_] [--kuru]
Parmak nakli (parmak_nakil.py) bozuk çıkmış bir modelin elini onarır. Fatih (tur8 inceleme8): mixamo iskeletinin parmak
zincirleri elin etinden ~10 cm yukarıda kalmış, el eti ise ön kol bükülme kemiğine (ForearmTwist02) bağlıymış; parmak pozu
kemiklerde doğru ama görünen el kâğıttan 5-10 cm uzak, kalıp gibi duruyordu.
  1. Parmak zincirleri (Thumb/Index/Middle/Ring/Pinky 1-4, Avuc) elin etine kaydırılır: kayma = el bölgesindeki parmak
     köşelerinin ağırlık merkezi - zincirlerin ağırlık merkezi, kol eksenine dik bileşen. Zincir içi yerel dönüşümler aynı;
     yalnız kök düğümlerin yerel konumu ve bağ (inverse bind) matrisleri değişir. Animasyonlarda parmak izi yok (denetlenir).
  2. El bölgesi (bilekten öteye, kol ekseninden 0,5 ön kol boyu içinde) köşeleri en yakın iki kemik parçasına (avuç: bilek ->
     orta parmak kökü; parmaklar k -> k+1) yeniden ağırlıklanır; bilekte 0..0,025 boyunca eski ağırlıkla harmanlanır.
  3. Bileğin gerisinde ağırlığı el kemiğine baskın sarkan yen köşeleri ön kol bükülme kemiğine geçer (el dönünce yen savrulmaz).
Ağ, köşe sırası, animasyonlar ve öteki ağırlıklar aynen kalır; erişimciler yerinde yazılır (dosya boyu değişmez)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from glb import oku, acc, yaz, dunyalar, mat_trs

PARMAK = ["Thumb", "Index", "Middle", "Ring", "Pinky"]


def yerinde(j, b, ai, dizi):
    """Erişimcinin verisini aynı tür ve sayıyla BIN içinde yerinde yazar (sıkı paketli görünüm şart)."""
    a = j["accessors"][ai]
    bv = j["bufferViews"][a["bufferView"]]
    veri = np.ascontiguousarray(dizi).tobytes()
    isz = len(veri) // a["count"]
    assert bv.get("byteStride", isz) == isz, "aralıklı görünüm"
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    b[off:off + len(veri)] = veri


def parca_uzak(P, a, c):
    ab = c - a
    t = np.clip(((P - a) @ ab) / max(ab @ ab, 1e-12), 0.0, 1.0)
    return np.linalg.norm(P - (a + np.outer(t, ab)), axis=1)


def main(argv):
    girdi, cikti = argv[0], argv[1]
    yanlar = ["R_", "L_"]
    kuru = "--kuru" in argv
    if "--yan" in argv:
        yanlar = argv[argv.index("--yan") + 1].split(",")
    j, b = oku(girdi)
    assert len(j["meshes"]) == 1 and len(j["meshes"][0]["primitives"]) == 1
    pr = j["meshes"][0]["primitives"][0]
    V = acc(j, b, pr["attributes"]["POSITION"]).astype(float)
    jt = j["accessors"][pr["attributes"]["JOINTS_0"]]["componentType"]
    J = acc(j, b, pr["attributes"]["JOINTS_0"]).astype(int)
    W = acc(j, b, pr["attributes"]["WEIGHTS_0"]).astype(float)
    assert j["accessors"][pr["attributes"]["WEIGHTS_0"]]["componentType"] == 5126
    sk = j["skins"][0]
    ad = [j["nodes"][x]["name"] for x in sk["joints"]]
    ibm = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    G, ebeveyn = dunyalar(j)
    tut = max(np.abs(G[n] @ ibm[k] - np.eye(4)).max() for k, n in enumerate(sk["joints"]))
    if tut > 2e-3:
        print("ELONAR HATA bag/dugum tutarsiz", tut)
        return 2
    izli = set()
    for an in j.get("animations", []):
        for c in an["channels"]:
            izli.add(c["target"].get("node"))
    B = {a: np.linalg.inv(ibm[k]) for k, a in enumerate(ad)}
    ki = {a: k for k, a in enumerate(ad)}
    yeni_ibm = ibm.copy()
    Jn, Wn = J.copy(), W.copy()
    for y in yanlar:
        el = y + "Hand"
        on = y + "ForearmTwist02" if (y + "ForearmTwist02") in ki else y + "Forearm"
        bilek = B[el][:3, 3]
        dirsek = B[y + "Forearm"][:3, 3]
        L = np.linalg.norm(bilek - dirsek)
        ax = (bilek - dirsek) / L
        zincir = [y + p + str(k) for p in PARMAK for k in (1, 2, 3, 4) if (y + p + str(k)) in ki]
        tum = zincir + ([y + "Avuc"] if (y + "Avuc") in ki else [])
        if not zincir:
            print("ELONAR %s parmak yok" % y)
            continue
        for a in tum:
            if sk["joints"][ki[a]] in izli:
                print("ELONAR HATA animasyonda parmak izi", a)
                return 2
        proj = (V - bilek) @ ax
        rad = np.linalg.norm((V - bilek) - np.outer(proj, ax), axis=1)
        bolge = (proj > 0.0) & (proj < 1.2 * L) & (rad < 0.5 * L)
        parmak_bolge = bolge & (proj > 0.3 * L)
        if parmak_bolge.sum() < 20:
            print("ELONAR HATA %s parmak bolgesi bos (%d kose)" % (y, parmak_bolge.sum()))
            return 2
        cb = np.mean([B[a][:3, 3] for a in zincir], 0)
        cm = V[parmak_bolge].mean(0)
        d = cm - cb
        kay = d - (d @ ax) * ax
        print("ELONAR %s kose=%d parmak_kose=%d kayma=%s (eksen boyu %.3f, birakilan) L=%.3f" % (
            y, bolge.sum(), parmak_bolge.sum(), np.round(kay, 3), d @ ax, L))
        Bn = {a: B[a].copy() for a in tum}
        for a in tum:
            Bn[a][:3, 3] += kay
            yeni_ibm[ki[a]] = np.linalg.inv(Bn[a])
        # kök düğümlerin yerel konumu (ebeveyn el)
        eln = sk["joints"][ki[el]]
        for a in tum:
            n = sk["joints"][ki[a]]
            if ebeveyn.get(n) != eln:
                continue
            Lm = np.linalg.inv(G[eln]) @ Bn[a]
            tr, q, sc = mat_trs(Lm)
            q0 = np.array(j["nodes"][n].get("rotation", [0, 0, 0, 1]))
            assert min(np.abs(q - q0).max(), np.abs(q + q0).max()) < 1e-4, (a, q, q0)
            j["nodes"][n]["translation"] = [float(x) for x in tr]
        # 0) nakil artığı: el bölgesi dışında (ve bilek geçiş bandında) parmak kemiklerine kalan ağırlık bilekten öteyse ele,
        #    gerideyse ön kola (başparmak dönünce yen ve ön kol derisi çekilmesin)
        pk = [ki[a] for a in zincir]
        artik = np.nonzero((np.isin(Jn, pk) & (Wn > 0)).any(1) & (~bolge | (proj < 0.025)))[0]
        for i in artik:
            hedef = ki[el] if proj[i] >= 0.0 else ki[on]
            d2 = {}
            for jj, ww in zip(Jn[i], Wn[i]):
                if ww > 1e-6:
                    jj = hedef if int(jj) in pk else int(jj)
                    d2[jj] = d2.get(jj, 0.0) + ww
            en = sorted(d2.items(), key=lambda x: -x[1])[:4]
            tw = sum(w for _, w in en)
            Jn[i] = [x for x, _ in en] + [0] * (4 - len(en))
            Wn[i] = [w / tw for _, w in en] + [0.0] * (4 - len(en))
        # ağırlıklar: en yakın iki kemik parçası (kapsül yüzeyinden uzaklık). Avuç = bilekten dört parmak kökünün 0,9'una
        # tarak kemikleri (el kemiğine); parmaklar k -> k+1. Hepsi ince (0,05 L): ilk boğum avuca yutulmaz.
        pos = lambda a: Bn[a][:3, 3] if a in Bn else B[a][:3, 3]
        parca = [(ki[el], bilek, bilek + 0.9 * (pos(y + p + "1") - bilek), 0.05 * L)
                 for p in PARMAK[1:] if (y + p + "1") in ki]
        if not parca:
            print("ELONAR HATA %s parmak kökü yok" % y)
            return 2
        for p in PARMAK:
            for k in (1, 2, 3):
                a, c = y + p + str(k), y + p + str(k + 1)
                if a in ki and c in ki:
                    parca.append((ki[a], pos(a), pos(c), 0.05 * L))
        idx = np.nonzero(bolge)[0]
        P = V[idx]
        D = np.stack([np.maximum(parca_uzak(P, a0, a1) - r, 0.0) for _, a0, a1, r in parca], 1)
        sira = np.argsort(D, 1)[:, :2]
        for r, i in enumerate(idx):
            yeni = {}
            for s in sira[r]:
                yeni[parca[s][0]] = yeni.get(parca[s][0], 0.0) + 1.0 / (D[r, s] + 0.003) ** 3
            top = sum(yeni.values())
            t = float(np.clip(proj[i] / 0.025, 0.0, 1.0))
            t = t * t * (3 - 2 * t)
            birlesik = {}
            for jj, ww in zip(Jn[i], Wn[i]):
                if ww > 1e-6 and t < 1.0:
                    birlesik[int(jj)] = birlesik.get(int(jj), 0.0) + (1 - t) * ww
            for jj, ww in yeni.items():
                birlesik[jj] = birlesik.get(jj, 0.0) + t * ww / top
            en = [x for x in sorted(birlesik.items(), key=lambda x: -x[1])[:4] if x[1] > 1e-6]
            tw = sum(w for _, w in en)
            Jn[i] = [x for x, _ in en] + [0] * (4 - len(en))
            Wn[i] = [w / tw for _, w in en] + [0.0] * (4 - len(en))
        # bileğin gerisinde el kemiğine baskın sarkan köşeler -> ön kol bükülme kemiği
        geri = 0
        for i in np.nonzero(proj < 0.0)[0]:
            if Jn[i][int(np.argmax(Wn[i]))] != ki[el]:
                continue
            d2 = {}
            for jj, ww in zip(Jn[i], Wn[i]):
                if ww > 1e-6:
                    jj = ki[on] if jj == ki[el] else int(jj)
                    d2[jj] = d2.get(jj, 0.0) + ww
            en = sorted(d2.items(), key=lambda x: -x[1])[:4]
            Jn[i] = [x for x, _ in en] + [0] * (4 - len(en))
            Wn[i] = [w for _, w in en] + [0.0] * (4 - len(en))
            geri += 1
        sonra = int(((np.isin(Jn[idx], pk)) & (Wn[idx] > 0.2)).any(1).sum())
        once = int(((np.isin(J[idx], pk)) & (W[idx] > 0.2)).any(1).sum())
        eldom = int((Jn[idx][np.arange(len(idx)), Wn[idx].argmax(1)] == ki[el]).sum())
        # kemik başına baskın köşe sayısı (her boğum en az birkaç köşede baskın olmalı)
        dom = Jn[idx][np.arange(len(idx)), Wn[idx].argmax(1)]
        bos = [ad[k] for k in sorted(set(x[0] for x in parca)) if (dom == k).sum() == 0]
        dis = int(((np.isin(Jn, pk) & (Wn > 0)).any(1) & ~bolge).sum())
        print("ELONAR %s parmak_kose once=%d sonra=%d el_baskin=%d yen_geri=%d artik=%d bolge_disi_parmak=%d baskinsiz=%s" % (
            y, once, sonra, eldom, geri, len(artik), dis, bos))
    if kuru:
        return 0
    yerinde(j, b, pr["attributes"]["JOINTS_0"], Jn.astype(np.uint16 if jt == 5123 else np.uint8))
    yerinde(j, b, pr["attributes"]["WEIGHTS_0"], Wn.astype(np.float32))
    yerinde(j, b, sk["inverseBindMatrices"], yeni_ibm.transpose(0, 2, 1).reshape(-1, 16).astype(np.float32))
    gecici = cikti + ".gecici"
    yaz(gecici, j, b)
    j2, b2 = oku(gecici)
    G2, _ = dunyalar(j2)
    ibm2 = acc(j2, b2, j2["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    tut2 = max(np.abs(G2[n] @ ibm2[k] - np.eye(4)).max() for k, n in enumerate(j2["skins"][0]["joints"]))
    W2 = acc(j2, b2, j2["meshes"][0]["primitives"][0]["attributes"]["WEIGHTS_0"]).astype(float)
    J2 = acc(j2, b2, j2["meshes"][0]["primitives"][0]["attributes"]["JOINTS_0"]).astype(int)
    toplam = np.abs(W2.sum(1) - 1).max()
    sifir_eklem = int(((W2 == 0) & (J2 != 0)).sum())
    print("ELONAR tutarlilik=%.2e agirlik_toplam_sapma=%.1e sifir_agirlikli_eklem=%d" % (tut2, toplam, sifir_eklem))
    if tut2 > 2e-3 or toplam > 1e-4 or not np.isfinite(W2).all():
        os.remove(gecici)
        print("ELONAR HATA cikti tutarsiz, yazilmadi")
        return 2
    os.replace(gecici, cikti)
    print("ELONAR TAMAM")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
