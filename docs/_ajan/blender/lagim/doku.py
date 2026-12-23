"""F3 lağım: döşenebilir malzeme katmanları (numpy; hazır görsel yok).
python3 doku.py <çıktı dizini> [katman adı…]
Her katman 1024²: renk (sRGB) + nrk (R,G eğim · B pürüz · A kuytu). Yükseklikler metre.
Sıra = Texture2DArray katman numarası (lagim_kit.gdshader ile aynı): bkz. KATMAN."""
import sys, os, numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from PIL import Image
N = 1024
KATMAN = ["kazi", "siki", "camur", "tas", "kalas", "kabuk", "demir", "bez", "kil", "atlas"]
# bir döşemenin gerçek boyu (u, v) metre
BOY = {"kazi": (1.7, 1.7), "siki": (1.3, 1.3), "camur": (1.6, 1.6), "tas": (1.2, 1.2), "kalas": (2.0, 0.7), "kabuk": (1.4, 0.7),
       "demir": (0.6, 0.6), "bez": (0.5, 0.5), "kil": (0.8, 0.8), "atlas": (1.0, 1.0)}


def hx(h): return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], np.float32)/255.
def ss(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def kar(k, a, b): k = np.asarray(k)[..., None]; return a*(1-k)+b*k
def nor(x): x = x-x.mean(); return x/(x.std()+1e-9)


def gur(tohum, lo, hi, egim=1.0, ax=1.0, ay=1.0, n=N):
    """döşenen tayf gürültüsü (ortalama 0, sapma 1). lo..hi: döşeme başına dalga sayısı; ax, ay: eksen germe (büyük = o eksende ince)"""
    r = np.random.default_rng(tohum)
    fx = np.fft.fftfreq(n)*n; fy = np.fft.rfftfreq(n)*n
    # görüntü [y][x]: rfft son eksen x
    X, Y = np.meshgrid(fy/ax, fx/ay)
    f = np.hypot(X, Y)
    a = np.where((f >= lo) & (f <= hi), 1./np.maximum(f, 1e-6)**(egim+1.0), 0.)
    return nor(np.fft.irfft2(a*np.exp(2j*np.pi*r.random(a.shape)), s=(n, n))).astype(np.float32)


def vor(tohum, k, ky=None, n=N, bukum=None, oy=0.95):
    """döşenen Voronoi: F1, F2 (döşeme birimi), en yakın noktanın numarası"""
    ky = ky or k; r = np.random.default_rng(tohum)
    gx, gy = np.meshgrid(np.arange(k), np.arange(ky)); p = np.stack([(gx+0.5+(r.random(gx.shape)-0.5)*oy)/k, (gy+0.5+(r.random(gx.shape)-0.5)*oy)/ky], -1).reshape(-1, 2)
    t = np.concatenate([p+[i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)]); no = np.tile(np.arange(len(p)), 9)
    # hücre boyu eşitlensin diye y ekseni ölçeklenir
    s = np.array([1., ky/k])
    y, x = np.mgrid[0:n, 0:n]/n
    if bukum is not None: x = x+bukum[0]; y = y+bukum[1]
    d, i = cKDTree(t*s).query(np.stack([x % 1., y % 1.], -1).reshape(-1, 2)*s, k=2, workers=4)
    return d[:, 0].reshape(n, n).astype(np.float32), d[:, 1].reshape(n, n).astype(np.float32), no[i[:, 0]].reshape(n, n)


def kay(a, dx, dy):
    """a'yı (dx, dy) döşeme birimi kaydırılmış yerden oku"""
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    return nd.map_coordinates(a, [(y+dy*N) % N, (x+dx*N) % N], order=1, mode='grid-wrap')


def bul(a, s): return nd.gaussian_filter(a, s, mode='wrap')


def egim(H, ad, guc=1.0):
    bx, by = BOY[ad]; px, py = bx/N, by/N
    gx = (np.roll(H, -1, 1)-np.roll(H, 1, 1))/(2*px)*guc; gy = (np.roll(H, -1, 0)-np.roll(H, 1, 0))/(2*py)*guc
    n = np.stack([-gx, gy, np.ones_like(gx)], -1)      # +V yukarı (görüntüde satır aşağı iner): Godot kabartması +Y
    n /= np.linalg.norm(n, axis=-1, keepdims=True); return n


def kuytu(H, ad, olcekler=((0.004, 0.0016), (0.016, 0.006), (0.05, 0.018))):
    """çok ölçekli çukur payı: (yarıçap m, tam koyuluk derinliği m) → 1 açık, 0 kuytu"""
    k = np.ones_like(H); px = BOY[ad][0]/N
    for r, d in olcekler: k *= 1-0.62*np.clip((bul(H, r/px)-H)/d, 0, 1)
    return k


def yaz(o, ad, renk, H, puruz, guc=1.0, ko=None, ek_k=None):
    n = egim(H, ad, guc); k = kuytu(H, ad) if ko is None else ko
    if ek_k is not None: k = k*ek_k
    q = lambda x: np.clip(x*255+0.5, 0, 255).astype(np.uint8)
    Image.fromarray(q(renk)).save(f"{o}/{ad}_renk.png")
    Image.fromarray(np.dstack([q(n[..., 0]*0.5+0.5), q(n[..., 1]*0.5+0.5), q(np.broadcast_to(puruz, H.shape)), q(k)]), "RGBA").save(f"{o}/{ad}_nrk.png")
    print(ad, "ort renk", (renk.reshape(-1, 3).mean(0)*255).round(), "H", H.min().round(4), H.max().round(4))


# ------------------------------------------------------------------ toprak
def cakil(H, a, tohum, adet, rmin, rmax, by, renkler, gom=0.45, ust=0.55):
    """toprağa gömülü çakıl: yassı, köşesi yuvarlak; H'ye eklenir, renkler karışır. Döner: H, renk, maske"""
    r = np.random.default_rng(tohum); px = by/N; M = np.zeros_like(H)
    for _ in range(adet):
        rr = rmin+(rmax-rmin)*r.random()**2.6; cx, cy = r.random(2)*N; el = r.uniform(0.62, 1.0); t = r.uniform(0, np.pi)
        w = int(rr/px*1.5)+2; ys, xs = np.mgrid[-w:w+1, -w:w+1].astype(np.float32); u = (xs*np.cos(t)+ys*np.sin(t))*px/rr; v = (-xs*np.sin(t)+ys*np.cos(t))*px/rr/el
        ac = np.arctan2(v, u); kn = 1+0.11*np.cos(ac*3+r.uniform(0, 6))+0.07*np.cos(ac*5+r.uniform(0, 6)); q = np.hypot(u, v)/kn
        tepe = np.sqrt(np.clip(1-np.clip(q, 0, 1)**2.6, 0, 1))
        iy = (np.arange(-w, w+1)+int(cy)) % N; ix = (np.arange(-w, w+1)+int(cx)) % N; g = np.ix_(iy, ix)
        taban = np.median(H[g][q < 1.1]) if (q < 1.1).any() else 0.; h = taban-gom*rr*0.7+tepe*rr*ust
        ic = (h > H[g]) & (q < 1.0); m = np.where(ic, ss(1.0, 0.86, q), 0)
        H[g] = np.where(ic, h, H[g]-0.12*rr*ss(1.35, 1.0, q)*(q >= 1.0))
        c = hx(renkler[r.integers(len(renkler))])*r.uniform(0.82, 1.12); sek = 1+0.10*np.sin(u*3+v*4+r.uniform(0, 6)); a[g] = kar(m*0.94, a[g], np.clip(c*sek[..., None], 0, 1)); M[g] = np.maximum(M[g], m)
    return H, a, M


def kazi(o):
    """kazma izli killi toprak: üst üste binen, uzun oluklu vuruşlar; sırtları kuru ve açık, dipleri nemli"""
    ad = "kazi"; by = BOY[ad][0]; px = by/N; r = np.random.default_rng(11)
    H = gur(1, 1, 5, 1.0)*0.007+gur(2, 5, 24, 1.2)*0.0030; yas = np.zeros_like(H)
    # kazmanın yassı ağzıyla koparılmış sığ çanaklar: aralarında keskin ama kırık sırt (çanakların alt zarfı; basamak oluşmaz)
    rk = np.random.default_rng(44); B = np.full_like(H, 1.0); b1, b2 = gur(42, 3, 40, 1.1)*0.011, gur(43, 3, 40, 1.1)*0.011; yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)*px
    gx, gy = np.meshgrid(np.arange(8), np.arange(6))
    for qx, qy in zip(((gx+rk.random(gx.shape))/8).ravel(), ((gy+rk.random(gx.shape))/6).ravel()):
        t = rk.uniform(0.8, 1.3)*(1 if rk.random() < 0.8 else -1); dx = (xx+b1-qx*by+by/2) % by-by/2; dy = (yy+b2-qy*by+by/2) % by-by/2
        u = dx*np.cos(t)+dy*np.sin(t); v = -dx*np.sin(t)+dy*np.cos(t); B = np.minimum(B, rk.uniform(0, 0.012)+0.42*(u*np.where(u > 0, 1.0, 0.6))**2+rk.uniform(1.0, 1.9)*v*v)
    H += (B-B.mean())*1.0
    y1, y2, y3 = gur(45, 14, 90, 0.9), gur(46, 14, 90, 0.9), gur(47, 30, 220, 0.6); vur = []
    for i in range(26):             # kazmacı durduğu yerden yan yana iner: öbek içinde yön, boy ve ara benzer, öbekler birbirini keser
        t0 = (1 if r.random() < 0.78 else -1)*r.uniform(0.75, 1.35); L0 = 0.10+0.20*r.random()**1.2; W0 = r.uniform(0.024, 0.042); c0 = r.random(2)*N; m = r.integers(2, 7); ara = W0*r.uniform(1.1, 2.6)
        for j in range(m): ot = (j-(m-1)/2)*ara+r.normal(0, 0.35*W0); k_ = r.normal(0, 0.28*L0); vur.append((L0*r.uniform(0.55, 1.3), W0*r.uniform(0.75, 1.25), r.uniform(0.008, 0.020), t0+r.normal(0, 0.13), c0[0]+(-np.sin(t0)*ot+np.cos(t0)*k_)/px, c0[1]+(np.cos(t0)*ot+np.sin(t0)*k_)/px))
    for L, W, D, t, cx, cy in vur:
        w = int(L/px*0.66)+3; ys, xs = np.mgrid[-w:w+1, -w:w+1].astype(np.float32); iy = (np.arange(-w, w+1)+int(cy)) % N; ix = (np.arange(-w, w+1)+int(cx)) % N; g = np.ix_(iy, ix)
        u = (xs*np.cos(t)+ys*np.sin(t))*px/L+0.5+0.020*y1[g]; v = (-xs*np.sin(t)+ys*np.cos(t))*px/W+0.07*y2[g]+0.035*y3[g]+0.5*(u-0.5)**2*r.normal(0, 1.2)
        en = (0.42+0.75*np.clip(u, 0, 1)**0.8)*ss(0.0, 0.05, u)                                  # sivri giriş, sona doğru açılan ağız
        ku = 1-np.abs(v)/np.maximum(en*0.5, 1e-3); der = ss(0.0, 0.10, u)*np.clip(1-u, 0, 1)**0.7; ic = (ku > 0) & (u > 0) & (u < 1)
        if not ic.any(): continue
        t0 = np.percentile(H[g][ic], 60); yv = t0-D*np.clip(ku*1.7, 0, 1)**0.9*der; yv += 0.0009*np.sin(v*22+r.uniform(0, 6))*np.clip(ku, 0, 1)      # ucun çizdiği ince yivler
        y0 = H[g]; kes = ic & (yv < y0); H[g] = np.where(kes, yv, y0); yas[g] = np.where(kes, 0.55*yas[g]+np.clip(ku*1.6, 0, 1)*0.6*der, yas[g])
        kop = ss(0.92, 1.0, u)*ss(1.16, 1.02, u)*(np.abs(v) < 0.62)*D*0.30; H[g] += np.where(kes, 0, kop*(0.5+0.5*np.clip(y3[g]+0.5, 0, 1.5)))      # ucunda kalkıp kalan parça
    H = bul(H, 0.8); kir = gur(3, 40, 300, 0.9); H += kir*0.00080+gur(4, 90, 260, 0.6)*0.00022*ss(-0.5, 1.0, gur(48, 2, 9, 1.0))
    top = gur(5, 1, 6, 1.0); f1, f2, no = vor(6, 58, bukum=(gur(7, 6, 40, 1.)*0.004, gur(8, 6, 40, 1.)*0.004)); ufak = np.random.default_rng(9).random(58*58)[no]; kes = ss(0.012, 0.004, f1)*(ufak > 0.72)*ss(0.0, 1.0, top+0.6); H += kes*0.0035      # ufalanmış topaklar
    a = np.empty((N, N, 3), np.float32); a[:] = hx("7d5f45")
    k1 = kuytu(H, ad, ((0.012, 0.006), (0.035, 0.014))); sirt = np.clip((H-bul(H, 0.018/px))/0.006, 0, 1)
    a = kar(ss(-0.2, 1.6, gur(12, 1, 4, 1.0))*0.55, a, hx("8f6f4b")); a = kar(ss(0.1, 1.7, gur(13, 1, 5, 1.1))*0.55, a, hx("6a5548"))          # damar: sarı kil, gri marn
    a = kar(yas*0.30, a, hx("5d432f")); a = kar(sirt*0.22, a, hx("a08767")); a = a*(0.62+0.38*k1[..., None])
    a = kar(ss(0.3, 2.2, gur(14, 20, 200, 0.6))*0.25, a, hx("a88c6c")); a = kar(ss(0.5, 2.4, gur(15, 30, 260, 0.6))*0.40, a, hx("4a3424")); a = kar(kes*0.35, a, hx("967757"))
    H, a, m = cakil(H, a, 16, 120, 0.005, 0.021, by, ["b3a48a", "9c8f7a", "867565", "a8745a", "c0b296"])
    p = 0.93-0.20*yas*ss(-0.5, 1.2, gur(17, 1, 8, 1.0))-0.08*m
    yaz(o, ad, np.clip(a, 0, 1), H, p, 1.0)


