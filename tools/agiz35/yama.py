#!/usr/bin/env python3
"""G35 GERÇEK AĞIZ YAMASI (Blender, bpy; tümü kodla).

  python tools/agiz35/yama.py <model> [--kaynak=<glb>] [--cikti=<glb>] [--ornek=48]

Eski yüzde ağız çevresini (burun altı – çene çukuru – yanak kıvrımı içi) düzgün bir eğri boyunca keser, yerine halkalı
gerçek ağız koyar: dudaklar (kabarık ön yüz, ıslak temas, iç yüz), ağız boşluğu, üst/alt diş yayı ve diş eti, dil, (varsa)
bıyık kabartması (derinin kendisi). Eski ağın KÖŞELERİ bit bit aynı kalır (gövde, el, giysi, yüz); yalnız dizin değişir, kesim köşeleri sona
eklenir. Ağız ayrı bir ağdır (düğüm "Agiz35", aynı deri/skin), ağız şekilleri karışım şeklidir (blend shape), çene inişi
Jaw kemiğinden gelir. Doku: yamanın kendi atlası (rengi eski yüz dokusundan akar), Blender Cycles ile ortam gölgesi (AO)
pişirilir. Araç tekrar koşulabilir: girdi zaten yamalıysa önce yama sökülür. Ayar: ayar.json (model başına)."""
import io
import json
import os
import sys
import tempfile

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boya  # noqa: E402
import parca  # noqa: E402
import sekil  # noqa: E402
from sekil import N, KD, ND, BOSLUK, DURUM, SIRA, smooth  # noqa: E402
from yuzey import KADRO, KOK, Kesim, Taban, Yuzey, deri_ucgen, dizi_agirlik, doku, halka, kes, kose_uret, yukle  # noqa: E402
from glb import acc, ekle, yaz  # noqa: E402

DUGUM = "Agiz35"
NORMAL_TABAN = 0.60                # deri satırlarında taban yüzeyi normalinin payı (dudağa doğru)
IC_ON = 0.72         # ağız içi normalinin yüzün önüne yaklaşma payı
# dudak içi → cep → boşluk → gırtlak: dişten boğaza doğru koyulaşır, hiçbir yerde siyah değil (sıcak kahve-gül)
IC_VARS = [[128, 63, 55], [132, 67, 58], [134, 70, 61], [110, 56, 49], [86, 43, 37], [64, 33, 28]]


# ------------------------------------------------------------------------------------------------ söküm (yeniden koşum)
def sok(yol):
    """Yamalı GLB'yi yama öncesine döndürür (kendi eklediklerini siler); yamasızsa olduğu gibi"""
    from glb import oku
    j, b = oku(yol)
    ex = j.get("extras", {}).get("agiz35")
    if not ex:
        return j, b, False
    if ex.get("surum", 1) >= 2:
        return sok2(j, b, ex)
    b = b[:ex["bin_boy"]]
    e = ex["eski"]
    j["accessors"] = j["accessors"][:e["accessors"]]
    j["bufferViews"] = j["bufferViews"][:e["bufferViews"]]
    j["images"] = j["images"][:e["images"]]; j["textures"] = j["textures"][:e["textures"]]; j["materials"] = j["materials"][:e["materials"]]
    j["meshes"] = j["meshes"][:e["meshes"]]
    n = e["nodes"]
    for x in j["nodes"][:n]:
        if "children" in x:
            x["children"] = [c for c in x["children"] if c < n]
    for sc in j["scenes"]:
        sc["nodes"] = [x for x in sc["nodes"] if x < n]
    j["nodes"] = j["nodes"][:n]
    j["meshes"][0]["primitives"][0].update(e["prim"])
    del j["extras"]["agiz35"]
    return j, b, True


def geri_dizin(kalan, sira, ucgen):
    """Eski üçgen dizini: çıkan üçgenler eski sırasına, kalanlar aradaki yerlere"""
    n = len(kalan) + len(sira)
    o = np.zeros((n, 3), np.int64); g = np.ones(n, bool)
    o[sira] = ucgen; g[sira] = False
    o[g] = kalan
    return o


def sok2(j, b, ex):
    """Sürüm 2 (sıkı) yamalı GLB: eski köşeler yeni dizilerin ilk ex["eski_kose"] satırıdır, eski üçgen dizini kalan + ex["cikan"]"""
    pr = j["meshes"][0]["primitives"][0]
    for k, i in list(pr["attributes"].items()):
        ac = j["accessors"][i]
        yi = ekle(j, b, acc(j, b, i)[:ex["eski_kose"]], ac["type"], ac["componentType"], 34962)
        if ac.get("normalized"):
            j["accessors"][yi]["normalized"] = True
        pr["attributes"][k] = yi
    Id = acc(j, b, pr["indices"]).reshape(-1, 3).astype(np.int64)
    ci, ct_ = [acc(j, b, i).astype(np.int64) for i in ex["cikan"][:2]]
    ek = list(ex["cikan"][2:]); don = []
    if len(ek) >= 3:                                       # sakalın çeneye bağlanan köşeleri özgün ağırlığına döner
        don += [(ek[0], "JOINTS_0", ek[1]), (ek[0], "WEIGHTS_0", ek[2])]
    if len(ek) in (2, 5):                                  # burun altı köşeleri özgün normaline
        don.append((ek[-2], "NORMAL", ek[-1]))
    if don:
        for si, k, e in [(acc(j, b, x).copy(), k_, acc(j, b, z).copy()) for x, k_, z in don]:
            ac = j["accessors"][pr["attributes"][k]]
            d = acc(j, b, pr["attributes"][k]).copy(); d[si.astype(np.int64).ravel()] = e
            yi = ekle(j, b, d, ac["type"], ac["componentType"], 34962)
            if ac.get("normalized"):
                j["accessors"][yi]["normalized"] = True
            pr["attributes"][k] = yi
    Ie = geri_dizin(Id[(Id < ex["eski_kose"]).all(1)], ci.ravel(), ct_.reshape(-1, 3))
    if len(Ie) != ex["eski_ucgen"]:
        raise SystemExit("AGIZ35 HATA: söküm üçgen sayısı")
    tip = j["accessors"][pr["indices"]]["componentType"]
    pr["indices"] = ekle(j, b, Ie.reshape(-1), "SCALAR", tip, 34963)
    n = len(j["nodes"]) - 1
    for x in j["nodes"]:
        if "children" in x:
            x["children"] = [c for c in x["children"] if c < n]
    for sc in j["scenes"]:
        sc["nodes"] = [x for x in sc["nodes"] if x < n]
    for k in ("nodes", "meshes", "materials", "textures", "images"):
        j[k] = j[k][:-1]
    del j["extras"]["agiz35"]
    j, b = siki(j, b)
    return j, b, True


