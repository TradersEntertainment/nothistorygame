#!/usr/bin/env python3
"""G33f AĞIZ İÇİ GÖRÜNÜŞÜ (ana oturum: Fatih'te açık ağız "sakalın içine kesilmiş koyu, keskin kenarlı delik", dişler
"ortada küçük beyaz blok", iç "düz koyu"; oyun içi poz karesinde (tests/_agiz33f/poz.gd) iç yüzey düz üçgen parçaları
toon ışıkta ayrı ayrı aydınlanıp KÖŞELİ yamalar olarak okunuyordu).
  1. İÇ NORMAL: rulo ve cep köşelerinin (alfa 253/254, dil hariç) ışık normali tek yöne (öne ve biraz yukarı, IC_N):
     toon ışıkta iç yüzey yamalanmaz; derinlik ve gölge yalnız köşe renginden (yumuşak degrade).
  2. İÇ RENK: rulo ve cep, kesik kenarına uzaklıkla (d, ipd) koyulaşır: üst dudak içi (bıyık gölgesi) en koyu, alt dudak
     içi önde biraz açık (ıslak dudak içi), derin cep koyu kahve; köşeye doğru (u) koyulaşır (köşe halkası yok).
  3. DİŞ: üst yay parlaklığı ortadaki %75'te düz (tek "beyaz blok" değil, yay), yanlarda yumuşak koyulaşır; üst sıra dudak
     gölgesi; dişler arası hafif ayrım; çok parlak beyaz değil (kirli fildişi). Alt yay biraz koyu.
Konum, ağırlık, alfa etiketi DEĞİŞMEZ (yalnız NORMAL, COLOR_0). Bir kez (extras.g33f_ic; --zorla yeniden).
  python3 tools/agiz/sakal33f.py [--kuru] [--zorla] [--cikti=<klasör>] [--kaynak=<klasör>] ad ..."""
import os, sys, json, colorsys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
import numpy as np
from ortak import yukle, doku, agirlik, KADRO
from glb import ekle, yaz
from yuz import sikistir

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
IC_N = np.array([1.0, 0.30, 0.0])
IC_DUDAK = os.environ.get("IC_DUDAK", "1") == "1"        # iç yüzeyin istenen ışık normali (model uzayı: x ön, y yukarı)
# iç renk (sRGB hedef, HSV): ton kızıl kahve
TON = 0.025
V_ALT_ON = 0.52        # alt dudak içi önü (ıslak dudak içi)
V_UST_ON = 0.40        # üst dudak içi önü (bıyık/dudak gölgesi)
V_DIP = 0.30           # cebin dibi
S_ON = 0.28
S_DIP = 0.22
D_OLCEK = 0.07         # ipd
KOSE_KOYU = 0.45       # köşede (u → 1) parlaklık × (1 − KOSE_KOYU)
# diş (doğrusal çarpan, dokunun diş noktası × renk = hedef)
DIS_HEDEF = (0.74, 0.69, 0.59)    # sRGB'de ≈ (231, 226, 211) × sıra çarpanı: kirli fildişi
DIS_SIRA = (0.30, 0.78, 0.92)     # üst (dudak gölgesi), orta, uç
DIS_ARA = 0.86
DIS_DUZ = 0.50                    # |s| < DIS_DUZ düz parlak
DIS_YAN = 0.30                    # en yanda
ALT_DIS = 0.42
DIS_UZA = float(os.environ.get("DIS_UZA", "0.03"))                   # üst kesici ucu bu kadar (ipd) aşağı
DIS_KAC = float(os.environ.get("DIS_KAC", "0.35"))                    # yanlara geri kaçış çarpanı
KENAR_DUDAK = float(os.environ.get("KENAR_DUDAK", "0.8"))   # rulo önü dudak/bıyık rengi payı (ek 1)
KENAR_UST = float(os.environ.get("KENAR_UST", "0.5"))     # üst kenarda pay çarpanı
KENAR_D = 0.06                                              # ipd
BIYIK_SACAK = float(os.environ.get("BIYIK_SACAK", "0.0"))   # üst rulo önü tırtıklı aşağı (ipd)
DIS_GERI = float(os.environ.get("DIS_GERI", "0.0"))     # bütün diş yayı geri (ipd)
RULO_IC = float(os.environ.get("RULO_IC", "0.0"))       # rulo yanda içe (oran) ve geri (× 0,4 ipd)
DIS_KOSE = float(os.environ.get("DIS_KOSE", "0.0"))   # yan dişlerin köşe kemiğine (Agiz_R/L) bağı (O/U'da yay köşeyle daralır)
CEP_GERI = float(os.environ.get("CEP_GERI", "0.14"))   # derin cep sırası geri (ipd, ortada)
DIS_GEN = 1.10                    # yay genişliği çarpanı