def siki(o):
    """sıkışmış ince toprak ve ufalanmış kırıntı: dökülmüş yığınların, taş aralarının, dipteki eteğin yüzü"""
    ad = "siki"; by = BOY[ad][0]; px = by/N
    H = gur(21, 1, 8, 1.0)*0.004+gur(22, 8, 60, 1.1)*0.0016+gur(23, 60, 420, 0.5)*0.0007
    a = np.empty((N, N, 3), np.float32); a[:] = hx("735640"); a = kar(ss(-0.4, 1.7, gur(24, 1, 6, 1.1))*0.6, a, hx("8b6b4c")); a = kar(ss(0.0, 1.8, gur(25, 2, 9, 1.1))*0.5, a, hx("5b4433"))
    for t, k, yk, es in ((26, 34, 0.0075, 0.55), (27, 66, 0.0045, 0.45), (28, 120, 0.0026, 0.35)):
        b = (gur(t+100, 5, 60, 1.)*0.16/k, gur(t+200, 5, 60, 1.)*0.16/k); f1, f2, no = vor(t, k, bukum=b); rr = np.random.default_rng(t+7); u = rr.random(k*k)[no]; q = f1*k/(0.30+0.32*rr.random(k*k)[no]); var = u > es
        tp = np.sqrt(np.clip(1-q**2.4, 0, 1))*var; H = np.maximum(H, H*0.35+tp*yk*(0.6+0.8*rr.random(k*k)[no])); a = kar(ss(0.0, 0.5, tp)*0.5, a, a*(0.80+0.50*rr.random(k*k)[no])[..., None]); a = a*(1-0.42*var*ss(0.86, 1.02, q)*ss(1.40, 1.06, q))[..., None]
    k1 = kuytu(H, ad); a = a*(0.62+0.38*k1[..., None]); a = kar(ss(0.6, 2.4, gur(29, 60, 400, 0.4))*0.35, a, hx("a78c6e"))
    H, a, m = cakil(H, a, 30, 170, 0.004, 0.019, by, ["ad9e86", "93866f", "7b6c5c", "a16b50", "bcae93"])
    yaz(o, ad, np.clip(a, 0, 1), bul(H, 0.6), 0.95-0.08*m)


