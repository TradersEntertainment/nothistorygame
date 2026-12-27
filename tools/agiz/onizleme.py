#!/usr/bin/env python3
"""G33c ağız ÖNİZLEME ve KÖŞE ÖLÇÜSÜ (Python, oyunun pozlarıyla; tools/yuz/sayfa.py POZ = g_deri_yuz.gd POZ).

Çizim: yüzlü GLB'ye poz uygulanır (doğrusal deri; normaller de derilenir), yakın kare (ağız çevresi) önden ya da 3/4
z-tamponlu çizilir. Işık: köşe normali piksele aradeğerlenir; oyundaki gibi cull kapalı (arka yüzde normal çevrilir),
toon'a yakın yumuşak iki kademeli yayınık + ortam. Albedo = doku × COLOR_0 (doğrusal). Üçgen sınıfı (deri, cep, diş, …)
ayrıca döner: köşe ölçüsü ve YUZTASMA benzeri denetimler için.

KÖŞE ÖLÇÜSÜ (kose_olc): tam açık A pozunda (yakın, önden ve 3/4) ağız AÇIKLIĞI maskesi = dudaklar arasında görünen
ağız içi pikselleri (cep, dudak rulosu, diş, dil; sınıfla). Ağız genişliği W = maskenin yan uzunluğu. Her köşe için:
  r/W   : köşe ucunun eğrilik yarıçapı / W. Uçtan 0,10 W içindeki maske sınır pikselleri (üst ve alt kenar) en küçük
          kareler çemberine oturtulur (uç dahil). Sivri (üçgen) uçta küçük, yuvarlak (badem) uçta büyük. Hedef ≥ 0,04.
  yabanci: köşenin 0,15 W çevresinde (uç merkezli disk) dudak/ten/ağız içi DIŞI renk pikseli: gri (doygunluk < 0,12 ve
          parlaklık 0,25–0,85), beyaz (parlaklık > 0,8 ve doygunluk < 0,2: diş ucu), turuncu iç deri (ton 18–45°, doygunluk
          > 0,45, parlaklık > 0,55) ve sınıfı diş olan piksel. Hedef 0.
Kullanım: onizleme.py --kose [--kare=<klasör>] [--yol=<glb>] ad ...    (KOSE satırları)
          onizleme.py --kare=<klasör> ad ...                              (açık/kapalı yakın kareler)"""
import os, sys, json, colorsys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
import numpy as np
from ortak import yukle, doku, ON, rot_y, agirlik
import sayfa as SY

KOK = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OLCU = os.path.join(KOK, "tools", "yuz", "olcu.json")
# sınıf: 0 deri, 1 cep (perde 253/254), 2 diş (252), 3 kapak/kirpik, 4 dudak rulosu (G33c, perde kenar 254 kopya)
ISIK = np.array([0.80, 0.45, -0.40])
ISIK = ISIK / np.linalg.norm(ISIK)


def lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb(l):
    l = np.clip(l, 0, 1)
    return np.where(l <= 0.0031308, l * 12.92, 1.055 * l ** (1 / 2.4) - 0.055)


def uygula_n(m, Mk, N):
    """normalleri de der (dönme bileşeni)"""
    adl = m["adlar"]
    out = np.zeros_like(N)
    kal = np.ones(len(N))
    for k, v in Mk.items():
        if k not in adl:
            continue
        R = Mk["Jaw"][0] if (k == "DudakAlt" and "Jaw" in Mk) else v[0]
        bi = adl.index(k)
        w = (m["W"] * (m["J"] == bi)).sum(1)
        out += w[:, None] * (N @ R.T)
        kal -= w
    out = out + kal[:, None] * N
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)


def sinif_dizisi(m):
    """üçgen başına sınıf (COLOR_0 alfası etiketlerinden; köşelerin çoğunluğu)"""
    C = m["C"]
    a = np.round(C[:, 3] * 255).astype(int)
    sv = np.zeros(len(C), np.int8)
    sv[(a == 253) | (a == 254)] = 1
    sv[a == 252] = 2
    sv[(a == 250) | (a == 251)] = 3
    st = sv[m["I"]]
    out = np.where((st == st[:, :1]).all(1), st[:, 0], np.max(st, 1))
    rulo = m["g31b"].get("rulo_tri")
    if rulo:
        out[rulo[0]:rulo[1]] = 4
    dil = m["g31b"].get("dil_tri")
    if dil:
        out[dil[0]:dil[1]] = 1
    return out.astype(np.int8)