def sakal_cene(m, ay):
    """Uzun sakal çeneyle iner (Halil, Urban: eski ağırlıkta sakalın çene payı 0'dı, açık ağızda alt dudak sakalın arkasında
    kalıyordu). Kafa payının bir kısmı Jaw'a geçer: ağız hizasından aşağı tam, sakalın ucuna ve yanlara doğru söner. Köşe
    konumları değişmez. ayar sakal_cene: pay, alt [tam, sıfır] (t), yan [tam, sıfır] (|s|), on [sıfır, tam] (x), boyun, inis"""
    a = ay["sakal_cene"]; adl = m["adlar"]; hi, ji = adl.index("Head"), adl.index("Jaw")
    P, J, W = m["P"], m["J"].copy(), m["W"].copy()
    s, t, x = np.abs(P[:, 2] - ay["z0"]), P[:, 1] - ay["y0"], P[:, 0]
    f = a["pay"] * smooth(a["alt"][1], a["alt"][0], t) * (1 - smooth(-0.013, -0.003, t)) * (1 - smooth(a["yan"][0], a["yan"][1], s)) * smooth(a["on"][0], a["on"][1], x)
    if a.get("inis"):                                        # öne uzanan sakal çene menteşesinden uzaktır, aynı payla iki kat iner: iniş sınırı (model birimi)
        f = np.minimum(f, a["inis"] / np.maximum(float(ay["cene"]) * (x - ay["mente"][0]), 1e-4) * f / a["pay"])
    wh, wj = (W * (J == hi)).sum(1), (W * (J == ji)).sum(1); bas = wh + wj
    if a.get("boyun"):
        # sakalın üstü boyna bağlıydı: baş ve çene oynarken yerinde kalıyor, alt dudağın derisi sakala düz bir çizgiyle giriyordu.
        # Boyun/köprücük payı (boyun kadarı) başa geçer; başa hâlâ yarıdan az bağlı kalan köşe hiç oynamaz (YUZTEST head05)
        yb = bas + (1 - bas) * a["boyun"] * smooth(0.0, 0.5, f / max(a["pay"], 1e-6)); f = f * smooth(0.55, 0.75, yb); yb = np.where(f > 1e-3, yb, bas)
    else:
        yb = bas; f = f * smooth(0.5, 0.75, bas)             # boyna/göğse bağlı köşe oynamaz (YUZTEST head05)
    ye = np.maximum(wj, f * yb)
    ix = np.nonzero(ye > wj + 1e-3)[0]
    for i in ix:
        d = {}; kk = (1 - yb[i]) / max(1 - bas[i], 1e-9) if bas[i] < 1 - 1e-6 else 1.0
        for q, w in zip(J[i], W[i]):
            if w > 0:
                d[int(q)] = d.get(int(q), 0.0) + float(w) * (1.0 if q in (hi, ji) else kk)
        d[hi] = d.get(hi, 0.0) + yb[i] - bas[i]
        d[hi] = d.get(hi, 0.0) - (ye[i] - wj[i]); d[ji] = ye[i]
        sr = sorted(((k, v) for k, v in d.items() if v > 1e-4), key=lambda q: -q[1])[:4]
        tw = sum(v for _, v in sr); J[i] = 0; W[i] = 0
        for k, (q, v) in enumerate(sr):
            J[i, k] = q; W[i, k] = v / tw
    m["J"], m["W"] = J, W
    return ix


def yuz_basa(m, ay):
    """Ağız çevresinin gövdeye (omurga, köprücük) bağlı payı başa geçer. Oyun gövdeyi yatayda genişletir (GDeri._en_uygula); kesim
    halkasında gövde payı kalırsa yüz ağı yana kayar, yama yerinde durur: yanakta ince kara ya da parlak bir yarık görünür (Fatih).
    Baş dönünce de yanak omuza çekiliyordu. Köşe konumları değişmez. ayar yuz_basa: [tam, sıfır] (kesim halkasından dışa, halka
    yarıçapının katı; 0 = halka), isteğe bağlı 3. ve 4. sayı: öne bakan yüz sınırı x [sıfır, tam]"""
    from yuzey import yaricap
    q = ay["yuz_basa"]; adl = m["adlar"]; hi = adl.index("Head")
    gv = [i for i, n in enumerate(adl) if n.startswith(("Spine", "Neck")) or "Clavicle" in n or n in ("Pelvis", "Waist", "Hip")]
    P, J, W = m["P"], m["J"].copy(), m["W"].copy()
    S, T = P[:, 2] - ay["z0"], P[:, 1] - ay["y0"]
    h = np.hypot(S, T) / yaricap(np.arctan2(T, S), ay["kesim"]) - 1.0
    x0, x1 = (q[2], q[3]) if len(q) > 3 else (0.02, 0.04)
    f = (1 - smooth(q[0], q[1], h)) * smooth(x0, x1, P[:, 0])
    g = (W * np.isin(J, gv)).sum(1)
    ix = np.nonzero((f > 1e-3) & (g > 1e-4))[0]
    for i in ix:
        d = {}
        for k, w in zip(J[i], W[i]):
            if w > 0:
                v = float(w) * (1 - f[i]) if int(k) in gv else float(w)
                d[int(k)] = d.get(int(k), 0.0) + v; d[hi] = d.get(hi, 0.0) + float(w) - v
        sr = sorted(((k, v) for k, v in d.items() if v > 1e-4), key=lambda a: -a[1])[:4]
        tw = sum(v for _, v in sr); J[i] = 0; W[i] = 0
        for k, (a, v) in enumerate(sr):
            J[i, k] = a; W[i, k] = v / tw
    m["J"], m["W"] = J, W
    return ix


def burun_alti(m, ay):
    """Burnun altındaki aşağı bakan üçgenler köşe normalini burnun önünden alıyordu: güneş orayı öne bakan ten gibi aydınlatıp
    burun altında parlak turuncu bir çizgi çiziyordu (Rıza; özgün modelde de var). O köşelerin normali yüzeyin kendi normaline
    döner; konum, doku, ağırlık değişmez. ayar burun_alti: [|s| sınırı, t alt, t üst, pay]"""
    q = ay["burun_alti"]; P, N, I = m["P"], m["N"], m["I"]
    s, t = np.abs(P[:, 2] - ay["z0"]), P[:, 1] - ay["y0"]
    f = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); al = np.linalg.norm(f, axis=1); fn = f / np.maximum(al, 1e-15)[:, None]
    ic = (s < q[0]) & (t > q[1]) & (t < q[2]); u = ic[I].all(1) & (fn[:, 1] < -0.5) & (P[I, 0].min(1) > 0.03)
    T = np.zeros_like(P)
    for k in range(3):
        np.add.at(T, I[u, k], f[u])
    ix = np.nonzero(np.linalg.norm(T, axis=1) > 1e-12)[0]; T = T[ix] / np.linalg.norm(T[ix], axis=1, keepdims=True)
    y = N[ix] * (1 - q[3]) + T * q[3]; y /= np.linalg.norm(y, axis=1, keepdims=True)
    k = (N[ix] * T).sum(1) < 0.93; ix, y = ix[k], y[k]
    m["N"] = N.copy(); m["N"][ix] = y
    return ix


def siki(j, b, kalsin=()):
    """Kullanılmayan erişimcileri ve bufferView'ları atar, BIN'i yeniden dizer. kalsin: ayrıca korunacak erişimciler.
    → (j, b) (dizinler yerinde güncellenir); kalsin'in yeni numaraları j["_kalan"]"""
    kul = []

    def gez(d, k):
        if d.get(k) is not None:
            kul.append((d, k))
    for m in j["meshes"]:
        for p in m["primitives"]:
            for k in p["attributes"]:
                gez(p["attributes"], k)
            gez(p, "indices")
            for t in p.get("targets", []):
                for k in t:
                    gez(t, k)
    for s_ in j.get("skins", []):
        gez(s_, "inverseBindMatrices")
    for an in j.get("animations", []):
        for s_ in an["samplers"]:
            gez(s_, "input"); gez(s_, "output")
    kal = {"_%d" % i: x for i, x in enumerate(kalsin)}
    for k in kal:
        gez(kal, k)
    es = {}
    for d, k in kul:
        es.setdefault(d[k], None)
    yeni_a = []
    for i in sorted(es):
        es[i] = len(yeni_a); yeni_a.append(j["accessors"][i])
    for d, k in kul:
        d[k] = es[d[k]]
    j["accessors"] = yeni_a
    # bufferView
    bk = []
    for a in yeni_a:
        if "bufferView" in a:
            bk.append((a, "bufferView"))
        if "sparse" in a:
            bk.append((a["sparse"]["indices"], "bufferView")); bk.append((a["sparse"]["values"], "bufferView"))
    for im in j.get("images", []):
        if "bufferView" in im:
            bk.append((im, "bufferView"))
    bs = {}
    for d, k in bk:
        bs.setdefault(d[k], None)
    nb = bytearray(); nv = []
    for i in sorted(bs):
        v = dict(j["bufferViews"][i]); o = v.get("byteOffset", 0)
        while len(nb) % 4:
            nb.append(0)
        v["byteOffset"] = len(nb); nb.extend(b[o:o + v["byteLength"]])
        bs[i] = len(nv); nv.append(v)
    for d, k in bk:
        d[k] = bs[d[k]]
    j["bufferViews"] = nv
    j["_kalan"] = [kal["_%d" % i] for i in range(len(kalsin))]
    if not kalsin:
        del j["_kalan"]
    return j, nb


