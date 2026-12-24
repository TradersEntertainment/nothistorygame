#!/usr/bin/env python3
"""doku_mermer.py (F2, KARAR 12): mermer katmanı (4) → assets/ist3d/bizans/doku/ist_renk.webp
Eski katmanda damar tek, ince, koyu çizgiydi (en koyusu ortalamanın yarısı): iki kör göz de "çatlak" okudu. Yeni: Marmara mermeri; geniş, bir yanı yumuşak
gri kuşaklar, aralarında dallanıp sönen ince damarlar ve açık kalsit; en koyu yer ortalamanın 0,78'i. Ortalama renk aynen korunur (gölgelendirici ORT[4]'e böler).
  python3 doku_mermer.py [onizleme.jpg]      öbür 23 katman yalnız yeniden sıkıştırılır (nitelik 95)"""
import os, sys, numpy as np
from PIL import Image
D = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../assets/ist3d/bizans/doku")); N = 1024
ORT = np.array([.6208, .6090, .5815])
r = np.random.default_rng(1453); ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
f = np.fft.fftfreq(N)*N; F = np.hypot(f[:, None], f[None]); FX, FY = f[None], f[:, None]
def gur(f0, us=2., yas=None):
    """döşenebilir gürültü, tepe sıklığı f0 (karo başına); yas=(açı, oran): yönlü (damar boyunca uzun)"""
    K = F if yas is None else np.hypot((FX*np.cos(yas[0])+FY*np.sin(yas[0]))*yas[1], -FX*np.sin(yas[0])+FY*np.cos(yas[0]))
    g = np.fft.ifft2(np.fft.fft2(r.standard_normal((N, N)))*np.where(K > .3, (np.maximum(K, .3)/f0)**1.5/(1+(K/f0)**2)**(.75+us/2+.5), 0)).real; return g/g.std()
v, u = np.mgrid[0:N, 0:N]/N
ACI = np.arctan2(1, 2)                                    # kuşak yönü: s = u + 2v tam sayı katsayı, karoda dikiş yok
egri = .034*gur(1.3)+.011*gur(4)+.0028*gur(14)
def kusak(n, en, sert, kay=0., kat=1):
    """n kuşak: s üzerinde rasgele yer, en; bir yanı yumuşak, öbür yanı 'sert' pay ile daha dik; boyunca solar"""
    s = kat*(u+2*v)+kay+egri*(1+.6*(kat-1)); g = np.zeros((N, N))
    for k in range(n):
        m = (k+r.uniform(.15, .85))/n; w = en*r.uniform(.45, 1.5); d = (s-m+.5) % 1-.5
        g = np.maximum(g, np.where(d > 0, np.exp(-(d/w)**2), np.exp(-(d/(w*sert))**2))*r.uniform(.45, 1)*ss(np.roll(sol, int(r.integers(N)), int(r.integers(2))), -1.1, .9))
    return g
sol = gur(2.2, yas=(ACI+np.pi/2, 2.6))
genis = kusak(6, .030, .55); orta = kusak(11, .0085, .5, .37); ince = kusak(13, .0024, .8, .71)
# dallar: kuşaktan ayrılan, eğik, kesik ağ; |gürültü| sıfır çizgisi, yalnız kuşak yakınında
ag = lambda f0, w: np.exp(-(np.abs(gur(f0, 2.6, (ACI+.9, 1.5)))/w)**1.3)
yakin = ss(genis+.8*orta+.35*gur(3), .15, .95); dal = ag(4.5, .055)*yakin*ss(gur(5), -.2, 1.); dal2 = ag(8, .05)*ss(gur(3.5), .1, 1.3)
kal = ag(3.2, .20)*ss(gur(4), .0, 1.4)                   # açık kalsit
bulut = .55*gur(3, 1.6, (ACI+np.pi/2, 1.8))+.30*gur(9, 1.8)+.13*gur(40, 1.6)
L = .017*bulut-.112*genis-.072*orta-.050*ince*(.5+.5*yakin)-.045*dal-.022*dal2+.016*kal*(1-genis)
L = np.where(L < -.055, -.055-(1-np.exp(-(-.055-L)/.075))*.075, L)                    # üst üste binen damarlar kararmaz: taban ≈ −0,13
c = np.array([1., .99, .955])[None, None]*L[..., None]; sic = .008*gur(2, 1.8)[..., None]*np.array([1., .25, -1.]); so = (genis+.6*orta)[..., None]*np.array([-.010, -.002, .012])
R = c+sic+so; R += ORT-R.mean((0, 1)); R8 = np.clip(np.rint(R*255+r.uniform(-.35, .35, (N, N, 1))), 0, 255).astype(np.uint8)
print("ort", (R8.reshape(-1, 3).mean(0)/255).round(4), "std", R8.reshape(-1, 3).std(0).round(1), "en koyu %.3f" % (np.percentile(R8[..., 1], .1)/255/ORT[1]))
if len(sys.argv) > 1:
    o = Image.new("RGB", (2*N, 2*N)); [o.paste(Image.fromarray(R8), (i*N, j*N)) for i in (0, 1) for j in (0, 1)]; o.resize((1400, 1400), 1).save(sys.argv[1], quality=90)
else:
    s = Image.open(f"{D}/ist_renk.webp").convert("RGB"); s.paste(Image.fromarray(R8), (0, N)); s.save(f"{D}/ist_renk.webp", quality=95, method=4); print(os.path.getsize(f"{D}/ist_renk.webp")//1024, "KB")