def camur(o):
    """çiğnenmiş çamurlu zemin: basık topuk izleri, yonga ve saman kırıntısı, su tutan çukur"""
    ad = "camur"; by = BOY[ad][0]; px = by/N; r = np.random.default_rng(41)
    H = gur(41, 1, 4, 1.0)*0.007+gur(42, 4, 20, 1.2)*0.003
    wx, wy = gur(48, 3, 26, 1.0), gur(49, 3, 26, 1.0)
    H += -0.0045*ss(0.4, 1.9, gur(50, 5, 22, 1.1))+0.0030*ss(0.6, 2.0, gur(51, 8, 40, 1.0))          # çiğnenmiş: üst üste binmiş, biçimi seçilmeyen basıklar
    for i in range(15):           # tek tük seçilen ayak izi: kimi yarım, kimi yayılmış, boyu ve derinliği farklı
        t = r.choice([0, np.pi])+r.normal(0, 0.55); o_ = r.uniform(0.86, 1.12); cx, cy = r.random(2)*N; w = int(0.20/px); ys, xs = np.mgrid[-w:w+1, -w:w+1].astype(np.float32); u = (xs*np.cos(t)+ys*np.sin(t))*px/o_; v = (-xs*np.sin(t)+ys*np.cos(t))*px/o_/r.uniform(0.9, 1.25)
        g = np.ix_((np.arange(-w, w+1)+int(cy)) % N, (np.arange(-w, w+1)+int(cx)) % N); u = u+wx[g]*0.014; v = v+wy[g]*0.010
        d1 = np.hypot((u-0.035)/0.085, (v+0.004)/0.043); d2 = np.hypot((u+0.070)/0.045, v/0.036); d = -np.log(np.exp(-d1*4)+np.exp(-d2*4))/4
        de = r.uniform(0.002, 0.0075); t0 = H[g].mean(); sil = ss(-0.9, 0.7, wy[g]*np.cos(i)+wx[g]*np.sin(i)+r.uniform(-0.3, 0.7)); ic = ss(1.20, 0.55, d)*sil; H[g] = H[g]*(1-0.8*ic)+(0.45*H[g]+0.55*t0-de)*0.8*ic+0.22*de*np.exp(-((d-1.28)/0.26)**2)*sil
    H += gur(43, 20, 160, 1.0)*0.0011+gur(44, 120, 420, 0.4)*0.0004
    a = np.empty((N, N, 3), np.float32); a[:] = hx("5f4735"); a = kar(ss(-0.3, 1.8, gur(45, 1, 7, 1.1))*0.6, a, hx("775b43")); a = kar(ss(0.0, 1.8, gur(46, 2, 12, 1.0))*0.5, a, hx("493426")); a = kar(np.clip((H-bul(H, 0.02/px))/0.005, 0, 1)*0.45, a, hx("8f7255"))
    yuk = nor(bul(H, 4)); a = kar(ss(-0.2, -1.8, yuk)*0.45, a, hx("3d2b1f"))
    H, a, m = cakil(H, a, 47, 110, 0.004, 0.017, by, ["a39479", "85776a", "776653", "9a674d"], gom=0.75)
    # yonga ve saman
    M2 = np.zeros((N, N), np.float32)
    for i in range(300):
        yo = r.random() < 0.45; L = r.uniform(0.018, 0.055) if yo else r.uniform(0.03, 0.10); W = r.uniform(0.005, 0.013) if yo else 0.0016; t = r.uniform(0, np.pi); cx, cy = r.random(2)*N; w = int(L/px*0.6)+2; ys, xs = np.mgrid[-w:w+1, -w:w+1].astype(np.float32)
        u = (xs*np.cos(t)+ys*np.sin(t))*px; v = (-xs*np.sin(t)+ys*np.cos(t))*px+u*u*r.uniform(-3, 3); ic = ss(1.0, 0.8, np.maximum(np.abs(u)/L*2, np.abs(v)/W*2)); g = np.ix_((np.arange(-w, w+1)+int(cy)) % N, (np.arange(-w, w+1)+int(cx)) % N)
        c = hx(r.choice(["b08d5c", "9a7748", "c4a271", "86663f"] if yo else ["a38c56", "8d7747", "b8a066"]))*r.uniform(0.6, 1.0); a[g] = kar(ic*0.85, a[g], c); H[g] += ic*(0.0024 if yo else 0.0013); M2[g] = np.maximum(M2[g], ic)
    k1 = kuytu(H, ad); a = a*(0.60+0.40*k1[..., None])
    p = 0.78+0.12*ss(-0.5, 1.0, yuk)
    yaz(o, ad, np.clip(a, 0, 1), bul(H, 0.6), p)