def ekle_seyrek(j, b, dizi, esik):
    """Karışım şekli farkı: yalnız eşiği aşan köşeler (glTF sparse). Kayıpsıza yakın: atılan fark ≤ eşik"""
    d = dizi.astype(np.float32)
    ix = np.nonzero(np.abs(d).max(1) > esik)[0]
    if len(ix) * 14 > len(d) * 12 or len(ix) == 0:
        if len(ix) == 0:
            ix = np.array([0]); d = d * 0
        else:
            return ekle(j, b, d, "VEC3", 5126, 34962)
    ii = ekle(j, b, ix.astype(np.uint16)[:, None], "SCALAR", 5123)
    vi = ekle(j, b, d[ix], "VEC3", 5126)
    ab = {k: j["accessors"][k]["bufferView"] for k in (ii, vi)}
    z = np.zeros_like(d); z[ix] = d[ix]
    j["accessors"].append({"componentType": 5126, "count": len(d), "type": "VEC3", "min": [float(x) for x in z.min(0)], "max": [float(x) for x in z.max(0)],
                           "sparse": {"count": len(ix), "indices": {"bufferView": ab[ii], "componentType": 5123}, "values": {"bufferView": ab[vi]}}})
    return len(j["accessors"]) - 1


def yukle_temiz(ad, yol):
    j, b, eski = sok(yol)
    if eski:
        gec = os.path.join(tempfile.gettempdir(), "agiz35_%s_%d.glb" % (ad, os.getpid()))
        yaz(gec, j, bytearray(b))
        m = yukle(ad, gec)
        os.remove(gec)
        return m
    return yukle(ad, yol)


# ------------------------------------------------------------------------------------------------ ağ toplama
class Ag:
    """Parça parça köşe/üçgen toplayıcı. ana[i]: aynı topolojik köşenin ilk kopyası (UV dikişi)"""

    def __init__(self):
        self.P, self.UV, self.AG, self.F, self.ana, self.I = [], [], [], [], [], []
        self.n = 0
        self.dil = {}

    def ekle(self, ad, P, UV, AG, bayrak, ana=None):
        k = len(P)
        self.dil[ad] = (self.n, self.n + k)
        self.P.append(P); self.UV.append(UV); self.AG += AG
        self.F.append(np.broadcast_to(np.asarray(bayrak, float), (k, 2)).copy())
        self.ana.append((np.arange(k) if ana is None else ana) + self.n)
        self.n += k
        return self.n - k

    def ucgen(self, t):
        self.I += [tuple(x) for x in t]


def izgara_ucgen(b0, R, C, ters=False):
    t = []
    for r in range(R - 1):
        for c in range(C - 1):
            a, b, d, e = b0 + r * C + c, b0 + r * C + c + 1, b0 + (r + 1) * C + c, b0 + (r + 1) * C + c + 1
            q = [(a, b, e), (a, e, d)]
            t += [x[::-1] for x in q] if ters else q
    return t


def normaller(P, I, ana):
    n = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]])
    o = np.zeros_like(P)
    for k in range(3):
        np.add.at(o, ana[I[:, k]], n)
    o = o[ana]
    return o / (np.linalg.norm(o, axis=1, keepdims=True) + 1e-20)


def dunya(q, ay):
    """yerel (s,t,x) → model (x,y,z)"""
    q = np.asarray(q)
    return np.stack([q[..., 2], q[..., 1] + ay["y0"], q[..., 0] + ay["z0"]], -1)


