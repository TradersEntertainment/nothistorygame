#!/usr/bin/env python3
"""parmak_nakil.py <v1.glb> <v3_mixamo.glb> <cikti.glb>
Tripo v1.0 iskeletli (41 kemik, parmaksız, animasyonlu) GLB'ye aynı modelin v3.0 mixamo iskeletinden parmak kemiklerini
(el başına 5 parmak × 4) ve parmak bölgesinin ağırlıklarını nakleder. Animasyonlar, kemik adları ve öteki ağırlıklar
aynen kalır. Ağlar birebir aynı olmalı (köşe sırası ve indeks); v1 = s · v3 benzerliği ölçülür."""
import sys, re
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
import numpy as np
from glb import oku, acc, ekle, yaz, dunyalar, mat_trs

PARMAK = ["Thumb", "Index", "Middle", "Ring", "Pinky"]


def main(v1, v3, cikti):
    j1, b1 = oku(v1)
    j3, b3 = oku(v3)
    pr1 = j1["meshes"][0]["primitives"][0]
    pr3 = j3["meshes"][0]["primitives"][0]
    assert len(j1["meshes"]) == 1 and len(j3["meshes"]) == 1 and len(j1["meshes"][0]["primitives"]) == 1
    p1 = acc(j1, b1, pr1["attributes"]["POSITION"]).astype(float)
    p3 = acc(j3, b3, pr3["attributes"]["POSITION"]).astype(float)
    i1 = acc(j1, b1, pr1["indices"]).reshape(-1)
    i3 = acc(j3, b3, pr3["indices"]).reshape(-1)
    if len(p1) == len(p3) and np.array_equal(i1, i3):
        es = np.arange(len(p1))            # köşe sırası birebir
        c1 = p1.mean(0); c3 = p3.mean(0)
        s = np.sqrt(((p1 - c1) ** 2).sum() / ((p3 - c3) ** 2).sum())
        t = c1 - s * c3
    else:
        # Animasyon adımı dikişlerde çift köşe ekleyebiliyor: konumla en yakın köşe eşlemesi (kutu oranıyla ilk tahmin, sonra
        # eşlenen çiftlerden en küçük kareler).
        s = (p1.max(0) - p1.min(0))[1] / (p3.max(0) - p3.min(0))[1]
        t = p1.min(0) - s * p3.min(0)
        for tur in range(2):
            q = s * p3 + t
            es = np.empty(len(p1), dtype=np.int64); dmin = np.empty(len(p1))
            for a in range(0, len(p1), 400):
                d = ((p1[a:a + 400, None, :] - q[None, :, :]) ** 2).sum(2)
                es[a:a + 400] = d.argmin(1); dmin[a:a + 400] = np.sqrt(d.min(1))
            A = p3[es]; B = p1
            ca = A.mean(0); cb = B.mean(0)
            s = np.sqrt(((B - cb) ** 2).sum() / ((A - ca) ** 2).sum()); t = cb - s * ca
    fark = np.linalg.norm(p1 - (s * p3[es] + t), axis=1).max()
    if fark > 1e-3:
        print("NAKIL HATA kose farki", fark); return 2
    sk1 = j1["skins"][0]; sk3 = j3["skins"][0]
    ad1 = [j1["nodes"][x]["name"] for x in sk1["joints"]]
    ad3 = [j3["nodes"][x]["name"] for x in sk3["joints"]]
    ibm1 = acc(j1, b1, sk1["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    ibm3 = acc(j3, b3, sk3["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    G1, eb1 = dunyalar(j1)
    # v1 tutarlılık: düğüm dünya matrisi ≈ bağ matrisi
    tut = max(np.abs(G1[n] @ ibm1[k] - np.eye(4)).max() for k, n in enumerate(sk1["joints"]))
    yeni_ad = []
    yeni_bag = []   # v1 ağ uzayında bağ (global) matrisleri
    ebeveyn = []
    for yan, y3, y1 in [("R", "Right", "R_"), ("L", "Left", "L_")]:
        el1 = ad1.index(y1 + "Hand")
        for p in PARMAK:
            onceki = sk1["joints"][el1]
            for k in range(1, 5):
                a3 = "mixamorig:%sHand%s%d" % (y3, p, k)
                if a3 not in ad3:
                    print("NAKIL HATA kemik yok", a3); return 2
                B = np.linalg.inv(ibm3[ad3.index(a3)])
                B = B.copy(); B[:3, 3] = s * B[:3, 3] + t
                yeni_ad.append("%s%s%d" % (y1, p, k))
                yeni_bag.append(B)
                ebeveyn.append(onceki)
                onceki = ("yeni", len(yeni_ad) - 1)
    # avuç ortası işaret kemiği (ağırlıksız): v3 bileği ile orta parmak kökünün ortası, v3 bilek yönelimi.
    # v1 bileği yen içinde kalmış modellerde (ör. geniş yenli kaftan) kavrama bunu esas alır.
    for yan, y3, y1 in [("R", "Right", "R_"), ("L", "Left", "L_")]:
        el1 = ad1.index(y1 + "Hand")
        H = np.linalg.inv(ibm3[ad3.index("mixamorig:%sHand" % y3)]).copy()
        M1 = np.linalg.inv(ibm3[ad3.index("mixamorig:%sHandMiddle1" % y3)])
        H[:3, 3] = s * (0.5 * (H[:3, 3] + M1[:3, 3])) + t
        yeni_ad.append(y1 + "Avuc"); yeni_bag.append(H); ebeveyn.append(sk1["joints"][el1])
    # düğümleri ekle
    taban = len(j1["nodes"])
    for k, (ad, B, eb) in enumerate(zip(yeni_ad, yeni_bag, ebeveyn)):
        if isinstance(eb, tuple):
            ebi = taban + eb[1]; Gp = yeni_bag[eb[1]]
        else:
            ebi = eb; Gp = G1[eb]
        L = np.linalg.inv(Gp) @ B
        tr, q, sc = mat_trs(L)
        n = {"name": ad, "translation": [float(x) for x in tr], "rotation": [float(x) for x in q]}
        if np.abs(sc - 1).max() > 1e-4:
            n["scale"] = [float(x) for x in sc]
        j1["nodes"].append(n)
        j1["nodes"][ebi].setdefault("children", []).append(taban + k)
    # ağırlıklar
    J1 = acc(j1, b1, pr1["attributes"]["JOINTS_0"]).astype(int)
    W1 = acc(j1, b1, pr1["attributes"]["WEIGHTS_0"]).astype(float)
    J3 = acc(j3, b3, pr3["attributes"]["JOINTS_0"]).astype(int)[es]
    W3 = acc(j3, b3, pr3["attributes"]["WEIGHTS_0"]).astype(float)[es]
    if j1["accessors"][pr1["attributes"]["WEIGHTS_0"]]["componentType"] != 5126:
        print("NAKIL HATA agirlik turu"); return 2
    eslem = {}
    for y3, y1 in [("Right", "R_"), ("Left", "L_")]:
        eslem["mixamorig:%sHand" % y3] = ad1.index(y1 + "Hand")
        on = y1 + "ForearmTwist02" if (y1 + "ForearmTwist02") in ad1 else y1 + "Forearm"
        eslem["mixamorig:%sForeArm" % y3] = ad1.index(on)
        eslem["mixamorig:%sArm" % y3] = ad1.index(y1 + "Upperarm")
    n_eski = len(sk1["joints"])
    for k, ad in enumerate(yeni_ad):
        y3 = "Right" if ad.startswith("R_") else "Left"
        eslem["mixamorig:%sHand%s" % (y3, ad[2:])] = n_eski + k
    parmak_mi = np.array([bool(re.search(r"Hand(Thumb|Index|Middle|Ring|Pinky)", a)) for a in ad3])
    pw = (W3 * parmak_mi[J3]).sum(1)
    sec = pw > 0.002
    J = J1.copy(); W = W1.copy()
    kayip = 0.0
    for i in np.nonzero(sec)[0]:
        d = {}
        for jj, ww in zip(J3[i], W3[i]):
            if ww <= 0: continue
            hedef = eslem.get(ad3[jj])
            if hedef is None:
                kayip = max(kayip, ww); continue
            d[hedef] = d.get(hedef, 0.0) + ww
        top = sorted(d.items(), key=lambda x: -x[1])[:4]
        tw = sum(w for _, w in top)
        J[i] = [x for x, _ in top] + [0] * (4 - len(top))
        W[i] = [w / tw for _, w in top] + [0.0] * (4 - len(top))
    oran = {}
    for yan, y3 in (("R_", "Right"), ("L_", "Left")):
        B = lambda n: np.linalg.inv(ibm3[ad3.index("mixamorig:%s%s" % (y3, n))])[:3, 3]
        o = np.linalg.norm(B("Hand") - B("ForeArm"))
        oran[yan] = (np.linalg.norm(B("HandMiddle1") - B("Hand")) / o, np.linalg.norm(B("HandMiddle4") - B("HandMiddle1")) / o)
    el_kose = {}
    for yan in ("R_", "L_"):
        kim = [n_eski + k for k, a in enumerate(yeni_ad) if a.startswith(yan) and not a.endswith("Avuc")]
        el_kose[yan] = int(((np.isin(J, kim)) & (W > 0.2)).any(1).sum())
    jt = 5121 if n_eski + len(yeni_ad) < 256 else 5123
    pr1["attributes"]["JOINTS_0"] = ekle(j1, b1, J.astype(np.uint16 if jt == 5123 else np.uint8), "VEC4", jt, 34962)
    pr1["attributes"]["WEIGHTS_0"] = ekle(j1, b1, W.astype(np.float32), "VEC4", 5126, 34962)
    # bağ matrisleri
    yeni_ibm = np.concatenate([ibm1, np.array([np.linalg.inv(B) for B in yeni_bag])], 0)
    sk1["inverseBindMatrices"] = ekle(j1, b1, yeni_ibm.transpose(0, 2, 1).reshape(-1, 16).astype(np.float32), "MAT4", 5126)
    sk1["joints"] = sk1["joints"] + list(range(taban, taban + len(yeni_ad)))
    yaz(cikti, j1, b1)
    print("NAKIL TAMAM fark=%.1e s=%.5f kose=%d parmak_kose=%d sag=%d sol=%d oran_sag=%.2f/%.2f oran_sol=%.2f/%.2f yeni_kemik=%d tutarlilik=%.2e esle_disi=%.3f" % (fark, s, len(p1), int(sec.sum()), el_kose["R_"], el_kose["L_"], oran["R_"][0], oran["R_"][1], oran["L_"][0], oran["L_"][1], len(yeni_ad), tut, kayip))
    return 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:4]))
