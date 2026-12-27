#!/usr/bin/env python3
"""Avuç yönü onarımı (0.99.144, yeni Fatih): avuçları öne dönük T-pozla çizilen modelde (parmaklar ayrık çıksın diye) bağ
pozunda başparmak yukarı bakıyor; öbür bütün kadro modellerinde (avuç aşağı T-poz) başparmak öne-aşağı. GDeri kolu dinlenme
pozundan yalnız aşağı salladığı (kendi ekseninde çevirmediği) için bu modelde sarkan el avucu öne, parmaklar açık duruyordu
("teslim ol" eli; Hikmet ve Nihat'ın yanında). Bu araç bağ pozunu ön kol ekseni çevresinde çevirir: el ve parmakları tam açıyla,
ön kol bükülme kemiklerini (dirsekte ForearmTwist01, ortada ForearmTwist02) PAY kadar; köşeler doğrusal deriyle yeni bağ
pozuna taşınır (ön kolun derisi bileğe doğru burulur, gerçek pronasyon gibi), ters bağ matrisleri yeni pozdan, kemiklerin
yerel dönüşleri ve animasyon izleri aynı yerel farkla (iz × fark) düzeltilir.
Bütün dönüşler bir yanda aynı eksen ve noktada olduğundan köşeler doğrusal deri karışımıyla değil, köşe başına açı karışımıyla
(θ = Σ ağırlık × kemik açısı) döndürülür: 109°'lik çevirmede doğrusal karışım bilek bandını "şeker kâğıdı" gibi daraltıyordu.
Başparmak hedefi: kol eksenine dik düzlemde modelin önünden HEDEF derece aşağı (öbür modellerin ortancası ≈ −30°).
Kullanım: avuc_cevir.py <girdi.glb> <çıktı.glb> [--hedef=-25] [--kuru]
Satır: AVUC yan=L|R once=<derece> aci=<derece>; son satır AVUC TAMAM ya da hata."""
import sys, os
import shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from glb import oku, acc, yaz, dunyalar, mat_trs
from el_onar import yerinde

PAY = {"ForearmTwist01": 0.2, "ForearmTwist02": 0.6}     # GDeri BURULMA_PAY ile aynı (birikimli)
ESIK = 30.0                                              # bundan küçük fark çevrilmez (avuç zaten aşağı)


def dur(msg, et="AVUC"):
    print(et + " HATA " + msg)
    sys.exit(1)


def rot(a, t):
    a = a / np.linalg.norm(a)
    K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + np.sin(t) * K + (1 - np.cos(t)) * K @ K


def rot_cok(a, t):
    """rot(a, t[i]) dizisi (n, 3, 3)."""
    a = a / np.linalg.norm(a)
    K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3)[None] + np.sin(t)[:, None, None] * K[None] + (1 - np.cos(t))[:, None, None] * (K @ K)[None]