def kur(ad, m, ay, ornek):
    olcu = json.load(open(os.path.join(KOK, "tools", "yuz", "olcu.json")))[ad]
    adl = m["adlar"]
    hi, ji = adl.index("Head"), adl.index("Jaw")
    jaw = m["bag"][ji][:3, 3]
    jaw_aci = float(ay.get("cene", olcu["jaw_aci"]))
    # --- kesim
    k = kes(m, ay)
    P2, N2, UV2, C2, AG2 = kose_uret(m, k["yeni"])
    nP = len(m["P"])
    lp, kot = halka(P2, [(a - nP, b - nP) for a, b in k["kenar"]])
    if kot or len(lp) != 1:
        raise SystemExit("AGIZ35 HATA %s: kesim halkasi tek degil: %s kotu=%d" % (ad, [len(x) for x in lp], len(kot)))
    lp = lp[0]
    HP = P2[lp]
    yer = np.stack([HP[:, 2] - ay["z0"], HP[:, 1] - ay["y0"], HP[:, 0]], 1)
    al = 0.5 * np.sum(yer[:, 0] * np.roll(yer[:, 1], -1) - np.roll(yer[:, 0], -1) * yer[:, 1])
    if al < 0:
        lp = lp[::-1]; yer = yer[::-1]
    # başlangıç: sağ köşe yönü (açı 0'a en yakın)
    b0 = int(np.argmin(np.abs(np.arctan2(yer[:, 1], yer[:, 0]))))
    lp = lp[b0:] + lp[:b0]; yer = np.roll(yer, -b0, axis=0)
    HN = N2[lp]; HA = [AG2[i] for i in lp]
    # --- taban yüzey
    deri = m["I"][deri_ucgen(m)]
    yz = Yuzey(m, deri, ay)
    F = Kesim(ay)(m["P"])
    kul = np.unique(deri)
    s_, t_ = m["P"][:, 2] - ay["z0"], m["P"][:, 1] - ay["y0"]
    yakin = kul[(F[kul] > 0) & (F[kul] < 0.45) & (m["P"][kul, 0] > 0.03)]
    if ay.get("burun"):
        yakin = yakin[~((m["P"][yakin, 0] > ay["burun"][0]) & (t_[yakin] > ay["burun"][1]))]
    X, _, _ = yz.x(s_[yakin], t_[yakin])
    yakin = yakin[np.abs(X - m["P"][yakin, 0]) < 0.004]
    nok = [yer, np.stack([s_[yakin], t_[yakin], m["P"][yakin, 0]], 1)]
    if ay.get("taban"):
        nok.append(np.array(ay["taban"], float))
    B = Taban(np.concatenate(nok), ay.get("taban_yumusat", 1e-4))
    A = sekil.Agiz(ay, B, yer, jaw[:2], jaw_aci)
    # --- satırlar: her durumda (satır, N, 3)
    bos = A.bosluk()

    def satirlar(d):
        dd = A.konum(d if d else sekil.durum())["dudak"]
        return np.concatenate([A.deri(d), dd, bos], 0)
    R0 = satirlar(None)
    RS = {k_: satirlar(DURUM[k_] | ay.get("durum", {}).get(k_, {})) for k_ in SIRA}
    nR = R0.shape[0]
    ag = Ag()
    H_ = {ad_: [] for ad_ in ["rest"] + SIRA}
    cw = A.cene_w()

    def ag_sat(r):
        """ağız satırı r'nin köşe ağırlıkları"""
        out = []
        for c in range(N):
            if r < KD:
                u = (r + 0.5) / KD
                # halkadaki en yakın köşelerin ağırlığı
                d0 = halka_ag(c)
                g = smooth(0.0, 0.85, u)
                d = {k_: v * (1 - g) for k_, v in d0.items()}
                d[hi] = d.get(hi, 0) + g * (1 - cw[c]); d[ji] = d.get(ji, 0) + g * cw[c]
            elif r < KD + ND:
                d = {hi: 1 - cw[c], ji: cw[c]}
            else:
                u = (r - KD - ND + 1) / BOSLUK
                w = cw[c] * (1 - 0.55 * u)
                d = {hi: 1 - w, ji: w}
            out.append({k_: v for k_, v in d.items() if v > 1e-4})
        return out

    Lh = A.h_L

    def halka_ag(c):
        L = A.sut_L[c]; i = int(np.searchsorted(Lh, L, side="right") - 1) % len(HA); i2 = (i + 1) % len(HA)
        f = (L - Lh[i]) / max(Lh[i + 1] - Lh[i], 1e-12)
        d = {}
        for q, p in ((HA[i], 1 - f), (HA[i2], f)):
            for k_, v in q.items():
                d[k_] = d.get(k_, 0) + v * p
        return d

    sv = boya.satir_v()
    M = len(yer)
    # 1) etek: kesim halkasının dışında, eski derinin altında kalan pay (uzak LOD'da halka oynarsa arkası boş kalmasın)
    # yüzeyin kendi normaline göre gömülür: düz geriye (−x) itilirse dik yanakta derinin üstüne çıkıp halka gibi görünüyordu
    r_ = np.stack([yer[:, 0], yer[:, 1], np.zeros(M)], 1); r_ /= np.linalg.norm(r_, axis=1, keepdims=True)
    n_ = HN[:, [2, 1, 0]] / np.linalg.norm(HN, axis=1, keepdims=True)                      # (s, t, x) ekseni
    d_ = r_ - n_ * (r_ * n_).sum(1, keepdims=True); d_ /= np.linalg.norm(d_, axis=1, keepdims=True) + 1e-9
    etek = yer + d_ * 0.0012 - n_ * 0.0013
    hu = np.append(A.h_sut, N) / N
    if hu[0] > 0.5:
        hu[0] -= 1.0
    hu = np.maximum(hu, 0.0)
    hs = [list(range(M)) + [0]][0]
    ana = np.array(hs)
    e0 = ag.ekle("etek", etek[hs], boya.uv(boya.B_AGIZ, hu, np.full(M + 1, -0.004)), [HA[i] for i in hs], (1, 0), ana)
    h0 = ag.ekle("halka", yer[hs], boya.uv(boya.B_AGIZ, hu, np.zeros(M + 1)), [HA[i] for i in hs], (1, 0), ana)
    ag.ucgen(izgara_ucgen(e0, 2, M + 1))
    # 2) ağız satırları (dikişte sütun N = sütun 0'ın kopyası)
    cs = list(range(N)) + [0]
    s0 = None
    for r in range(nR):
        deri_mi = 0.0 if r > KD + 5 else [1.4, 2.0, 2.0, 2.0, 1.8, 0.5][r - KD] if r >= KD else 1.0     # 2: dudak kırmızısı (uzak okunurluk)
        ga = ag_sat(r)
        b_ = ag.ekle("satir%d" % r, R0[r][cs], boya.uv(boya.B_AGIZ, np.arange(N + 1) / N, np.full(N + 1, sv[1 + r])), [ga[c] for c in cs],
                     (deri_mi, 0.0), np.array(cs))
        s0 = b_ if s0 is None else s0
    ag.ucgen(izgara_ucgen(s0, nR, N + 1))
    # fermuar: halka (M) ↔ ilk deri satırı (N)
    i = c = 0
    while i < M or c < N:
        if c >= N or (i < M and hu[i + 1] * N <= c + 1):
            ag.ucgen([(h0 + i, h0 + i + 1, s0 + c)]); i += 1
        else:
            ag.ucgen([(h0 + i, s0 + c + 1, s0 + c)]); c += 1
    # gırtlak
    son = R0[-1]
    g0 = ag.ekle("girtlak", np.array([son.mean(0) - [0, 0, 0.4 * A.X]]), boya.uv(boya.B_AGIZ, np.array([0.5]), np.array([1.0])), [{hi: 0.6, ji: 0.4}], (0, 0))
    ag.ucgen([(s0 + (nR - 1) * (N + 1) + c, s0 + (nR - 1) * (N + 1) + c + 1, g0) for c in range(N)])
    # 3) dişler
    for ust, bb, j_ in ((True, boya.B_DISU, hi), (False, boya.B_DISA, ji)):
        g, Us, q, no = parca.dis_yayi(A, ust)
        R, C = g.shape[:2]
        uvv = boya.uv(bb, np.broadcast_to(Us, (R, C)), np.broadcast_to((np.arange(R) / (R - 1))[:, None], (R, C)))
        b_ = ag.ekle("dis_ust" if ust else "dis_alt", g.reshape(-1, 3), uvv.reshape(-1, 2), [{j_: 1.0}] * (R * C), (0.0, 1.0))
        ag.ucgen(izgara_ucgen(b_, R, C, ters=not ust))
    dis_us = Us
    # 4) dil
    g = parca.dil(A); R, C = g.shape[:2]
    uvv = boya.uv(boya.B_DIL, np.broadcast_to(np.linspace(0, 1, C), (R, C)), np.broadcast_to(np.linspace(0, 1, R)[:, None], (R, C)))
    b_ = ag.ekle("dil", g.reshape(-1, 3), uvv.reshape(-1, 2), [{ji: 1.0}] * (R * C) if True else None, (0.0, 0.4))
    ag.ucgen(izgara_ucgen(b_, R, C))
    P0 = np.concatenate(ag.P); UV = np.concatenate(ag.UV); FL = np.concatenate(ag.F); ANA = np.concatenate(ag.ana)
    I = np.array(ag.I, np.int64)
    ic_kose = FL[:, 0] < 0.4                       # ağız içi, diş, dil
    # --- durum konumları
    PS = {}; DM = {k_: DURUM[k_] | ay.get("durum", {}).get(k_, {}) for k_ in SIRA}
    for d in SIRA:
        P = P0.copy()
        for r in range(nR):
            a, b = ag.dil["satir%d" % r]
            P[a:b] = RS[d][r][cs]
        for pk, an, yon in (("dis_ust", "dis_u", 1.0), ("dis_alt", "dis_a", -1.0)):
            if DM[d][an]:
                a, b = ag.dil[pk]
                P[a:b, 1] += yon * DM[d][an] * A.V; P[a:b, 2] -= 0.35 * DM[d][an] * A.X
        if DM[d]["dil"]:
            a, b = ag.dil["dil"]
            u = np.repeat(np.linspace(0, 1, 8), 11)
            P[a:b, 1] += 0.55 * A.V * (1 - smooth(0.1, 0.75, u)); P[a:b, 2] += 0.30 * A.X * (1 - smooth(0.0, 0.5, u))
        if DM[d]["dil_yan"]:             # yayvan ses: dilin yanları azı dişlerine değer (uzak köşede dil birden bitip koyu boşluk kalmasın)
            a, b = ag.dil["dil"]; g = DM[d]["dil_yan"]
            kn = np.abs(np.tile(np.sin(np.linspace(-1, 1, 11) * np.pi / 2), 8)); u = np.repeat(np.linspace(0, 1, 8), 11)
            P[a:b, 0] *= 1 + 0.30 * g * smooth(0.0 if g <= 1.0 else -0.25, 0.3 if g <= 1.0 else 0.2, u);      # o/u'da uç da yayvan: yandan bakışta tek köşeye yığılan top okunmasın
            P[a:b, 1] += 0.30 * A.V * g * kn ** 2 * smooth(0.0, 0.3, u)
        if DM[d]["dil_geri"]:            # o/u: dil geri çekilir, ucu iner (ağız deliğinde top gibi durmasın)
            a, b = ag.dil["dil"]
            u = np.repeat(np.linspace(0, 1, 8), 11); g = DM[d]["dil_geri"]
            P[a:b, 2] -= 0.45 * A.X * g * (1 - 0.6 * u); P[a:b, 1] -= 0.82 * A.V * g * (1 - 0.5 * u)
        if DM[d]["dil_in"]:              # u/ü ve büzük kapalı ağız: dil kendi kökünde yassılıp geri çekilir (hep kendi hacminin içinde: çeneden taşmaz,
            a, b = ag.dil["dil"]         # yarı ağırlıkta da yanıp sönmeden küçülür)
            q = P[a:b].copy(); hd = np.stack([q[:, 0] * 0.75, np.full(b - a, q[:, 1].min()), np.full(b - a, q[:, 2].min())], 1)
            P[a:b] = q + (hd - q) * 0.94 * DM[d]["dil_in"]
        PS[d] = P
    W0 = dunya(P0, ay)
    WS = {d: dunya(PS[d], ay) for d in SIRA}
    # --- sarım denetimi: dudak satırlarının ön yüzü kameraya (+x) baksın
    a = s0 + (KD + 2) * (N + 1)
    n = normaller(W0, I, ANA)
    if n[a:a + N, 0].mean() < 0:
        I = I[:, ::-1]; n = -n
    # parça parça dışa bakma: diş, dil ön yüzü +x / dil üstü +y
    n = normaller(W0, I, ANA)
    for p, ek in (("dis_ust", 0), ("dis_alt", 0), ("dil", 1)):
        if p not in ag.dil:
            continue
        a, b = ag.dil[p]
        orta = slice(a, b)
        if p == "dil":
            v = n[orta, 1].mean()
        else:
            v = n[orta, 0].mean()
        if v < 0:
            t = (I[:, 0] >= a) & (I[:, 0] < b)
            I[t] = I[t][:, ::-1]
    # --- normaller (halka ve ilk satırlar eski yüzün normaline yumuşak geçer)
    HNc = np.stack([np.interp(np.arange(N) / N, hu, HN[hs][:, z]) for z in range(3)], 1)

    J, Wt = dizi_agirlik(ag.AG)
    jw = (Wt * (J == ji)).sum(1)

    e_ = 4e-4                                                       # taban yüzeyinin normali (model ekseni: x ön, y yukarı, z yan)
    TN = []
    for r in range(KD + 6):
        s_, t_ = R0[r][:, 0], R0[r][:, 1]
        ds = (B(s_ + 6 * e_, t_) - B(s_ - 6 * e_, t_)) / (12 * e_); dt = (B(s_, t_ + 6 * e_) - B(s_, t_ - 6 * e_)) / (12 * e_)
        q = np.stack([np.ones_like(ds), -dt, -ds], 1)
        TN.append(q / np.linalg.norm(q, axis=1, keepdims=True))

    def nrm(P, th=0.0):
        """normaller şeklin KENDİ çene açısındaki pozda hesaplanır, kemik karışımının tersiyle dinlenme uzayına döner
        (çene inmeden hesaplanırsa O/U'da köşenin alt yarısı katlıdır: üst-alt normali 120° sıçrar, sert ton çizgisi)"""
        c_, s_ = np.cos(-th), np.sin(-th)
        R_ = np.array([[c_, -s_, 0], [s_, c_, 0], [0, 0, 1]])
        o_ = np.array([jaw[0], jaw[1], 0.0])
        w_ = jw[:, None]
        nn = normaller(P * (1 - w_) + ((P - o_) @ R_.T + o_) * w_, I, ANA)
        if th:
            M_ = np.eye(3)[None] * (1 - jw)[:, None, None] + R_[None] * jw[:, None, None]
            nn = np.linalg.solve(M_, nn[:, :, None])[:, :, 0]
            nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-20
        for p in ("etek", "halka"):
            a, b = ag.dil[p]
            nn[a:b] = HN[hs]
        for r in range(KD):
            a, b = ag.dil["satir%d" % r]
            g_ = (1 - smooth(0.05, 0.75, (r + 0.5) / KD))
            q = nn[a:b] * (1 - g_) + HNc[cs] * g_
            nn[a:b] = q / np.linalg.norm(q, axis=1, keepdims=True)
        # dudak ve çevresi: normal, yüzün düzgün taban yüzeyine yaklaşır. Yalnız geometriden gelirse alçak yan ışıkta (12b meşalesi)
        # dudak sınırındaki kıvrım ince parlak çizgi, alt dudağın altı sert leke oluyordu (toon ışık eşiği keskin).
        for r in range(KD + 6):
            a, b = ag.dil["satir%d" % r]
            k_ = NORMAL_TABAN * smooth(0.3, 0.9, (r + 0.5) / KD) if r < KD else (0.70, 0.58, 0.44, 0.40, 0.48, 0.60)[r - KD]
            q = nn[a:b] * (1 - k_) + TN[r][cs] * k_
            nn[a:b] = q / np.linalg.norm(q, axis=1, keepdims=True)
        # ağız içi gölge almaz (oyunda gölge kapalı): yana ya da yukarı bakan iç duvar güneşi tam alıp yüzden parlak kızıl
        # yanıyordu. İç yüzeyin normali yüzün önüne yaklaştırılır: içerisi, yanağın aldığı ışığı alır.
        q = nn[ic_kose] * (1 - IC_ON) + np.array([1.0, 0, 0]) * IC_ON
        nn[ic_kose] = q / np.linalg.norm(q, axis=1, keepdims=True)
        return nn
    NR0 = nrm(W0); NS = {d: nrm(WS[d], (DURUM[d] | ay.get("durum", {}).get(d, {}))["cene"] * jaw_aci) for d in SIRA}
    bilgi = dict(ic=ay.get("ic", IC_VARS))
    # --- doku
    tex = doku(m)
    yari = 0.05
    im, ok, S, T_ = boya.onden(yz, m["UV"], tex, yari, int(ay.get("onden_n", 512)))
    mas = maske(ay, S, T_)
    ten = np.median(im[(Kesim2(ay, S, T_)) & ~mas & ok], axis=0) if not ay.get("ten") else boya.lin(ay["ten"])
    bilgi["ten"] = ten
    bilgi["halka"] = (hu, yer[hs][:, :2])
    alan = boya.ten_alani(ay, im, ok, mas, S, T_, yari, ten)
    gs = np.concatenate([A.dis[None, :, 0], R0[:, :, 0]], 0); gt = np.concatenate([A.dis[None, :, 1], R0[:, :, 1]], 0)
    gs = np.concatenate([gs, gs[-1:]], 0); gt = np.concatenate([gt, gt[-1:]], 0)
    gs = np.concatenate([gs, gs[:, :1]], 1); gt = np.concatenate([gt, gt[:, :1]], 1)
    atl = np.zeros((boya.AH, boya.AW, 3)) + ten
    boya.yaz_bolge(atl, boya.B_AGIZ, boya.agiz_dokusu(ay, gs, gt, alan, yari, bilgi))
    boya.yaz_bolge(atl, boya.B_DISU, boya.dis_dokusu(ay, boya.B_DISU, None, dis_yay_u(A, True), True, bilgi))
    boya.yaz_bolge(atl, boya.B_DISA, boya.dis_dokusu(ay, boya.B_DISA, None, dis_yay_u(A, False), False, bilgi))
    boya.yaz_bolge(atl, boya.B_DIL, boya.dil_dokusu(ay, bilgi))
    # --- ortam gölgesi (Blender Cycles)
    aci = jaw_aci * 1.0

    def posla(W_, th):
        w = (Wt * (J == ji)).sum(1)[:, None]
        o = np.array([jaw[0], jaw[1], 0.0]); c_, s_2 = np.cos(-th), np.sin(-th)
        Rz = np.array([[c_, -s_2, 0], [s_2, c_, 0], [0, 0, 1]])
        return W_ * (1 - w) + ((W_ - o) @ Rz.T + o) * w
    ao_r = ao_pisir(posla(W0, 0), I, UV, ornek, ay)
    ao_a = ao_pisir(posla(WS["A"], aci), I, UV, ornek, ay)
    # Dinlenen dudağın iç yüzü köşede deriye değerse derideki AO'da küçük, koyu bir leke pişer; ağız açılınca ben gibi görünür (Tolga).
    # Köşenin dışındaki deride açık ağzın temiz gölgesi geçer
    x0, y0, x1, y1 = boya.B_AGIZ
    kd_ = smooth(0.90, 0.97, np.abs(np.cos(2 * np.pi * (np.arange(boya.AW) + 0.5 - x0) / (x1 - x0))))[None]
    kd_ = kd_ * (1 - smooth(sv[KD + 2], sv[KD + 3], (np.arange(boya.AH) + 0.5 - y0) / (y1 - y0)))[:, None]
    kd_[:, x1:] = 0.0
    ao_r = ao_r * (1 - kd_) + np.maximum(ao_r, ao_a) * kd_
    ag_ = agirlik_haritasi()
    ao = ao_r * (1 - ag_) + ao_a * ag_
    taban_ = np.where(ag_ > 0.5, 0.42, 0.50)                  # ağız içi AO'su hiç siyaha inmez
    ao = taban_ + (1 - taban_) * np.clip(ao / np.where(ag_ > 0.5, 0.75, 0.92), 0, 1)
    # kesim halkasına yakın yerde etkisiz (ton farkı olmasın)
    x0, y0, x1, y1 = boya.B_AGIZ
    vv = (np.arange(boya.AH) + 0.5 - y0) / (y1 - y0)
    et = np.ones_like(ao); et[:, :x1 + 8] = smooth(0.03, 0.25, vv)[:, None]
    ao = 1 - (1 - ao) * et
    # gölge sıcak: yeşil/mavi biraz daha çok kararır
    atl2 = atl * np.stack([ao ** 0.80, ao, ao ** 1.04], -1)
    atl2[y0:y1, x0:x1] = kose_dengele(atl2[y0:y1, x0:x1], sv)
    for k_ in range(1, 7):                                      # taşma payı (U sarar)
        atl2[y0:y1, x0 - k_] = atl2[y0:y1, x1 - k_]; atl2[y0:y1, x1 - 1 + k_] = atl2[y0:y1, x0 - 1 + k_]
    img = np.clip(boya.srgb(atl2) + 0.5, 0, 255).astype(np.uint8)
    rapor = olc(boya.srgb(atl), ten, ay, sv)
    return dict(kes=k, P2=P2, N2=N2, UV2=UV2, C2=C2, AG2=AG2, P=W0, N=NR0, PS=WS, NS=NS, UV=UV, FL=FL, J=J, W=Wt, I=I, img=img, jaw_aci=jaw_aci,
                A=A, rapor=rapor, dil=ag.dil)