def tas(o):
    """kaba yontulmuş kireçtaşı yüzü: geniş kırık yüzler, murç oluğu, kopmuş pul, dağınık gözenek; derz yok"""
    ad = "tas"; by = BOY[ad][0]; px = by/N; r = np.random.default_rng(54); y, x = np.mgrid[0:N, 0:N].astype(np.float32)/N
    H = gur(55, 1, 6, 1.1)*0.0022
    for tohum, k, eg, ad_ in ((53, 7, 0.055, 0.0035), (66, 15, 0.050, 0.0015)):          # kırık yüzler: her hücre kendi eğimli düzlemi, en alçağı kalır
        b = (gur(tohum+200, 2, 14, 1.1)*0.05/k, gur(tohum+300, 2, 14, 1.1)*0.05/k); P = r.random((k*k, 2)); e = r.normal(0, eg, (k*k, 2)); h0 = r.normal(0, ad_, k*k); g = np.full_like(H, 1e9); g2 = np.full_like(H, 1e9)
        for i in range(k*k):
            cx, cy = (i % k+0.15+0.7*P[i, 0])/k, (i//k+0.15+0.7*P[i, 1])/k; dx = ((x+b[0]-cx+0.5) % 1-0.5)*by; dy = ((y+b[1]-cy+0.5) % 1-0.5)*by; q = h0[i]+dx*e[i, 0]+dy*e[i, 1]+(dx*dx+dy*dy)*(0.55*k/7)
            g2 = np.minimum(g2, np.maximum(g, q)); g = np.minimum(g, q)
        H += np.clip(g, -0.03, 0.03)-0.0010*ss(0.0016, 0.0, g2-g)
    mc = np.zeros_like(H)
    for i in range(420):           # murç: kısa, yönlü oluklar; öbek öbek
        L = r.uniform(0.025, 0.085); W = r.uniform(0.0035, 0.0075); t = r.normal(0.95, 0.30); cx, cy = r.random(2)*N; w = int(L/px*0.6)+2; ys, xs = np.mgrid[-w:w+1, -w:w+1].astype(np.float32); u = (xs*np.cos(t)+ys*np.sin(t))*px/L*2; v = (-xs*np.sin(t)+ys*np.cos(t))*px/W*2
        q = np.clip(1-u*u, 0, 1)**0.6*np.clip(1-np.abs(v), 0, 1); g = np.ix_((np.arange(-w, w+1)+int(cy)) % N, (np.arange(-w, w+1)+int(cx)) % N); mc[g] = np.maximum(mc[g], q*r.uniform(0.3, 1))
    mc *= ss(-0.2, 1.0, gur(57, 1, 5, 1.0)); H -= mc*0.0026
    gz = gur(58, 50, 230, 0.6); obek = ss(-0.1, 1.3, gur(59, 1, 9, 1.0)); goz = ss(1.65, 2.5, gz)*obek; H -= goz*0.0024; H += gur(60, 60, 420, 0.7)*0.00034+gur(67, 14, 90, 1.0)*0.0006
    a = np.empty((N, N, 3), np.float32); a[:] = hx("9d8f78"); a = kar(ss(-0.4, 1.8, gur(61, 1, 6, 1.1))*0.6, a, hx("b3a488")); a = kar(ss(0, 1.9, gur(62, 1, 8, 1.1))*0.55, a, hx("7d7163")); a = kar(ss(0.3, 2.0, gur(63, 2, 24, 1.0))*0.45, a, hx("8a6d4c"))
    k1 = kuytu(H, ad); si = np.clip((H-bul(H, 0.010/px))/0.0016, 0, 1); a = kar(si*0.38, a, hx("cbbea3")); a = a*(0.52+0.48*k1[..., None]); a = kar(mc*0.16, a, hx("c6b99e")); a = kar(goz*0.6, a, hx("54463a")); a = kar(ss(0.4, 2.2, gur(65, 40, 300, 0.7))*0.28, a, hx("655846"))
    yaz(o, ad, np.clip(a, 0, 1), bul(H, 0.6), 0.88+0.05*goz)


# ------------------------------------------------------------------ ağaç
def damar(tohum, budak, hal, by):
    """u boyunca akan damar alanı: budak çevresinde dolanır. Döner: halka evresi, budak maskesi, uzaklık"""
    r = np.random.default_rng(tohum); y, x = np.mgrid[0:N, 0:N].astype(np.float32)/N; bx, bv = by
    e = gur(tohum+1, 1, 5, 1.2, ax=0.45, ay=1.6)*0.020+gur(tohum+2, 3, 16, 1.2, ax=0.3, ay=2.2)*0.0045; yy = y+e; B = np.zeros_like(x); D = np.full_like(x, 9.)
    for i in range(budak):
        cx, cy = r.random(2); rb = r.uniform(0.010, 0.021); dx = (x-cx+0.5) % 1-0.5; dy = (y-cy+0.5) % 1-0.5; X, Y = dx*bx, dy*bv; d = np.hypot(X*0.62, Y)/rb
        yy = yy+np.sign(Y+1e-9)*0.0*d-np.where(True, 1, 1)*(rb/bv)*1.15*np.sign(dy)*np.exp(-(d/2.1)**2)*np.exp(-np.abs(Y)/rb*0.18); D = np.minimum(D, d); B = np.maximum(B, ss(1.05, 0.85, d))
    return yy, B, D


def kalas(o):
    """eski yontma meşe: damar u boyunca, budak, kuruma yarığı, keser yüzü. Ton shader'da: taze kesik açık, yaşlı koyu-gri"""
    ad = "kalas"; by = BOY[ad]; yy, B, D = damar(71, 6, 0, by); r = np.random.default_rng(72)
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)/N
    s = np.interp((yy % 1.).ravel(), np.linspace(0, 1, 2049), np.r_[(lambda q: (q-q.min())/(q.max()-q.min()))(nd.gaussian_filter1d(np.random.default_rng(73).normal(size=2048), 7, mode='wrap')), 0]).reshape(N, N)
    s2 = np.interp((yy % 1.).ravel(), np.linspace(0, 1, 2049), np.r_[nor(nd.gaussian_filter1d(np.random.default_rng(74).normal(size=2048), 2.2, mode='wrap')), 0]).reshape(N, N).astype(np.float32)
    s = s*(1-ss(1.5, 0.9, D))+(0.5+0.30*np.sin(D*9.))*ss(1.5, 0.9, D); lif = gur(75, 12, 480, 0.35, ax=0.030, ay=1.0); lif2 = gur(76, 6, 200, 0.7, ax=0.035, ay=1.0)
    H = (s-0.5)*0.0016+s2*0.00022+lif*0.00026+lif2*0.00040
    # kuruma yarıkları: damar boyunca uzun, ince
    c = gur(77, 1.5, 40, 0.8, ax=0.032, ay=1.0); m = ss(0.5, 1.5, gur(78, 1, 5, 1.0, ax=0.6, ay=1.4)); yr = ss(0.055, 0.008, np.abs(c))*m; yr = np.maximum(yr, 0); H -= yr*0.0052
    ks = np.zeros_like(H)
    for i in range(26):             # keser yüzleri: damara çapraz sığ çanaklar
        cx, cy = r.random(2); L = r.uniform(0.07, 0.13); W = r.uniform(0.12, 0.3); dx = ((x-cx+0.5) % 1-0.5)*by[0]; dy = ((y-cy+0.5) % 1-0.5)*by[1]; t = r.normal(0, 0.2); u = (dx*np.cos(t)+dy*np.sin(t))/L*2; v = (-dx*np.sin(t)+dy*np.cos(t))/W*2
        q = np.clip(1-u*u, 0, 1)*np.clip(1-v*v, 0, 1)**0.4; ks = np.minimum(ks, -q*0.0030*r.uniform(0.5, 1)); 
    H += bul(ks, 2.0); H = np.where(B > 0, H+B*0.0016, H); H += gur(79, 200, 500, 0.2, ax=0.2, ay=1.)*0.00010
    a = np.empty((N, N, 3), np.float32); a[:] = hx("8a6b4b"); a = kar(ss(0.45, 0.95, s)*0.55, a, hx("6a4c32")); a = kar(ss(0.3, 1.9, lif)*0.45, a, hx("a78661")); a = kar(ss(0.2, 1.9, -lif)*0.55, a, hx("4d3522")); a = kar(ss(0.3, 2.0, lif2)*0.35, a, hx("9c7d5a"))
    a = kar(ss(0.0, 1.9, gur(80, 1, 7, 1.1, ax=0.5))*0.35, a, hx("6f5a45")); a = kar(B*0.75, a, kar(0.5+0.35*np.sin(D*9.), np.broadcast_to(hx("4a3020"), a.shape), hx("65442b"))); a = kar(ss(2.2, 1.1, D)*0.35*(1-B), a, hx("5a3d26")); a = kar(yr*0.88, a, hx("20150d"))
    k1 = kuytu(H, ad, ((0.004, 0.0022), (0.014, 0.004))); a = a*(0.72+0.28*k1[..., None])
    yaz(o, ad, np.clip(a, 0, 1), H, 0.80-0.08*ss(0, 2, lif)+0.12*yr, 0.9, ko=k1*(1-0.5*yr))


