"""F3 lağım: tekil yüzler atlası (1024²). Hücreler (UV; v aşağı iner):
 odun kesit diski merkez (0,375;0,375) r 0,112 · ekmek kabuğu (0..0,25;0..0,25) · ekmek içi (0,25..0,5;0..0,25) · peynir (0,5..0,75;0..0,25)
 barut (0,75..1;0..0,25) · zeytin/koyu cila (0..0,25;0,25..0,5) · balmumu (0,5..0,75;0,25..0,5) · deri (0,75..1;0,25..0,5)
 kâğıt/harita (0,5..1;0,5..1) · yazılı kâğıt (0..0,5;0,5..1)"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import doku as d
N = d.N; ss, kar, hx, gur, bul, nor = d.ss, d.kar, d.hx, d.gur, d.bul, d.nor
HUC = {"ekmek": (0, 0), "ekmek_ic": (1, 0), "peynir": (2, 0), "barut": (3, 0), "zeytin": (0, 1), "kesit": (1, 1), "mum": (2, 1), "deri": (3, 1)}


def ciz(o):
    a = np.zeros((N, N, 3), np.float32)+hx("8a6b4b"); H = np.zeros((N, N), np.float32); P = np.full((N, N), 0.85, np.float32); y, x = np.mgrid[0:N, 0:N].astype(np.float32)/N; px = 1.0/N; Q = N//4
    s = lambda k: (slice(HUC[k][1]*Q, (HUC[k][1]+1)*Q), slice(HUC[k][0]*Q, (HUC[k][0]+1)*Q))
    # odun kesiti: halka, öz ışını, radyal çatlak, balta izi
    dx, dy = (x-0.375)/0.112, (y-0.375)/0.112; b1, b2 = gur(201, 2, 12, 1.2)*0.05, gur(202, 2, 12, 1.2)*0.05; r = np.hypot(dx+b1+0.12, dy+b2-0.08); ac = np.arctan2(dy-0.08, dx+0.12); hal = np.interp(r.ravel()*22, np.arange(64), np.random.default_rng(3).random(64)).reshape(N, N); yivi = 0.5+0.5*np.sin(r*46+3*hal)
    k = kar(yivi*0.55, np.broadcast_to(hx("a4835c"), a.shape), hx("6d4d31")); k = kar(ss(0.62, 0.72, r)*0.5, k, hx("b79a72")); isin = ss(0.6, 1.6, nor(np.interp(((ac/np.pi*0.5+0.5)*400).ravel(), np.arange(401), np.random.default_rng(4).normal(size=401)).reshape(N, N))); k = kar(isin*0.22, k, hx("c0a177"))
    cat = np.zeros_like(x); rr = np.random.default_rng(5)
    for i in range(9): t = rr.uniform(-np.pi, np.pi); L0, L1 = rr.uniform(0, 0.25), rr.uniform(0.55, 1.15); e = np.abs(np.arctan2(np.sin(ac-t-0.05*np.sin(r*9+i)), np.cos(ac-t-0.05*np.sin(r*9+i)))); cat = np.maximum(cat, ss(0.030, 0.006, e*r)*ss(L0, L0+0.1, r)*ss(L1, L1-0.15, r))
    bal = np.sin((dx*0.8+dy*0.6)*7+gur(203, 1, 6, 1.)*0.8); k = k*(1+0.06*bal[..., None]); k = kar(cat*0.9, k, hx("1f140c")); k = kar(ss(0.3, 2.0, gur(204, 20, 200, 0.6))*0.3, k, hx("5a4230")); h = yivi*0.00035-cat*0.004+bal*0.0007
    q = s("kesit"); a[q] = k[q]; H[q] = h[q]; P[q] = 0.86
    # ekmek kabuğu: ortası kızarmış, unlu, bıçakla çizilmiş; hücre UV'si üstten bakış
    q = s("ekmek"); u, v = (x[q]*4-0.5)*2, (y[q]*4-0.5)*2; g1, g2, g3 = gur(211, 3, 20, 1.1)[q], gur(212, 20, 200, 0.8)[q], gur(213, 100, 500, 0.3)[q]; c = np.zeros(u.shape+(3,), np.float32)+hx("a9733c"); c = kar(ss(-0.4, 1.4, g1)*0.6, c, hx("7e4a22")); c = kar(ss(0.55, 1.0, np.hypot(u, v))*0.55, c, hx("6c3f1e")); yar = np.zeros_like(u)
    for t0 in (-0.45, 0.0, 0.42): e = np.abs(v*0.94+u*0.34-t0+0.05*g1); yar = np.maximum(yar, ss(0.14, 0.03, e)*ss(0.92, 0.7, np.hypot(u, v)))
    c = kar(yar*0.85, c, hx("d9bd8d")); un = ss(0.0, 1.6, g2+0.5*g3)*0.55*(1-0.4*yar); c = kar(un, c, hx("e2d3b6")); a[q] = c; H[q] = g1*0.0016+g2*0.0008-yar*0.004+0.002*np.exp(-((yar-0.4)/0.2)**2); P[q] = 0.82
    q = s("ekmek_ic"); f1, f2, no = d.vor(214, 90); f1 = f1[q]*90; no = no[q]; c = np.zeros(f1.shape+(3,), np.float32)+hx("c9ab7c"); goz = ss(0.45, 0.10, f1-0.35*np.random.default_rng(6).random(8100)[no]); c = kar(goz*0.7, c, hx("80603a")); c = kar(ss(0, 1.8, gur(215, 5, 60, 1.)[q])*0.4, c, hx("b08c5a")); a[q] = c; H[q] = -goz*0.0032+gur(216, 20, 200, 0.8)[q]*0.0005; P[q] = 0.93
    q = s("peynir"); g1 = gur(217, 2, 30, 1.1)[q]; f1, f2, no = d.vor(218, 60); go = ss(0.22, 0.06, f1[q]*60)*(np.random.default_rng(7).random(3600)[no[q]] > 0.7); c = np.zeros(g1.shape+(3,), np.float32)+hx("d6cbb0"); c = kar(ss(-0.2, 1.8, g1)*0.4, c, hx("bfae88")); c = kar(go*0.6, c, hx("93835f")); a[q] = c; H[q] = g1*0.0007-go*0.0022+gur(219, 60, 300, 0.5)[q]*0.0002; P[q] = 0.62
    q = s("barut"); f1, f2, no = d.vor(220, 200); f = f1[q]*200; t = np.random.default_rng(8).random(40000)[no[q]]; c = (hx("1d1b1a")[None, None]*(0.6+0.9*t[..., None])); c = kar(ss(0.9, 0.98, t)*0.5, c, hx("5a5550")); a[q] = c*ss(0.75, 0.2, f)[..., None]+0.02; H[q] = np.sqrt(np.clip(1-(f/0.7)**2, 0, 1))*0.002; P[q] = 0.7
    q = s("zeytin"); g1 = gur(221, 4, 40, 1.)[q]; c = np.zeros(g1.shape+(3,), np.float32)+hx("3a3424"); c = kar(ss(-0.5, 1.5, g1), c, hx("241a1c")); c = kar(ss(0.6, 2., gur(222, 6, 60, 1.)[q])*0.5, c, hx("59552f")); a[q] = c; H[q] = g1*0.0004; P[q] = 0.32
    q = s("mum"); g1 = gur(223, 2, 14, 1.1, ax=2.0, ay=0.5)[q]; c = np.zeros(g1.shape+(3,), np.float32)+hx("d8c69a"); c = kar(ss(0, 1.8, g1)*0.4, c, hx("b79a63")); a[q] = c; H[q] = g1*0.0018; P[q] = 0.45
    q = s("deri"); f1, f2, no = d.vor(224, 150); kn = ss(0, 0.0022, (f2-f1)[q]); g1 = gur(225, 2, 30, 1.)[q]; c = np.zeros(g1.shape+(3,), np.float32)+hx("5a3f2a"); c = kar(ss(-0.3, 1.7, g1)*0.6, c, hx("3b281b")); c = kar(ss(0.5, 2., gur(226, 5, 80, 0.9)[q])*0.4, c, hx("86684a")); c = c*(0.75+0.25*kn[..., None]); a[q] = c; H[q] = kn*0.0009+g1*0.0010; P[q] = 0.62
    # kâğıtlar
    for (ox, tohum, ciz_) in ((N//2, 230, harita), (0, 240, yazi)):
        q = (slice(N//2, N), slice(ox, ox+N//2)); M = N//2; c = np.zeros((M, M, 3), np.float32)+hx("c8ae7e"); g1, g2 = gur(tohum, 1, 9, 1.1)[:M, :M], gur(tohum+1, 6, 90, 0.9)[:M, :M]; c = kar(ss(-0.3, 1.7, g1)*0.5, c, hx("a98a58")); c = kar(ss(0.2, 2., g2)*0.35, c, hx("e0cda2")); yy, xx = np.mgrid[0:M, 0:M]/M; ke = np.minimum(np.minimum(xx, 1-xx), np.minimum(yy, 1-yy))+0.012*g2; c = kar(ss(0.09, 0.0, ke)*0.65, c, hx("7a5930"))
        for cx, cy, rr_ in ((0.78, 0.22, 0.10), (0.2, 0.7, 0.13)): e = np.hypot(xx-cx, yy-cy)+0.01*g1; c = kar(np.exp(-((e-rr_)/0.010)**2)*0.35+ss(rr_, rr_-0.02, e)*0.12, c, hx("6b4a26"))
        ink = np.asarray(ciz_(M*3).resize((M, M), Image.LANCZOS), np.float32)/255; koyu = 1-ink[..., 0]; kiz = ink[..., 1]; c = kar(np.clip(koyu*(0.80+0.12*g2), 0, 0.92), c, hx("2e2016")); c = kar(np.clip(kiz*(0.8+0.12*g2), 0, 0.9), c, hx("8c2f1c")); kv = np.zeros((M, M)); 
        for t in (0.335, 0.668): kv += np.exp(-((xx-t)/0.004)**2)-0.6*np.exp(-((xx-t-0.012)/0.008)**2)
        kv += np.exp(-((yy-0.5)/0.004)**2); c = c*(1-0.20*np.clip(kv, 0, 1)[..., None]); a[q] = c; H[q] = kv*0.0010+g1*0.0012+g2*0.0003; P[q] = 0.86
    n = d.egim(H, "atlas", 1.0); k1 = d.kuytu(H, "atlas", ((0.003, 0.0016), (0.010, 0.004))); z = lambda v: np.clip(v*255+0.5, 0, 255).astype(np.uint8)
    Image.fromarray(z(np.clip(a, 0, 1))).save(f"{o}/atlas_renk.png"); Image.fromarray(np.dstack([z(n[..., 0]*.5+.5), z(n[..., 1]*.5+.5), z(P), z(k1)]), "RGBA").save(f"{o}/atlas_nrk.png"); print("atlas tamam")


def _el(r, p, q, n=14, t=0.004):
    """el titremesi olan çizgi"""
    s = np.linspace(0, 1, n)[:, None]; w = np.cumsum(r.normal(0, 1, (n, 2)), 0); w -= s*w[-1]; return np.array(p)*(1-s)+np.array(q)*s+w*t*0.35


def harita(M):
    """lağım haritası: iki kat sur, burçlar, hendek taraması, kırmızı lağım kolları, ölçü çubuğu, pusula"""
    im = Image.new("RGB", (M, M), (255, 0, 0)); D = ImageDraw.Draw(im); r = np.random.default_rng(31); K, R = (20, 0, 0), (255, 255, 0); c = lambda p, w=5, renk=K: D.line([tuple(q) for q in np.array(p)*M], fill=renk, width=w, joint="curve")
    sur = [(0.10, 0.30), (0.30, 0.25), (0.52, 0.28), (0.74, 0.24), (0.92, 0.29)]
    for off, w in ((0.0, 9), (0.075, 6), (0.13, 3)):
        for p, q in zip(sur[:-1], sur[1:]): c(_el(r, (p[0], p[1]+off), (q[0], q[1]+off)), w)
    for i, (x, y) in enumerate(sur): b = 0.026; c([(x-b, y-b), (x+b, y-b), (x+b, y+b), (x-b, y+b), (x-b, y-b)], 7); c([(x-b, y), (x+b, y)], 3)
    for t in np.linspace(0.11, 0.91, 70): y = np.interp(t, [p[0] for p in sur], [p[1] for p in sur])+0.145; c(_el(r, (t, y), (t-0.012, y+0.028+0.01*r.random()), 4), 2)
    for yol in ([(0.30, 0.92), (0.33, 0.74), (0.31, 0.58), (0.36, 0.42), (0.37, 0.30)], [(0.62, 0.94), (0.60, 0.76), (0.64, 0.60), (0.61, 0.47)], [(0.33, 0.74), (0.46, 0.66), (0.52, 0.55)]):
        for p, q in zip(yol[:-1], yol[1:]):
            c(_el(r, p, q), 9, R); s = np.array(q)-np.array(p); L = np.hypot(*s); nn = np.array([-s[1], s[0]])/L
            for k in np.arange(0.02, L, 0.028): m = np.array(p)+s*k/L; c([m-nn*0.011, m+nn*0.011], 4)
    for x, y in ((0.30, 0.92), (0.62, 0.94)): D.ellipse([M*(x-0.022), M*(y-0.022), M*(x+0.022), M*(y+0.022)], outline=K, width=7)
    c([(0.37, 0.27), (0.37, 0.33)], 12, R); c([(0.34, 0.30), (0.40, 0.30)], 12, R); D.ellipse([M*0.80, M*0.60, M*0.93, M*0.73], outline=K, width=4)
    for k in range(8): t = k*np.pi/4; l = 0.075 if k % 2 == 0 else 0.045; c([(0.865, 0.665), (0.865+l*np.cos(t), 0.665+l*np.sin(t))], 5 if k % 2 == 0 else 3)
    c([(0.74, 0.88), (0.93, 0.88)], 6); [c([(x, 0.868), (x, 0.892)], 4) for x in np.linspace(0.74, 0.93, 6)]
    for x0, y0, w in ((0.08, 0.10, 0.34), (0.08, 0.14, 0.26), (0.70, 0.12, 0.20), (0.42, 0.80, 0.13), (0.42, 0.835, 0.10), (0.74, 0.92, 0.16)): satir(c, r, x0, y0, w, 0.010, 4)
    return im


def satir(c, r, x0, y0, w, h, kal):
    """okunmayan el yazısı satırı: bağlı, eğimli, boşluklu"""
    x = x0
    while x < x0+w:
        L = r.uniform(0.018, 0.055); t = np.linspace(0, 1, max(6, int(L/0.0022))); f = r.uniform(5, 8)*L/0.03; yy = np.sin(t*f*np.pi)*h*(0.45+0.5*r.random(len(t)))+h*0.5*(r.random(len(t)) > 0.93)*-2.2; c(np.stack([x+t*L-yy*0.4, y0+yy], -1), kal); x += L+r.uniform(0.008, 0.016)


def yazi(M):
    im = Image.new("RGB", (M, M), (255, 0, 0)); D = ImageDraw.Draw(im); r = np.random.default_rng(37); c = lambda p, w=5, renk=(20, 0, 0): D.line([tuple(q) for q in np.array(p)*M], fill=renk, width=w, joint="curve")
    for i in range(15): satir(c, r, 0.13, 0.12+i*0.046, 0.72 if i % 5 != 4 else r.uniform(0.2, 0.5), 0.010, 5)
    satir(lambda p, w: c(p, w, (255, 255, 0)), r, 0.13, 0.075, 0.3, 0.013, 8); satir(c, r, 0.55, 0.86, 0.26, 0.018, 7)
    return im