def dis_yay_u(A, ust):
    return parca.dis_yayi(A, ust)[1]


def Kesim2(ay, S, T, oran=False):
    from yuzey import yaricap
    r = np.hypot(S, T) / yaricap(np.arctan2(T, S), ay["kesim"])
    if oran:
        return r - 1.0
    return (r > 0.75) & (r < 1.15) & (T < 0.0)


def maske(ay, S, T):
    """Doldurulacak yer: eski boyalı dudak ve bıyık (ayar 'maske': [[s, t], ...] çokgenler, sağ-sol simetrik)"""
    from PIL import Image, ImageDraw
    n = S.shape[0]; yari = S.max() + (S[0, 1] - S[0, 0]) / 2
    im = Image.new("L", (n, n), 0); d = ImageDraw.Draw(im)
    for c in ay.get("maske", []):
        for sg in (1, -1):
            d.polygon([((sg * a + yari) / (2 * yari) * n, (b + yari) / (2 * yari) * n) for a, b in c], fill=255)
    m = np.asarray(im) > 0
    bi = ay.get("biyik")
    if bi and not bi.get("sakalli"):
        # bıyığın üstündeki yanak özgün boyasıyla kalır: maske orada halkaya kadar uzanırsa dolgu burun gölgesinden gelir, sert
        # kenarlı düz ten yaması bırakır (Nihat, Hikmet). Burnun arkasında (|s| küçük) özgün boya burnun kendisidir → maske kalır.
        m &= (T < boya.egri(bi["ust"], S) + bi.get("ust_pay", 0.0008)) | (np.abs(S) < bi.get("burun_yari", 0.013))
    return m