def ciz(m, P2, N2, tex, R, merkez, olcek, boy=320, sinif=None, isik=True):
    """Dönüş: (img uint8, sınıf (-1 boş), tid)"""
    texa = np.asarray(tex).astype(np.float32) / 255.0
    th, tw = texa.shape[:2]
    I = m["I"]
    Q = P2 @ R.T
    sx = (Q[:, 0] - merkez[0]) / olcek * (boy / 2) + boy / 2
    sy = boy / 2 - (Q[:, 1] - merkez[1]) / olcek * (boy / 2)
    z = Q[:, 2]
    tx = sx[I]; ty = sy[I]
    aday = np.nonzero((tx.max(1) >= -1) & (tx.min(1) <= boy + 1) & (ty.max(1) >= -1) & (ty.min(1) <= boy + 1))[0]
    zb = np.full((boy, boy), -1e9)
    tid = np.full((boy, boy), -1, np.int64)
    bar = np.zeros((boy, boy, 3), np.float32)
    for t in aday:
        a, b_, c = I[t]
        x0, x1, x2 = sx[a], sx[b_], sx[c]
        y0, y1, y2 = sy[a], sy[b_], sy[c]
        mnx = int(max(np.floor(min(x0, x1, x2)), 0)); mxx = int(min(np.ceil(max(x0, x1, x2)), boy - 1))
        mny = int(max(np.floor(min(y0, y1, y2)), 0)); mxy = int(min(np.ceil(max(y0, y1, y2)), boy - 1))
        if mnx > mxx or mny > mxy:
            continue
        den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(den) < 1e-12:
            continue
        xs, ys = np.meshgrid(np.arange(mnx, mxx + 1) + 0.5, np.arange(mny, mxy + 1) + 0.5)
        l0 = ((y1 - y2) * (xs - x2) + (x2 - x1) * (ys - y2)) / den
        l1 = ((y2 - y0) * (xs - x2) + (x0 - x2) * (ys - y2)) / den
        l2 = 1 - l0 - l1
        ins = (l0 >= -1e-4) & (l1 >= -1e-4) & (l2 >= -1e-4)
        if not ins.any():
            continue
        zz = l0 * z[a] + l1 * z[b_] + l2 * z[c]
        sub = zb[mny:mxy + 1, mnx:mxx + 1]
        yaz_ = ins & (zz > sub)
        if not yaz_.any():
            continue
        sub[yaz_] = zz[yaz_]
        tid[mny:mxy + 1, mnx:mxx + 1][yaz_] = t
        bb = bar[mny:mxy + 1, mnx:mxx + 1]
        bb[yaz_] = np.stack([l0[yaz_], l1[yaz_], l2[yaz_]], 1)
    img = np.zeros((boy, boy, 3), np.float32) + np.array([0.16, 0.18, 0.22], np.float32)
    msk = tid >= 0
    tt = tid[msk]; bb = bar[msk]
    UV = m["UV"]
    uv = UV[I[tt, 0]] * bb[:, :1] + UV[I[tt, 1]] * bb[:, 1:2] + UV[I[tt, 2]] * bb[:, 2:3]
    u = np.clip((uv[:, 0] % 1.0) * tw, 0, tw - 1).astype(int)
    v = np.clip((uv[:, 1] % 1.0) * th, 0, th - 1).astype(int)
    col = lin(texa[v, u])
    C = m["C"]
    cv = C[I[tt, 0], :3] * bb[:, :1] + C[I[tt, 1], :3] * bb[:, 1:2] + C[I[tt, 2], :3] * bb[:, 2:3]
    # köşe rengi: alfa etiketli (ek) köşelerde renk; deride (alfa = kontur maskesi) renk 1
    col = col * cv
    if isik:
        n = N2[I[tt, 0]] * bb[:, :1] + N2[I[tt, 1]] * bb[:, 1:2] + N2[I[tt, 2]] * bb[:, 2:3]
        n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        # bakış: kameraya doğru = R'nin 3. satırı (derinlik +, bakana yakın)
        gor = R[2]
        ters = (n @ gor) < 0
        # yalnız ek (iç) üçgenlerde arka yüz normali çevrilir (oyunda cull kapalı: arka yüzde normal çevrilir)
        n[ters] = -n[ters]
        d = np.clip(n @ ISIK, 0, 1)
        k = 0.42 + 0.58 * (0.35 * d + 0.65 * np.clip((d - 0.15) / 0.25, 0, 1))
        col = col * k[:, None]
    img[msk] = srgb(col)
    sc = np.full((boy, boy), -1, np.int8)
    if sinif is not None:
        sc[msk] = sinif[tt]
    return (np.clip(img, 0, 1) * 255).astype(np.uint8), sc, tid


