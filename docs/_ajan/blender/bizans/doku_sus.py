#!/usr/bin/env python3
"""doku_sus.py (F2): sarayın süs atlasları, bütünüyle kodla çizilir (fotoğraf, hazır resim yok).
  CIKTI=<klasör> python3 doku_sus.py [sus] [hali] [sancak] [ipek]
Kanal: <ad>_renk.webp RGB sRGB + A (sus: maden payı; kumaş: 0 delik, 0,5 bez, 1 sırma) · <ad>_nrk.jpg R,G eğim (+U, +V yukarı; 0,5 düz, ±1) · B pürüz.
Kabartı: biçimler PIL ile maske çizilir, uzaklık dönüşümünden yuvarlak sırt; eğim yükseklikten türetilir."""
import os, sys, math, numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as gf, map_coordinates
O = os.environ.get("CIKTI", "/home/user/is/doku"); os.makedirs(O, exist_ok=True)
hx = lambda s: np.array([int(s[i:i+2], 16) for i in (0, 2, 4)], float)/255
def gur(h, w, olc, r, okt=4, per=(True, True)):
    """sarılan gürültü, −1…1; olc: en iri lekenin pikseli"""
    s = np.zeros((h, w)); g = 1.
    for k in range(okt):
        nh, nw = max(1, round(h/olc)), max(1, round(w/olc)); a = r.standard_normal((nh, nw)); y = np.arange(h)*nh/h; x = np.arange(w)*nw/w
        Y, X = np.meshgrid(y, x, indexing="ij"); s += g*map_coordinates(a, [Y, X], order=3, mode="grid-wrap"); g *= .5; olc = max(2, olc/2)
    return np.clip(s/1.6, -1.6, 1.6)
class Maske:
    """yatayda sarılan çizim yüzeyi; ss kat iri çizer"""
    def __init__(s, w, h, ss=3): s.w, s.h, s.ss = w, h, ss; s.im = Image.new("L", (w*ss, h*ss), 0); s.d = ImageDraw.Draw(s.im)
    def _k(s, P): 
        P = np.asarray(P, float)
        for k in (-1, 0, 1): yield [((x+k*s.w)*s.ss, y*s.ss) for x, y in P]
    def cok(s, P, f=255): [s.d.polygon(q, fill=f) for q in s._k(P)]
    def cizgi(s, P, e, f=255):
        e = np.broadcast_to(np.asarray(e, float), (len(P),))
        for q in s._k(P):
            for (a, b), ea, eb in zip(zip(q[:-1], q[1:]), e[:-1], e[1:]):
                n = max(2, int(math.hypot(b[0]-a[0], b[1]-a[1])/max(1., min(ea, eb)*s.ss*.25)))
                for t in np.linspace(0, 1, n): x, y, r = a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t, (ea+(eb-ea)*t)*s.ss/2; s.d.ellipse([x-r, y-r, x+r, y+r], fill=f)
    def daire(s, x, y, r, f=255, ry=None, a=0.): t = np.linspace(0, 2*math.pi, 40); ry = ry or r; c, n = math.cos(a), math.sin(a); s.cok(np.stack([x+r*np.cos(t)*c-ry*np.sin(t)*n, y+r*np.cos(t)*n+ry*np.sin(t)*c], 1), f)
    def al(s): return np.asarray(s.im.resize((s.w, s.h), Image.BOX), float)/255
def sirt(m, r, sar=True):
    """maskeden yuvarlak sırt: kenardan r piksel içeride tam boy (0…1)"""
    k = np.concatenate([m, m, m], 1) if sar else m; d = edt(k > .5); d = d[:, m.shape[1]:2*m.shape[1]] if sar else d; t = np.clip(d/r, 0, 1); return np.sqrt(np.clip(1-(1-t)**2, 0, 1))
def egim(H, mm_px, guc=1., sar=True):
    """H mm → +U, +V(yukarı) eğimi"""
    q = np.pad(H, ((1, 1), (1, 1)), mode="wrap" if sar else "edge"); gx = (q[1:-1, 2:]-q[1:-1, :-2])/2/mm_px; gy = -(q[2:, 1:-1]-q[:-2, 1:-1])/2/mm_px; return gx*guc, gy*guc
