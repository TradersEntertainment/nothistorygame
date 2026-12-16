#!/usr/bin/env python3
"""G33d-2 (ana oturum EK 2–3): dokudaki BOYALI ağız / gülümseme nötrleştirme ve dudak rengi.

TEK GÖRSEL DİL: Tripo dokularının bir kısmında ağız (dudak kırmızısı, koyu dudak çizgisi, yukarı kıvrık gülümseme
köşeleri) DOKUYA BOYALI. 3B ağız bunun üstünde açılıp kapanınca ağız iki kez görünür ve E/N/T ayırt edilmez (Tolga).
Sakallı modellerde (Fatih) tersine 3B dudaklar bıyık/sakal dokusu taşır: ağız sakalın içinde kaybolur.

Yöntem (doku pikseli → 3B konum; Tripo dokusu parçalı atlas olduğu için doku uzayında değil, yüz yüzeyinde çalışılır):
  1. Ağız çevresindeki taban üçgenleri (ağız içi ekleri hariç) doku uzayında taranır; her doku pikselinin dinlenmedeki 3B
     konumu (ağız ortasına göre, ipd biriminde) ve dudak kemiği ağırlığı (DudakUst + DudakAlt) barisentrik bulunur.
  2. kip=sil (boyalı ağız): ağız çevresi elipsi (yarı genişlik 1,45 × ağız yarı genişliği; yukarı burun altına dek) içinde
     doku, elipsin dışındaki halkadan Laplace dolgusuyla (ten rengi, yumuşak) yeniden kurulur: boyalı dudak, çizgi ve
     gülümseme köşeleri silinir.
  3. Her iki kipte 3B dudak halkası (dudak kemiği ağırlığı > 0,15) dokuda doğal dudak rengi alır: burun/yanak teninin
     ortancası × DUDAK (doğrusal), dokunun ışık ayrıntısı hafifçe korunur. Bıyıklı/sakallıda (kip=biyik) dudak halkasının
     üst kenarı DUDAK_PAY ipd yukarı genişler: bıyık kılları dudak hattından geri çekilir (yalnız dudak çevresi).
  4. COLOR_0: dudak halkası köşelerinin dudak boyası çarpanı (agiz3.dudak_bicim) 1'e döner (renk artık dokuda; çift
     boyama olmasın). Alfa (perde/diş etiketleri) değişmez. Konum, normal, UV, ağırlık DEĞİŞMEZ.
GLB yerinde yazılır (gömülü doku); izlenen *_Color_*.jpg varsa aynı doku oraya da yazılır. Bir kez (extras.g33d_boya).
  python3 tools/agiz/boya_sil.py [--yaz | --cikti=<klasör>] [--kare=<klasör>] [--kip=sil|biyik] [--zorla] ad ...
Satır: BOYASIL model=<ad> kip=<k> sil_px=<n> dudak_px=<n> renk_kose=<n> [yazildi]"""
import os, sys, io, json, glob
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
import numpy as np
from PIL import Image
from ortak import yukle, doku, agirlik, KADRO, cizdoku, ON
from glb import ekle, yaz

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
# boyalı ağız (EK 3: tara ve listele — olcu.json "boyali" alanında gülümseme/sırıtma işaretli modeller)
DUDAK = np.array([0.80, 0.50, 0.48])     # doğal dudak = ten × DUDAK (doğrusal)
DUDAK_PAY = 0.01                          # biyik: dudak boyası üst dudakta bu kadar (ipd) daha yukarı taşar
DUDAK_UST = 0.075                         # üst dudak kalınlığı (ipd, ortada)
DUDAK_ALT = 0.095                         # alt dudak kalınlığı
BIYIK_UST = 0.060                         # biyik: üst dudak (bıyık altı) kalınlığı
BIYIK_ALT = 0.070                         # biyik: alt dudak kalınlığı
BIYIK_KARIS = 0.85                        # biyik: dudak rengi payı (kalanı doku)
ELIPS_YAN = 1.75
# G33e biyik2 (sakallıda dolgun, gölgeli dudak; kıl kenarda yumuşak iner)
B2_UST = 0.06
B2_ALT = 0.11
B2_DUDAK = (0.52, 0.31, 0.28)
B2_DOYGUN = 0.62
B2_KARIS = 0.88
B2_GOLGE = 0.35
DAR = os.environ.get("BOYA_DAR", "") == "1"   # sil: elips yalnız dudaklar (bıyık/kirli sakal korunur)
ELIPS_ALT = 0.36


def lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def tara(m, tris, tw, th, P, wl):
    """tris üçgenlerini doku uzayında tarar → (piksel x, piksel y, 3B konum, dudak ağırlığı)"""
    UV = m["UV"]; I = m["I"]
    XS = []; YS = []; PP = []; WW = []; KS = []
    for t in tris:
        a, b, c = I[t]
        u = UV[[a, b, c], 0] * tw; v = UV[[a, b, c], 1] * th
        x0, x1, x2 = u; y0, y1, y2 = v
        mnx = int(np.floor(u.min())); mxx = int(np.ceil(u.max()))
        mny = int(np.floor(v.min())); mxy = int(np.ceil(v.max()))
        mnx = max(mnx, 0); mny = max(mny, 0); mxx = min(mxx, tw - 1); mxy = min(mxy, th - 1)
        if mnx > mxx or mny > mxy:
            continue
        den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(den) < 1e-12:
            continue
        xs, ys = np.meshgrid(np.arange(mnx, mxx + 1) + 0.5, np.arange(mny, mxy + 1) + 0.5)
        l0 = ((y1 - y2) * (xs - x2) + (x2 - x1) * (ys - y2)) / den
        l1 = ((y2 - y0) * (xs - x2) + (x0 - x2) * (ys - y2)) / den
        l2 = 1 - l0 - l1
        # kenar payı ≈ 2,5 piksel (ada sınırında doku örneklemesi yazılmamış piksele düşmesin: dikiş çizgisi)
        alan2 = abs(den)
        kenar = max(np.hypot(x1 - x0, y1 - y0), np.hypot(x2 - x1, y2 - y1), np.hypot(x0 - x2, y0 - y2), 1e-6)
        e = min(2.5 / max(alan2 / kenar, 1e-6), 0.5)
        mnx = max(mnx - 3, 0); mny = max(mny - 3, 0); mxx = min(mxx + 3, tw - 1); mxy = min(mxy + 3, th - 1)
        xs, ys = np.meshgrid(np.arange(mnx, mxx + 1) + 0.5, np.arange(mny, mxy + 1) + 0.5)
        l0 = ((y1 - y2) * (xs - x2) + (x2 - x1) * (ys - y2)) / den
        l1 = ((y2 - y0) * (xs - x2) + (x0 - x2) * (ys - y2)) / den
        l2 = 1 - l0 - l1
        ins = (l0 >= -e) & (l1 >= -e) & (l2 >= -e)
        if not ins.any():
            continue
        L = np.stack([l0[ins], l1[ins], l2[ins]], 1)
        KS.append(((l0 >= 0) & (l1 >= 0) & (l2 >= 0))[ins])
        XS.append(xs[ins].astype(int)); YS.append(ys[ins].astype(int))
        PP.append(L @ P[[a, b, c]]); WW.append(L @ wl[[a, b, c]])
    if not XS:
        return None
    return np.concatenate(XS), np.concatenate(YS), np.concatenate(PP), np.concatenate(WW), np.concatenate(KS)


