#!/usr/bin/env python3
"""G33e AĞIZ İÇİ RENGİ (kör inceleme: "düz koyu kahve delik"; Giustiniani2/İmparator "doymuş parlak kırmızı disk").

G33c/G33d'de ağız içi rengi = dudak doku noktası × köşe rengi çarpanı (agiz3 RULO_RENK/CEP_*, ic_derinlik ON/ARKA): sonuç
dokunun dudak noktasına bağlıydı (Giustiniani2 doku noktası doymuş kırmızı → s 0,88; Theodoros koyu kahve → V 0,2 düz).
Burada SONUÇ renk (doku noktası × çarpan) model başına HEDEFE çekilir: derinliğe göre koyulaşır, doygunluğu sınırlı, hiç
tam siyah değil (toon ışıkta da). Hedef (sRGB HSV): ton dudak noktasının tonu [TON_MIN, TON_MAX] aralığına kırpılır;
parlaklık V(d) = V_DIP + (V_ON − V_DIP) · exp(−d / D_OLCEK) (d: rulonun önünden geriye, ipd); doygunluk ≤ S_MAX (derinde
S_DIP'e iner). Dil: ayrı (pembe-kahve, V_DIL). Dişler dokunulmaz. Köşe rengi = hedef_doğrusal / doku_doğrusal (≤ 1).
Alfa etiketleri, konum, ağırlık DEĞİŞMEZ. Bir kez (extras.g33e_ic; --zorla yeniden).
  python3 tools/agiz/ic_renk33e.py [--kuru] [--zorla] ad ..."""
import os, sys, json, colorsys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
import numpy as np
from ortak import yukle, doku
from glb import ekle, yaz
from yuz import sikistir

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
TON_MIN, TON_MAX = 0.005, 0.02       # kırmızı – kızıl kahve (sRGB HSV ton, 0..1)
V_ON = 0.50                          # dudağın iç kenarı (rulo ön)
V_DIP = 0.27                         # cebin dibi: koyu ama siyah değil
D_OLCEK = 0.12                       # ipd
S_MAX = 0.50
S_DIP = 0.40
V_DIL = 0.55
S_DIL = 0.45
TON_DIL = 0.985
NOKTA_DIS = True


