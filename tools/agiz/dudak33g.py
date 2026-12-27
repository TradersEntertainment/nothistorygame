#!/usr/bin/env python3
"""G33g DUDAK KENARI (rulo önü) ve AĞIZ İÇİ DOKU NOKTASI.

Kök (ölçü, --olc ve G33g ara_bulgu): açıklığın hemen içindeki RULO ön sırası (alfa 254, kesiğe en yakın sıra; kesikten
0,045–0,08 ipd geride) bütün kadroda iç degradenin EN KOYU yeri: görünen renk ≈ (65, 50, 47) sRGB, arkasındaki sıra
(86, 68, 66). G33f sakal33f'nin "rulo önü dudak rengi" (KENAR_DUDAK) dokudaki dudak çizgisinin rengini (sakallıda koyu
kahve / kıl) × 0,92 (üst × 0,62) alıyordu → açıklığın çevresinde KOYU HALKA ("sakala kesilmiş delik / çıkartma",
Giustiniani "koyu halka", İmparator "dudak kenarı zayıf", Hikmet "kenarsız koyu delik").
  1. Rulo ön yarısı (rulonun kendi kesik uzaklığı aralığında ön %35–75, köşeye doğru söner): ıslak dudak içi rengi =
     yanak teni × DUDAK_ALT (alt) / × DUDAK_UST (üst, bıyık / üst dudak gölgesi). Açıklığın kenarı dudak gibi okunur,
     iç degrade bunun arkasında başlar.
  2. İç köşelerin doku noktası (zaten dişlerin açık nötr noktası) yoksa oraya taşınır; COLOR_0 = hedef / doku.
Konum, normal, ağırlık, alfa DEĞİŞMEZ (YUZTASMA ve gövde etkilenmez). Bir kez (extras.g33g_dudak; --zorla yeniden).
  python3 tools/agiz/dudak33g.py [--olc] [--zorla] [--kaynak=<klasör>] --cikti=<klasör> ad ...
Satır: DUDAK33G model=<ad> ic=<n> on=<n> ten=<sRGB> on_alt=<sRGB> on_ust=<sRGB> [yazildi]"""
import os, sys, json
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
import numpy as np
from ortak import yukle, doku, agirlik, KADRO
from glb import ekle, yaz
from yuz import sikistir

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
KENAR_D = 0.065            # (eski; kullanılmaz)
ON_BAS, ON_SON = 0.35, 0.75    # rulonun kesik uzaklığı aralığında (0 ön, 1 arka) dudak rengi tam … sıfır
DUDAK_ALT = np.array([0.68, 0.40, 0.38])     # doğrusal: yanak teni × (ıslak alt dudak içi, ışık alan)
DUDAK_UST = np.array([0.44, 0.25, 0.23])     # üst dudak içi (bıyık/üst dudak gölgesi)
PAY_ALT = 0.85
PAY_UST = 0.70