def kose_dengele(b, sv):
    """Ağız köşesi (U = 0 ve 0,5): pişen gölge dinlenmedeki dar kıvrımındır; O/U'da köşe açılınca üst-alt ton basamağı ve
    koyu çentik görünür. Köşe çevresinde üst ve alt yarı aynı tona gelir, iç satırlarda gölge U boyunca yumuşar."""
    from scipy.ndimage import gaussian_filter1d
    h, w = b.shape[:2]
    u = (np.arange(w) + 0.5) / w; v = (np.arange(h) + 0.5) / h
    sn = np.abs(np.sin(2 * np.pi * u))
    ic = smooth(sv[1 + KD + 1], sv[1 + KD + 5], v)[:, None, None]
    genis = gaussian_filter1d(b, w * 0.035, axis=1, mode="wrap")
    b = b + (genis - b) * (ic * (1 - smooth(0.25, 0.70, sn))[None, :, None])
    k = (1 - smooth(0.0, 0.42, sn))[None, :, None] * smooth(sv[1] * 0.5, sv[1 + KD] * 0.8, v)[:, None, None]
    return b * (1 - 0.5 * k) + b[:, ::-1] * 0.5 * k


def agirlik_haritasi():
    """Atlasta hangi texel A pozunun (açık ağız) AO'sunu alır: iç yüz, boşluk, diş, dil"""
    a = np.zeros((boya.AH, boya.AW))
    for b in (boya.B_DISU, boya.B_DISA, boya.B_DIL):
        a[b[1] - 5:b[3] + 5, b[0] - 7:b[2] + 7] = 1
    sv = boya.satir_v()
    x0, y0, x1, y1 = boya.B_AGIZ
    v = (np.arange(boya.AH) + 0.5 - y0) / (y1 - y0)
    g = smooth(sv[1 + KD + 3], sv[1 + KD + 5], v)
    a[:, :x1 + 8] = g[:, None]
    return a


