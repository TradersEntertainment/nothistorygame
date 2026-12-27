#!/usr/bin/env python3
"""G33g tur 2 AĞIZ İÇİ: DİL ve DERİNLİK (yalnız COLOR_0).

Kök (tur 1 kör inceleme, iki inceleyici, 8 yakın şeridin 7'sinde (c) kusuru: "ağız içi düz koyu", "A/M açıklığında dil ve
alt diş yok", "sakala oyulmuş delik"; sınıf çizimi tools/agiz/sinif33g.py): açık ağızda görünen iç yüzey iki parça —
dişlerin arkasında cebin ÜST/ARKA yüzü (Jaw ağırlığı < 0,5) ve altta cebin ALT yüzü (Jaw'a bağlı: ağız tabanı). G33f
sakal33f ikisini de AYNI kızıl kahveye (HSV V 0,30–0,52, S ≤ 0,28; ölçü: medyan sRGB ≈ (77, 63, 61) üst ve alt) boyadı:
derinlik ipucu yok, dil yok (agiz3.py'nin 6 üçgenlik dil tümseği alt yayın ARKASINDA, önden hiç görünmüyor).
Düzeltme (geometri, normal, UV, ağırlık, alfa AYNI; YUZTASMA ve gövde etkilenmez):
  1. Cebin alt yüzü (Jaw'a bağlı alfa 253) ve dil = DİL rengi (pembe-kırmızı, ışık alan üst yüzü önde açık, arkaya ve
     yanlara koyulaşır): ağız tabanında dil okunur.
  2. Cebin üst/arka yüzü = koyu kızıl gırtlak (önde biraz açık): üstte dişler, ortada koyu boşluk, altta dil (derinlik).
  3. Üst/alt geçişi (derin sıra, jw ≈ 0,5) yumuşak.
  4. DİŞ: alt yay G33f'de × 0,42 (merkez ≈ (93, 86, 73), yanlar (53, 49, 41) sRGB): açık ağızda alt dudağın hemen içinde
     KOYU ZEYTİN bir şerit = "açıklığın koyu kenarı / çizilmiş kontur" (sınıf çizimi: kesik halkası ile alt rulo arasında
     alt diş). Alt yay açık fildişi × ALT_K; üst ve alt yayın koyu yanları zeytin-gri değil ağız içi kızıl kahvesine iner
     (Fatih "dişler grimsi-yeşil").
  (Not: açıklığın iki yanında alt dudak boyunca kalan KARA şerit diş değil, cebin yanlarından görünen ense iç yüzü
  (alfa 255, saç dokusu): COLOR_0 ile değil gölgelendiricide düzeltildi, g_deri_yuz.gd OYUK_RENK.)
Bir kez (extras.g33g_ic; --zorla yeniden).
  python3 tools/agiz/ic33g.py [--olc] [--zorla] [--kaynak=<klasör>] --cikti=<klasör> ad ...
Satır: IC33G model=<ad> dil=<n> ust=<n> dil_on=<sRGB> girtlak=<sRGB> [yazildi]"""
import os, sys, json, colorsys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
import numpy as np
from ortak import yukle, doku, agirlik
from glb import ekle, yaz
from yuz import sikistir

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
# sRGB hedefler (HSV): dil önü / dil arkası / gırtlak önü / gırtlak dibi
DIL_ON = (0.985, 0.40, 0.56)
DIL_ARKA = (0.000, 0.50, 0.36)
GIRT_ON = (0.010, 0.48, 0.30)
GIRT_DIP = (0.010, 0.55, 0.17)
RULO_BAS, RULO_SON = float(os.environ.get("RULO_BAS", "0.35")), float(os.environ.get("RULO_SON", "0.80"))   # rulo derinliği (0 ön, 1 arka)
KOSE = 0.40                                        # yanlarda (u → 1) parlaklık × (1 − KOSE)
FILDISI = (192, 185, 170)                          # sRGB: üst diş en açığı (G33f kirli fildişi (182, 170, 145) sarı-zeytin)
ALT_K = 0.80                                       # alt diş yayı en açığı × (G33f × 0,42: açıklığın altında koyu zeytin kontur)