def cerceve(m, olc, P2, aci, boy, pencere_ipd=2.2):
    ipd = olc["ipd"]
    ex = m["g31b"]
    ust = ex["dudak_ust"]
    mc = m["P"][ust].mean(0)
    mc[0] = m["P"][ust][:, 0].max()
    R = ON @ rot_y(aci).T if aci else ON
    q = mc @ R.T
    return R, (q[0], q[1] - 0.05 * ipd), pencere_ipd * ipd / 2


def poz_ciz(m, olc, agirliklar, tex, aci=0, boy=320, ek=None, pencere_ipd=2.2):
    Mk = SY.poz_karisim(m["ad"], olc, agirliklar, m=m, ek=ek)
    P2 = SY.uygula(m, Mk)
    N2 = uygula_n(m, Mk, m["N"])
    R, mer, ol = cerceve(m, olc, P2, aci, boy, pencere_ipd)
    return ciz(m, P2, N2, tex, R, mer, ol, boy, sinif_dizisi(m))


def kose_olc(img, sc):
    """→ list[(r/W, yabancı piksel)] iki köşe için + W (piksel). sc: sınıf (1 cep, 2 diş, 4 rulo)."""
    from scipy.ndimage import binary_fill_holes, label
    ic = (sc == 1) | (sc == 2) | (sc == 4)
    if ic.sum() < 20:
        return None
    lab_, n = label(ic)
    if n > 1:
        bo = np.bincount(lab_.ravel())[1:]
        ic = lab_ == (1 + int(np.argmax(bo)))
    ic = binary_fill_holes(ic)
    ys, xs = np.nonzero(ic)
    W = float(xs.max() - xs.min() + 1)
    hsv = np.array([colorsys.rgb_to_hsv(*(p / 255.0)) for p in img.reshape(-1, 3)]).reshape(img.shape)
    H, S, V = hsv[..., 0] * 360, hsv[..., 1], hsv[..., 2]
    gri = (S < 0.12) & (V > 0.25) & (V < 0.85)
    beyaz = (V > 0.8) & (S < 0.2)
    turuncu = (H > 18) & (H < 45) & (S > 0.45) & (V > 0.55)
    out = []
    for yan in (0, 1):
        x_uc = xs.min() if yan == 0 else xs.max()
        sat = ys[xs == x_uc]
        uc = np.array([x_uc + (0.5 if yan == 0 else -0.5), float(sat.mean())])
        # uçtan 0,10 W içindeki sınır pikselleri: her sütunda üst ve alt kenar
        pts = [uc]
        L = max(int(round(0.10 * W)), 3)
        for dx in range(0, L + 1):
            x = x_uc + dx if yan == 0 else x_uc - dx
            col = np.nonzero(ic[:, x])[0]
            if len(col) == 0:
                continue
            pts.append((x, col.min() - 0.5)); pts.append((x, col.max() + 0.5))
        pts = np.array(pts, float)
        # çember (Kasa)
        A_ = np.c_[2 * pts[:, 0], 2 * pts[:, 1], np.ones(len(pts))]
        b_ = (pts ** 2).sum(1)
        try:
            c_ = np.linalg.lstsq(A_, b_, rcond=None)[0]
            r = float(np.sqrt(max(c_[2] + c_[0] ** 2 + c_[1] ** 2, 0)))
        except np.linalg.LinAlgError:
            r = 0.0
        # yabancı renk: uç merkezli 0,15 W disk (açıklığın içi ve çevresi)
        yy, xx = np.mgrid[0:img.shape[0], 0:img.shape[1]]
        disk = (xx - uc[0]) ** 2 + (yy - uc[1]) ** 2 <= (0.15 * W) ** 2
        yab = disk & ((gri | beyaz | turuncu) & (sc >= 0) | (sc == 2))
        # uç açısı: uçtan 0,08 W içerideki sütunda açıklığın yüksekliği → tam açı (derece); sivri uçta küçük
        xd = int(round(x_uc + 0.08 * W)) if yan == 0 else int(round(x_uc - 0.08 * W))
        col = np.nonzero(ic[:, np.clip(xd, 0, ic.shape[1] - 1)])[0]
        h_ = float(col.max() - col.min() + 1) if len(col) else 0.0
        aci = float(np.degrees(2 * np.arctan2(0.5 * h_, 0.08 * W)))
        # G33c Faz C: yalnız ağız içi sınıflarındaki (cep, diş, rulo) yabancı renk / diş pikseli (deri dokusundaki gri
        # sakal gölgesi hariç)
        yab_ic = disk & (((gri | beyaz | turuncu) & ((sc == 1) | (sc == 4))) | (sc == 2))
        out.append((min(r / W, 9.99), int(yab.sum()), yab, aci, int(yab_ic.sum())))
    return out, W


