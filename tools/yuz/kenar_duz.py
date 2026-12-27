#!/usr/bin/env python3
"""DUDAK KENARI DÜZLEME: ağız kesiği boyalı dudak çizgisini üçgen kenarlarından izlediği için kimi modelde testere dişli;
ağız kapalıyken görünmez, açılınca dudak yırtık durur. Kesiğin iki yanındaki köşeler aynı düzgün eğriye çekilir (kapalı ağız kapalı kalır).
KÖPRÜ: kesiğin atladığı incecik deri üçgenleri iki dudağa birden bağlı kalır, ağız açılınca önüne perde gibi gerilir; bunlar silinir.
Kullanım: kenar_duz.py olc [ad …] | duzelt <çıktı klasörü> ad …      (YUZ_KADRO: kadro klasörü; UV, ağırlık ve üçgen değişmez)"""
import os, sys, json, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from collections import defaultdict
from ortak import yukle
from agiz_pano import veri, poz, olc_yap
from sayfa import uygula, poz_karisim


KIYMIK_KALIR = ("ajan", "deniz", "halil", "latin_halk_1", "latin_kaptan_c", "mimarsinan", "tellal", "vezir")      # silinince kapalı dudakta delik açılıyor (ajan, halil, tellal) ya da kazanç görünmüyor
BANT = float(os.environ.get("KENAR_BANT", "0.45"))


def alfa(m):
    return np.round(m["C"][:, 3] * (255 if m["C"].max() <= 1.001 else 1)).astype(int)


def yol(m, ipd):
    """Kesik kenarı: deride tek üçgenin kullandığı kenarlar, ağız çevresinde. → (köşe grupları: {kaba yer: [köşe…]}, komşuluk)"""
    P, a = m["P"], alfa(m)
    I = np.asarray(m["I"]).reshape(-1, 3)
    k = lambda n: m["bag"][m["adlar"].index(n)][:3, 3]
    c = (k("Agiz_R") + k("Agiz_L")) / 2
    yar = abs(k("Agiz_R")[2] - k("Agiz_L")[2]) / 2
    yak = (np.abs(P[:, 2] - c[2]) < 1.25 * yar) & (np.abs(P[:, 1] - c[1]) < 0.35 * ipd) & (np.abs(P[:, 0] - c[0]) < 0.6 * ipd)
    deri = yak & ~np.isin(a, (252, 253, 254))
    iy = [m["adlar"].index(n) for n in ("Jaw", "DudakAlt")]
    cene = (np.isin(m["J"], iy) * m["W"]).sum(1) > 0.5
    q = np.round(P / ipd * 1000).astype(int)
    an = [tuple(x) + (bool(b),) for x, b in zip(q, cene)]      # üst ve alt kenar kapalıyken aynı yerde: ağırlıkla ayrılır
    T = I[deri[I].all(1)]
    say = defaultdict(int)
    for t in T:
        for x, y in ((0, 1), (1, 2), (2, 0)):
            e = tuple(sorted((an[t[x]], an[t[y]])))
            say[e] += 1
    kom = defaultdict(set)
    for (x, y), n in say.items():
        if n == 1 and x != y:
            kom[x].add(y); kom[y].add(x)
    return an, kom, c, yar


def egri(m, ipd):
    """→ (u, y, düz y, u → dy işlevi): kesiğin üst kenarı ve ona oturan yumuşak eğri (köşeler sabit)"""
    an, kom, c, yar = yol(m, ipd)
    P = m["P"]
    ilk = {}
    for i, x in enumerate(an):
        ilk.setdefault(x, i)
    N = [ilk[x] for x in kom if not x[3] and abs(P[ilk[x], 1] - c[1]) < 0.1 * ipd and abs(P[ilk[x], 2] - c[2]) < 1.02 * yar]
    alt = {x[:3] for x in kom if x[3]}
    N = [i for i in N if tuple(an[i][:3]) in alt]                 # kapalıyken alt kenarla aynı yerde duran köşeler: dudak kesiği
    if len(N) < 6:
        return None
    N = sorted(N, key=lambda i: P[i, 2])
    u = (P[N, 2] - c[2]) / yar
    y = (P[N, 1] - c[1]) / ipd
    # yerel ağırlıklı ikinci derece uydurma (bant: ağız yarı eni payı): tek köşenin sivrisi gider, dudağın kendi yayı kalır
    d = np.zeros(len(u))
    en = np.gradient(u)
    for j in range(len(u)):
        w = np.exp(-0.5 * ((u - u[j]) / BANT) ** 2) * np.maximum(en, 0.01)
        A = np.stack([np.ones_like(u), u - u[j], (u - u[j]) ** 2], 1)
        d[j] = np.linalg.lstsq(A * w[:, None] ** 0.5, y * w ** 0.5, rcond=None)[0][0]
    k = np.clip((0.97 - np.abs(u)) / 0.15, 0, 1)                   # köşeye doğru sıfıra iner
    d = y + (d - y) * k
    return u, y, d, c, yar