def kapsam(m, tris, tw, th):
    """tris üçgenlerinin doku uzayında TAM kapladığı pikseller (kenar payı başka adaya taşmasın diye)"""
    UV = m["UV"]; I = m["I"]
    k = np.zeros((th, tw), bool)
    for t in tris:
        u = UV[I[t], 0] * tw; v = UV[I[t], 1] * th
        mnx = max(int(np.floor(u.min())), 0); mxx = min(int(np.ceil(u.max())), tw - 1)
        mny = max(int(np.floor(v.min())), 0); mxy = min(int(np.ceil(v.max())), th - 1)
        if mnx > mxx or mny > mxy:
            continue
        x0, x1, x2 = u; y0, y1, y2 = v
        den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(den) < 1e-12:
            continue
        xs, ys = np.meshgrid(np.arange(mnx, mxx + 1) + 0.5, np.arange(mny, mxy + 1) + 0.5)
        l0 = ((y1 - y2) * (xs - x2) + (x2 - x1) * (ys - y2)) / den
        l1 = ((y2 - y0) * (xs - x2) + (x0 - x2) * (ys - y2)) / den
        k[mny:mxy + 1, mnx:mxx + 1] |= (l0 >= 0) & (l1 >= 0) & (1 - l0 - l1 >= 0)
    return k


def laplace(grid, bilinen, adim=3000):
    g = grid.copy()
    for _ in range(adim):
        p = np.pad(g, ((1, 1), (1, 1), (0, 0)), mode="edge")
        ort = 0.25 * (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:])
        g = np.where(bilinen[..., None], grid, ort)
    return g


def biyikli(m, o, c):
    """üst dudak üstü (burun–ağız arası orta) burun ucundan belirgin koyu mu (bıyık)"""
    ipd = float(o["ipd"]); q = c @ ON.T
    img, tid, _ = cizdoku(m["P"], m["I"], m["UV"], doku(m), ON, (q[0], q[1]), 1.0 * ipd, boy=100, isik=False)
    L = img.astype(float) @ np.array([0.2126, 0.7152, 0.0722])
    b = float(o.get("burun_agiz") or 0.4 * ipd) / ipd * 50
    Wp = max(int(float(o["agiz_yar"]) / ipd * 50 * 0.6), 2)
    bur = np.median(L[50 - int(0.75 * b) - 3:50 - int(0.75 * b) + 3, 45:55])
    ust = np.median(L[50 - int(0.5 * b) - 2:50 - int(0.5 * b) + 2, 50 - Wp:50 + Wp])
    return ust / max(bur, 1.0) < 0.62


def biyik2(yeni_c, col, ten, d, u, ince, lum):
    """G33e (Fatih: "sakal üstüne yapıştırılmış şişik düz bant"): sakallıda dudak DOLGUN ve GÖLGELİ, kıldan ayrı okunur.
    - renk: burun teni × B2_DUDAK (az doygun, tenden biraz koyu; ruj değil),
    - gölgelendirme (dikey profil, d = kesik çizgisinden uzaklık): üst dudak kesiğe yakın koyu, ortası dolgun, üst kenarı
      bıyık altında gölgeli; alt dudak kesiğe yakın koyu, ortası parlak (dolgunluk), alt kenarı koyu ve ALTINDA sakala
      düşen ince gölge (dudak sakaldan ayrılır),
    - kenar yumuşak: bandın dış %45'inde KIL pikseli (dokunun koyu kılı) korunur, kıl dudağa yumuşak iner,
    - dokunun ince ayrıntısı dudakta kalır (ayr ±)."""
    hu = B2_UST * ince + 1e-6
    ha = (B2_ALT * ince) + 1e-6
    du = np.clip(d / hu, 0, 2)          # üst dudak: 0 kesik, 1 üst kenar
    da = np.clip(-d / ha, 0, 2)         # alt dudak: 0 kesik, 1 alt kenar
    ust = d >= 0
    t = np.where(ust, du, da)
    # bant ağırlığı (kenarda yumuşak) ve köşede incelir
    ag = smooth(1.12, 0.80, t) * smooth(1.0, 0.82, u) * (u < 1.0)
    # dikey gölge profili
    sh_ust = 0.70 + 0.36 * smooth(0.0, 0.45, du) - 0.20 * smooth(0.60, 1.0, du)
    sh_alt = 0.74 + 0.42 * smooth(0.0, 0.40, da) * (1 - smooth(0.55, 0.95, da)) + 0.06 * (1 - smooth(0.40, 0.9, da))
    sh_alt = sh_alt - 0.12 * smooth(0.75, 1.0, da)
    sh = np.where(ust, sh_ust, sh_alt)
    dudak = ten * np.array(B2_DUDAK)
    gri = float(dudak @ np.array([0.2126, 0.7152, 0.0722]))
    dudak = gri + B2_DOYGUN * (dudak - gri)
    # kıl ölçüsü: bant içindeki ortanca parlaklığa göre koyu piksel
    L0 = lum(col)
    bant = ag > 0.3
    med = float(np.median(L0[bant])) if bant.sum() > 10 else float(np.median(L0))
    kil = np.clip((med - L0) / max(med, 1e-4) * 2.5, 0, 1)
    ic = 1 - smooth(0.50, 1.0, t)           # 1 bant ortası, 0 kenar
    agw = ag * (1 - (1 - ic) * kil * 0.9) * B2_KARIS
    ayr = np.clip(L0 / max(med, 1e-4), 0.6, 1.4)
    ayr = 1 + 0.35 * (ayr - 1)
    hedef = dudak[None] * (sh * ayr)[:, None]
    out = yeni_c * (1 - agw[:, None]) + hedef * agw[:, None]
    # alt dudağın altında sakala düşen gölge (dudak sakaldan ayrılır)
    gl = smooth(1.0, 1.15, da) * smooth(1.75, 1.25, da) * (~ust) * smooth(1.0, 0.8, u) * (u < 1.0)
    out = out * (1 - B2_GOLGE * gl)[:, None]
    # üst dudağın üstünde bıyık kenarı hafif gölge
    gu = smooth(1.0, 1.1, du) * smooth(1.5, 1.15, du) * ust * smooth(1.0, 0.8, u) * (u < 1.0)
    out = out * (1 - 0.5 * B2_GOLGE * gu)[:, None]
    return out, agw