def lin(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb(c):
    c = np.clip(np.asarray(c, float), 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def hsv(h):
    return np.array(colorsys.hsv_to_rgb(*h))


def isle(ad, kaynak=None, cikti=None, zorla=False, sadece_olc=False):
    m = yukle(ad, os.path.join(kaynak, ad + ".glb") if kaynak else None)
    j, b = m["j"], m["b"]
    ex = j.setdefault("extras", {})
    if ex.get("g33g_ic") and not zorla and not sadece_olc:
        return "IC33G model=%s atlandi" % ad
    o = json.load(open(OLCU))[ad]
    g = m["g31b"]
    if not o.get("g33c") or not g.get("rulo_tri") or not g.get("dis_tri"):
        return "IC33G model=%s g33c_degil" % ad
    ipd = float(o["ipd"])
    I = m["I"]; P = m["P"]; C = m["C"].copy(); UV = m["UV"]
    tex = np.asarray(doku(m)).astype(float) / 255.0
    H, W_ = tex.shape[:2]

    def at(uv):
        x = np.clip((uv[:, 0] % 1.0) * W_, 0, W_ - 1).astype(int)
        y = np.clip((uv[:, 1] % 1.0) * H, 0, H - 1).astype(int)
        return tex[y, x]
    rulo = set(np.unique(I[g["rulo_tri"][0]:g["rulo_tri"][1]]).tolist())
    perde = set(np.unique(I[g["perde_tri"][0]:g["perde_tri"][1]]).tolist())
    dis = set(np.unique(I[g["dis_tri"][0]:g["dis_tri"][1]]).tolist())
    dil = set(np.unique(I[g["dil_tri"][0]:g["dil_tri"][1]]).tolist()) if g.get("dil_tri") else set()
    vr = np.array(sorted(rulo - dis))
    vc = np.array(sorted(perde - rulo - dis))
    if len(vr) == 0:
        return "IC33G model=%s rulo_yok" % ad
    jw = agirlik(m, "Jaw")
    if "DudakAlt" in m["adlar"]:
        jw = jw + agirlik(m, "DudakAlt")
    eu = P[g["dudak_ust"]]; el = P[g["dudak_alt"]]
    zc = 0.5 * (eu[:, 2].min() + eu[:, 2].max()); Wz = 0.5 * (eu[:, 2].max() - eu[:, 2].min())
    xc = max(eu[:, 0].max(), el[:, 0].max())
    # rulo: ön sıralar (dudak33g dudak içi rengi) aynen; arka sıralar alt yarıda DİL, üst yarıda GIRTLAK
    alt = jw[vr] > 0.5
    dx = (xc - P[vr, 0]) / ipd
    dn = np.zeros(len(vr))
    for a_ in (False, True):
        s_ = alt == a_
        if s_.any():
            dn[s_] = (dx[s_] - dx[s_].min()) / max(dx[s_].max() - dx[s_].min(), 1e-6)
    w_r = smooth(RULO_BAS, RULO_SON, dn)
    u_r = np.clip(np.abs(P[vr, 2] - zc) / max(Wz, 1e-6), 0, 1)
    f_r = 1 - dn          # arka sıralar içinde öne yakın = 1
    dil_r = lin(hsv(DIL_ARKA))[None] + (lin(hsv(DIL_ON)) - lin(hsv(DIL_ARKA)))[None] * f_r[:, None] ** 0.5
    gir_r = lin(hsv(GIRT_DIP))[None] + (lin(hsv(GIRT_ON)) - lin(hsv(GIRT_DIP)))[None] * f_r[:, None]
    hed_r = np.where(alt[:, None], dil_r, gir_r) * (1 - KOSE * smooth(0.5, 1.0, u_r))[:, None]
    # cep (derin sıra, üst/alt ortak) ve dil tümseği
    u_c = np.clip(np.abs(P[vc, 2] - zc) / max(Wz, 1e-6), 0, 1)
    dl_ = np.array([k in dil for k in vc], bool)
    hed_c = np.where(dl_[:, None], lin(hsv(DIL_ARKA))[None], lin(hsv(GIRT_DIP))[None]) * (1 - KOSE * smooth(0.5, 1.0, u_c))[:, None]
    # dişler: göreli parlaklık korunur, koyu uç ağız içi rengi (zeytin/gri değil); alt yay ALT_K kadar (koyu kontur değil)
    dv = np.array(sorted(dis))
    td = lin(at(UV[dv])) * C[dv, :3]
    Ld = td @ np.array([0.2126, 0.7152, 0.0722])
    alt_d = jw[dv] >= 0.5
    hed_d = np.zeros((len(dv), 3))
    for a_, uc, k_ in ((False, GIRT_ON, 1.0), (True, DIL_ARKA, ALT_K)):
        s_ = alt_d == a_
        if not s_.any():
            continue
        f_ = np.clip(Ld[s_] / max(np.percentile(Ld[s_], 95), 1e-6), 0, 1)
        hed_d[s_] = lin(hsv(uc))[None] + (lin(np.array(FILDISI) / 255.0) * k_ - lin(hsv(uc)))[None] * f_[:, None]
    cep = np.concatenate([vr, vc, dv])
    hedef = np.concatenate([hed_r, hed_c, hed_d])
    w = np.concatenate([w_r, np.ones(len(vc)), np.ones(len(dv))])
    tl = lin(at(UV[cep]))
    simdi = tl * C[cep, :3]
    hedef = simdi * (1 - w[:, None]) + hedef * w[:, None]
    yeni = np.clip(hedef / np.maximum(tl, 1e-4), 0, 1)
    kirp = float((hedef > tl + 1e-4).any(1).mean())
    sat = "IC33G model=%s rulo_alt=%d rulo_ust=%d cep=%d dil_on=%s girtlak=%s kirpik=%.2f" % (
        ad, int((alt & (w_r > 0.5)).sum()), int((~alt & (w_r > 0.5)).sum()), len(vc), np.round(srgb(lin(hsv(DIL_ON))) * 255).astype(int).tolist(),
        np.round(srgb(lin(hsv(GIRT_ON))) * 255).astype(int).tolist(), kirp)
    if sadece_olc:
        return sat
    C[cep, :3] = yeni
    at_ = m["pr"]["attributes"]
    ct = j["accessors"][at_["COLOR_0"]]["componentType"]
    if ct == 5121:
        at_["COLOR_0"] = ekle(j, b, np.round(C * 255).astype(np.uint8), "VEC4", 5121, 34962)
        j["accessors"][at_["COLOR_0"]]["normalized"] = True
    else:
        at_["COLOR_0"] = ekle(j, b, C.astype(np.float32), "VEC4", 5126, 34962)
    ex["g33g_ic"] = [DIL_ON, DIL_ARKA, GIRT_ON, GIRT_DIP, RULO_BAS, RULO_SON, KOSE, FILDISI, ALT_K]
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