def duz(m, ipd):
    """Köşe konumlarını yerinde düzeltir. → (en büyük kayma ipd, ters dönen üçgen)"""
    e = egri(m, ipd)
    if e is None:
        return 0.0, 0
    u, y, d, c, yar = e
    P, a = m["P"], alfa(m)
    Pe = P.copy()
    U = (P[:, 2] - c[2]) / yar
    Y = (P[:, 1] - c[1]) / ipd
    dy = np.interp(U, u, d - y, left=0, right=0)
    yy = np.interp(U, u, y)
    on = (np.abs(P[:, 0] - c[0]) < 0.6 * ipd) & (np.abs(U) < 1.0)
    # kesik köşeleri tam; ağız içi şeridi tam; komşu deri uzaklıkla azalır (0,10 ipd)
    pay = np.where(np.isin(a, (253, 254)), 1.0, np.clip(1 - np.abs(Y - yy) / 0.10, 0, 1)) * on * (a != 252)
    P[:, 1] = P[:, 1] + dy * pay * ipd
    I = np.asarray(m["I"]).reshape(-1, 3)
    I = I[(pay[I] > 0).any(1)]
    n = lambda Q: np.cross(Q[I[:, 1]] - Q[I[:, 0]], Q[I[:, 2]] - Q[I[:, 0]])
    n0, n1 = n(Pe), n(P)
    ters = int((((n0 * n1).sum(1) < 0) & (np.linalg.norm(n0, axis=1) > 1e-4 * ipd ** 2)).sum())
    return float(np.abs(d - y).max()), ters


def kopru(m, ad, v):
    """Ağız A pozundayken açıklığın önüne gerilen deri üçgenleri (kapalıyken kıymık kadar). → üçgen numaraları"""
    P, a, ipd, I = m["P"], alfa(m), v["ipd"], m["I"]
    v = {k: x for k, x in v.items() if k != "kis"}
    Q = uygula(m, poz_karisim(ad, olc_yap(v), poz(v, "A")))
    iy = [m["adlar"].index(n) for n in ("Jaw", "DudakAlt")]
    cw = (np.isin(m["J"], iy) * m["W"]).sum(1)
    k = lambda n: m["bag"][m["adlar"].index(n)][:3, 3]
    c = (k("Agiz_R") + k("Agiz_L")) / 2
    yar = abs(k("Agiz_R")[2] - k("Agiz_L")[2]) / 2
    alan = lambda X: np.linalg.norm(np.cross(X[I[:, 1]] - X[I[:, 0]], X[I[:, 2]] - X[I[:, 0]]), axis=1) / ipd ** 2 / 2
    s0, s1 = alan(P), alan(Q)
    o = P[I].mean(1)
    # deri (etiketsiz) ve dudak şeridi (254); köşelerin (|u| > 0,8) gerilmesi doğaldır
    w = (np.abs(o[:, 2] - c[2]) < 0.8 * yar) & (np.abs(o[:, 1] - c[1]) < 0.12 * ipd) & (np.abs(o[:, 0] - c[0]) < 0.5 * ipd)
    w &= ~np.isin(a[I], (252, 253)).any(1)
    fark = cw[I].max(1) - cw[I].min(1)
    genis = (fark > 0.6) & (s0 < 0.006) & (s1 > 3 * s0) & (s1 > 0.003)
    # KIYMIK: alanı küçük ama iki dudak arasında iplik gibi uzayan üçgen (açık ağızda siyah çizgi)
    kenar = lambda X: np.max([np.linalg.norm(X[I[:, i]] - X[I[:, (i + 1) % 3]], axis=1) for i in range(3)], 0) / ipd
    e0, e1 = kenar(P), kenar(Q)
    ince = (fark > 0.5) & (np.abs(o[:, 2] - c[2]) < 0.72 * yar) & ~(a[I] == 254).any(1) & (e1 > 2.0 * e0) & (e1 > 0.05) & (s0 < 0.003)
    return np.nonzero(w & (genis if ad in KIYMIK_KALIR else genis | ince))[0]


def yaz(m, hedef):
    """GLB'nin yalnız köşe konumlarını yazar; m["sil"] üçgenleri sıfır alana iner (köşe numaraları ve öbür her bayt aynı)"""
    b = bytearray(open(m["yol"], "rb").read())
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    a = j["accessors"][j["meshes"][0]["primitives"][0]["attributes"]["POSITION"]]
    v = j["bufferViews"][a["bufferView"]]
    assert a["componentType"] == 5126
    Q = np.ndarray((a["count"], 3), "<f4", b, 28 + n + v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride", 0) or 12, 4))
    Q[:] = m["P"].astype("<f4")
    del Q
    if len(m.get("sil", ())):
        a = j["accessors"][j["meshes"][0]["primitives"][0]["indices"]]
        v = j["bufferViews"][a["bufferView"]]
        t = np.ndarray((a["count"] // 3, 3), {5123: "<u2", 5125: "<u4"}[a["componentType"]], b, 28 + n + v.get("byteOffset", 0) + a.get("byteOffset", 0))
        t[m["sil"]] = t[m["sil"]][:, :1]
        del t
    open(hedef, "wb").write(b)


if __name__ == "__main__":
    M = veri()
    A = sys.argv[2:]
    if sys.argv[1] == "duzelt":
        kls = A.pop(0)
        os.makedirs(kls, exist_ok=True)
    for ad in A or sorted(M):
        try:
            m = yukle(ad)
        except Exception as h:
            print("%-24s okunmadi %s" % (ad, h)); continue
        m["sil"] = kopru(m, ad, M[ad])
        r, t = duz(m, M[ad]["ipd"])
        print("%-24s disli %.3f ters %d kopru %d" % (ad, r, t, len(m["sil"])), flush=True)
        if sys.argv[1] == "duzelt":
            yaz(m, os.path.join(kls, ad + ".glb"))
