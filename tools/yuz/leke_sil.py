#!/usr/bin/env python3
"""YÜZDEKİ BOYA LEKESİ SİLİCİ: dokuya yanlış yere boyanmış dudak, çizgi, leke çevresindeki tenden (ya da kıldan) doldurulur.
UV ve ağ değişmez; yalnız <ad>_Color_*.jpg (ve _c1/_c2 çeşitleri) yazılır.
  leke_sil.py bak <çıktı.jpg> ad…            : yüzün önü, iki göz ortası (0,0) olan ızgarayla (birim: göz arası; x: kişinin solu +, y: yukarı +)
  leke_sil.py sil <çıktı klasörü> [--dene] ad… : LEKE listesindeki elipsleri doldurur (YUZ_KADRO'dan okur)
LEKE: ad -> [[x, y, yarı en, yarı boy, kaynak], …]   kaynak: "halka" (elipsin çevresi) ya da [x, y, r] (oradaki doku rengi)"""
import sys, os, json, glob
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw
from ortak import yukle, doku, cizdoku, ON, KADRO

LEKE = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "leke.json"), encoding="utf8"))
GOZ = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "goz.json"), encoding="utf8"))


def yer(ad):
    """göz ortası (model), göz arası"""
    g = np.array([q["m3"] for q in GOZ[ad]["goz"]], float)
    return g.mean(0), float(np.linalg.norm(g[0] - g[1]))


def ciz(m, tex, o, ipd, boy=520, en=1.7, alt=0.75):
    mer = o - np.array([0, alt * ipd, 0]); q = ON @ mer
    sec = np.linalg.norm(m["P"] - mer, axis=1) < ipd * 5
    im = cizdoku(m["P"], m["I"][sec[m["I"]].any(1)], m["UV"], tex, ON, (q[0], q[1]), en * ipd, boy=boy, vc=m["C"])[0]
    return im


def bak(cikti, adlar, tex=None):
    S = []
    for ad in adlar:
        m = yukle(ad); o, ipd = yer(ad); B = 520; en = 1.7; alt = 0.75
        im = Image.fromarray(ciz(m, doku(m) if tex is None else tex, o, ipd)); d = ImageDraw.Draw(im)
        px = lambda x, y: (B / 2 + x / en * B / 2, B / 2 - (y + alt) / en * B / 2)
        for k in np.arange(-1.5, 1.6, 0.25):
            c = (90, 230, 90) if abs(k) < 1e-6 else (70, 110, 70)
            d.line([px(k, -2.4), px(k, 0.9)], fill=c); d.text(px(k, -2.38), "%.2f" % k, fill=(255, 255, 0))
        for k in np.arange(-2.25, 0.8, 0.25):
            d.line([px(-1.7, k), px(1.7, k)], fill=(70, 110, 70)); d.text(px(-1.68, k), "%.2f" % k, fill=(255, 255, 0))
        d.text((4, 4), ad, fill=(255, 255, 255)); S.append(np.asarray(im))
    n = min(3, len(S))
    while len(S) % n:
        S.append(np.zeros_like(S[0]))
    Image.fromarray(np.concatenate([np.concatenate(S[i:i + n], 1) for i in range(0, len(S), n)], 0)).save(cikti, quality=90)


def yuzey(m, o, ipd, boy, sinir=2.6):
    """Doku pikseli → yüzdeki (x, y, derinlik) (göz arası biriminde); ağız içi ekleri dışarıda"""
    h, w = boy
    P = (m["P"] - o) / ipd
    F = np.stack([-P[:, 2], P[:, 1], P[:, 0]], 1)
    ek = np.ones(len(m["I"]), bool)
    for k in ("perde_tri", "dis_tri", "kapak_tri"):
        if k in (m.get("g31b") or {}):
            ek[m["g31b"][k][0]:m["g31b"][k][1]] = False
    I = m["I"][((np.abs(F[m["I"]][..., 0]) < sinir) & (np.abs(F[m["I"]][..., 1]) < sinir) & (F[m["I"]][..., 2] > -1.2) ).all(1) & ek]
    on = m["N"][I][..., 0].mean(1)      # öne bakan yüzey (model +X)
    I = I[on > 0.05]
    Y = np.full((h, w, 3), np.nan, np.float32)
    uv = m["UV"] % 1.0
    for t in I:
        u = uv[t] * [w, h] - 0.5
        a, b = np.floor(u.min(0)).astype(int) - 1, np.ceil(u.max(0)).astype(int) + 1
        a = np.maximum(a, 0); b = np.minimum(b, [w - 1, h - 1])
        if (b < a).any() or ((b - a) > 600).any():
            continue
        gx, gy = np.meshgrid(np.arange(a[0], b[0] + 1), np.arange(a[1], b[1] + 1))
        d = (u[1, 1] - u[2, 1]) * (u[0, 0] - u[2, 0]) + (u[2, 0] - u[1, 0]) * (u[0, 1] - u[2, 1])
        if abs(d) < 1e-9:
            continue
        l0 = ((u[1, 1] - u[2, 1]) * (gx - u[2, 0]) + (u[2, 0] - u[1, 0]) * (gy - u[2, 1])) / d
        l1 = ((u[2, 1] - u[0, 1]) * (gx - u[2, 0]) + (u[0, 0] - u[2, 0]) * (gy - u[2, 1])) / d
        l2 = 1 - l0 - l1
        pay = 1.5 / max(np.sqrt(abs(d)), 1.0)      # kenar dolgusu: dikişte eski boya kalmasın
        ic = (l0 > -pay) & (l1 > -pay) & (l2 > -pay)
        if ic.any():
            Y[gy[ic], gx[ic]] = l0[ic][:, None] * F[t[0]] + l1[ic][:, None] * F[t[1]] + l2[ic][:, None] * F[t[2]]
    return Y