def q_mat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def q_carp(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return np.array([aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
                     aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz])


def main(argv):
    girdi, cikti = argv[0], argv[1]
    hedef = -25.0
    for a in argv[2:]:
        if a.startswith("--hedef="):
            hedef = float(a[8:])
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

    def p(nm):
        return G[ix[nm]][:3, 3]

    up = np.array([0.0, 1.0, 0.0])
    on = np.cross(p("L_Upperarm") - p("R_Upperarm"), up)
    on /= np.linalg.norm(on)
    # Düğüm başına dünya dönüşü (eksen çizgisi çevresinde): R_i, dönme noktası p0
    Rn = {}
    Ra = {}

    def alt(i):
        yield i
        for c in j["nodes"][i].get("children", []):
            yield from alt(c)

    for s in "LR":
        a = p(s + "_Hand") - p(s + "_Forearm")
        a /= np.linalg.norm(a)
        t = p(s + "_Thumb2") - p(s + "_Hand")
        t -= a * (t @ a)
        t /= np.linalg.norm(t)
        f = on - a * (on @ a)
        f /= np.linalg.norm(f)
        dn = -up - a * (-up @ a)
        dn -= f * (dn @ f)
        dn /= np.linalg.norm(dn)
        h = np.radians(-hedef)
        tt = np.cos(h) * f + np.sin(h) * dn
        once = np.degrees(np.arctan2(t @ -dn, t @ f))      # başparmağın önden yukarı açısı (+ yukarı)
        aci = np.arctan2(np.cross(t, tt) @ a, t @ tt)
        print("AVUC yan=%s once=%.0f aci=%.0f" % (s, once, np.degrees(aci)))
        if abs(np.degrees(aci)) < ESIK:
            continue
        p0 = p(s + "_Forearm")
        for nm, pay in [(s + "_ForearmTwist01", PAY["ForearmTwist01"]), (s + "_ForearmTwist02", PAY["ForearmTwist02"])]:
            if nm not in ix:
                dur("kemik yok " + nm)
            Rn[ix[nm]] = (rot(a, aci * pay), p0)
            Ra[ix[nm]] = (a, aci * pay, p0, s)
        for i in alt(ix[s + "_Hand"]):
            Rn[i] = (rot(a, aci), p0)
            Ra[i] = (a, aci, p0, s)
    if not Rn:
        if not kuru and os.path.abspath(girdi) != os.path.abspath(cikti):
            shutil.copyfile(girdi, cikti)
        print("AVUC TAMAM degisiklik=0")
        return

    bag_cevir(j, b, G, eb, jt, sk, Rn, cikti, kuru, "AVUC", Ra)


def bag_tasi(j, b, G, jt, Rn, Ra=None):
    """Yeni bağ pozu G2 ve doğrusal deriyle taşınmış köşe/normal/tangent (yazmadan; ölçüm için).
    Ra {düğüm: (eksen, açı, nokta, grup)}: bir gruptaki bütün dönüşler aynı eksen ve noktada ise o gruba bağlı köşeler doğrusal
    karışım yerine köşe başına açı karışımıyla döner (Rn'deki her düğüm Ra'da olmalı; bir köşe iki gruba bağlanamaz)."""
    def yeni_G(i):
        if i not in Rn:
            return G[i]
        R, p0 = Rn[i]
        M = np.eye(4)
        M[:3, :3] = R
        M[:3, 3] = p0 - R @ p0
        return M @ G[i]

    G2 = {i: yeni_G(i) for i in G}
    # Köşeler: doğrusal deri (bağ = dinlenme, S = birim)
    if len(j["meshes"]) != 1 or len(j["meshes"][0]["primitives"]) != 1:
        dur("tek ağ / tek primitive bekleniyor")
    pr = j["meshes"][0]["primitives"][0]
    at = pr["attributes"]
    if "JOINTS_1" in at:
        dur("4 etki bekleniyor")
    P = acc(j, b, at["POSITION"]).astype(np.float64)
    N = acc(j, b, at["NORMAL"]).astype(np.float64)
    J = acc(j, b, at["JOINTS_0"]).astype(np.int64)
    W = acc(j, b, at["WEIGHTS_0"]).astype(np.float64)
    wct = j["accessors"][at["WEIGHTS_0"]]["componentType"]
    if wct == 5121:
        W /= 255.0
    elif wct == 5123:
        W /= 65535.0
    elif wct != 5126:
        dur("bilinmeyen ağırlık türü %d" % wct)
    ws = W.sum(1, keepdims=True)
    W = np.where(ws > 0, W / np.where(ws > 0, ws, 1.0), W)
    D = np.zeros((len(jt), 4, 4))
    for k, i in enumerate(jt):
        D[k] = G2[i] @ np.linalg.inv(G[i])
    M = np.einsum("vc,vcij->vij", W, D[J])
    P2 = np.einsum("vij,vj->vi", M[:, :3, :3], P) + M[:, :3, 3]
    N2 = np.einsum("vij,vj->vi", M[:, :3, :3], N)
    T = T2 = None
    if "TANGENT" in at:
        T = acc(j, b, at["TANGENT"]).astype(np.float64)
        T2 = T.copy()
        T2[:, :3] = np.einsum("vij,vj->vi", M[:, :3, :3], T[:, :3])
    if Ra:
        if any(i not in Ra for i in Rn):
            dur("açı karışımı: Rn'de olup Ra'da olmayan kemik")
        gruplar = {}
        th = np.zeros(len(jt))
        gk = np.full(len(jt), -1)
        for k, i in enumerate(jt):
            if i in Ra:
                a, t, p0, g = Ra[i]
                if g not in gruplar:
                    gruplar[g] = (len(gruplar), np.asarray(a, float), np.asarray(p0, float))
                gi, a0, q0 = gruplar[g]
                if np.abs(np.cross(a0 / np.linalg.norm(a0), np.asarray(a) / np.linalg.norm(a))).max() > 1e-9 or \
                        np.abs(q0 - np.asarray(p0)).max() > 1e-9:
                    dur("açı karışımı: grupta eksen/nokta farklı")
                th[k] = t
                gk[k] = gi
        gv = np.where(W > 0, gk[J], -1)
        gmax = gv.max(1)
        gmin = np.where(gv >= 0, gv, 1 << 30).min(1)
        bagli = gmax >= 0
        if np.any(bagli & (gmax != gmin)):
            dur("açı karışımı: köşe iki gruba bağlı")
        thv = (W * th[J]).sum(1)
        for gi, a0, q0 in gruplar.values():
            m = bagli & (gmax == gi)
            R = rot_cok(a0, thv[m])
            P2[m] = q0 + np.einsum("vij,vj->vi", R, P[m] - q0)
            N2[m] = np.einsum("vij,vj->vi", R, N[m])
            if T2 is not None:
                T2[m, :3] = np.einsum("vij,vj->vi", R, T[m, :3])
    N2 /= np.maximum(np.linalg.norm(N2, axis=1, keepdims=True), 1e-12)
    if T2 is not None:
        T2[:, :3] /= np.maximum(np.linalg.norm(T2[:, :3], axis=1, keepdims=True), 1e-12)
    return G2, P, P2, N2, T2


def bag_cevir(j, b, G, eb, jt, sk, Rn, cikti, kuru, et, Ra=None):
    """Bağ pozunu Rn {düğüm: (R, p0)} dünya dönüşleriyle değiştirir: köşeler doğrusal deriyle taşınır, ters bağ matrisleri
    yeni pozdan, yerel dönüşler ve animasyon izleri aynı yerel farkla (iz × fark). parmak_topla.py de kullanır."""
    G2, P, P2, N2, T2 = bag_tasi(j, b, G, jt, Rn, Ra)
    pr = j["meshes"][0]["primitives"][0]
    at = pr["attributes"]
    # Yerel dönüşler ve animasyon farkı
    fark = {}
    for i in Rn:
        par = eb.get(i)
        Lo = (np.linalg.inv(G[par]) if par is not None else np.eye(4)) @ G[i]
        Ly = (np.linalg.inv(G2[par]) if par is not None else np.eye(4)) @ G2[i]
        to, qo, so = mat_trs(Lo)
        ty, qy, sy = mat_trs(Ly)
        if np.abs(ty - to).max() > 1e-5 or np.abs(sy - so).max() > 1e-4:
            dur("öteleme/ölçek değişti " + j["nodes"][i]["name"], et)
        dq = q_carp(np.array([-qo[0], -qo[1], -qo[2], qo[3]]), qy)
        if abs(abs(dq[3]) - 1.0) < 1e-9:
            continue
        fark[i] = dq
        n = j["nodes"][i]
        if "matrix" in n:
            dur("matrisli düğüm " + n["name"], et)
        n["rotation"] = [float(x) for x in qy]
    ad_fark = sorted(j["nodes"][i]["name"] for i in fark)
    # Animasyon izleri: iz × fark. Önce bütün kanalların erişimci → (düğüm, yol) haritası: fark kemiğinin dönme izi başka
    # bir kanalla paylaşılıyorsa yerinde yazmak öbürünü de bozar
    kullanan = {}
    for an in j.get("animations", []):
        for ch in an["channels"]:
            sm = an["samplers"][ch["sampler"]]
            kullanan.setdefault(sm["output"], set()).add((ch["target"].get("node"), ch["target"]["path"]))
            kullanan.setdefault(sm["input"], set())
    goruldu = set()
    say = 0
    for an in j.get("animations", []):
        for ch in an["channels"]:
            i = ch["target"]["node"]
            if i not in fark or ch["target"]["path"] != "rotation":
                continue
            sm = an["samplers"][ch["sampler"]]
            ai = sm["output"]
            if kullanan[ai] != {(i, "rotation")}:
                dur("paylaşılan iz erişimcisi", et)
            if ai in goruldu:
                continue
            goruldu.add(ai)
            if sm.get("interpolation", "LINEAR") == "CUBICSPLINE":
                dur("CUBICSPLINE dönme izi", et)
            if j["accessors"][ai]["componentType"] != 5126:
                dur("float olmayan dönme izi", et)
            Q = acc(j, b, ai).astype(np.float64)
            Q2 = np.array([q_carp(q, fark[i]) for q in Q])
            Q2 /= np.linalg.norm(Q2, axis=1, keepdims=True)
            if not kuru:
                yerinde(j, b, ai, Q2.astype(np.float32))
            say += 1
    # Denetim: dinlenmede deri = yeni bağ pozu (yeni G2 ile ters bağ çarpımı birim)
    IBM2 = np.array([np.linalg.inv(G2[i]) for i in jt])
    if not (np.isfinite(P2).all() and np.isfinite(N2).all() and np.isfinite(IBM2).all()):
        dur("sayı değil (NaN/sonsuz)", et)
    kay = np.linalg.norm(P2 - P, axis=1)
    el_kose = int((kay > 1e-5).sum())
    print(et + " kemik=%s iz=%d tasinan_kose=%d en_cok=%.4f" % (",".join(ad_fark), say, el_kose, kay.max()))
    if kuru:
        print(et + " TAMAM (kuru)")
        return
    yerinde(j, b, at["POSITION"], P2.astype(np.float32))
    j["accessors"][at["POSITION"]]["min"] = [float(x) for x in P2.min(0)]
    j["accessors"][at["POSITION"]]["max"] = [float(x) for x in P2.max(0)]
    yerinde(j, b, at["NORMAL"], N2.astype(np.float32))
    if T2 is not None:
        yerinde(j, b, at["TANGENT"], T2.astype(np.float32))
    yerinde(j, b, sk["inverseBindMatrices"], IBM2.transpose(0, 2, 1).reshape(-1, 16).astype(np.float32))
    gecici = cikti + ".gecici"
    yaz(gecici, j, b)
    # Yeniden oku ve doğrula (geçici dosyada): düğüm zinciri ile ters bağ tutarlı, köşeler sayı; geçerse yerine taşınır
    j3, b3 = oku(gecici)
    G3, _ = dunyalar(j3)
    I3 = acc(j3, b3, j3["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    tut = float(np.max(np.array([np.abs(G3[i] @ I3[k] - np.eye(4)).max() for k, i in enumerate(jt)])))
    P3 = acc(j3, b3, j3["meshes"][0]["primitives"][0]["attributes"]["POSITION"])
    if not np.isfinite(tut) or tut > 1e-4 or not np.isfinite(P3).all():
        os.remove(gecici)
        dur("tutarsız bağ (%.2e)" % tut, et)
    os.replace(gecici, cikti)
    print(et + " TAMAM tutarlilik=%.2e" % tut)


if __name__ == "__main__":
    main(sys.argv[1:])