def ao_pisir(P, I, UV, ornek, ay):
    """Blender Cycles AO → (AH, AW) 0..1 (satır 0 üst)"""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new("yama")
    olc_ = 100.0
    me.from_pydata([tuple(p * olc_) for p in P], [], [tuple(int(v) for v in t) for t in I])
    ul = me.uv_layers.new(name="uv")
    lv = np.empty(len(me.loops), np.int64); me.loops.foreach_get("vertex_index", lv)
    uv = UV[lv].copy(); uv[:, 1] = 1 - uv[:, 1]
    ul.data.foreach_set("uv", uv.astype(np.float32).ravel())
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
    ob = bpy.data.objects.new("yama", me); sc = bpy.context.scene
    sc.collection.objects.link(ob)
    im = bpy.data.images.new("ao", boya.AW, boya.AH, float_buffer=True); im.colorspace_settings.name = "Non-Color"
    mt = bpy.data.materials.new("m"); mt.use_nodes = True
    nd = mt.node_tree.nodes.new("ShaderNodeTexImage"); nd.image = im; mt.node_tree.nodes.active = nd
    me.materials.append(mt)
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = ornek
    w = bpy.data.worlds.new("w"); sc.world = w
    w.light_settings.distance = ay.get("ao_uzak", 3.0)
    ob.select_set(True); bpy.context.view_layer.objects.active = ob
    bpy.ops.object.bake(type="AO", margin=6, use_clear=True)
    px = np.empty(boya.AW * boya.AH * 4, np.float32); im.pixels.foreach_get(px)
    from scipy.ndimage import gaussian_filter
    a = px.reshape(boya.AH, boya.AW, 4)[::-1, :, 0]
    return gaussian_filter(a, 0.8)


def olc(img, ten, ay, sv):
    """Dudak ↔ ten doygunluk ve renk ölçüsü (sRGB)"""
    import colorsys
    x0, y0, x1, y1 = boya.B_AGIZ
    v = sv[1 + KD + 1:1 + KD + 5]
    r0, r1 = int(y0 + v[0] * (y1 - y0)), int(y0 + v[-1] * (y1 - y0))
    alt = img[r0:r1, x0 + (x1 - x0) * 5 // 8:x0 + (x1 - x0) * 7 // 8].reshape(-1, 3).mean(0)
    t = boya.srgb(ten)
    hs = lambda c: colorsys.rgb_to_hsv(*(c / 255.0))
    return dict(ten=[round(float(x)) for x in t], dudak=[round(float(x)) for x in alt], ten_doy=round(hs(t)[1], 3), dudak_doy=round(hs(alt)[1], 3))


# ------------------------------------------------------------------------------------------------ GLB
def glb_yaz(m, y, yol):
    from PIL import Image
    j, b = m["j"], m["b"]
    pr = m["pr"]; at = pr["attributes"]
    # söküm (yeniden koşum) için: çıkan üçgenlerin eski sırası ve köşeleri; kalanlar yeni dizinde sırasıyla durur
    Id = y["kes"]["I_dis"]; n0 = len(m["P"]); kalan = Id[(Id < n0).all(1)]
    say_ = {}
    for t_ in map(tuple, kalan):
        say_[t_] = say_.get(t_, 0) + 1
    cik = []
    for i_, t_ in enumerate(map(tuple, m["I"])):
        if say_.get(t_, 0) > 0:
            say_[t_] -= 1
        else:
            cik.append(i_)
    cik = np.array(cik, np.int64)
    if not np.array_equal(geri_dizin(kalan, cik, m["I"][cik]), m["I"]):
        raise SystemExit("AGIZ35 HATA: eski üçgen dizini geri kurulamıyor")
    cik_i = ekle(j, b, cik.astype(np.uint32)[:, None], "SCALAR", 5125); cik_t = ekle(j, b, m["I"][cik].astype(np.uint32).reshape(-1, 1), "SCALAR", 5125)
    # eski ağ: köşeler AYNEN + kesim köşeleri (sona)
    nm = {"POSITION": y["P2"], "NORMAL": y["N2"], "TEXCOORD_0": y["UV2"], "COLOR_0": y["C2"]}
    J2, W2 = dizi_agirlik(y["AG2"])
    nm["JOINTS_0"] = J2; nm["WEIGHTS_0"] = W2
    a_ = [k[0] for k in y["kes"]["yeni"]]; b_ = [k[1] for k in y["kes"]["yeni"]]; u_ = np.array([k[2] for k in y["kes"]["yeni"]])[:, None]
    sak = {}
    for k in list(at):
        ac = j["accessors"][at[k]]
        eskid = acc(j, b, at[k])
        if m.get("sakal") is not None and k in ("JOINTS_0", "WEIGHTS_0"):
            ix = m["sakal"]
            sak[k] = ekle(j, b, eskid[ix], ac["type"], ac["componentType"])
            eskid = eskid.copy(); en = m["J" if k == "JOINTS_0" else "W"][ix]
            if k == "WEIGHTS_0" and ac["componentType"] != 5126:
                en = np.round(en * {5121: 255, 5123: 65535}[ac["componentType"]])
            eskid[ix] = en.astype(eskid.dtype)
        if m.get("burun_alti") is not None and k == "NORMAL":
            ix = m["burun_alti"]; sak["nor"] = ekle(j, b, eskid[ix], ac["type"], ac["componentType"])
            eskid = eskid.copy(); eskid[ix] = m["N"][ix].astype(eskid.dtype)
        if k in nm:
            ek = nm[k]
            if k == "COLOR_0":
                ek = np.round(ek[:, :eskid.shape[1]] * (255 if ac["componentType"] == 5121 else 1.0))
        else:
            ek = eskid[a_] * (1 - u_) + eskid[b_] * u_
        yeni = np.concatenate([eskid, ek.astype(eskid.dtype)], 0)
        i = ekle(j, b, yeni, ac["type"], ac["componentType"], 34962)
        if ac.get("normalized"):
            j["accessors"][i]["normalized"] = True
        at[k] = i
    nv = len(m["P"]) + len(y["P2"])
    it = 5125 if nv > 65535 else 5123
    pr["indices"] = ekle(j, b, y["kes"]["I_dis"].reshape(-1), "SCALAR", it, 34963)
    # doku ve malzeme
    bio = io.BytesIO(); Image.fromarray(y["img"]).save(bio, "PNG", optimize=True)
    while len(b) % 4:
        b.append(0)
    j["bufferViews"].append({"buffer": 0, "byteOffset": len(b), "byteLength": len(bio.getvalue())}); b.extend(bio.getvalue())
    j["images"].append({"bufferView": len(j["bufferViews"]) - 1, "mimeType": "image/png", "name": "agiz35"})
    j["textures"].append({"source": len(j["images"]) - 1, "sampler": 0})
    j["materials"].append({"name": "agiz35", "doubleSided": False, "pbrMetallicRoughness": {"roughnessFactor": 0.9, "metallicFactor": 0,
                          "baseColorTexture": {"index": len(j["textures"]) - 1}}})
    # ağız ağı
    nv = len(y["P"])
    at2 = {"POSITION": ekle(j, b, y["P"].astype(np.float32), "VEC3", 5126, 34962), "NORMAL": ekle(j, b, y["N"].astype(np.float32), "VEC3", 5126, 34962),
           "TEXCOORD_0": ekle(j, b, y["UV"].astype(np.float32), "VEC2", 5126, 34962), "TEXCOORD_1": ekle(j, b, y["FL"].astype(np.float32), "VEC2", 5126, 34962)}
    at2["JOINTS_0"] = ekle(j, b, y["J"].astype(np.uint8), "VEC4", 5121, 34962)
    at2["WEIGHTS_0"] = ekle(j, b, y["W"].astype(np.float32), "VEC4", 5126, 34962)       # 32 bit: 16 bitte dikiş 0,04 mm kayıyor
    hed = []
    for d in SIRA:
        # 0,002 mm'den küçük konum, 0,6°'den küçük normal farkı yazılmaz (GLB boyu)
        hed.append({"POSITION": ekle_seyrek(j, b, y["PS"][d] - y["P"], 2e-6), "NORMAL": ekle_seyrek(j, b, y["NS"][d] - y["N"], 1.0e-2)})
    pr2 = {"attributes": at2, "indices": ekle(j, b, y["I"].reshape(-1).astype(np.uint16), "SCALAR", 5123, 34963), "material": len(j["materials"]) - 1,
           "mode": 4, "targets": hed}
    j["meshes"].append({"name": DUGUM, "primitives": [pr2], "weights": [0.0] * len(SIRA), "extras": {"targetNames": SIRA}})
    # düğüm: eski ağ düğümünün kardeşi
    e = next(i for i, n in enumerate(j["nodes"]) if n.get("mesh") == 0)
    nd = {"name": DUGUM, "mesh": len(j["meshes"]) - 1, "skin": j["nodes"][e].get("skin", 0)}
    for k in ("translation", "rotation", "scale", "matrix"):
        if k in j["nodes"][e]:
            nd[k] = j["nodes"][e][k]
    j["nodes"].append(nd); yi = len(j["nodes"]) - 1
    koy = False
    for i, n in enumerate(j["nodes"][:-1]):
        if e in n.get("children", []):
            n["children"].append(yi); koy = True
    if not koy:
        for sc in j["scenes"]:
            if e in sc["nodes"]:
                sc["nodes"].append(yi)
    # eski köşe dizilerinin kopyası ve kullanılmayan her şey atılır
    kals = (cik_i, cik_t)
    if "JOINTS_0" in sak:
        kals += (ekle(j, b, m["sakal"].astype(np.uint32)[:, None], "SCALAR", 5125), sak["JOINTS_0"], sak["WEIGHTS_0"])
    if "nor" in sak:
        kals += (ekle(j, b, m["burun_alti"].astype(np.uint32)[:, None], "SCALAR", 5125), sak["nor"])
    j, b = siki(j, b, kals)
    j.setdefault("extras", {})["agiz35"] = {"surum": 2, "eski_kose": len(m["P"]), "eski_ucgen": len(m["I"]), "cikan": j.pop("_kalan"), "kose": nv,
                                            "ucgen": len(y["I"]), "sekil": SIRA}
    yaz(yol, j, b)


def main():
    ad = sys.argv[1]
    sec = dict(a[2:].split("=", 1) for a in sys.argv[2:] if a.startswith("--") and "=" in a)
    kay = sec.get("kaynak", os.path.join(KADRO, ad + ".glb"))
    cik = sec.get("cikti", os.path.join(KADRO, ad + ".glb"))
    ay = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "ayar.json")))[ad]
    m = yukle_temiz(ad, kay)
    if ay.get("yuz_basa"):                                   # önce: sakal_cene baş payının bir kısmını çeneye verir
        m["sakal"] = yuz_basa(m, ay)
        print("AGIZ35 yuz_basa kose=%d" % len(m["sakal"]))
    if ay.get("sakal_cene"):
        ix = sakal_cene(m, ay); eski = m.get("sakal")
        m["sakal"] = ix if eski is None else np.union1d(eski, ix)          # geri alma kaydı ortak
        print("AGIZ35 sakal_cene kose=%d" % len(ix))
    if ay.get("burun_alti"):
        m["burun_alti"] = burun_alti(m, ay)
        print("AGIZ35 burun_alti kose=%d" % len(m["burun_alti"]))
    y = kur(ad, m, ay, int(sec.get("ornek", 48)))
    if sec.get("doku"):
        from PIL import Image
        Image.fromarray(y["img"]).save(sec["doku"])
    glb_yaz(m, y, cik)
    # oyun verisi: şekil başına çene payı ve iç/diş aydınlığı
    veri_yaz()
    print("AGIZ35 model=%s kesim_kose=%d cikan_ucgen=%d yama_kose=%d yama_ucgen=%d net_ucgen=%d olcu=%s" % (ad, len(y["P2"]),
          len(m["I"]) - len(y["kes"]["I_dis"]), len(y["P"]), len(y["I"]), len(y["I"]) + len(y["kes"]["I_dis"]) - len(m["I"]), json.dumps(y["rapor"])))