def kabuk(o):
    """meşe kabuğu: u boyunca uzayan sırtlar, aralarında derin yarık"""
    ad = "kabuk"; b = (gur(81, 2, 16, 1.1)*0.020, gur(82, 2, 16, 1.1)*0.014); f1, f2, no = vor(83, 9, 22, bukum=b); g1, g2, gn = vor(84, 20, 40, bukum=b); sr = ss(0.0, 0.055, f2-f1); s2 = ss(0.0, 0.020, g2-g1); r = np.random.default_rng(85)
    H = sr**0.7*0.0105*(0.75+0.5*r.random(9*22)[no])+s2*0.0022*sr+gur(86, 20, 260, 0.8, ax=0.4)*0.0007+gur(87, 90, 460, 0.3)*0.0003
    a = np.empty((N, N, 3), np.float32); a[:] = hx("6b5a48"); a = a*(0.82+0.36*r.random(9*22)[no])[..., None]; a = kar((1-sr)*0.85, a, hx("2e2119")); a = kar(ss(0.6, 1.0, sr*s2)*0.35, a, hx("8c7a65")); a = kar(ss(0.6, 1.9, gur(88, 2, 14, 1.0))*0.42, a, hx("66693f")); a = kar(ss(0.9, 2.3, gur(89, 5, 60, 0.9))*0.30, a, hx("9a9684"))
    k1 = kuytu(H, ad, ((0.006, 0.004), (0.02, 0.009))); a = a*(0.62+0.38*k1[..., None])
    yaz(o, ad, np.clip(a, 0, 1), bul(H, 0.7), 0.94)