VIZEM_A = None
PEN = [2.2]
VZL = []


def vizem_pozlari(olc):
    st = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "statik_poz.json")))
    ca = float(olc.get("cene_a", 1.0)); ko = float(olc.get("kose_o", 1.0)); ke = float(olc.get("kose_e", 1.0))
    out = {}
    for v, x in st.items():
        # G33c dudak halkası (LipSync.poz_ek: tutulan F → f = 1, m/b/p → m = 1)
        out[v] = ({"agiz_ac": x[0] * ca, "agiz_o": x[1] * ko, "agiz_e": x[2] * ke},
                  {"agiz_f": 1.0} if v == "F" else ({"agiz_m": 1.0} if v == "MBP" else None))
    return out


def main():
    kose = "--kose" in sys.argv
    kare_dir = None; yol = None; adlar = []; ek_olcu = {}
    for a in sys.argv[1:]:
        if a.startswith("--kare="):
            kare_dir = a[7:]
        elif a.startswith("--yol="):
            yol = a[6:]
        elif a.startswith("--pencere="):
            PEN[0] = float(a[10:])
        elif a.startswith("--vizem="):
            VZL[:] = a[8:].split(",")
        elif a.startswith("--olcu="):
            ek_olcu = json.load(open(a[7:]))
        elif not a.startswith("--"):
            adlar.append(a)
    olc = json.load(open(OLCU))
    for k, v in ek_olcu.items():
        # araç parçası (yuz.py --parca): eski ölçülerden cene_a / köşe çarpanları korunur (yeniden ölçülene dek)
        o = dict(olc.get(k, {})); o.update(v)
        for a in ("cene_a", "kose_o", "kose_e", "kose_g"):
            if a not in v and a in olc.get(k, {}):
                o[a] = olc[k][a]
        olc[k] = o
    from PIL import Image
    for ad in adlar:
        o = olc[ad]
        m = yukle(ad, yol if yol and len(adlar) == 1 else None)
        if not m["g31b"].get("dudak_ust"):
            print("KOSE model=%s HATA yuz_yok" % ad); continue
        tex = doku(m)
        vz = vizem_pozlari(o)
        kare = []
        sat = []
        for aci in (0, 35):
            for vn in ("A", "KAPALI") if not kose else ("A",):
                ag, ek = vz.get(vn, ({}, None)) if vn != "KAPALI" else ({}, None)
                img, sc, _ = poz_ciz(m, o, ag, tex, aci, ek=ek, pencere_ipd=PEN[0])
                if kose and vn == "A":
                    r = kose_olc(img, sc)
                    if r is None:
                        sat.append("a%d=yok" % aci)
                    else:
                        (k0, k1), W = r
                        sat.append("a%d_W=%d a%d_r=%.3f,%.3f a%d_aci=%.0f,%.0f a%d_yab=%d,%d a%d_yab_ic=%d,%d" % (aci, W, aci, k0[0],
                                   k1[0], aci, k0[3], k1[3], aci, k0[1], k1[1], aci, k0[4], k1[4]))
                        if kare_dir:
                            im2 = img.copy()
                            im2[k0[2] | k1[2]] = (255, 0, 255)
                            kare.append(im2)
                kare.append(img)
        if VZL:
            kare = []
            for aci in (0, 35):
                for vn in VZL:
                    ag, ek = vz.get(vn, ({}, None))
                    img, sc, _ = poz_ciz(m, o, ag, tex, aci, ek=ek, pencere_ipd=PEN[0])
                    from PIL import ImageDraw
                    im_ = Image.fromarray(img); ImageDraw.Draw(im_).text((4, 4), vn, fill=(255, 255, 0))
                    kare.append(np.asarray(im_))
            n_ = len(VZL)
            kare = [np.concatenate(kare[:n_], 1), np.concatenate(kare[n_:], 1)]
            os.makedirs(kare_dir, exist_ok=True)
            Image.fromarray(np.concatenate(kare, 0)).save(os.path.join(kare_dir, ad + ".vizem.png"))
            continue
        if kose:
            print("KOSE model=%s %s" % (ad, " ".join(sat)), flush=True)
        if kare_dir:
            os.makedirs(kare_dir, exist_ok=True)
            Image.fromarray(np.concatenate(kare, 1)).save(os.path.join(kare_dir, ad + (".kose" if kose else "") + ".png"))


if __name__ == "__main__":
    main()