def araliklar(ay):
    """Şekil başına dudak aralığı (orta sütun, üst–alt temas çizgisi, çene inişiyle), a şekline göre: oyundaki ağız yolu
    (g_deri_yuz_yol.gd) dudakların ne kadar ayrılacağını bununla hesaplar. Ses şekli olmayanlar 0."""
    a = sekil.Agiz.__new__(sekil.Agiz)
    a.ay = ay; a.hw = ay["hw"]; a.V = ay["V"]; a.egri = ay.get("egri", 0.0)
    ph = 2 * np.pi * np.arange(N) / N
    a.sig = np.cos(ph); a.kalan = np.abs(np.sin(ph)); a.ust = np.sin(ph) >= -1e-9
    out = {}
    for k in SIRA:
        d = DURUM[k] | ay.get("durum", {}).get(k, {})
        t = a.temas(d)[1]; th = d["cene"] * float(ay["cene"])
        rx, ry = ay["x_on"] - ay["mente"][0], ay["y0"] + t[3 * N // 4] - ay["mente"][1]
        alt = ay["mente"][1] + ry * np.cos(th) - rx * np.sin(th) - ay["y0"]
        out[k] = max(float(t[N // 4] - alt), 0.0)
    return [out[k] / out["A"] if k in ("F", "A", "E", "I", "O", "U", "S", "SH", "T") else 0.0 for k in SIRA]


def veri_yaz():
    """scripts/npc/g_deri_yuz_yama_veri.gd: şekil tablosu (araçla aynı kaynaktan)"""
    ay = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "ayar.json")))
    olcu = json.load(open(os.path.join(KOK, "tools", "yuz", "olcu.json")))
    s = ["extends RefCounted", "## ÜRETİLDİ: tools/agiz35/yama.py (sekil.py DURUM, ayar.json). Elle düzenleme; aracı koşun.",
         "## G35 ağız yaması: şekil sırası = karışım şekli (blend shape) sırası; cene: tam çene açısının payı; ic / dis: ağız içi ve",
         "## diş aydınlığı (gölgelendirici). ACI: model başına tam çene açısı (rad).", "const SIRA := %s" % json.dumps(SIRA)]
    for k, n in (("cene", "CENE"), ("ic_isik", "IC"), ("dis_isik", "DIS")):
        s.append("const %s := [%s]" % (n, ", ".join("%.3f" % DURUM[d][k] for d in SIRA)))
    s.append("const ACI := {%s}" % ", ".join('"%s": %.4f' % (a, float(v.get("cene", olcu[a]["jaw_aci"]))) for a, v in ay.items() if not a.startswith("_")))
    s.append("const CENE_M := {%s}" % ", ".join('"%s": {%s}' % (a, ", ".join('"%s": %.3f' % (k, x["cene"]) for k, x in v.get("durum", {}).items() if "cene" in x))
             for a, v in ay.items() if not a.startswith("_")))
    s.append("## Kişiye özel ağız içi aydınlığı (şekil sırası → değer): dar halkanın içi parlak pembe kalmasın")
    s.append("const IC_M := {%s}" % ", ".join('"%s": {%s}' % (a, ", ".join('%d: %.3f' % (SIRA.index(k), x["ic_isik"]) for k, x in v.get("durum", {}).items() if "ic_isik" in x))
             for a, v in ay.items() if not a.startswith("_") and any("ic_isik" in x for x in v.get("durum", {}).values())))
    s.append("## Şekil başına dudak aralığı, a şekline göre (g_deri_yuz_yol.gd)")
    s.append("const ARALIK := {%s}" % ", ".join('"%s": [%s]' % (a, ", ".join("%.3f" % x for x in araliklar(v))) for a, v in ay.items() if not a.startswith("_")))
    open(os.path.join(KOK, "scripts", "npc", "g_deri_yuz_yama_veri.gd"), "w").write("\n".join(s) + "\n")


if __name__ == "__main__":
    main()
