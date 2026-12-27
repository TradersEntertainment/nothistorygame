#!/usr/bin/env python3
"""GÖZ KAPAĞI verisi (göz kırpma; oyunda scripts/npc/goz_kirpma.gd). Model değişmez: her göz için önden çizimden göz açıklığının
biçimi (iki köşe, üst ve alt kavis) ve kapalı kapağın rengi (göz çevresindeki tenden içeri doldurulur) çıkarılır.
  goz_kapak.py bul <çıktı> [ad…]  : göz yerini ve biçimini bulur → goz.json (elle: true olan satıra dokunmaz) + bakma sayfası
  goz_kapak.py yaz <çıktı> [ad…]  : goz.json → scripts/npc/goz_kapak_veri.gd + bakma sayfası. Ad verilirse yalnız o satırlar yenilenir
Koordinat: göz yereli (u yana, v yukarı; birim ipd = iki göz arası), merkez m3 = goz3 noktası (model uzayı)."""
import base64, json, os, sys, traceback
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool
import numpy as np
from scipy import ndimage as nd
from ortak import yukle, doku, cizdoku, ON
B = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.normpath(os.path.join(B, "..", ".."))
GOZ = os.path.join(B, "goz.json")
PX = 200            # ipd başına piksel
YARI = 0.80         # karonun yarı genişliği (ipd)
N = int(2 * YARI * PX)


def kemik(m, ad):
    """kemiğin dinlenme yeri (model uzayı)"""
    return m["bag"][m["adlar"].index(ad)][:3, 3]


