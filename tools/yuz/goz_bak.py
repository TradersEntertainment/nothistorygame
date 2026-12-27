#!/usr/bin/env python3
"""GÖZ BEBEĞİ verisi (bakan göz; oyunda scripts/npc/goz_bak.gd). Model değişmez: göz_kapak.py'nin bulduğu göz açıklığının önden resmi
(karo) ve göz bebeğinin yeri çıkarılır; oyunda bebek bu resmin içinde kaydırılır, iki yanındaki ak gerilip daralır.
  goz_bak.py yaz <çıktı> [ad…]   : goz.json → scripts/npc/goz_bak_veri.gd + bakma sayfası (sola | düz | sağa | aşağı). Ad verilirse
                                    veri dosyasında yalnız o satırlar yenilenir
goz.json'daki elle düzeltmeler: "bebek": [u, v, r] (göz yereli; r 0: o göz oynamaz) · kişide "bakmaz": neden (göz bebeği seçilmiyorsa)"""
import base64, io, json, os, sys, traceback
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool
import numpy as np
from scipy import ndimage as nd
from scipy.signal import fftconvolve
from PIL import Image, ImageDraw
from ortak import yukle, doku
from goz_kapak import karo, egri, uv, karo_yer, yum, lab, GOZ, KOK, PX, N, KAY

GW, GH = 64, 40          # göz karosu (goz_bak.gd ile aynı)
ORT = 0.12               # açıklığın bundan çoğunu saç ya da çerçeve örtüyorsa o göz oynamaz (yarıçap 0)
IC = 0.018               # ipd: kapağın çizgisinden bu kadar içerisi göz yuvarlağıdır


def orne(img, u, v):
    q = [N / 2 - v * PX - 0.5, N / 2 + u * PX - 0.5]
    return np.stack([nd.map_coordinates(img[..., k], q, order=1, mode="nearest") for k in range(3)], -1)


def derinlik(z, b, zt):
    """gözün kendi yüzeyinin derinlik aralığı (goz_kapak.kapak ile aynı kural)"""
    yv, xv = np.mgrid[0:N, 0:N]; U, V = uv(xv, yv); t = (U - b[0]) / (b[2] - b[0]); _, T, A = egri(b, np.clip(t, 0, 1))
    zi = z[(t > 0) & (t < 1) & (V < T) & (V > A) & (t > zt[0]) & (t < zt[1])]; zi = np.sort(zi[np.isfinite(zi)])
    bos = np.nonzero(np.diff(zi) > 0.05)[0]
    if len(bos):
        zi = max(np.split(zi, bos + 1), key=len)
    return float(np.percentile(zi, 1)), float(np.percentile(zi, 99))


def bebek(img, b):
    """Göz bebeği (iris): açıklığın içindeki en koyu disk; iki yanı ondan açık. → [u, v, r], puan"""
    L = lab(img)[..., 0]
    yv, xv = np.mgrid[0:N, 0:N]; U, V = uv(xv, yv)
    t = (U - b[0]) / (b[2] - b[0]); _, T, A = egri(b, np.clip(t, 0, 1))
    ic = (t > 0.02) & (t < 0.98) & (V < T - IC) & (V > A + IC)
    if ic.sum() < 200:
        return None, 0.0
    W = ic.astype(float); en = (-1e9, None); boy = b[4] + b[5]; gen = b[2] - b[0]
    for r in (0.05, 0.06, 0.07, 0.08, 0.09, 0.10, 0.115, 0.13):
        if 2 * r > gen * 0.72:
            continue
        k = r * PX; w = int(k * 1.7) + 1; yy, xx = np.mgrid[-w:w + 1, -w:w + 1]; d = np.hypot(xx, yy)
        i, o = (d < k * 0.88).astype(float), ((d > k * 1.12) & (d < k * 1.6) & (abs(yy) < k * 0.8)).astype(float)
        f = lambda a, m: fftconvolve(a, m, mode="same")
        wi, wo = f(W, i), f(W, o)
        S = f(L * W, o) / np.maximum(wo, 1) - f(L * W, i) / np.maximum(wi, 1)
        S = np.where((wi > i.sum() * 0.35) & (wo > o.sum() * 0.18) & ic, S, -1e9)
        S = S - 14 * np.abs(U - (b[0] + b[2]) / 2) / gen - 10 * np.abs(V - (T + A) / 2) / max(boy, 0.05) + 45 * r
        q = np.unravel_index(np.argmax(S), S.shape)
        if S[q] > en[0]:
            en = (float(S[q]), [round(float(U[q]), 4), round(float(V[q]), 4), r])
    return en[1], en[0]