# G33f biyik3 (ana oturum: Fatih'te açık ağız "sakalın içine kesilmiş koyu delik, kenarda açık pembe halka"): üst dudak
# BIYIĞIN ALTINDA (kıl kesiğe dek iner, kesiğe yakın gölge: açıklığın üst kenarında açık çizgi yok); alt dudak dolgun,
# sıcak, dikey gölgeli rulo (kesikte koyu: dudak içi; ortası dolgun; altı gölgeli, kıl alt kenara biner), köşede incelip
# koyulaşır (köşe halkası yok)
B3_UST = 0.035          # üst dudak kırmızısı (bıyık altında görünen ince şerit, ipd)
B3_ALT = 0.14           # alt dudak kalınlığı
B3_DUDAK = (0.62, 0.32, 0.27)
B3_DOYGUN = 0.85
B3_BIYIK_GOLGE = 0.45   # bıyığın kesiğe yakın gölgesi (çarpan payı)
B3_KOSE = 0.45          # köşe gölgesi
KOSE_W = None           # (|tz|, ağız yarı genişliği) ipd: isle() doldurur


def biyik3(yeni_c, col, ten, d, u, ince, lum):
    hu = B3_UST * ince + 1e-6
    ha = B3_ALT * ince + 1e-6
    du = np.clip(d / hu, 0, 3)
    da = np.clip(-d / ha, 0, 2)
    ust = d >= 0
    dudak = ten * np.array(B3_DUDAK)
    gri = float(dudak @ np.array([0.2126, 0.7152, 0.0722]))
    dudak = gri + B3_DOYGUN * (dudak - gri)
    L0 = lum(col)
    kose = smooth(0.55, 1.0, u)                 # 0 orta, 1 köşe
    # --- alt dudak: kesikte koyu (iç), %35'te dolgun, alt kenarda gölge
    sh_alt = 0.55 + 0.55 * smooth(0.0, 0.38, da) - 0.30 * smooth(0.55, 1.0, da)
    sh_alt = sh_alt * (1 - 0.45 * kose)
    ag_alt = smooth(1.15, 0.78, da) * smooth(1.0, 0.80, u) * (u < 1.0) * (~ust)
    # kıl alt kenara biner: bandın alt %40'ında dokunun koyu kılı korunur
    bant = ag_alt > 0.3
    med = float(np.median(L0[bant])) if bant.sum() > 10 else float(np.median(L0))
    kil = np.clip((med - L0) / max(med, 1e-4) * 2.5, 0, 1)
    ag_alt = ag_alt * (1 - smooth(0.55, 1.0, da) * kil * 0.9)
    ayr = 1 + 0.30 * (np.clip(L0 / max(med, 1e-4), 0.6, 1.4) - 1)
    hedef_alt = dudak[None] * (sh_alt * ayr)[:, None]
    # --- üst: kesikte ince koyu dudak şeridi, üstünde bıyık (doku) kesiğe yaklaştıkça gölgeli
    ag_ust = smooth(1.25, 0.7, du) * smooth(1.0, 0.8, u) * (u < 1.0) * ust * 0.75
    hedef_ust = dudak[None] * (0.55 * np.ones_like(du))[:, None]
    out = yeni_c.copy()
    out = out * (1 - ag_alt[:, None]) + hedef_alt * ag_alt[:, None]
    out = out * (1 - ag_ust[:, None]) + hedef_ust * ag_ust[:, None]
    golge_ust = smooth(3.0, 0.5, du) * ust * smooth(1.1, 0.8, u)
    out = out * (1 - B3_BIYIK_GOLGE * golge_ust)[:, None]
    # alt dudağın altında sakala düşen gölge
    gl = smooth(1.0, 1.12, da) * smooth(1.7, 1.2, da) * (~ust) * smooth(1.0, 0.8, u) * (u < 1.0)
    out = out * (1 - 0.40 * gl)[:, None]
    # ağız köşesi gölgesi (dudaklar köşede içe kıvrılır): köşe çevresinde yumuşak koyulaşma, köşe sert uç okunmasın
    if KOSE_W is not None:
        rk = np.hypot((KOSE_W[0] - KOSE_W[1]) / 0.10, d / 0.07)
        out = out * (1 - B3_KOSE * (1 - smooth(0.5, 1.3, rk)))[:, None]
    return out, np.maximum(ag_alt, ag_ust)