def lin(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def isle(ad, kuru=False, zorla=False):
    m = yukle(ad)
    j, b = m["j"], m["b"]
    ex = j.setdefault("extras", {})
    if ex.get("g33e_ic") and not zorla:
        return "ICRENK model=%s atlandi" % ad
    if not ex.get("g31b", {}).get("g33c", True) and False:
        pass
    g = m["g31b"]; I = m["I"]; P = m["P"]; UV = m["UV"]; C = m["C"].copy()
    o = json.load(open(OLCU))[ad]
    if not o.get("g33c"):
        return "ICRENK model=%s g33c_degil" % ad
    ipd = float(o["ipd"])
    if not g.get("rulo_tri") or not g.get("perde_tri"):
        return "ICRENK model=%s ic_yok" % ad
    tex = np.asarray(doku(m)).astype(float) / 255.0
    H, W_ = tex.shape[:2]

    def at(uv):
        x = np.clip((uv[:, 0] % 1.0) * W_, 0, W_ - 1).astype(int)
        y = np.clip((uv[:, 1] % 1.0) * H, 0, H - 1).astype(int)
        return tex[y, x]
    vs = set()
    for k in ("rulo_tri", "perde_tri"):
        a, z = g[k]; vs |= set(np.unique(I[a:z]).tolist())
    dil = set()
    if g.get("dil_tri"):
        a, z = g["dil_tri"]; dil = set(np.unique(I[a:z]).tolist())
    dis = set()
    if g.get("dis_tri"):
        a, z = g["dis_tri"]; dis = set(np.unique(I[a:z]).tolist())
    vs -= dis; vs -= dil; dil -= dis
    v = np.array(sorted(vs)); dv = np.array(sorted(dil), int)
    # ton: dudak noktasının (ortanca doku) tonu
    t0 = np.median(at(m["UV"][v]), 0)
    h0 = colorsys.rgb_to_hsv(*t0)[0]
    if h0 > 0.5:
        h0 -= 1.0
    h = float(np.clip(h0, TON_MIN, TON_MAX))
    # doku noktası: dudak noktası hedefe ulaşamıyorsa (koyu/doymuş doku: Theodoros, Giustiniani2) ağız içi dişlerin açık
    # nötr doku noktasına (yuz.py dis_uv) taşınır; renk tümüyle köşe renginden. Uzakta (mip) de aynı renk kalır.
    UV = UV.copy()
    if dis and NOKTA_DIS:
        dl = np.array(sorted(dis))
        du = np.median(UV[dl], 0)
        UV[v] = du
        if len(dv):
            UV[dv] = du
    # perde kenarı 254 (dudak kenarı kopyası; deriyle ortak doku) dokunulmaz değil: rulo 0. sıra dudak rengi
    tl = lin(at(UV[v]))
    on = float(np.max(P[v, 0]))
    d = np.clip((on - P[v, 0]) / ipd, 0, None)
    V = V_DIP + (V_ON - V_DIP) * np.exp(-d / D_OLCEK)
    S = S_DIP + (S_MAX - S_DIP) * np.exp(-d / D_OLCEK)
    hedef = np.array([colorsys.hsv_to_rgb(h, s_, v_) for s_, v_ in zip(S, V)])
    C[v, :3] = np.clip(lin(hedef) / np.maximum(tl, 1e-4), 0, 1)
    if len(dv):
        tdl = lin(at(UV[dv]))
        hd = np.array(colorsys.hsv_to_rgb(TON_DIL, S_DIL, V_DIL))
        dd = np.clip((on - P[dv, 0]) / ipd, 0, None)
        k = (0.75 + 0.25 * np.exp(-np.maximum(dd - 0.12, 0) / 0.15))[:, None]
        C[dv, :3] = np.clip(lin(hd)[None] * k / np.maximum(tdl, 1e-4), 0, 1)
    # gerçekleşen (sınırlı çarpan) renk ölçüsü
    son = (tl * C[v, :3])
    son_s = np.where(son <= 0.0031308, son * 12.92, 1.055 * np.clip(son, 0, 1) ** (1 / 2.4) - 0.055)
    sat = np.array([colorsys.rgb_to_hsv(*c)[1] for c in son_s])
    val = son_s.max(1)
    sat_max = float(np.max(sat)); vmin = float(np.min(val)); vmax = float(np.max(val))
    if kuru:
        return "ICRENK model=%s kuru ton=%.3f s_max=%.2f v=%.2f..%.2f kose=%d dil=%d" % (ad, h, sat_max, vmin, vmax, len(v), len(dv))
    at_ = m["pr"]["attributes"]
    ct = j["accessors"][at_["COLOR_0"]]["componentType"]
    if ct == 5121:
        at_["COLOR_0"] = ekle(j, b, np.round(C * 255).astype(np.uint8), "VEC4", 5121, 34962)
        j["accessors"][at_["COLOR_0"]]["normalized"] = True
    else:
        at_["COLOR_0"] = ekle(j, b, C.astype(np.float32), "VEC4", 5126, 34962)
    at_["TEXCOORD_0"] = ekle(j, b, UV.astype(np.float32), "VEC2", 5126, 34962)
    ex["g33e_ic"] = [V_ON, V_DIP, S_MAX]
    j2, b2 = sikistir(j, b)
    yaz(m["yol"], j2, b2)
    return "ICRENK model=%s ton=%.3f s_max=%.2f v=%.2f..%.2f kose=%d dil=%d yazildi" % (ad, h, sat_max, vmin, vmax, len(v), len(dv))


if __name__ == "__main__":
    kuru = "--kuru" in sys.argv; zorla = "--zorla" in sys.argv
    for ad in [a for a in sys.argv[1:] if not a.startswith("--")]:
        print(isle(ad, kuru, zorla), flush=True)