def kaydir(img, z, b, zr, iris, du, dv):
    """goz_bak.gd gölgelendiricisinin eşi (önizleme)"""
    yv, xv = np.mgrid[0:N, 0:N]; U, V = uv(xv, yv); t = (U - b[0]) / (b[2] - b[0]); tk = np.clip(t, 0, 1)
    _, T, A = egri(b, tk)
    iu, iv, r = iris; r = r * 1.12; sol, sag = b[0] + 0.012, b[2] - 0.012
    e = np.where(U < iu + du, iu - r, iu + r); kose = np.where(U < iu + du, sol, sag)      # bu yandaki bebek kenarı ve göz köşesi
    dis = np.where(U < iu + du, U < e + du, U > e + du)
    or_ = np.clip((U - kose) / np.where(np.abs(e + du - kose) < 0.012, np.copysign(0.012, e - kose), e + du - kose), 0, 1)
    ka = np.where(np.abs(e - kose) < 0.02, np.copysign(0.02, e - kose), e - kose)
    u = np.where(dis, kose + or_ * ka, U - du)
    _, T2, A2 = egri(b, np.clip((u - b[0]) / (b[2] - b[0]), 0, 1))
    ich = np.minimum(IC, (T2 - A2) * 0.3)
    v = np.clip(V - dv, A2 + ich, T2 - ich)
    y = 0.007
    m = yum(0.0, 0.05, t) * (1 - yum(0.95, 1.0, t)) * (1 - yum(T - IC - y, T - IC + y, V)) * yum(A + IC - y, A + IC + y, V)
    m = m * ((z > zr[0] - 0.09) & (z < zr[1] + 0.05))
    return img * (1 - m[..., None]) + orne(img, u, v) * m[..., None]


def bir(a):
    ad, r = a
    try:
        m = yukle(ad); tex = doku(m); ipd = float(r["ipd"]); o = []; ims = []
        for g in r["goz"]:
            img, z = karo(m, tex, g["m3"], ipd); b = g["b"]; zr = derinlik(z, b, g.get("zt", (0, 1)))
            i, p = (g["bebek"], 99.0) if g.get("bebek") else bebek(img, b)
            if i is None:
                return ad, None, None, "bebek yok"
            yv, xv = np.mgrid[0:N, 0:N]; U, V = uv(xv, yv); t = (U - b[0]) / (b[2] - b[0]); _, T, A = egri(b, np.clip(t, 0, 1))
            ac = (t > 0.05) & (t < 0.95) & (V < T - IC) & (V > A + IC); ort = float(np.mean((z > zr[1] + 0.05)[ac])) if ac.any() else 1.0
            if ort > ORT: i = [0.0, 0.0, 0.0]
            x0, y0, x1, y1 = karo_yer(b)
            uu = x0 + (np.arange(GW) + 0.5) / GW * (x1 - x0); vv = y1 - (np.arange(GH) + 0.5) / GH * (y1 - y0)
            yum_ = np.stack([nd.gaussian_filter(img[..., q], 0.5 * (x1 - x0) * PX / GW) for q in range(3)], -1)
            kr = orne(yum_, *np.meshgrid(uu, vv))
            o.append(dict(i=i, p=round(p, 1), k=kr, ort=round(ort, 2)))
            ims.append([kaydir(img, z, b, zr, i, du, dv) if (du or dv) and i[2] > 0 else img for du, dv in ((-0.08, 0), (0, 0), (0.08, 0), (0.05, -0.03))])
        return ad, o, ims, ""
    except Exception:
        return ad, None, None, traceback.format_exc()[-400:]