def isle(ad, kip, kare_dir=None, yazilsin=False, zorla=False, hedef=None):
    olc_t = json.load(open(OLCU)); o = olc_t[ad]
    m = yukle(ad)
    ex = m["j"].setdefault("extras", {})
    if ex.get("g33d_boya") and not zorla:
        return "BOYASIL model=%s atlandi (zaten işlenmiş)" % ad
    ipd = float(o["ipd"]); W = float(o["agiz_yar"])
    g = m["g31b"]
    P = m["P"]; I = m["I"]
    ust = g["dudak_ust"]; alt = g["dudak_alt"]
    c = 0.5 * (P[ust[0]] + P[ust[-1]])
    c[1] = 0.5 * (np.mean(P[ust, 1]) + np.mean(P[alt, 1]))
    ek0 = min([v[0] for k, v in g.items() if k.endswith("_tri") and v[1] > v[0]] + [len(I)])
    wl = np.zeros(len(P))
    for kn in ("DudakUst", "DudakAlt"):
        if kn in m["adlar"]:
            wl += agirlik(m, kn)
    # aday taban üçgenleri: ağız çevresi kutusu, önden görünen
    cen = P[I[:ek0]].mean(1)
    n = np.cross(P[I[:ek0, 1]] - P[I[:ek0, 0]], P[I[:ek0, 2]] - P[I[:ek0, 0]])
    dz = (cen[:, 2] - c[2]) / ipd; dy = (cen[:, 1] - c[1]) / ipd
    burun = float(o.get("burun_agiz") or 0.4 * ipd) / ipd
    yukari = min(0.34, 0.80 * burun)
    if kip == "sil" and (DAR or biyikli(m, o, c)):
        # bıyıklı boyalı ağız (müdür, giustiniani...): elips yalnız dudakları kapsar, bıyık silinmez
        yukari = min(yukari, DUDAK_UST + 0.05)
    tris = np.nonzero((np.abs(dz) < 2.2 * ELIPS_YAN * W / ipd) & (dy < 2.0 * yukari) & (dy > -2.2 * ELIPS_ALT)
                      & (cen[:, 0] > c[0] - 0.5 * ipd) & (n[:, 0] > 0))[0]
    rev = os.environ.get("BOYA_KAYNAK_REV", "")
    kglb = os.environ.get("BOYA_KAYNAK_GLB", "")
    if kglb:
        # G33f: yeniden boyama kaynağı yerel bir GLB (boyanmamış sürüm; ad yerine {ad})
        tex0 = np.asarray(doku(yukle(ad, kglb.replace("{ad}", ad)))).astype(np.float64) / 255.0
    elif rev:
        # yeniden boyama: doku, boyanmamış git sürümünden (geometri şimdiki GLB'den)
        import subprocess, tempfile
        ham = subprocess.run(["git", "show", "%s:assets/models/g/kadro/%s.glb" % (rev, ad)], cwd=os.path.dirname(KADRO.rstrip("/")) + "/../../..",
                             capture_output=True, check=True).stdout
        with tempfile.NamedTemporaryFile(suffix=".glb", delete=False) as f:
            f.write(ham); tyol = f.name
        tex0 = np.asarray(doku(yukle(ad, tyol))).astype(np.float64) / 255.0
        os.remove(tyol)
    else:
        tex0 = np.asarray(doku(m)).astype(np.float64) / 255.0
    th, tw = tex0.shape[:2]
    r = tara(m, tris, tw, th, P, wl)
    if r is None:
        return "BOYASIL model=%s HATA tarama_bos" % ad
    xs, ys, pp, ww, tam = r
    # kenar payı pikseli yalnız başka (aday olmayan) üçgenin kapsamadığı yerde
    diger = np.setdiff1d(np.arange(len(I)), tris)
    kap = kapsam(m, diger, tw, th)
    tut = tam | ~kap[ys, xs]
    xs, ys, pp, ww = xs[tut], ys[tut], pp[tut], ww[tut]
    tz = (pp[:, 2] - c[2]) / ipd; ty = (pp[:, 1] - c[1]) / ipd
    ez = tz / (ELIPS_YAN * W / ipd)
    ey = np.where(ty > 0, ty / yukari, ty / ELIPS_ALT)
    rr = np.sqrt(ez ** 2 + ey ** 2)
    L = lin(tex0)
    yeni = L.copy()
    col = L[ys, xs]
    # ten referansı: burun ucu altı / yanak (elips dışı halka) ortancası; sakallıda burun sırtı
    halka = (rr > 1.05) & (rr < 1.6)
    ten = np.median(col[halka], 0) if halka.sum() > 20 else np.median(col, 0)
    lum = lambda x: x @ np.array([0.2126, 0.7152, 0.0722])
    sil_px = 0
    if kip == "sil":
        # Laplace dolgusu (yüz yüzeyinin önden düzlemi; 64 × 64 ızgara)
        G = 64
        gx = np.clip(((ez / 1.7) * 0.5 + 0.5) * (G - 1), 0, G - 1).round().astype(int)
        gy = np.clip(((ey / 1.7) * 0.5 + 0.5) * (G - 1), 0, G - 1).round().astype(int)
        top = np.zeros((G, G, 3)); say = np.zeros((G, G))
        dis = rr > 1.0
        np.add.at(top, (gy[dis], gx[dis]), col[dis]); np.add.at(say, (gy[dis], gx[dis]), 1)
        yy, xx = np.mgrid[0:G, 0:G]
        rg = np.sqrt(((xx / (G - 1) - 0.5) * 2 * 1.7) ** 2 + ((yy / (G - 1) - 0.5) * 2 * 1.7) ** 2)
        bil = (say > 0) & (rg > 1.0)
        grid = np.where(bil[..., None], top / np.maximum(say, 1)[..., None], ten[None, None])
        dol = laplace(grid, bil)
        f = dol[gy, gx]
        w = smooth(1.0, 0.78, rr)
        # dokunun ince ayrıntısı (kıl/gözenek) hafif korunur: parlaklık oranı, ortancaya göre ±%8
        ayr = np.clip(lum(col) / max(lum(ten), 1e-4), 0.85, 1.15)
        ayr = 1 + 0.5 * (ayr - 1)
        yeni_c = col * (1 - w[:, None]) + (f * ayr[:, None]) * w[:, None]
        sil_px = int((w > 0.5).sum())
    else:
        yeni_c = col.copy()
    # dudak rengi: 3B dudak halkası, kesik çizgisinden (dinlenme, sütun başına) yukarı DUDAK_UST, aşağı DUDAK_ALT ipd;
    # köşelere doğru incelir (badem). biyik: üst dudak DUDAK_PAY kadar yukarı taşar (bıyık dudak hattından geri çekilir)
    kut = (P[ust, 2] - c[2]) / ipd; ky = (P[ust, 1] - c[1]) / ipd
    sr = np.argsort(kut); kut = kut[sr]; ky = ky[sr]
    kes = np.interp(tz, kut, ky)
    u = np.clip(np.abs(tz) / (W / ipd), 0, 1.2)
    ince = np.clip(1 - u ** 2.2, 0, 1) ** 0.6
    hu = ((BIYIK_UST + DUDAK_PAY) if kip == "biyik" else DUDAK_UST) * ince
    ha = (BIYIK_ALT if kip == "biyik" else DUDAK_ALT) * ince
    d = ty - kes
    ag = np.where(d >= 0, smooth(hu + 0.018, hu - 0.018, d), smooth(-ha - 0.015, -ha + 0.015, d)) * (u < 1.0)
    ag *= smooth(1.0, 0.85, u)
    # sakallıda ten referansı koyu olabilir: dudak rengi burun teninden
    if kip in ("biyik", "biyik2", "biyik3"):
        bur = (np.abs(tz) < 0.25) & (ty > 0.6 * burun) & (ty < 1.4 * burun)
        if bur.sum() > 10:
            ten = np.median(col[bur], 0)
    # biyik (G33d-2 ara kontrol: "şişik, yapıştırılmış plastik dudak", "ruj"): daha koyu ve az doygun; dokunun kıl
    # ayrıntısı daha çok kalır (dudak rengi dokuyla BIYIK_KARIS oranında karışır)
    dudak = ten * DUDAK * (0.82 if kip == "biyik" else 1.0)
    if kip == "biyik":
        gri = float(dudak @ np.array([0.2126, 0.7152, 0.0722]))
        dudak = 0.85 * (gri + 0.75 * (dudak - gri))
    # dokunun ışık ayrıntısı (kıl, kıvrım) dudakta da biraz kalır: düz boya değil
    ayr = np.clip(lum(yeni_c) / max(lum(ten), 1e-4), 0.55, 1.2)
    ayr = 1 + 0.45 * (ayr - 1)
    if kip == "biyik":
        ag = ag * BIYIK_KARIS
    if kip == "biyik2":
        yeni_c, ag = biyik2(yeni_c, col, ten, d, u, ince, lum)
    elif kip == "biyik3":
        global KOSE_W
        KOSE_W = (np.abs(tz), W / ipd)
        yeni_c, ag = biyik3(yeni_c, col, ten, d, u, ince, lum)
    else:
        yeni_c = yeni_c * (1 - ag[:, None]) + (dudak[None] * ayr[:, None]) * ag[:, None]
    yeni[ys, xs] = yeni_c
    dudak_px = int((ag > 0.5).sum())
    tex1 = (srgb(yeni) * 255 + 0.5).astype(np.uint8)
    # COLOR_0: dudak halkası boya çarpanı 1'e (alfa aynen)
    C = m["C"].copy()
    a255 = np.round(C[:, 3] * 255).astype(int) == 255
    kose = np.nonzero(a255 & (wl > 0.02) & (C[:, :3].min(1) < 0.999))[0]
    kose = kose[np.isin(kose, I[:ek0])]
    C[kose, :3] = 1.0
    if kare_dir:
        os.makedirs(kare_dir, exist_ok=True)
        _kare(m, o, c, tex0, tex1, C, os.path.join(kare_dir, "%s_boya.png" % ad))
    if hedef:
        _yaz(m, tex1, C, kip, hedef)
    if yazilsin:
        _yaz(m, tex1, C, kip)
        return "BOYASIL model=%s kip=%s sil_px=%d dudak_px=%d renk_kose=%d yazildi" % (ad, kip, sil_px, dudak_px, len(kose))
    return "BOYASIL model=%s kip=%s sil_px=%d dudak_px=%d renk_kose=%d" % (ad, kip, sil_px, dudak_px, len(kose))