def lin(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb(c):
    c = np.clip(np.asarray(c, float), 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def isle(ad, kaynak=None, cikti=None, zorla=False, sadece_olc=False):
    m = yukle(ad, os.path.join(kaynak, ad + ".glb") if kaynak else None)
    j, b = m["j"], m["b"]
    ex = j.setdefault("extras", {})
    if ex.get("g33g_dudak") and not zorla and not sadece_olc:
        return "DUDAK33G model=%s atlandi" % ad
    o = json.load(open(OLCU))[ad]
    g = m["g31b"]
    if not o.get("g33c") or not g.get("rulo_tri") or not g.get("dis_tri"):
        return "DUDAK33G model=%s g33c_degil" % ad
    ipd = float(o["ipd"])
    I = m["I"]; P = m["P"]; C = m["C"].copy(); UV = m["UV"].copy()
    tex = np.asarray(doku(m)).astype(float) / 255.0
    H, W_ = tex.shape[:2]

    def at(uv):
        x = np.clip((uv[:, 0] % 1.0) * W_, 0, W_ - 1).astype(int)
        y = np.clip((uv[:, 1] % 1.0) * H, 0, H - 1).astype(int)
        return tex[y, x]
    vs = set()
    for k in ("rulo_tri", "perde_tri"):
        a_, z_ = g[k]; vs |= set(np.unique(I[a_:z_]).tolist())
    dil = set(np.unique(I[g["dil_tri"][0]:g["dil_tri"][1]]).tolist()) if g.get("dil_tri") else set()
    dis = set(np.unique(I[g["dis_tri"][0]:g["dis_tri"][1]]).tolist())
    v = np.array(sorted(vs - dis - dil))
    dv = np.array(sorted(dis))
    uv_dis = np.median(UV[dv], 0)
    T = lin(at(uv_dis[None]))[0]
    A = lin(at(UV[v])) * C[v, :3]           # şimdiki görünen (doğrusal)
    eski_tex = srgb(lin(at(UV[v[:1]]))[0])
    jw = agirlik(m, "Jaw")
    if "DudakAlt" in m["adlar"]:
        jw = jw + agirlik(m, "DudakAlt")
    eu = P[g["dudak_ust"]]; el = P[g["dudak_alt"]]
    zc = 0.5 * (eu[:, 2].min() + eu[:, 2].max()); Wz = 0.5 * (eu[:, 2].max() - eu[:, 2].min())
    yc = 0.5 * (eu[:, 1].mean() + el[:, 1].mean())
    xc = eu[:, 0].max()
    # yanak teni: ağzın 0,45–1,0 ipd üstü, ağız genişliği içinde, öne bakan deri (ek dışı) köşeleri
    ek0 = min([vv[0] for k, vv in g.items() if k.endswith("_tri") and vv[1] > vv[0]] + [len(I)])
    taban = np.unique(I[:ek0])
    al = np.round(C[taban, 3] * 255).astype(int)
    taban = taban[(al <= 200) | (al == 255)]
    dy = (P[taban, 1] - yc) / ipd; dz = np.abs(P[taban, 2] - zc) / ipd; dx = (P[taban, 0] - xc) / ipd
    sec = taban[(dy > 0.45) & (dy < 1.0) & (dz > 0.25) & (dz < 0.9) & (dx > -0.6)]
    if len(sec) < 10:
        sec = taban[(dy > 0.3) & (dy < 1.2) & (dz < 1.2) & (dx > -0.8)]
    tc = lin(at(UV[sec]))
    L = tc @ np.array([0.2126, 0.7152, 0.0722])
    ten = np.median(tc[L >= np.percentile(L, 40)], 0) if len(sec) else np.array([0.5, 0.35, 0.3])
    # kesiğe uzaklık ve köşe
    alt = jw[v] > 0.5
    d = np.zeros(len(v))
    for i, k in enumerate(v):
        e = el if alt[i] else eu
        d[i] = np.min(np.linalg.norm(e - P[k], axis=1)) / ipd
    u = np.clip(np.abs(P[v, 2] - zc) / max(Wz, 1e-6), 0, 1)
    on_alt = ten * DUDAK_ALT
    on_ust = ten * DUDAK_UST
    rulo = set(np.unique(I[g["rulo_tri"][0]:g["rulo_tri"][1]]).tolist())
    r_ = np.array([k in rulo for k in v])
    dn = np.zeros(len(v))
    for ust_alt in (False, True):
        s_ = r_ & (alt == ust_alt)
        if s_.any():
            dn[s_] = (d[s_] - d[s_].min()) / max(d[s_].max() - d[s_].min(), 1e-6)
    w = r_ * (1 - smooth(ON_BAS, ON_SON, dn)) * (1 - smooth(0.45, 0.85, u)) * np.where(alt, PAY_ALT, PAY_UST)
    hedef = np.where(alt[:, None], on_alt[None], on_ust[None])
    D = A * (1 - w[:, None]) + hedef * w[:, None]
    yeni = np.clip(D / np.maximum(T, 1e-4), 0, 1)
    kirp = float((D > T[None] + 1e-4).any(1).mean())
    sat = "DUDAK33G model=%s ic=%d on=%d eski_doku=%s yeni_doku=%s ten=%s on_alt=%s on_ust=%s kirpik=%.2f" % (
        ad, len(v), int((w > 0.3).sum()), np.round(eski_tex * 255).astype(int).tolist(),
        np.round(srgb(T) * 255).astype(int).tolist(), np.round(srgb(ten) * 255).astype(int).tolist(),
        np.round(srgb(on_alt) * 255).astype(int).tolist(), np.round(srgb(on_ust) * 255).astype(int).tolist(), kirp)
    if sadece_olc:
        return sat
    C[v, :3] = yeni
    UV[v] = uv_dis
    at_ = m["pr"]["attributes"]
    ct = j["accessors"][at_["COLOR_0"]]["componentType"]
    if ct == 5121:
        at_["COLOR_0"] = ekle(j, b, np.round(C * 255).astype(np.uint8), "VEC4", 5121, 34962)
        j["accessors"][at_["COLOR_0"]]["normalized"] = True
    else:
        at_["COLOR_0"] = ekle(j, b, C.astype(np.float32), "VEC4", 5126, 34962)
    uct = j["accessors"][at_["TEXCOORD_0"]]["componentType"]
    if uct != 5126:
        return "DUDAK33G model=%s HATA uv_turu=%d" % (ad, uct)
    at_["TEXCOORD_0"] = ekle(j, b, UV.astype(np.float32), "VEC2", 5126, 34962)
    ex["g33g_dudak"] = [ON_BAS, ON_SON, DUDAK_ALT.tolist(), DUDAK_UST.tolist()]
    j2, b2 = sikistir(j, b)
    yaz(os.path.join(cikti, ad + ".glb"), j2, b2)
    return sat + " yazildi"


if __name__ == "__main__":
    olc = "--olc" in sys.argv; zorla = "--zorla" in sys.argv
    cik = next((a[8:] for a in sys.argv[1:] if a.startswith("--cikti=")), None)
    kay = next((a[9:] for a in sys.argv[1:] if a.startswith("--kaynak=")), None)
    if not olc and not cik:
        raise SystemExit("--cikti gerekli (kadroya bağ üzerinden yazılmaz)")
    for ad in [a for a in sys.argv[1:] if not a.startswith("--")]:
        print(isle(ad, kay, cik, zorla, olc), flush=True)