def demir(o):
    ad = "demir"; b = (gur(91, 2, 9, 1.)*0.02, gur(92, 2, 9, 1.)*0.02); f1, f2, no = vor(93, 15, bukum=b); H = -np.clip(1-f1*15/0.75, 0, 1)*0.0013+gur(94, 20, 300, 0.8)*0.00016
    pas = ss(0.1, 1.5, gur(95, 1, 10, 1.0)+0.4*gur(96, 20, 200, 0.7)); H += pas*gur(97, 50, 460, 0.4)*0.00028
    a = np.empty((N, N, 3), np.float32); a[:] = hx("4a4642"); a = kar(ss(-0.5, 1.6, gur(98, 2, 30, 1.0))*0.5, a, hx("5f5a54")); a = kar(pas*0.75, a, kar(ss(-1, 1.5, gur(99, 20, 200, 0.7)), np.broadcast_to(hx("42291c"), a.shape), hx("633e27")))
    yaz(o, ad, np.clip(a, 0, 1), H, np.clip(0.44+0.42*pas+0.05*gur(100, 30, 300, 0.6), 0.25, 0.95))


def bez(o):
    """kaba keten: gerçek üst-alt dokuma, kalınlığı oynayan iplik"""
    ad = "bez"; y, x = np.mgrid[0:N, 0:N].astype(np.float32)/N; K = 128; ex = gur(101, 1, 12, 1.0)*0.0016; ey = gur(102, 1, 12, 1.0)*0.0016; u = (x+ex)*K; v = (y+ey)*K; iu, iv = np.floor(u), np.floor(v); fu, fv = u-iu-0.5, v-iv-0.5; par = (iu+iv) % 2
    r = np.random.default_rng(103); ku = r.uniform(0.74, 1.10, K)[iu.astype(int) % K]; kv = r.uniform(0.74, 1.10, K)[iv.astype(int) % K]
    ip1 = np.sqrt(np.clip(1-(fu*2/ku)**2, 0, 1))*(0.55+0.45*np.cos(fv*np.pi)*np.where(par > 0, 1, -1)); ip2 = np.sqrt(np.clip(1-(fv*2/kv)**2, 0, 1))*(0.55+0.45*np.cos(fu*np.pi)*np.where(par > 0, -1, 1)); us = ip1 > ip2; h = np.maximum(ip1, ip2)
    H = h*0.0011+gur(104, 1, 10, 1.1)*0.0012; a = np.empty((N, N, 3), np.float32); a[:] = hx("b7a688"); t1 = r.uniform(0.86, 1.10, K)[iu.astype(int) % K]; t2 = r.uniform(0.86, 1.10, K)[iv.astype(int) % K]; a = a*np.where(us, t1, t2)[..., None]; a = a*(0.50+0.50*ss(0.1, 0.8, h))[..., None]
    a = kar(ss(0, 2., gur(105, 1, 8, 1.1))*0.35, a, hx("8f7a5a")); yaz(o, ad, np.clip(a, 0, 1), H, 0.93, 0.8, ko=0.55+0.45*ss(0.05, 0.75, h))


