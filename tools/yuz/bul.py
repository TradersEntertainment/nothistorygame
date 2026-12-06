"""Yüz nirengisi bulma: önden dokulu çizim + geometri. Dönüş: sözlük (3B noktalar, model ağ uzayında)."""
import numpy as np
from ortak import yukle, doku, agirlik, cizdoku, ON, kaynat

BOY = 512


def _hsv(c):
    c = c.astype(float) / 255.0
    mx = c.max(-1); mn = c.min(-1)
    s = np.where(mx > 1e-6, (mx - mn) / np.maximum(mx, 1e-6), 0)
    return mx, s


def on_cizim(m, tex=None, boy=BOY):
    tex = tex or doku(m)
    wh = agirlik(m, "Head")
    sel = wh >= 0.3
    tri_m = sel[m["I"]].any(1)
    tri = np.nonzero(tri_m)[0]
    P = m["P"]
    ph = P[sel]
    Q = ph @ ON.T
    cx = (Q[:, 0].min() + Q[:, 0].max()) / 2
    cy = (Q[:, 1].min() + Q[:, 1].max()) / 2
    ol = max(Q[:, 0].max() - Q[:, 0].min(), Q[:, 1].max() - Q[:, 1].min()) * 0.55
    img, tid, bar = cizdoku(P, m["I"][tri], m["UV"], tex, ON, (cx, cy), ol, boy=boy, isik=False)
    tid = np.where(tid >= 0, tri[np.maximum(tid, 0)], -1)
    return dict(img=img, tid=tid, bar=bar, cx=cx, cy=cy, ol=ol, boy=boy, tex=tex)


def piksel(c, p3):
    q = np.asarray(p3) @ ON.T
    return np.array([(q[..., 0] - c["cx"]) / c["ol"] * c["boy"] / 2 + c["boy"] / 2,
                     c["boy"] / 2 - (q[..., 1] - c["cy"]) / c["ol"] * c["boy"] / 2]).T


def geri(m, c, px, py):
    """Piksel → yüzey noktası (3B) ya da None."""
    px = int(round(px)); py = int(round(py))
    if not (0 <= px < c["boy"] and 0 <= py < c["boy"]):
        return None
    t = c["tid"][py, px]
    if t < 0:
        return None
    b = c["bar"][py, px]
    I = m["I"][t]
    return b[0] * m["P"][I[0]] + b[1] * m["P"][I[1]] + b[2] * m["P"][I[2]]


def ekran(c, x, y):
    """ekran koordinatı (model uzayı ON x,y) → piksel"""
    return ((x - c["cx"]) / c["ol"] * c["boy"] / 2 + c["boy"] / 2, c["boy"] / 2 - (y - c["cy"]) / c["ol"] * c["boy"] / 2)


def bul(m, c=None):
    c = c or on_cizim(m)
    P = m["P"]
    wh = agirlik(m, "Head")
    hb = m["bag"][m["adlar"].index("Head")][:3, 3]
    sel = wh >= 0.5
    ph = P[sel]
    top = ph[:, 1].max()
    zc = hb[2]
    # Burun ucu: baş bandında, orta hatta yakın, en öne çıkan (+X); şapka siperi/miğfer burunluğu ten renginde değilse atlanır
    img = c["img"]
    bandy = (ph[:, 1] > hb[1] + 0.05 * (top - hb[1])) & (ph[:, 1] < hb[1] + 0.75 * (top - hb[1])) & (np.abs(ph[:, 2] - zc) < 0.03)
    aday = ph[bandy]
    sira = np.argsort(-aday[:, 0])
    burun = None
    for k in sira[:60]:
        p = aday[k]
        px, py = piksel(c, p)
        r = img[int(np.clip(py, 0, c["boy"] - 1)), int(np.clip(px, 0, c["boy"] - 1))].astype(float)
        if r[0] > r[2] + 15 and r[0] > 90:      # ten: kırmızı > mavi
            # siper/şapka değil: burnun 0,02 altı da ten ve önde (burun altı geri çekilir, ağız orada)
            alt = img[int(np.clip(py + 0.025 * c["boy"] / 2 / c["ol"], 0, c["boy"] - 1)), int(np.clip(px, 0, c["boy"] - 1))].astype(float)
            # çıkıntı: aynı yükseklikte yana 0,025 açıkta baş en az 0,006 geride (siper/kenar yatayda yayılır)
            yan = ph[(np.abs(ph[:, 1] - p[1]) < 0.006) & (np.abs(np.abs(ph[:, 2] - p[2]) - 0.025) < 0.006)]
            cik = len(yan) == 0 or yan[:, 0].max() < p[0] - 0.006
            if alt[0] > alt[2] + 10 and cik:
                burun = p
                break
    if burun is None:
        burun = aday[sira[0]] if len(aday) else hb + np.array([0.08, 0.05, 0])
    return dict(burun=burun, hb=hb, top=top, zc=zc)