def sayfa(on, R):
    S = 24
    for s in range(0, len(R), S):
        im = Image.new("RGB", (2 * 1064, 12 * 98)); d = ImageDraw.Draw(im)
        for i, (ad, o, ims, _) in enumerate(R[s:s + S]):
            x0, y0 = (i % 2) * 1064, (i // 2) * 98
            for q in range(4):
                for e in range(2):
                    u = int(KAY.get(ad, (0, 0, 0))[e] * PX); v = int(KAY.get(ad, (0, 0, 0))[2] * PX)
                    t = ims[e][q][N // 2 - 65 - v:N // 2 + 65 - v, N // 2 - 100 + u:N // 2 + 100 + u]
                    if t.shape[:2] == (130, 200):
                        im.paste(Image.fromarray(np.clip(t, 0, 255).astype(np.uint8)).resize((132, 86), 3), (x0 + q * 266 + e * 132, y0 + 11))
            d.text((x0 + 2, y0), "%s  %s" % (ad, " ".join("%.0f:%s" % (x["p"], x["i"]) for x in o)), fill=(255, 255, 0))
        im.save("%s_%d.jpg" % (on, s // S), quality=90)


if __name__ == "__main__":
    ads = sys.argv[3:]
    D = json.load(open(GOZ, encoding="utf8"))
    L = [a for a in sorted(D) if not D[a].get("yok") and not D[a].get("bakmaz") and (not ads or a in ads)]
    R = []
    with Pool(5) as p:
        for r in p.imap(bir, [(a, D[a]) for a in L], chunksize=1):
            R.append(r)
            if len(R) % 20 == 0: print(len(R), flush=True)
    for r in R:
        if r[1] is None: print("HATA", r[0], r[3])
    R = [r for r in R if r[1]]; sayfa(sys.argv[2], R)
    print("örtülü", [(r[0], [x["ort"] for x in r[1]]) for r in R if max(x["ort"] for x in r[1]) > 0.02])
    print("model", len(R), "dusuk puan", [r[0] for r in R if min(x["p"] for x in r[1]) < 12])
    y = os.path.join(KOK, "scripts/npc/goz_bak_veri.gd"); sat = {}
    if ads and os.path.exists(y):
        for x in open(y, encoding="utf8").read().splitlines():
            if x.startswith('\t"'): sat[x.split('"')[1]] = x
    for ad, o, _, _ in R:
        k = np.concatenate([o[0]["k"], o[1]["k"]], 1).round().clip(0, 255).astype(np.uint8); f = io.BytesIO()
        Image.fromarray(k).save(f, "WEBP", quality=88, method=6)
        sat[ad] = '\t"%s": [%s,%s,"%s"],' % (ad, *[json.dumps(x["i"], separators=(",", ":")) for x in o], base64.b64encode(f.getvalue()).decode())
    open(y, "w", encoding="utf8", newline="\r\n").write("""extends RefCounted
## GÖZ BEBEĞİ ölçüleri. ELLE DEĞİŞTİRME: tools/yuz/goz_bak.py yaz (kaynak tools/yuz/goz.json). Kişi: [sol, sağ göz bebeği (yeri u, v ve
## yarıçapı; göz yereli, birim iki göz arası), iki gözün önden resmi (göz başına %d×%d, yan yana, webp base64)]
const M := {
""" % (GW, GH) + "\n".join(sat[a] for a in sorted(sat)) + "\n}\n")
    print("yazildi", len(sat), os.path.getsize(y))