def kil(o):
    """çark izli kırmızı kil kap: v boyunca ince halkalar, kireç ve is lekesi"""
    ad = "kil"; y, x = np.mgrid[0:N, 0:N].astype(np.float32)/N; e = gur(111, 1, 5, 1.1)*0.0025; p = nd.gaussian_filter1d(np.random.default_rng(112).normal(size=2048), 9, mode='wrap'); p = nor(p); h = np.interp(((y+e) % 1).ravel(), np.linspace(0, 1, 2049), np.r_[p, p[0]]).reshape(N, N).astype(np.float32)
    H = h*0.00026+gur(113, 30, 400, 0.6)*0.00013; a = np.empty((N, N, 3), np.float32); a[:] = hx("936347"); a = kar(ss(-0.4, 1.8, gur(114, 1, 9, 1.1))*0.55, a, hx("a97a5b")); a = kar(ss(0.1, 1.9, gur(115, 1, 9, 1.1))*0.5, a, hx("80492f")); a = kar(ss(0.6, 2.6, gur(116, 3, 90, 0.7))*0.28, a, hx("b9a88e")); a = kar(ss(0.8, 2.3, gur(117, 60, 420, 0.4))*0.4, a, hx("6a3e2a")); a = a*(1+0.05*h)[..., None]
    yaz(o, ad, np.clip(a, 0, 1), H, 0.74+0.05*gur(118, 4, 60, 1.0).clip(-1, 1))


def atlas(o):
    from atlas import ciz
    ciz(o)


if __name__ == "__main__":
    o = sys.argv[1]; os.makedirs(o, exist_ok=True)
    for k in (sys.argv[2:] or KATMAN):
        globals()[k](o)