def lin(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def isle(ad, kuru=False, zorla=False, cikti=None, kaynak=None):
    m = yukle(ad, os.path.join(kaynak, ad + ".glb") if kaynak else None)
    j, b = m["j"], m["b"]
    ex = j.setdefault("extras", {})
    if ex.get("g33f_ic") and not zorla:
        return "SAKAL33F model=%s atlandi" % ad
    o = json.load(open(OLCU))[ad]
    g = m["g31b"]
    if not o.get("g33c") or not g.get("rulo_tri") or not g.get("dis_tri"):
        return "SAKAL33F model=%s g33c_degil" % ad
    ipd = float(o["ipd"])
    I = m["I"]; P = m["P"]; N = m["N"].copy(); C = m["C"].copy(); UV = m["UV"]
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
    vs -= dis; vs -= dil
    v = np.array(sorted(vs)); dv = np.array(sorted(dis))
    jw = agirlik(m, "Jaw")
    if "DudakAlt" in m["adlar"]:
        jw = jw + agirlik(m, "DudakAlt")
    eu = P[g["dudak_ust"]]; el = P[g["dudak_alt"]]
    zc = 0.5 * (eu[:, 2].min() + eu[:, 2].max()); Wz = 0.5 * (eu[:, 2].max() - eu[:, 2].min())
    # --- 1. iç normal (saklanan = istenenin tersi: görünen arka yüz)
    n_ist = IC_N / np.linalg.norm(IC_N)
    if IC_DUDAK:
        # G33f: iç yüzey ağız çevresi derisiyle aynı ışığı alsın (yüz aydınlıksa iç aydınlık, gölgedeyse gölgede; ışığa
        # göre "siyah delik" ya da gecede parlayan ağız yok): ağız çevresi derisinin (dudak/köşe kemiği ağırlıklı) ortalama normali
        wd = sum(agirlik(m, k_) for k_ in ("DudakUst", "DudakAlt", "Agiz_R", "Agiz_L") if k_ in m["adlar"])
        dk = (wd > 0.3) & (np.round(C[:, 3] * 255).astype(int) < 252)
        nd = m["N"][dk].mean(0) if dk.any() else IC_N
        n_ist = nd / max(np.linalg.norm(nd), 1e-9)
    N[v] = n_ist * float(os.environ.get("IC_ISARET", "1"))
    # --- 2. iç renk
    alt = jw[v] > 0.5
    d = np.zeros(len(v))
    for i, k in enumerate(v):
        e = el if alt[i] else eu
        d[i] = np.min(np.linalg.norm(e - P[k], axis=1)) / ipd
    u = np.clip(np.abs(P[v, 2] - zc) / max(Wz, 1e-6), 0, 1)
    f = np.exp(-d / D_OLCEK)
    # üst/alt arası sürekli (derin sıra üst ve alt rulonun ortak köşesi: jw ≈ 0,5; keskin renk sınırı olmasın)
    v_on = V_UST_ON + (V_ALT_ON - V_UST_ON) * np.clip(jw[v], 0, 1)
    V = (V_DIP + (v_on - V_DIP) * f) * (1 - KOSE_KOYU * smooth(0.55, 1.0, u))
    S = S_DIP + (S_ON - S_DIP) * f
    hedef = np.array([colorsys.hsv_to_rgb(TON, s_, v_) for s_, v_ in zip(S, V)])
    tl = lin(at(UV[v]))
    hl = lin(hedef)
    if KENAR_DUDAK > 0:
        # G33f ek 1: açıklığın kenarı koyu "kontur" değil: alt rulonun önü (kesiğe d < KENAR_D) ALT DUDAĞIN ışık alan üst
        # yüzü (dokudaki alt dudak rengi, biraz açık), üst rulonun önü bıyık/üst dudak rengi (kıl gölgesi): dudak/bıyık
        # açıklığa dek sürer, iç degrade bunun arkasında başlar
        def ort_renk(ix):
            return np.median(lin(at(UV[np.asarray(ix)])), 0)
        alt_r = ort_renk(g["dudak_alt"]) * 0.92
        ust_r = ort_renk(g["dudak_ust"]) * 0.62
        w_ = KENAR_DUDAK * (1 - smooth(0.4 * KENAR_D, KENAR_D, d)) * (1 - smooth(0.3, 0.7, u)) * np.where(alt, 1.0, KENAR_UST)
        hedef_k = np.where(alt[:, None], alt_r[None], ust_r[None])
        hl = hl * (1 - w_[:, None]) + hedef_k * w_[:, None]
    C[v, :3] = np.clip(hl / np.maximum(tl, 1e-4), 0, 1)
    # --- 3. diş
    ust_d = dv[jw[dv] < 0.5]; alt_d = dv[jw[dv] >= 0.5]
    P = P.copy()
    # cebin derin sırası (alfa 253, dil değil) diş yayının ARKASINA: oyunda üst cep yüzeyi dişlerin önüne düşüp yayın
    # yalnız ortasını gösteriyordu (poz karesi + sınıf çizimi)
    a253 = np.round(C[v, 3] * 255).astype(int) == 253
    dr = v[a253]
    if len(dr) and CEP_GERI > 0:
        ud = np.clip(np.abs(P[dr, 2] - zc) / max(Wz, 1e-6), 0, 1)
        P[dr, 0] -= CEP_GERI * ipd * (1 - ud ** 2)
    if BIYIK_SACAK > 0:
        # G33f ek 1: bıyık kılları açıklığın üst kenarına düzensiz biner: üst rulonun önündeki köşeler (d < KENAR_D) sütun
        # sırasına göre dönüşümlü aşağı (tırtıklı kenar; renk yukarıda bıyık rengi)
        on_u = v[(~alt) & (d < KENAR_D) & (u < 0.85)]
        if len(on_u):
            sira = np.argsort(np.argsort(P[on_u, 2]))
            uu = np.clip(np.abs(P[on_u, 2] - zc) / max(Wz, 1e-6), 0, 1)
            P[on_u, 1] -= BIYIK_SACAK * ipd * np.where(sira % 2 == 0, 1.0, 0.35) * (1 - smooth(0.5, 0.85, uu))
    if RULO_IC > 0:
        # rulo (254) köşelerde dudak çokgeninin dışına bir iki piksel taşıyordu (asker_yeniceri_mavi her pozda): rulo yanda
        # ağız ortasına doğru, biraz geri
        r254 = v[np.round(C[v, 3] * 255).astype(int) == 254]
        P[r254, 2] = zc + (P[r254, 2] - zc) * (1 - RULO_IC)
        P[r254, 0] -= RULO_IC * 0.4 * ipd
    if DIS_GERI > 0 and len(dv):
        # dişler dinlenmede/kısık açıklıkta dudak çokgeninin dışından görünüyorsa (lutfi): bütün yay geri ve üst yay yukarı
        P[dv, 0] -= DIS_GERI * ipd
        if len(ust_d):
            P[ust_d, 1] += 0.5 * DIS_GERI * ipd
    if len(ust_d) and DIS_UZA > 0:
        # üst yay: kesici uçları aşağı (açıkken dudak altından görünür yay), yanlar daha az geri kaçar, yay biraz geniş
        z = P[ust_d, 2]
        zm = 0.5 * (z.min() + z.max()); zr = max(0.5 * (z.max() - z.min()), 1e-6)
        s_ = (z - zm) / zr
        yu = P[ust_d, 1]
        sutun_ust = {}
        for i, k in enumerate(ust_d):
            sutun_ust.setdefault(round(float(z[i]), 6), []).append(i)
        x_on = P[ust_d, 0].max()
        for zz, ii in sutun_ust.items():
            ii = np.array(ii)
            o_ = ii[np.argsort(-yu[ii])]          # üstten
            ust_y = yu[o_[0]]
            for r, i in enumerate(o_):
                if r == 0:
                    continue
                # uç (r = son) tam, orta yarı
                k_ = r / (len(o_) - 1)
                P[ust_d[i], 1] -= DIS_UZA * ipd * k_ * (1 - 0.25 * s_[i] ** 2)
        P[ust_d, 0] = x_on - (x_on - P[ust_d, 0]) * DIS_KAC
        P[ust_d, 2] = zm + (P[ust_d, 2] - zm) * DIS_GEN
    for grup, kat in ((ust_d, 1.0), (alt_d, ALT_DIS)):
        if not len(grup):
            continue
        z = P[grup, 2]
        zm = 0.5 * (z.min() + z.max()); zr = max(0.5 * (z.max() - z.min()), 1e-6)
        s = np.abs(z - zm) / zr
        sutun = np.unique(np.round(z, 6))
        si = np.searchsorted(sutun, np.round(z, 6))
        # sıra: sütun içindeki yükseklik sırası (üstten 0)
        sira = np.zeros(len(grup), int)
        for zz in sutun:
            k_ = np.nonzero(np.round(z, 6) == zz)[0]
            o_ = np.argsort(-P[grup[k_], 1])
            # üst yay: üstten 0 (dudak gölgesi), 1, 2 (uç); alt yay: üstte uç (2), dipte gölge (0)
            sira[k_[o_]] = (np.arange(len(k_)) if kat == 1.0 else np.array([2, 0, 0][:len(k_)]))
        sira = np.clip(sira, 0, 2)
        k_sira = np.array(DIS_SIRA)[sira]
        yan = 1 - (1 - DIS_YAN) * smooth(DIS_DUZ, 1.0, s)
        ara = np.where(si % 2 == 1, DIS_ARA, 1.0)
        hedef_l = lin(np.array(DIS_HEDEF))[None] * (k_sira * yan * ara * kat)[:, None]
        tl = lin(at(UV[grup]))
        C[grup, :3] = np.clip(hedef_l / np.maximum(tl, 1e-4), 0, 1)
    J = m["J"].copy(); Wt = m["W"].copy()
    if DIS_KOSE > 0 and len(ust_d) and "Agiz_R" in m["adlar"]:
        hi = m["adlar"].index("Head"); ri = m["adlar"].index("Agiz_R"); li = m["adlar"].index("Agiz_L")
        z = P[ust_d, 2]
        zm = 0.5 * (z.min() + z.max()); zr = max(0.5 * (z.max() - z.min()), 1e-6)
        s_ = (z - zm) / zr
        k = DIS_KOSE * smooth(0.25, 1.0, np.abs(s_))
        J[ust_d] = 0; Wt[ust_d] = 0
        J[ust_d, 0] = hi; Wt[ust_d, 0] = 1 - k
        J[ust_d, 1] = np.where(s_ > 0, ri, li); Wt[ust_d, 1] = k
    if kuru:
        return "SAKAL33F model=%s kuru ic=%d dis=%d" % (ad, len(v), len(dv))
    at_ = m["pr"]["attributes"]
    ct = j["accessors"][at_["COLOR_0"]]["componentType"]
    if ct == 5121:
        at_["COLOR_0"] = ekle(j, b, np.round(C * 255).astype(np.uint8), "VEC4", 5121, 34962)
        j["accessors"][at_["COLOR_0"]]["normalized"] = True
    else:
        at_["COLOR_0"] = ekle(j, b, C.astype(np.float32), "VEC4", 5126, 34962)
    at_["NORMAL"] = ekle(j, b, N.astype(np.float32), "VEC3", 5126, 34962)
    if DIS_KOSE > 0:
        jct = j["accessors"][at_["JOINTS_0"]]["componentType"]
        at_["JOINTS_0"] = ekle(j, b, J.astype({5121: np.uint8, 5123: np.uint16}[jct]), "VEC4", jct, 34962)
        wct = j["accessors"][at_["WEIGHTS_0"]]["componentType"]
        if wct == 5126:
            at_["WEIGHTS_0"] = ekle(j, b, Wt.astype(np.float32), "VEC4", 5126, 34962)
        else:
            at_["WEIGHTS_0"] = ekle(j, b, np.round(Wt * (255 if wct == 5121 else 65535)).astype({5121: np.uint8, 5123: np.uint16}[wct]), "VEC4", wct, 34962)
            j["accessors"][at_["WEIGHTS_0"]]["normalized"] = True
    at_["POSITION"] = ekle(j, b, P.astype(np.float32), "VEC3", 5126, 34962)
    j["accessors"][at_["POSITION"]]["min"] = P.min(0).astype(float).tolist()
    j["accessors"][at_["POSITION"]]["max"] = P.max(0).astype(float).tolist()
    ex["g33f_ic"] = [V_ALT_ON, V_UST_ON, V_DIP]
    j2, b2 = sikistir(j, b)
    yaz(os.path.join(cikti or KADRO, ad + ".glb"), j2, b2)
    return "SAKAL33F model=%s ic=%d dis=%d yazildi" % (ad, len(v), len(dv))


if __name__ == "__main__":
    kuru = "--kuru" in sys.argv; zorla = "--zorla" in sys.argv
    cik = next((a[8:] for a in sys.argv[1:] if a.startswith("--cikti=")), None)
    kay = next((a[9:] for a in sys.argv[1:] if a.startswith("--kaynak=")), None)
    for ad in [a for a in sys.argv[1:] if not a.startswith("--")]:
        print(isle(ad, kuru, zorla, cik, kay), flush=True)