def doldur(tex, Y, L):
    t = tex.astype(np.float32); ok = np.isfinite(Y[..., 0])
    R = np.random.default_rng(3)
    for e in L:
        x, y, rx, ry = e[:4]; kay = e[4] if len(e) > 4 else "halka"
        d = np.sqrt(((Y[..., 0] - x) / rx) ** 2 + ((Y[..., 1] - y) / ry) ** 2); d[~ok] = 99
        ic = np.nonzero(d < 1.3)
        if kay == "halka":
            k = np.nonzero((d >= 1.25) & (d < 2.0))
        else:
            k = np.nonzero(np.hypot(np.where(ok, Y[..., 0], 99) - kay[0], np.where(ok, Y[..., 1], 99) - kay[1]) < kay[2])
        if len(ic[0]) == 0 or len(k[0]) < 30:
            print("BOS", e, len(ic[0]), len(k[0])); continue
        s = R.choice(len(k[0]), min(1500, len(k[0])), replace=False)
        ky = Y[k][s][:, :2]; kc = t[k][s]
        med = np.median(kc, 0); uz = np.abs(kc - med).sum(1); tut = uz <= np.percentile(uz, 75); ky = ky[tut]; kc = kc[tut]      # aykırı (boya, kıl) örnekler dışarıda
        q = Y[ic][:, :2]; yeni = np.zeros((len(q), 3), np.float32)
        for i in range(0, len(q), 4000):
            dd = ((q[i:i + 4000, None] - ky[None]) ** 2).sum(-1)
            w = 1.0 / (dd + (0.10 * max(rx, ry)) ** 2) ** (1.5 if kay == "halka" else 0.2)
            yeni[i:i + 4000] = (w[..., None] * kc[None]).sum(1) / w.sum(1)[:, None]
        # ince doku: çevredeki tenin kendi pürüzü
        yeni += (R.normal(0, 1, len(q)) * min(float(np.std(kc.mean(1))), 6.0) * 0.35)[:, None]
        a = np.clip((1.3 - d[ic]) / 0.3, 0, 1); a = (a * a * (3 - 2 * a))[:, None]
        t[ic] = t[ic] * (1 - a) + yeni * a
    return np.clip(t, 0, 255).astype(np.uint8)


def sil(cik, adlar, dene):
    os.makedirs(cik, exist_ok=True); S = []
    for ad in adlar or [a for a in LEKE if not a.startswith("_")]:
        m = yukle(ad); o, ipd = yer(ad)
        asil = sorted(glob.glob(os.path.join(KADRO, ad + "_Color_*.jpg"))) + sorted(glob.glob(os.path.join(KADRO, ad + "_c[0-9].jpg")))
        ilk = None
        for f in asil:
            im = np.asarray(Image.open(f).convert("RGB"))
            if ilk is None or ilk[0].shape != im.shape:
                ilk = (im, yuzey(m, o, ipd, im.shape[:2]))
            y = doldur(im, ilk[1], LEKE[ad])
            if f == asil[0]:
                S.append(np.concatenate([ciz(m, im, o, ipd, 420), ciz(m, y, o, ipd, 420)], 1))
            if not dene:
                Image.fromarray(y).save(os.path.join(cik, os.path.basename(f)), quality=95, subsampling=0)
        print("LEKE", ad, len(asil), "doku")
    n = min(2, len(S))
    while len(S) % n:
        S.append(np.zeros_like(S[0]))
    Image.fromarray(np.concatenate([np.concatenate(S[i:i + n], 1) for i in range(0, len(S), n)], 0)).save(os.path.join(cik, "_once_sonra.jpg"), quality=90)


if __name__ == "__main__":
    if sys.argv[1] == "bak":
        bak(sys.argv[2], sys.argv[3:])
    else:
        sil(sys.argv[2], [a for a in sys.argv[3:] if not a.startswith("--")], "--dene" in sys.argv)