def _kare(m, o, c, tex0, tex1, C, yol):
    """önce | sonra yakın önden kare (ışıklı, köşe rengiyle)"""
    ipd = float(o["ipd"])
    R = ON
    q = c @ R.T
    out = []
    for tx, vc in ((tex0, m["C"]), (tex1, C)):
        img, _, _ = cizdoku(m["P"], m["I"], m["UV"], (np.clip(tx, 0, 1) * 255 if tx.dtype != np.uint8 else tx).astype(np.uint8),
                            R, (q[0], q[1] + 0.25 * ipd), 1.4 * ipd, boy=360, isik=True, vc=vc)
        out.append(img)
    Image.fromarray(np.concatenate(out, 1)).save(yol)


def _yaz(m, tex1, C, kip, hedef=None):
    j, b = m["j"], m["b"]
    mat = j["materials"][m["pr"].get("material", 0)]
    ti = mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    im = j["images"][j["textures"][ti]["source"]]
    mime = im.get("mimeType", "image/jpeg")
    bio = io.BytesIO()
    pil = Image.fromarray(tex1)
    if "png" in mime:
        pil.save(bio, "PNG")
    else:
        pil.save(bio, "JPEG", quality=95)
    veri = bio.getvalue()
    while len(b) % 4:
        b.append(0)
    off = len(b); b.extend(veri)
    j["bufferViews"].append({"buffer": 0, "byteOffset": off, "byteLength": len(veri)})
    im["bufferView"] = len(j["bufferViews"]) - 1
    pr = m["pr"]
    ct = j["accessors"][pr["attributes"]["COLOR_0"]]["componentType"]
    if ct == 5121:
        pr["attributes"]["COLOR_0"] = ekle(j, b, np.round(C * 255).astype(np.uint8), "VEC4", 5121, 34962)
        j["accessors"][pr["attributes"]["COLOR_0"]]["normalized"] = True
    else:
        pr["attributes"]["COLOR_0"] = ekle(j, b, C.astype(np.float32), "VEC4", 5126, 34962)
    j.setdefault("extras", {})["g33d_boya"] = kip
    from yuz import sikistir
    j2, b2 = sikistir(j, b)
    yaz(hedef or m["yol"], j2, b2)
    if hedef:
        return
    # izlenen ayıklanmış doku (Godot içe aktarmasının kopyası) varsa aynı içerik
    for f in glob.glob(os.path.join(KADRO, m["ad"] + "_*.jpg")):
        if "_Color_" in f and os.path.basename(f).startswith(m["ad"] + "_Color_"):
            pil.save(f, "JPEG", quality=95)


def main():
    kip = None; kare = None; yz = False; zorla = False; adlar = []; cik = None
    for a in sys.argv[1:]:
        if a.startswith("--kip="):
            kip = a[6:]
        elif a.startswith("--kare="):
            kare = a[7:]
        elif a.startswith("--cikti="):
            cik = a[8:]
        elif a == "--yaz":
            yz = True
        elif a == "--zorla":
            zorla = True
        else:
            adlar.append(a)
    olc = json.load(open(OLCU))
    for ad in adlar:
        k = kip
        if k is None:
            b = str(olc[ad].get("boyali") or "")
            k = "sil" if ("gülüm" in b or "sırıt" in b) else "biyik"
        print(isle(ad, k, kare, yz, zorla, os.path.join(cik, ad + ".glb") if cik else None), flush=True)


if __name__ == "__main__":
    main()