def _yatay_genis(c, py):
    """piksel satırında baş siluetinin yarı genişliği ve ortası"""
    row = c["tid"][int(py)] >= 0
    xs = np.nonzero(row)[0]
    if len(xs) == 0:
        return 50.0, c["boy"] / 2
    return (xs.max() - xs.min()) / 2.0, (xs.max() + xs.min()) / 2.0


def _ten_genis(c, nx, ny):
    img = c["img"].astype(int)
    row = img[int(ny)]
    dolu = c["tid"][int(ny)] >= 0
    ten = (row[:, 0] > row[:, 2] + 12) & dolu
    sinir = []
    for yon in (-1, 1):
        x = int(nx); kac = 0; son = x
        while 0 < x < c["boy"] - 1 and kac < 6:
            x += yon
            if ten[x]:
                kac = 0; son = x
            else:
                kac += 1
        sinir.append(abs(son - nx))
    return float(max(min(sinir), 20.0))


def nirengi(m, c=None):
    """2B nirengi (piksel) + 3B geri izdüşüm. u: yüz birimi (burun hizasında baş yarı genişliği, piksel)."""
    c = c or on_cizim(m)
    r = bul(m, c)
    img = c["img"].astype(float) / 255.0
    V = img.max(-1); S = np.where(V > 1e-3, (V - img.min(-1)) / np.maximum(V, 1e-3), 0)
    dolu = c["tid"] >= 0
    nx, ny = piksel(c, r["burun"])
    u = _ten_genis(c, nx, ny)
    # derinlik ve yerel çukurluk (göz yuvası, dudak arası)
    t = c["tid"]; ok = t >= 0; I = m["I"][np.maximum(t, 0)]; bb = c["bar"]
    X = m["P"][I[..., 0], 0] * bb[..., 0] + m["P"][I[..., 1], 0] * bb[..., 1] + m["P"][I[..., 2], 0] * bb[..., 2]
    lo = np.percentile(X[ok], 30)
    X = np.where(ok, X, lo)
    from scipy.ndimage import gaussian_filter
    cuk = np.clip((gaussian_filter(X, u * 0.08) - X) / (c["ol"] * 0.01), 0, 3)
    c["cuk"] = cuk
    B = c["boy"]
    def kes(x0, x1, y0, y1):
        x0, x1, y0, y1 = [int(np.clip(v, 0, B - 1)) for v in (x0, x1, y0, y1)]
        return x0, x1, y0, y1
    # Gözler: ak (parlak, doygunluğu düşük) ve bebek (koyu) birlikte; her yarıda ayrı
    goz = []
    for yan in (-1, 1):
        ex = nx + yan * 0.42 * u
        x0, x1, y0, y1 = kes(ex - 0.2 * u, ex + 0.2 * u, ny - 0.62 * u, ny - 0.26 * u)
        v = V[y0:y1, x0:x1]; s = S[y0:y1, x0:x1]; d = dolu[y0:y1, x0:x1]
        vs = np.median(v[d]) if d.any() else 0.5
        ss = np.median(s[d]) if d.any() else 0.3
        ak = (v > vs * 1.06) & (s < ss * 0.75) & d
        koyu = np.clip((vs * 0.75 - v) / (vs * 0.5), 0, 1) * d
        from scipy.ndimage import uniform_filter
        k = max(3, int(u * 0.1))
        cu = cuk[y0:y1, x0:x1]
        sk = uniform_filter(koyu, k) * (0.3 + uniform_filter(cu, k)) * (0.5 + uniform_filter(ak.astype(float), k))
        # orta hatta ve pencere kenarına yakın olanı bastır
        xx = np.arange(x1 - x0)[None, :] + x0
        sk *= np.clip(np.abs(xx - nx) / (0.15 * u), 0, 1)
        if sk.max() > 0.02:
            yy, xx = np.unravel_index(np.argmax(sk), sk.shape)
            # ağırlıklı merkez (en iyi noktanın çevresi)
            w = sk * (sk > 0.4 * sk.max())
            ys, xs = np.nonzero(w)
            lab = (np.abs(ys - yy) < k * 2) & (np.abs(xs - xx) < k * 3)
            gy = (ys[lab] * w[ys[lab], xs[lab]]).sum() / w[ys[lab], xs[lab]].sum()
            gx = (xs[lab] * w[ys[lab], xs[lab]]).sum() / w[ys[lab], xs[lab]].sum()
            goz.append([x0 + gx, y0 + gy, float(sk.max())])
        else:
            goz.append([nx + yan * 0.42 * u, ny - 0.45 * u, 0.0])
    goz = np.array(goz)
    # simetri: iki göz yüksekliği yakın olmalı; değilse güvenli olan esas
    gy = goz[:, 1].mean()
    ipd = abs(goz[1, 0] - goz[0, 0])
    oto_guven = bool(goz[:, 2].min() > 0.02 and abs(goz[0, 1] - goz[1, 1]) < 0.12 * u and 0.45 * u < ipd < 1.3 * u)
    if not oto_guven:
        gy = ny - 0.45 * u
        ipd = 0.84 * u
        goz = np.array([[nx - ipd / 2, gy, 0], [nx + ipd / 2, gy, 0]])
    # Kaşlar: gözün üstünde en koyu satır (göz genişliğinde)
    kas = []
    for g in goz:
        x0, x1, y0, y1 = kes(g[0] - 0.2 * u, g[0] + 0.2 * u, g[1] - 0.38 * u, g[1] - 0.1 * u)
        prof = V[y0:y1, x0:x1].mean(1)
        kas.append([g[0], y0 + float(np.argmin(prof)) if len(prof) else g[1] - 0.3 * u])
    kas = np.array(kas)
    # Ağız: burnun altında orta sütun; diş (parlak) bandı varsa ortası, yoksa en koyu satır
    x0, x1, y0, y1 = kes(nx - 0.2 * u, nx + 0.2 * u, ny + 0.15 * u, ny + 0.7 * u)
    vv = V[y0:y1, x0:x1]; ss = S[y0:y1, x0:x1]; cu = cuk[y0:y1, x0:x1]
    vs = np.median(V[int(ny - 0.3 * u):int(ny), int(nx - 0.4 * u):int(nx + 0.4 * u)])
    dis = ((vv > vs * 1.05) & (ss < 0.3)).mean(1)
    kara = np.clip((vs - vv) / max(vs, 0.1), 0, 1).mean(1)
    cm = cu.mean(1)
    yy = np.arange(y1 - y0) + y0
    onc = np.exp(-((yy - (ny + 0.29 * u)) / (0.13 * u)) ** 2)
    skor = (kara + 0.15) * (0.4 + cm) * onc
    # dudak: kırmızılık (R-G)/V ten ortancasından belirgin yüksek satırlar
    rr = img[y0:y1, x0:x1]
    kir = ((rr[..., 0] - rr[..., 1]) / np.maximum(rr.max(-1), 0.05))
    ten = img[int(ny - 0.3 * u):int(ny), int(nx - 0.4 * u):int(nx + 0.4 * u)]
    kten = np.median((ten[..., 0] - ten[..., 1]) / np.maximum(ten.max(-1), 0.05))
    dud = (kir > kten + 0.07).mean(1)
    dis_var = bool(dis.max() > 0.35)
    if dis_var:
        ys = np.nonzero(dis > 0.35)[0]
        parca = np.split(ys, np.nonzero(np.diff(ys) > 1)[0] + 1)
        en = max(parca, key=len)
        ay = y0 + (en.min() + en.max()) / 2.0
    elif dud.max() > 0.4:
        ys = np.nonzero(dud > 0.4)[0]
        parca = np.split(ys, np.nonzero(np.diff(ys) > 2)[0] + 1)
        en = min(parca, key=lambda p: abs(y0 + (p.min() + p.max()) / 2 - (ny + 0.29 * u)))   # öngörüye en yakın dudak bandı
        a, b = en.min(), en.max() + 1
        ay = y0 + a + float(np.argmax(skor[a:b] if b > a else [0]))
    else:
        ay = y0 + float(np.argmax(skor))
    # ağız genişliği: ağız satırında dudak (kırmızı ya da koyu) bandının ortadan sürekli uzanımı; göz arasının 0,3–0,5'i
    yar = 0.4 * ipd
    try:
        sat = img[int(ay)]
        kir_s = (sat[:, 0] - sat[:, 1]) / np.maximum(sat.max(-1), 0.05)
        dud_s = (kir_s > kten + 0.05) | (sat.max(-1) < vs * 0.6)
        uz = []
        for yon in (-1, 1):
            x = int(nx); kac = 0; son = x
            while 0 < x < B - 1 and abs(x - nx) < 0.6 * ipd and kac < 3:
                x += yon
                if dud_s[x]:
                    kac = 0; son = x
                else:
                    kac += 1
            uz.append(abs(son - nx))
        yar = float(np.clip(np.mean(uz), 0.3 * ipd, 0.5 * ipd))
    except Exception:
        pass
    sonuc = dict(u=u, burun2=[nx, ny], goz2=goz[:, :2].tolist(), kas2=kas.tolist(), agiz2=[[nx - yar, ay], [nx, ay], [nx + yar, ay]],
                 oto_guven=oto_guven, dis=dis_var)
    return sonuc, c, r