def kaydet(ad, renk, a, gx, gy, puruz, q=92):
    k = np.dstack([np.clip(renk, 0, 1), np.clip(a, 0, 1)]); Image.fromarray(np.rint(k*255).astype(np.uint8), "RGBA").save(f"{O}/{ad}_renk.webp", quality=q, method=6, exact=True)
    n = np.dstack([np.clip(gx*.5+.5, 0, 1), np.clip(gy*.5+.5, 0, 1), np.clip(puruz, 0, 1)]); Image.fromarray(np.rint(n*255).astype(np.uint8), "RGB").save(f"{O}/{ad}_nrk.jpg", quality=92, subsampling=0)
    print(ad, renk.shape, [os.path.getsize(f"{O}/{ad}_{f}")//1024 for f in ("renk.webp", "nrk.jpg")], "KB", flush=True)
def sar(cx, cy, R, a0, tur, yon, n=60): t = np.linspace(0, 1, n); r = R*(1-t)**.75; a = a0+yon*2*math.pi*tur*t; return np.stack([cx+r*np.cos(a), cy+r*np.sin(a)], 1), t
def yaprak(M, x, y, a, L, e, dil=3, f=255):
    """dilimli yaprak (akantus): L boy, e en"""
    c, s = math.cos(a), math.sin(a)
    for k in range(dil):
        q = k-(dil-1)/2; b = a+q*.62; l = L*(1-.22*abs(q)); mx, my = x+math.cos(b)*l*.5, y+math.sin(b)*l*.5; M.daire(mx, my, l*.52, f, ry=e*.5*(1-.1*abs(q)), a=b)
def rinso(M, w, h, P, kal, y0=0.):
    """kıvrım dal: ana dal bir dalga; her tepesinde içe dönen sarmal, ucunda rozet, dirseklerde yaprak"""
    n = round(w/P); cy = y0+h/2; A = h*.36; t = np.linspace(0, w, n*60); M.cizgi(np.stack([t, cy-A*np.cos(t*math.pi/P)], 1), kal)
    for i in range(n):
        y = 1 if i % 2 else -1; x = (i+.5)*P; R = min(P*.40, h*.34); cx, cs = x+P*.10, cy-y*h*.04
        q, tt = sar(cx, cs, R, y*math.pi*.5+math.pi, 1.30, y); M.cizgi(q, kal*(.95-.45*tt)); M.cizgi([q[0], (x-P*.42, cy+y*A*.55)], kal*.9)
        for g in range(6): M.daire(cx+R*.17*math.cos(g*math.pi/3), cs+R*.17*math.sin(g*math.pi/3), R*.115)
        for a in (.45, 1.05, 1.65, 2.25): aa = y*math.pi*.5+math.pi+y*a*math.pi*.9; yaprak(M, cx+R*1.0*math.cos(aa), cs+R*1.0*math.sin(aa), aa+y*.8, h*.155, h*.085)
        yaprak(M, i*P+P*.03, cy-A*(1 if i % 2 == 0 else -1)*1.02, math.pi*.5*(1 if i % 2 == 0 else -1)*-1+.5, h*.13, h*.075); yaprak(M, x-P*.1, cy-y*h*.30, -.3, h*.12, h*.07)
# ================================================================ sus: 1 m × 1 m, 2048²
SUS = {"kivrim": (0, 256), "orgu": (256, 384), "tas": (384, 512), "altin": (512, 768), "oyma": (768, 1024), "ceviz": (1024, 1216), "porfir": (1216, 1344), "mermer": (1344, 1536), "deri": (1536, 1696), "tunc": (1696, 1952), "mum": (1952, 2048)}
def ahsap(h, w, r, iri=1.):
    y = np.arange(h)[:, None]; g1 = gur(h, w, 180, r, 3); uz = gur(h, w//16, 60, r, 3).repeat(16, 1); lif = gf(r.standard_normal((h, w)), (.8, 26), mode="wrap")*9; hal = np.sin((y*.085+5.5*g1*iri+2.2*uz)*2*math.pi/2.4)
    t = .5+.20*hal+.16*np.clip(lif, -2, 2)+.10*uz; c = hx("3a2415")*(1-t[..., None])+hx("7a5030")*t[..., None]; goz = gf((r.random((h, w)) > .9965).astype(float), (.6, 7), mode="wrap")*14; c = c*(1-.5*np.clip(goz, 0, 1))[..., None]; return c, -.05*np.clip(goz, 0, 1)+.018*lif+.010*hal, .52-.10*t+.2*np.clip(goz, 0, 1)
def altin_renk(H, r, h, w, koyu=.55):
    """yaldız: tepeler parlak, çukurda kir ve bol (kırmızı astar) görünür"""
    ao = np.clip(.5+(H-gf(H, 9, mode="wrap"))*.9, 0, 1); n = gur(h, w, 90, r); a = hx("cfa04c")[None, None]*(1+.10*n[..., None]); a = a*(.42+.68*ao[..., None])
    asin = np.clip((gur(h, w, 34, r, 4)-.95)*2.4, 0, 1)*np.clip(.3+ao, 0, 1); a = a*(1-.75*asin[..., None])+hx("7a2f1c")*.75*asin[..., None]; return a, np.clip(1-.85*asin-.35*(1-ao), 0, 1), .30+.25*(1-ao)+.30*asin+.05*n
def sus():
    N = 2048; r = np.random.default_rng(1453); C = np.zeros((N, N, 3)); A = np.zeros((N, N)); H = np.zeros((N, N)); P = np.full((N, N), .6); mm = 1000/N
    def yer(ad): a, b = SUS[ad]; return slice(a, b), b-a
    # kıvrım dallı altın kuşak
    s, h = yer("kivrim"); M = Maske(N, h); rinso(M, N, h-56, 256, 15, 28); m = M.al(); k = sirt(m, 7); y = np.arange(h)[:, None]; kn = np.clip(1-np.abs(y-9)/7, 0, 1)+np.clip(1-np.abs(y-h+10)/7, 0, 1); inc = Maske(N, h)
    for i in range(N//16): inc.daire(i*16+8, 22, 5.4); inc.daire(i*16+8, h-23, 5.4)
    Hk = 3.2*k+2.2*np.sqrt(np.clip(kn, 0, 1))+1.8*sirt(inc.al(), 5)+.10*gur(h, N, 14, r); C[s], A[s], P[s] = altin_renk(Hk, r, h, N); H[s] = Hk
    zem = np.clip(1-3*(k+kn+inc.al()), 0, 1)[..., None]; C[s] = C[s]*(1-zem*.80)+zem*.80*hx("3b1530")*(.8+.25*gur(h, N, 30, r)[..., None]); A[s] *= 1-.95*zem[..., 0]          # zemini mor mine
    # örgü (geçme)
    s, h = yer("orgu"); M1, M2 = Maske(N, h), Maske(N, h); t = np.linspace(0, N, 1200); g = 2*math.pi*8/N; M1.cizgi(np.stack([t, h/2+h*.27*np.sin(t*g)], 1), 17); M2.cizgi(np.stack([t, h/2-h*.27*np.sin(t*g)], 1), 17); ust = (np.sin(np.arange(N)*g*.5+math.pi/4)**2 > .5)[None]; k1, k2 = sirt(M1.al(), 8.5), sirt(M2.al(), 8.5); q = np.where(ust, np.maximum(k1*1.0, k2*.62), np.maximum(k2*1.0, k1*.62)); M3 = Maske(N, h); [M3.daire(N/16*(i+.5), h/2, 11) for i in range(16)]
    y = np.arange(h)[:, None]; kn = np.clip(1-np.abs(y-7)/6, 0, 1)+np.clip(1-np.abs(y-h+8)/6, 0, 1); Hk = 2.6*q+2.2*sirt(M3.al(), 10)+2.0*np.sqrt(np.clip(kn, 0, 1))+.08*gur(h, N, 14, r); C[s], A[s], P[s] = altin_renk(Hk, r, h, N); H[s] = Hk
    # taşlı kuşak: oval yakut, zümrüt, inci
    s, h = yer("tas"); Mt, Mc, Mi = Maske(N, h), Maske(N, h), Maske(N, h); renk = np.zeros((h, N, 3)); X = np.arange(N)[None]
    for i in range(16):
        x = (i+.5)*128; ov = i % 2 == 0; Mc.daire(x, h/2, 40 if ov else 26, ry=30 if ov else 26); Mt.daire(x, h/2, 33 if ov else 19, ry=23 if ov else 19); w = np.abs(X-x) < 48; renk[:, w[0]] = hx(["8e1020", "f2ead8", "0f5a3a", "f2ead8", "17356e", "f2ead8", "8e1020", "f2ead8"][i % 8])
        for q in (-1, 1): [Mi.daire(x+64+dx, h/2+q*dy, 7) for dx, dy in ((0, 14), (-13, 34), (13, 34))]
    mt, mc, mi = Mt.al(), Mc.al(), Mi.al(); y = np.arange(h)[:, None]; kn = np.clip(1-np.abs(y-6)/5, 0, 1)+np.clip(1-np.abs(y-h+7)/5, 0, 1); kt = sirt(mt, 22); Hk = 1.6*sirt(mc, 6)*(mt < .5)+3.0*kt+2.2*sirt(mi, 6.5)+1.8*np.sqrt(np.clip(kn, 0, 1))+.07*gur(h, N, 14, r); c, a, p = altin_renk(np.where(mt > .5, 1.5, Hk), r, h, N)
    ic = mt[..., None]; ren = renk*(.55+.55*kt[..., None]**2)+.10*(1-kt[..., None]); c = c*(1-ic)+ren*ic; ii = mi[..., None]; c = c*(1-ii)+hx("efe4cf")*(.62+.42*sirt(mi, 6.5)[..., None])*ii; C[s] = c; A[s] = a*(1-mt)*(1-mi); P[s] = p*(1-mt)*(1-mi)+.12*mt+.28*mi; H[s] = Hk
    # düz dövme altın
    s, h = yer("altin"); q = np.zeros((h, N)); L = r.random((900, 2))*[N, h]; Y, X = np.mgrid[0:h, 0:N]; from scipy.spatial import cKDTree
    LL = np.concatenate([L+[a*N, b*h] for a in (-1, 0, 1) for b in (-1, 0, 1)]); d, _ = cKDTree(LL).query(np.stack([X.ravel(), Y.ravel()], 1), 2); q = np.clip((d[:, 1]-d[:, 0]).reshape(h, N)/14, 0, 1); Hk = .35*q+.12*gur(h, N, 60, r); C[s], A[s], P[s] = altin_renk(Hk*1.2+.2, r, h, N); H[s] = Hk
    # oyma ceviz: gözlü kemer dizisi, içinde rozet
    s, h = yer("oyma"); c, ha, p = ahsap(h, N, r); M = Maske(N, h); ni = Maske(N, h); G = N/12
    for i in range(12):
        x = (i+.5)*G; t = np.linspace(math.pi, 0, 30); ni.cok(np.r_[[(x-G*.36, h-46)], np.stack([x+G*.36*np.cos(t), 96-G*.36*np.sin(t)], 1), [(x+G*.36, h-46)]])
        for k in range(8): a = k*math.pi/4; M.daire(x+27*math.cos(a), 122+27*math.sin(a), 21, ry=9, a=a)
        M.daire(x, 122, 10); [yaprak(M, x+q*20, h-52, -math.pi/2+q*.5, 34, 15) for q in (-1, 1)]; [M.daire((i+j)*G, 40+u, 7) for j in (0,) for u in (0, 18)]
    mn, mm_ = ni.al(), M.al(); y = np.arange(h)[:, None]; kn = np.clip(1-np.abs(y-14)/10, 0, 1)+np.clip(1-np.abs(y-h+22)/12, 0, 1); Hk = 5.0*(1-sirt(mn, 9))+3.6*sirt(mm_, 9)*(mn > .5)+1.6*sirt(mm_, 6)*(mn <= .5)+2.6*np.sqrt(np.clip(kn, 0, 1))+ha; ao = np.clip(.62+(Hk-gf(Hk, 10, mode="wrap"))*.22, .25, 1.15)[..., None]; C[s] = c*ao; H[s] = Hk; P[s] = p+.12*(1-ao[..., 0])
    s, h = yer("ceviz"); C[s], H[s], P[s] = ahsap(h, N, r)
    s, h = yer("porfir"); n = gur(h, N, 150, r); b1 = gur(h, N, 9, r, 2); C[s] = hx("5a2030")*(1+.14*n[..., None])*(1-.20*(b1 < -.6)[..., None])+hx("c9a090")*(.34*np.clip((b1-.75)*3, 0, 1))[..., None]; H[s] = .02*b1; P[s] = .24+.06*np.clip(n, 0, 1)
    # beyaz mermere kakma porfir ve yeşil taş
    s, h = yer("mermer"); dm = np.abs(gur(h, N, 260, r, 5)); c = hx("ddd6c8")*(1+.05*gur(h, N, 90, r)[..., None])*(1-.32*np.exp(-(dm/.018)**2))[..., None]; Hk = np.zeros((h, N)); 
    for i in range(16):
        x = (i+.5)*128; M = Maske(N, h, 2); M.daire(x, h/2, 44) if i % 2 == 0 else M.cok([(x-40, h/2), (x, h/2-62), (x+40, h/2), (x, h/2+62)]); m = M.al(); kb = 1-np.clip(np.abs(edt(m > .5)-1.2)/1.6, 0, 1); g_ = gur(h, N, 6, r, 2)
        tas = hx("5e2430" if i % 2 == 0 else "2f4a38")[None, None]*(1+.22*g_[..., None]); c = c*(1-m[..., None])+tas*m[..., None]; c = c*(1-.45*(kb*(m > .3))[..., None]); Hk -= .12*kb*(m > .3)
    C[s], H[s], P[s] = c, Hk, .30+.10*gur(h, N, 40, r)
    # kızıl deri
    s, h = yer("deri"); L = r.random((5200, 2))*[N, h]; Y, X = np.mgrid[0:h, 0:N]; LL = np.concatenate([L+[a*N, b*h] for a in (-1, 0, 1) for b in (-1, 0, 1)]); d, _ = cKDTree(LL).query(np.stack([X.ravel(), Y.ravel()], 1), 2); q = np.clip((d[:, 1]-d[:, 0]).reshape(h, N)/4, 0, 1); n = gur(h, N, 120, r); C[s] = hx("6d1a1c")*(.72+.30*q[..., None]+.16*n[..., None]); H[s] = .22*q+.2*n; P[s] = .52-.14*q+.10*n
    # eskimiş tunç
    s, h = yer("tunc"); n = gur(h, N, 110, r, 5); m = .55*np.clip((n-.55)*1.3, 0, 1)[..., None]; C[s] = (hx("8a6230")*(1+.12*gur(h, N, 26, r)[..., None]))*(1-m)+(hx("4c5a44")*.55+hx("3a2a1a")*.45)*m; A[s] = .95-.75*m[..., 0]; H[s] = .10*n+.06*gur(h, N, 9, r, 2); P[s] = .34+.36*m[..., 0]
    s, h = yer("mum"); n = gur(h, N, 90, r); C[s] = hx("e6d6ae")*(1+.05*n[..., None]); H[s] = .5*n; P[s] = .42+.06*n
    for a, b in SUS.values():                     # kuşak kenarında iki piksel pay: mip komşu kuşağa bulaşmasın diye kenar satırı sürer
        for z in (H, A, P): z[a:a+3] = z[a+3]; z[b-3:b] = z[b-4]
        C[a:a+3] = C[a+3]; C[b-3:b] = C[b-4]
    gx, gy = np.zeros((N, N)), np.zeros((N, N))
    for a, b in SUS.values(): gx[a:b], gy[a:b] = egim(np.pad(H[a:b], ((2, 2), (0, 0)), mode="edge"), mm)[0][2:-2], egim(np.pad(H[a:b], ((2, 2), (0, 0)), mode="edge"), mm)[1][2:-2]
    kaydet("sus", C, A, gx*.9, gy*.9, P)
# ================================================================ kartal (çift başlı, Palaiologos), haç, Hi-Ro
def kartal(M, x, y, s, f=255, eksi=0, don=0.):
    """yarı boy s; tek renk gölge resim, tüy araları eksi ile kesilir"""
    cd, sd = math.cos(don), math.sin(don); T = lambda a, b: (x+s*(a*cd-b*sd), y+s*(a*sd+b*cd))
    for q in (-1, 1):
        k = lambda P: [T(q*a, b) for a, b in P]
        M.cok(k([(0, -.30), (.13, -.42), (.17, -.60), (.13, -.76), (.20, -.88), (.33, -.90), (.40, -.82), (.56, -.74), (.40, -.70), (.33, -.68), (.32, -.55), (.30, -.40), (.22, -.22), (.24, .20), (.10, .46), (0, .50)]), f)      # baş, gaga, boyun, gövde
        M.cok(k([(.33, -.90), (.24, -.98), (.30, -1.02), (.36, -.98), (.42, -1.02), (.42, -.90)]), f)                                                       # taç
        M.cok(k([(.18, -.26), (.36, -.44), (.58, -.52), (.80, -.50), (.98, -.36), (.92, -.24), (.97, .06), (.86, .00), (.88, .30), (.75, .16), (.73, .44), (.60, .26), (.55, .50), (.44, .28), (.24, .12)]), f)      # kanat
        for a, b, c, d in ((.52, -.34, .88, .00), (.46, -.26, .74, .12), (.40, -.18, .59, .22), (.34, -.12, .45, .24)): M.cizgi(k([(a, b), (c, d)]), s*.035, eksi)
        M.cok(k([(.08, .34), (.20, .30), (.30, .52), (.42, .56), (.46, .66), (.36, .63), (.34, .74), (.27, .64), (.18, .70), (.18, .58)]), f)              # pençe
        M.cok(k([(0, .44), (.08, .44), (.22, .84), (.13, .82), (.10, .96), (.04, .86), (0, 1.0)]), f); M.cizgi(k([(.06, .56), (.10, .82)]), s*.03, eksi)                       # kuyruk
        M.daire(*T(q*.27, -.80), s*.035, eksi)
    for i in range(3): M.cizgi([T(-.12, -.12+i*.16), T(0, -.05+i*.16), T(.12, -.12+i*.16)], s*.03, eksi)
def hac(M, x, y, s, f=255):
    for a in range(4): c, n = math.cos(a*math.pi/2), math.sin(a*math.pi/2); L = 1.35 if a == 1 else 1.; P = [(0, .10), (.62, .15), (1, .30), (1, -.30), (.62, -.15), (0, -.10)]; M.cok([(x+s*(p*L*c-q*n), y+s*(p*L*n+q*c)) for p, q in P], f)
def hiro(M, x, y, s, f=255):
    """Hi-Ro; s: tam boyun yarısı"""
    M.cizgi([(x, y-s), (x, y+s)], s*.17, f)
    for q in (-1, 1): M.cizgi([(x-q*s*.62, y-s*.42), (x+q*s*.62, y+s*.72)], s*.16, f); [M.cizgi([(x+q*s*.62-s*.13*w, y+s*.72+s*.02), (x+q*s*.62+s*.13*w, y+s*.72-s*.0)], s*.07, f) for w in (-1, 1)]
    t = np.linspace(-math.pi/2, math.pi/2, 30); M.cizgi(np.r_[[(x, y-s*.95)], np.stack([x+s*.10+s*.34*np.cos(t), y-s*.62+s*.33*np.sin(t)], 1), [(x, y-s*.29)]], s*.145, f)
# ================================================================ halı: 2,25 m tekrar × 1,60 m; 1024 × 728 düğüm, 2 × 2 piksel
def hali():
    W, Hh = 1024, 728; r = np.random.default_rng(29); mm = 2.2; cm = lambda q: q*10/mm
    R = dict(kir=hx("64151a"), koyu=hx("2a0d18"), mor=hx("43163a"), lac=hx("182646"), alt=hx("c08a35"), kre=hx("d9c69a"), yes=hx("2f4a34"), pem=hx("a8433a")); I = np.zeros((Hh, W), int); ad = list(R); renk = np.array([R[a] for a in ad]); no = {a: i for i, a in enumerate(ad)}; siv = np.zeros((Hh, W), bool)
    def bas(M, a, sirma=False): m = np.asarray(M.im.resize((W, Hh), Image.BOX)) > 127; I[m] = no[a]; siv[m] = sirma
    I[:] = no["kir"]; y = np.arange(Hh); ken = np.minimum(y, Hh-1-y)
    def bant(a, b, c, s=False): m = (ken >= cm(a)) & (ken < cm(b)); I[m] = no[c]; siv[m] = s
    # zemin: madalyon dizisi (dönem 75 cm = 341⅓ düğüm) ve aralarda yıldız
    P = W/3
    for i in range(3):
        x, yy = (i+.5)*P, Hh/2
        def sekiz(q, cr): M = Maske(W, Hh, 2); M.cok([(x+q*math.cos(a), yy+q*math.sin(a)) for a in np.arange(8)*math.pi/4+math.pi/8], 255); return M
        for q, c, s in ((158, "alt", True), (152, "mor", False), (140, "kre", False), (136, "lac", False), (124, "alt", True), (120, "mor", False)): bas(sekiz(q, c), c, s)
        M = Maske(W, Hh, 2); [M.daire(x+130*math.cos(a), yy+130*math.sin(a), 5.2) for a in np.arange(32)*math.pi/16]; bas(M, "pem")
        M = Maske(W, Hh, 2); kartal(M, x+4, yy, 98, don=-math.pi/2); bas(M, "alt", True)
        for sx in (0,):
            for sy in (-1, 1):
                X, Y = i*P, yy+sy*104; M = Maske(W, Hh, 2); M.cok([(X+q*math.cos(a), Y+q*math.sin(a)) for a, q in zip(np.arange(16)*math.pi/8, [40, 24]*8)]); bas(M, "lac"); M = Maske(W, Hh, 2); hac(M, X, Y-2, 19); bas(M, "kre"); M = Maske(W, Hh, 2); [M.cok([(X+52*math.cos(a)+6*math.cos(b), Y+52*math.sin(a)+6*math.sin(b)) for b in np.arange(4)*math.pi/2]) for a in np.arange(8)*math.pi/4]; bas(M, "alt", True)
        M = Maske(W, Hh, 2); hac(M, i*P, yy-2, 24); bas(M, "alt", True)
    # kenar suyu
    bant(0, 1.4, "koyu"); bant(1.4, 4.6, "lac"); bant(4.6, 5.3, "alt", True); bant(5.3, 21.6, "mor"); bant(21.6, 22.3, "alt", True); bant(22.3, 25.5, "lac"); bant(25.5, 26.2, "kre")
    for ust in (0, 1):
        def Y(q): return q if ust == 0 else Hh-q
        M = Maske(W, Hh, 2); [M.cok([(i*16+8+dx, Y(cm(3.0)+dy)) for dx, dy in ((-6, 0), (0, -6), (6, 0), (0, 6))]) for i in range(64)]; bas(M, "kre"); M = Maske(W, Hh, 2); [M.cok([(i*16+dx, Y(cm(23.9)+dy)) for dx, dy in ((-6, 0), (0, -6), (6, 0), (0, 6))]) for i in range(64)]; bas(M, "pem")
        M = Maske(W, Hh, 2); b = cm(21.6-5.3); rinso(M, W, b-8, 128, 5.2, (Y(cm(21.6)) if ust else cm(5.3))+4); bas(M, "alt", True); M = Maske(W, Hh, 2); [M.daire((i+.5)*128+13, (Y(cm(21.6)) if ust else cm(5.3))+b/2-(1 if i % 2 else -1)*b*.03, 5) for i in range(8)]; bas(M, "pem")
    # düğüm başına ton: abraj (atkı boyunca renk dalgası), yün lekesi
    ab = gf(r.standard_normal(Hh), 9)*7; C = renk[I]*(1+.07*ab[:, None, None]*.6+.055*r.standard_normal((Hh, W, 1))+.05*gur(Hh, W, 150, r)[..., None]); ort = np.exp(-((np.arange(Hh)-Hh/2)/(Hh*.20))**2)[:, None]; asin = (np.clip((gur(Hh, W, 70, r, 5)-.42+.35*ort)*1.2, 0, 1)*.40+.10*ort*(.6+.4*gur(Hh, W, 24, r, 3)))[..., None]; C = C*(1-asin)+(C.mean(2, keepdims=True)*.55+hx("7a6448")*.45)*asin
    C = C.repeat(2, 0).repeat(2, 1); h, w = C.shape[:2]; yy, xx = np.mgrid[0:h, 0:w]; ip = .5+.5*np.cos((xx+.5)*math.pi); dg = ((yy % 2 == 1)*.10+(xx % 2 == 1)*.05)[..., None]; C = C*(1.03-dg); hav = gur(h, w, 26, r, 4)
    H = .55*gf(np.where(siv.repeat(2, 0).repeat(2, 1), .0, 1.), 1.2, mode=("nearest", "wrap"))+.35*hav+.10*r.standard_normal((h, w)); gx, gy = egim(H, mm/2, .8); a = np.where(siv.repeat(2, 0).repeat(2, 1), .5+.34*(1-asin[..., 0].repeat(2, 0).repeat(2, 1)), .5)
    kaydet("hali", C, a, gx, gy, np.where(a > .55, .62, .93), 88)
# ================================================================ ipek: 0,5 m kare, iki yöne sarılan mor kemha, sırma madalyon
def ipek():
    N = 1024; r = np.random.default_rng(3); M, K = Maske(N, N), Maske(N, N); 
    for (x, y) in ((N/4, N/4), (3*N/4, 3*N/4), (3*N/4, -N/4), (-N/4, 3*N/4), (N/4, 5*N/4)):
        for q, f in ((232, 255), (222, 0), (212, 255), (178, 0)): M.daire(x, y, q, f)
        [M.daire(x+195*math.cos(a), y+195*math.sin(a), 10, 0) for a in np.arange(24)*math.pi/12]; kartal(M, x, y+6, 142)
    for (x, y) in ((3*N/4, N/4), (N/4, 3*N/4), (N/4, -N/4), (3*N/4, 5*N/4)): hac(M, x, y-6, 62); [yaprak(M, x+78*math.cos(a), y+78*math.sin(a), a, 58, 28) for a in np.arange(4)*math.pi/2+math.pi/4]
    m = M.al(); n = gur(N, N, 200, r); at = r.standard_normal((N, 1))*.03; at2 = r.standard_normal((1, N))*.02; yy, xx = np.mgrid[0:N, 0:N]; dam = Maske(N, N); [dam.daire(i*64+32*(j % 2), j*64, 9) for i in range(17) for j in range(17)]; d = dam.al()*(1-m)
    C = (hx("47153a")[None, None]*(1+.10*n[..., None]+at[..., None]+at2[..., None])*(1+.30*d[..., None])); s = m[..., None]; ipl = .5+.5*np.sin((xx+yy)*math.pi/3.); C = C*(1-s)+hx("c4913c")*(.70+.34*ipl[..., None])*(1+.08*n[..., None])*s; ken = np.clip(np.abs(gf(m, 2.2)-gf(m, .8))*3, 0, .6)[..., None]; C *= 1-ken
    H = .55*sirt(m, 5)+.05*ipl*m+.03*np.sin(xx*math.pi/2)*(1-m); gx, gy = egim(H, 500/N, .9); kaydet("ipek", C, .5+.45*m, gx, gy, .46+.02*n-.06*m)
# ================================================================ sancak: 1,2 × 3,0 m; saçak ağda
def sancak():
    W, Hh = 1024, 2560; r = np.random.default_rng(11); cm = W/120; M = Maske(W, Hh, 2); k = lambda q: q*cm
    cer = np.zeros((Hh, W)); y, x = np.mgrid[0:Hh, 0:W]; e = np.minimum(np.minimum(x, W-1-x), np.minimum(y, Hh-1-y))/cm
    # kenar suyu: kıvrım dal (yatay çizilir, yanlara döndürülür)
    def suyu(L): q = Maske(L, int(k(9)), 2); rinso(q, L, k(9)-6, L/round(L/k(13)), 5.5, 3); return q.al()
    b = int(k(9)); u = suyu(W); yn = suyu(Hh); m = np.zeros((Hh, W)); a0 = int(k(1.6)); m[a0:a0+b] = u; m[Hh-a0-b:Hh-a0] = u[::-1]; m[a0+b:Hh-a0-b, a0:a0+b] = yn.T[a0+b:Hh-a0-b]; m[a0+b:Hh-a0-b, W-a0-b:W-a0] = yn.T[a0+b:Hh-a0-b, ::-1]
    m = np.maximum(m, ((e > .5) & (e < 1.3)) | ((e > 11.0) & (e < 11.9)))
    X, Y = W/2, k(98); 
    for g in range(44): a = g*2*math.pi/44; yaprak(M, X+k(32)*math.cos(a), Y+k(32)*math.sin(a), a+math.pi/2+(.5 if g % 2 else -.5)*(1 if math.cos(a) > 0 else -1), k(7), k(3.0), 1)
    t = np.linspace(0, 2*math.pi, 90); M.cizgi(np.stack([X+k(32)*np.cos(t), Y+k(32)*np.sin(t)], 1), k(1.1)); hiro(M, X, Y, k(22)); [M.daire(X+k(25.4)*math.cos(a), Y+k(25.4)*math.sin(a), k(.8)) for a in np.arange(28)*math.pi/14]
    kartal(M, X, k(204), k(33)); [hac(M, W/2+q*k(33), k(z), k(5)) for q in (-1, 1) for z in (30, 160, 262)]; hac(M, W/2, k(36), k(7)); hac(M, W/2, k(262), k(6)); m = np.maximum(m, M.al())
    D = Maske(W, Hh, 1); P = W/8
    for i in range(9):
        for j in range(21): D.daire((i+.5*(j % 2))*P, j*P, P*.40); D.daire((i+.5*(j % 2))*P, j*P, P*.32, 0); hac(D, (i+.5*(j % 2))*P, j*P-3, P*.17)
    d = D.al()*(1-np.clip(gf(m, 6)*3, 0, 1)); n = gur(Hh, W, 340, r); at = gf(r.standard_normal((Hh, 1)), (1.2, 0))*.10; zem = hx("4c1540")[None, None]*(1+.10*n[..., None]+at[..., None]); kb = ((e > 1.3) & (e < 11.0))[..., None]; zem = np.where(kb, hx("5e141c")*(1+.10*n[..., None]+at[..., None]), zem); C = zem*(1+.34*d[..., None]*(1-kb))
    ipl = .5+.5*np.sin((x*.55+y)*math.pi/2.6+2*gur(Hh, W, 60, r, 2)); s = m[..., None]; C = C*(1-s)+hx("cf9b42")*(.66+.36*ipl[..., None])*(1+.07*n[..., None])*s; ken = np.clip(np.abs(gf(m, 2.6)-gf(m, .9))*3.2, 0, .65)[..., None]; C *= 1-ken
    sol = np.clip((gur(Hh, W, 260, r, 5)-.1), 0, 1)[..., None]*.20+.10*np.clip((y/Hh-.86)/.14, 0, 1)[..., None]; C = C*(1-sol)+(C*.6+hx("6a5a48")*.25)*sol
    H = .9*sirt(m, 7, False)+.07*ipl*m+.05*d; gx, gy = egim(H, 10/cm, .8, False); kaydet("sancak", C, .5+.45*m, gx, gy, .50+.02*n-.08*m, 88)
if __name__ == "__main__":
    for s in sys.argv[1:] or ["sus"]: globals()[s]()