def lab(c):
    c = np.asarray(c, float) / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    X = c @ np.array([[0.4124, 0.2126, 0.0193], [0.3576, 0.7152, 0.1192], [0.1805, 0.0722, 0.9505]]) / np.array([0.9505, 1.0, 1.089])
    f = np.where(X > 0.008856, np.cbrt(np.maximum(X, 1e-9)), 7.787 * X + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def karo(m, tex, g, ipd):
    """göz çevresinin önden çizimi → (N,N,3) renk, derinlik (ekran +x = ON[0])"""
    mer = np.array(g, float); ol = YARI * ipd
    tri = m["I"][(np.linalg.norm(m["P"] - mer, axis=1) < 3.0 * ipd)[m["I"]].any(1)]
    q = mer @ ON.T
    r = cizdoku(m["P"], tri, m["UV"], tex, ON, (q[0], q[1]), ol, boy=N, isik=False, zdon=True)
    return r[0].astype(float), (r[-1] - q[2]) / ipd


def egri(b, t):
    """biçim → üst ve alt kenar noktaları (t: 0 sol köşe … 1 sağ köşe); 7. sayı kavisin üssü (0,75 badem; 0,55 yuvarlak göz)"""
    k = (4 * t * (1 - t)) ** (b[6] if len(b) > 6 else 0.75); kv = b[1] * (1 - t) + b[3] * t; u = b[0] * (1 - t) + b[2] * t
    return u, kv + b[4] * k, kv - b[5] * k


def uv(x, y):
    return (x + .5 - N / 2) / PX, (N / 2 - y - .5) / PX


def yer(img, ilk=(0.0, 0.0), pay=0.20):
    """İris: çevresinden koyu disk, iki yanında açık göz akı. En iyi (u, v, yarıçap)"""
    L = lab(img)[..., 0]
    en = (-1e9, 0, 0, 0)
    for r in (0.055, 0.07, 0.085, 0.10, 0.12, 0.14):
        k = r * PX; w = int(k * 1.2) + 1
        yy, xx = np.mgrid[-w:w + 1, -w:w + 1]; d = np.hypot(xx, yy)
        ic = (d < k * 0.85).astype(float); ic /= ic.sum()
        M = nd.convolve(L, ic, mode="nearest")
        kx = int(k * 1.45); kk = nd.uniform_filter(L, (max(3, int(k * 0.5)), max(3, int(k * 0.45))), mode="nearest")
        yan = np.minimum(np.roll(kk, kx, 1), np.roll(kk, -kx, 1)) * 0.65 + 0.35 * 0.5 * (np.roll(kk, kx, 1) + np.roll(kk, -kx, 1))
        S = yan - M
        yv, xv = np.mgrid[0:N, 0:N]; U, V = uv(xv, yv)
        D = ((U - ilk[0]) / pay) ** 2 + ((V - ilk[1]) / (pay * 0.8)) ** 2
        S = np.where(D < 1, S - 10 * D, -1e9)
        i = np.unravel_index(np.argmax(S), S.shape)
        if S[i] > en[0] + 1.0:
            en = (float(S[i]), *[float(x) for x in uv(i[1], i[0])], r)
    return en


def bicim(img, z, u0, v0, r, ipd=1.0):
    """Göz açıklığının kenarları: tenden ayrılan (açık ya da koyu) bağlı bölge → [u0,v0 köşe, u1,v1 köşe, üst, alt kavis] ve maske"""
    A = lab(img); yv, xv = np.mgrid[0:N, 0:N]; U, V = uv(xv, yv); U = U - u0; V = V - v0
    en = None
    alt = np.median(A[(np.abs(U) < 0.22) & (V < -r - 0.05) & (V > -r - 0.13)], 0)
    ust = np.median(A[(np.abs(U) < 0.15) & (V > r + 0.035) & (V < r + 0.075)], 0)
    f = np.clip((V + r) / (2 * r), 0, 1)[..., None]
    fark = np.linalg.norm((A - (alt * (1 - f) + ust * f)) * np.array([0.8, 1.0, 1.0]), axis=2)
    fark = nd.gaussian_filter(fark, 1.2)
    for es in (16, 13, 10, 19, 23, 28):
        ic = (np.hypot(U, V) < r * 0.9) | ((np.abs(U) < 0.36) & (V < max(0.13, r * 1.25)) & (V > -max(0.12, r * 1.2)) & (fark > es))
        ic = nd.binary_opening(ic, iterations=2); e, n = nd.label(ic)
        k = e[int(np.clip(N / 2 - v0 * PX, 0, N - 1)), int(np.clip(N / 2 + u0 * PX, 0, N - 1))]
        if k == 0:
            continue
        g = nd.binary_fill_holes(e == k); kal = g.sum(0) / PX; sut = np.nonzero(kal > 0.02)[0]
        if len(sut) < 5:
            continue
        a, b = sut[0], sut[-1]; w = (b - a) / PX
        ys = np.where(g, V, np.nan)
        with np.errstate(all="ignore"):
            import warnings; warnings.simplefilter("ignore"); T, L = np.nanmax(ys, 0), np.nanmin(ys, 0)
        t = (np.arange(a, b + 1) - a) / max(b - a, 1); t_, l_ = T[a:b + 1], L[a:b + 1]; tam = np.isfinite(t_)
        t, t_, l_ = t[tam], t_[tam], l_[tam]
        k2 = lambda q: (4 * q * (1 - q)) ** 0.75
        # bilinmeyen: köşe v'leri ve iki kavis (en küçük kareler; T = kv + hu·k, L = kv − hl·k)
        M = np.concatenate([np.stack([1 - t, t, k2(t), 0 * t], 1), np.stack([1 - t, t, 0 * t, -k2(t)], 1)]); y = np.concatenate([t_, l_])
        p, *_ = np.linalg.lstsq(M, y, rcond=None); art = float(np.sqrt(np.mean((M @ p - y) ** 2)))
        ua, ub = U[0, a], U[0, b]
        ceza = abs(w - 0.44) * 0.05 + (0.05 if w > 0.62 or w < 0.24 else 0) + max(0, abs(ua + ub) - 0.2) * 0.2
        ceza += 0.05 if p[2] < 0.02 or p[3] < 0.005 or p[2] + p[3] > 0.42 else 0
        if en is None or art + ceza < en[0]:
            en = (art + ceza, [float(u0 + ua), float(v0 + p[0]), float(u0 + ub), float(v0 + p[1]), float(p[2]), float(p[3])], es)
    return en


def bul_bir(a):
    ad, r = a
    try:
        m = yukle(ad); tex = doku(m); ipd = float(r["ipd"]); o = []
        for g in r["goz3"]:
            img, z = karo(m, tex, g, ipd)
            s, u, v, rr = yer(img); b = bicim(img, z, u, v, rr)
            o.append(dict(m3=[float(x) for x in g], b=[round(x, 4) for x in b[1]] if b else None, hata=round(b[0], 4) if b else 9, puan=round(s, 1)))
        return ad, dict(ipd=ipd, goz=o), ""
    except Exception:
        return ad, None, traceback.format_exc()[-300:]


KW, KH, PAY = 16, 10, 0.08      # kapak rengi karosu (göz başına) ve karonun açıklığı aşan payı (ipd); goz_kirpma.gd ile aynı


def karo_yer(b):
    """kapak karosunun (u, v) dikdörtgeni: goz_kirpma.gd'deki gölgelendirici aynı kuralla okur"""
    return b[0] - PAY, min(b[1], b[3]) - b[5] - PAY, b[2] + PAY, max(b[1], b[3]) + b[4] + PAY


def kapak(img, z, b, zt=(0, 1), esik=11):
    """Kapalı kapağın rengi: göz açıklığı (ve kirpik payı) çevresindeki tenden içeri doldurulur (Laplace). Önünde duran çerçeve,
    saç, şapka (derinliği farklı) ve kirpik gibi koyu noktalar ten sayılmaz. Dönüş: (KH, KW, 3) renk, derinlik aralığı"""
    yv, xv = np.mgrid[0:N, 0:N]; U, V = uv(xv, yv)
    t = (U - b[0]) / (b[2] - b[0]); tk = np.clip(t, 0, 1); _, T, L = egri(b, tk)
    ic = (t > 0) & (t < 1) & (V < T) & (V > L)
    zi = z[ic & (t > zt[0]) & (t < zt[1])]; zi = zi[np.isfinite(zi)]
    # gözün kendi yüzeyi: aralığın ARKA kümesi (çerçeve öndedir)
    sir = np.sort(zi); bos = np.nonzero(np.diff(sir) > 0.05)[0]
    if len(bos):                                     # derinlikte kopukluk: en kalabalık küme
        kume = np.split(sir, bos + 1); zi = max(kume, key=len)
    lo, hi = float(np.percentile(zi, 1)), float(np.percentile(zi, 99))
    dis = nd.distance_transform_edt(~ic) / PX
    A = lab(img); kom = (dis > 0.05) & (dis < 0.16) & (z > lo - 0.12) & (z < hi + 0.06)
    if kom.sum() < 200:
        return None
    orL = np.median(A[kom][:, 0]); oC = np.median(img[kom], 0)
    ten = kom & (A[..., 0] > orL - esik) & (np.linalg.norm(A[..., 1:] - np.median(A[kom][:, 1:], 0), axis=-1) < esik + 3)
    # bilinenden bilinmeyene: ağırlıklı çok ölçekli yumuşatma (itme-çekme)
    W = ten.astype(float); C = img * W[..., None]; son = np.zeros_like(img); say = np.zeros((N, N))
    for sg in (3, 6, 12, 24, 48):
        w = nd.gaussian_filter(W, sg); c = np.stack([nd.gaussian_filter(C[..., k], sg) for k in range(3)], -1)
        g = np.clip(w / 0.08, 0, 1); al = (1 - say) * g
        son += al[..., None] * c / np.maximum(w, 1e-6)[..., None]; say += al
    son = son / np.maximum(say, 1e-6)[..., None]
    x0, y0, x1, y1 = karo_yer(b)
    uu = x0 + (np.arange(KW) + 0.5) / KW * (x1 - x0); vv = y1 - (np.arange(KH) + 0.5) / KH * (y1 - y0)
    px = np.meshgrid(N / 2 + uu * PX - 0.5, N / 2 - vv * PX - 0.5)
    k = np.stack([nd.map_coordinates(son[..., q], [px[1], px[0]], order=1, mode="nearest") for q in range(3)], -1)
    return np.clip(k, 0, 255), (lo, hi)


def yum(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def kapat(img, z, b, kp, zr, g):
    """goz_kirpma.gd gölgelendiricisinin eşi (önizleme): g = 0 açık … 1 kapalı"""
    yv, xv = np.mgrid[0:N, 0:N]; U, V = uv(xv, yv); t = (U - b[0]) / (b[2] - b[0]); tk = np.clip(t, 0, 1)
    k = (4 * tk * (1 - tk)) ** (b[6] if len(b) > 6 else 0.75); kv = b[1] * (1 - tk) + b[3] * tk; T = kv + b[4] * k + 0.02; L = kv - b[5] * k - 0.015
    dz = (z > zr[0] - 0.09) & (z < zr[1] + 0.05)
    ic = yum(-0.05, -0.005, t) * (1 - yum(1.005, 1.05, t)) * (1 - yum(T - 0.012, T + 0.012, V)) * yum(L - 0.012, L + 0.012, V) * dz
    bul = L + 0.22 * (T - L); us = T + (bul - T) * g; al = L + (bul - L) * g
    ort = np.maximum(yum(us - 0.006, us + 0.006, V), 1 - yum(al - 0.006, al + 0.006, V))
    x0, y0, x1, y1 = karo_yer(b); q = np.clip((U - x0) / (x1 - x0) * KW - 0.5, 0, KW - 1); r = np.clip((y1 - V) / (y1 - y0) * KH - 0.5, 0, KH - 1)
    c = np.stack([nd.map_coordinates(kp[..., i], [r, q], order=1, mode="nearest") for i in range(3)], -1)
    s = np.clip((V - us) / np.maximum(T - us, 0.02), 0, 1.0)
    golge = (0.86 + 0.18 * yum(0.0, 0.45, s)) * (1 - 0.12 * yum(0.62, 1.0, s)); golge = np.where(V < us, 0.93, golge)
    kal = 0.016 + 0.010 * np.abs(tk - 0.5) * 2
    kir = (1 - yum(kal * 0.45, kal, np.abs(V - us))) * yum(0.0, 0.06, t) * (1 - yum(0.94, 1.0, t)) * min(1.0, g * 3) * 0.85
    c = c * golge[..., None]; c = c * (1 - kir[..., None]) + np.array([26, 18, 14]) * kir[..., None]
    a = (ic * np.maximum(ort, kir) * (g > 0))[..., None]
    return img * (1 - a) + c * a


def yaz_bir(a):
    ad, r = a
    try:
        m = yukle(ad); tex = doku(m); ipd = float(r["ipd"]); H = kemik(m, "Head"); o = []; ims = []
        for g in r["goz"]:
            img, z = karo(m, tex, g["m3"], ipd); k = kapak(img, z, g["b"], g.get("zt", (0, 1)), g.get("esik", 11))
            if k is None:
                return ad, None, None, "ten yok"
            o.append(dict(e=[round(float(x), 5) for x in (np.array(g["m3"]) - H)], b=g["b"], z=[round(x, 3) for x in k[1]], k=k[0]))
            ims.append([img] + [kapat(img, z, g["b"], k[0], k[1], q) for q in (0.5, 1.0)])
        return ad, o, ims, ""
    except Exception:
        return ad, None, None, traceback.format_exc()[-400:]


def sayfa(on, R):
    """bakma sayfası: her kişi açık | yarı | kapalı, iki göz"""
    from PIL import Image, ImageDraw
    S = 24
    for s in range(0, len(R), S):
        im = Image.new("RGB", (2 * 800, 12 * 98)); d = ImageDraw.Draw(im)
        for i, (ad, _, ims, _) in enumerate(R[s:s + S]):
            x0, y0 = (i % 2) * 800, (i // 2) * 98
            for q in range(3):
                for e in range(2):
                    u = int(KAY.get(ad, (0, 0, 0))[e] * PX); v = int(KAY.get(ad, (0, 0, 0))[2] * PX)
                    t = ims[e][q][N // 2 - 65 - v:N // 2 + 65 - v, N // 2 - 100 + u:N // 2 + 100 + u]
                    if t.shape[:2] == (130, 200):
                        im.paste(Image.fromarray(np.clip(t, 0, 255).astype(np.uint8)).resize((132, 86), 3), (x0 + q * 264 + e * 132, y0 + 11))
            d.text((x0 + 2, y0), ad, fill=(255, 255, 0))
        im.save("%s_%d.jpg" % (on, s // S), quality=90)


KAY = {"gurani": (-.2, .2, 0), "buro_riza": (-.2, .2, .2), "imparator": (-.2, 0, 0)}      # yalnız bakma sayfasında kaydırma


if __name__ == "__main__":
    kom, ads = sys.argv[1], sys.argv[3:]
    D = json.load(open(GOZ, encoding="utf8")) if os.path.exists(GOZ) else {}
    if kom == "bul":
        olc = json.load(open(os.path.join(B, "olcu.json"), encoding="utf8"))
        ads = ads or [a for a in sorted(olc) if olc[a].get("goz3")]
        with Pool(6) as p:
            for ad, o, h in p.map(bul_bir, [(a, olc[a]) for a in ads if not D.get(a, {}).get("elle")], chunksize=1):
                if o: D[ad] = o
                else: print("HATA", ad, h)
        json.dump(D, open(GOZ, "w", encoding="utf8"), ensure_ascii=False, indent=0)
    if kom == "yaz":
        L = [a for a in sorted(D) if not D[a].get("yok") and (not ads or a in ads)]
        with Pool(6) as p: R = p.map(yaz_bir, [(a, D[a]) for a in L], chunksize=1)
        for r in R:
            if r[1] is None: print("HATA", r[0], r[3])
        R = [r for r in R if r[1]]; sayfa(sys.argv[2], R)
        if R:      # ad verilirse veri dosyasında yalnız o satırlar yenilenir
            sat = []
            for ad, o, _, _ in R:
                k = np.concatenate([o[0]["k"], o[1]["k"]], 1).round().astype(np.uint8).tobytes()
                g = ",".join("[%s,%s,%s]" % tuple(json.dumps(x[q], separators=(",", ":")) for q in ("e", "b", "z")) for x in o)
                sat.append('\t"%s": [%s,%s,"%s"],' % (ad, D[ad]["ipd"], g, base64.b64encode(k).decode()))
            y = os.path.join(KOK, "scripts/npc/goz_kapak_veri.gd")
            if ads:
                ek = {x.split('"')[1]: x for x in sat}; es = open(y, encoding="utf8").read().split("const M := {\n")[1].split("\n}")[0].splitlines()
                es = {x.split('"')[1]: x for x in es}; es.update(ek); sat = [es[k] for k in sorted(es)]
            open(y, "w", encoding="utf8", newline="\r\n").write("""extends RefCounted
## GÖZ KAPAĞI ölçüleri. ELLE DEĞİŞTİRME: tools/yuz/goz_kapak.py yaz (kaynak tools/yuz/goz.json). Kişi: [iki göz arası, sol göz, sağ göz,
## kapak renkleri (göz başına %d×%d RGB, yan yana, base64)]; göz: [yeri (Head kemiğine göre, model birimi), biçimi (köşe u0 v0 u1 v1,
## üst ve alt kavis; birim iki göz arası), derinlik aralığı]
const M := {
""" % (KW, KH) + "\n".join(sat) + "\n}\n")
            print("yazildi", len(sat), os.path.getsize(y))
