# kor_kut.py [ad,ad] — koridorun ortak malzeme kareleri (numpy; kendiliğinden döşenir): kut_out/<ad>_{renk,orm,normal}.png
#   Odanın yordamlı malzemelerinin (bmalz.py) aynı tarifi. Boyanabilen kareler gri (doğrusal ortalama 0,45); rengi parçanın köşe rengi verir.
import sys, os, numpy as np
from PIL import Image, ImageDraw
OUT = "/root/is/blender/buro/kut_out/"; ORT = 0.45; RN = np.random.default_rng(1977)
hx = lambda h: np.array([((int(h[i:i+2],16)/255+0.055)/1.055)**2.4 if int(h[i:i+2],16)/255 > 0.04045 else int(h[i:i+2],16)/255/12.92 for i in (0,2,4)], np.float32)
srgb = lambda a: np.where(a <= 0.0031308, a*12.92, 1.055*np.maximum(a,1e-8)**(1/2.4)-0.055)
def gur(N, bx, by=None, us=0.0, okt=1):
    """döşenir gürültü 0..1 (ortalama 0,5, sapma ~0,16): bx, by piksel cinsinden özellik boyu; okt>1: ince oktavlar"""
    by = by or bx; fx = np.fft.fftfreq(N)[None,:]; fy = np.fft.fftfreq(N)[:,None]; t = np.zeros((N,N),np.float32)
    for k in range(okt):
        w = np.fft.fft2(RN.standard_normal((N,N))); a = np.real(np.fft.ifft2(w*np.exp(-((fx*bx/2**k)**2+(fy*by/2**k)**2)*4.0))); t += (a/a.std())*(0.55**k)
    return np.clip(0.5+0.16*t/t.std(),0,1).astype(np.float32)
def ara(v,a,b,c=0.,d=1.): t = np.clip((v-a)/(b-a),0,1); return c+(d-c)*(t*t*(3-2*t))
def kar(f,a,b): f = f[...,None] if np.ndim(f) == 2 else f; return a*(1-f)+b*f
def yaz(ad, renk, puruz, yuk=None, m=1.0, metal=0.0, mpp=0.001):
    """renk: doğrusal (N,N,3) ya da (N,N); yuk: yükseklik m; mpp: metre/piksel"""
    N = puruz.shape[0]; renk = np.repeat(renk[...,None],3,2) if renk.ndim == 2 else renk
    Image.fromarray((np.clip(srgb(renk),0,1)*255+0.5).astype(np.uint8)).save(OUT+ad+"_renk.png")
    Image.fromarray((np.clip(np.stack([np.ones_like(puruz),puruz,np.full_like(puruz,metal) if np.isscalar(metal) else metal],-1),0,1)*255+0.5).astype(np.uint8)).save(OUT+ad+"_orm.png")
    if yuk is None: n = np.zeros((N,N,3),np.float32); n[...,2] = 1
    else: gx = (np.roll(yuk,-1,1)-np.roll(yuk,1,1))/(2*mpp); gy = (np.roll(yuk,-1,0)-np.roll(yuk,1,0))/(2*mpp); n = np.stack([-gx,gy,np.ones_like(gx)],-1); n /= np.linalg.norm(n,axis=-1,keepdims=True)
    Image.fromarray(((n*0.5+0.5)*255+0.5).astype(np.uint8)).save(OUT+ad+"_normal.png"); print("KUT",ad,N,"ort",renk.reshape(-1,3).mean(0).round(3),flush=True)
def orta(a): return a*(ORT/a.mean())
def ahsap(N=2048,S=2.0):      # damar x boyunca; ahs() ile aynı kat sayılar
    p = N/S; y = (np.arange(N,dtype=np.float32)/p)[:,None]; bk = gur(N,p*0.55,p*0.16,okt=2); bk2 = gur(N,p*0.9,p*0.35); hal = np.sin((y+0.16*(bk-0.5)*2.2+0.10*(bk2-0.5)*2)*2*np.pi*24/S); hal = ara(hal,-0.6,1.1)
    lif = gur(N,p*0.24,p*0.011,okt=2); inc = gur(N,p*0.34,p*0.005); leke = gur(N,p*0.20,okt=2); a = np.ones((N,N),np.float32)*1.16; k = lambda f,a,b: a*(1-f)+b*f
    a = k(hal*0.42,a,0.62); a = k(ara(lif,0.32,0.70,0.36,0.),a,0.50); a = k(ara(inc,0.46,0.66,0.,0.20),a,0.52); a = k(ara(leke,0.50,0.75,0.,0.22),a,0.52); g = ara(gur(N,p*0.05,p*0.0035),0.70,0.80,0.,0.30); a = k(g,a,0.40)
    yaz("ahsap",orta(a),0.40+0.13*ara(leke,0.3,0.7)+0.05*(1-lif),lif*0.00020-g*0.0003,mpp=S/N)
def boya(N=1024,S=1.0):
    p = N/S; g = gur(N,p*0.22,okt=2); g2 = gur(N,p*0.06,okt=2); f = gur(N,p*0.30,p*0.006); a = 1+0.16*(g-0.5)*2*0.6-0.10*ara(g2,0.58,0.82)+0.05*(f-0.5); yaz("boya",orta(a),0.42+0.12*ara(g2,0.3,0.7),f*0.00010,mpp=S/N)
def petrol(N=2048,S=2.0):      # lak(): dikey fırça, solma, çizik, vuruk
    p = N/S; c = hx("30595b"); g = gur(N,p*0.42,okt=2); fz = gur(N,p*0.011,p*0.42,okt=2); so = gur(N,p*0.16,p*0.30,okt=3); u = gur(N,p*0.05,okt=3); a = kar(ara(g,0.30,0.70),c*0.80,c*1.18); a = kar(ara(fz,0.42,0.72,0.,0.30),a,c*1.42); a = kar(ara(so,0.56,0.78,0.,0.26),a,c*1.60*np.array([1.22,1.0,0.92],np.float32))
    v = ara(u,0.845,0.875); a = kar(v*0.75,a,hx("7d6a4a")); cz = ara(gur(N,p*0.004,p*0.10),0.90,0.96); a = kar(cz*0.35,a,c*2.0); yaz("petrol",a,0.38+0.14*g+0.10*v,fz*0.00016-v*0.0004,mpp=S/N)
def siva(N=1024,S=3.0):
    p = N/S; g = gur(N,p*0.7,okt=3); g2 = gur(N,p*0.18,okt=3); mala = gur(N,p*0.30,p*0.07,okt=2); a = 1+0.10*(g-0.5)*2; a = a*(1-0.07*ara(mala,0.36,0.66)); a = a*(1-0.12*ara(g2,0.56,0.80)); yaz("siva",orta(a),0.82+0.06*g2,mala*0.0010,mpp=S/N)
def duvar(N=2048,S=2.1):      # duvark(): 0,42 x 0,70 m raport; dikey evre 1,03 m
    p = N/S; im = Image.open("/root/is/blender/buro/duvark.png").convert("L"); w, h = round(0.42*p), round(0.70*p); im = np.asarray(im.resize((w*4,h*4),Image.LANCZOS),np.float32)/255; D = np.zeros((N,N),np.float32)
    yy = (np.arange(N)[::-1]+0.5)/p; xx = (np.arange(N)+0.5)/p; u = (xx/0.42)%1; v = 1-((yy-1.03)/0.70)%1; D = im[np.minimum((v*im.shape[0]).astype(int),im.shape[0]-1)][:,np.minimum((u*im.shape[1]).astype(int),im.shape[1]-1)]
    c = hx("d8c69c"); g = gur(N,p*0.7,okt=3); g2 = gur(N,p*0.20,okt=3); k = D*ara(g2,0.28,0.66,1.0,0.60); a = kar(ara(g,0.32,0.70),c*0.90,c*1.05); a = kar(k*0.56,a,c*np.array([0.50,0.40,0.29],np.float32)); a = kar(ara(g2,0.58,0.80,0.,0.10),a,c*0.62); yaz("duvar",a,0.86-0.20*k,k*0.0005,mpp=S/N)
def karo(N=2048,S=2.0):      # 25 cm vinil dama: krem ve koyu bal; mermer damar, aşınmış cila
    p = N/S; q = round(0.25*p); i = np.arange(N)//q; dm = ((i[None,:]+i[:,None])%2).astype(np.float32); xs = np.arange(N)%q; d = np.minimum(np.minimum(xs[None,:]+0*xs[:,None],(q-1-xs)[None,:]+0*xs[:,None]),np.minimum(xs[:,None]+0*xs[None,:],(q-1-xs)[:,None]+0*xs[None,:])); dz = (d < 1.2).astype(np.float32)
    dam = gur(N,p*0.05,p*0.012,okt=3); dt = dam.T.copy(); dam = np.where(((i[None,:]*3+i[:,None]*5)%4 < 2),dam,dt); g = gur(N,p*0.5,okt=3); ks = 8; rs = RN.random((ks,ks)); rv = rs[i[:,None]%ks,i[None,:]%ks]; ciz = ara(gur(N,p*0.004,p*0.08),0.86,0.92)+ara(gur(N,p*0.08,p*0.004),0.86,0.92)
    a1 = kar(ara(dam,0.45,0.62),hx("c9b88e"),hx("a08a62")); a2 = kar(ara(dam,0.45,0.62),hx("4c3a2a"),hx("6d5538")); a = kar(dm,a1,a2); a = a*(0.90+0.18*rv[...,None]); a = kar(ara(g,0.45,0.78,0.,0.24),a,hx("4a4032")); a = kar(ciz*0.12,a,hx("d8ceb4")); a = kar(dz*0.8,a,hx("1c1712")); yaz("karo",a,0.24+0.18*ara(g,0.35,0.75)+0.35*dz+0.05*ciz,-dz*0.0006+0*g,mpp=S/N)
def parke(N=2048,S=1.92):      # balıksırtı meşe: tahta 0,08 x 0,48
    p = N/S; w = 0.08; L = 0.48; X, Y = np.meshgrid((np.arange(N)+0.5)/p,(np.arange(N)+0.5)/p); r = np.sqrt(0.5); K = int(round(L/w))
    # dik açılı balıksırtı ızgarası (45° döndürülmeden): hücre w; (i+j)//... kuralı
    i = np.floor(X/w).astype(int); j = np.floor(Y/w).astype(int); t = (i-j)%(2*K); yat = t < K      # yatay tahta: satır j, baş kolon i-t
    bi = np.where(yat,i-t,i); bj = np.where(yat,j,j-(2*K-1-t)); M_ = int(round(S/w)); kn = ((bi%M_)*131+(bj%M_)*17+yat*7)%997; rv = RN.random(997)[kn]; rv2 = RN.random(997)[(kn*7)%997]
    al = np.where(yat,X-bi*w,Y-bj*w)%S; en = np.where(yat,Y-bj*w,X-bi*w)%S; d = np.minimum(np.minimum(al,L-al),np.minimum(en,w-en)); dz = ara(d,0.0004,0.0016,1.,0.)
    wood = np.asarray(Image.open(OUT+"ahsap_renk.png").convert("L"),np.float32)/255; wood = wood**2.2; wood = wood/wood.mean(); W = wood.shape[0]; sx = ((al+rv*1.7)*W/2.0).astype(int)%W; sy = ((en+rv2*1.9)*W/2.0).astype(int)%W; dm = wood[sy,sx]
    c = hx("7a4c2a"); a = c*(dm[...,None]**0.9)*(0.72+0.55*rv[...,None]); g = gur(N,p*0.5,okt=3); a = a*(1-0.18*ara(g,0.5,0.8)[...,None]); a = kar(dz*0.85,a,hx("140b06")); yaz("parke",a,0.34+0.14*ara(g,0.35,0.75)+0.10*rv+0.3*dz,-dz*0.0005,mpp=S/N)
def yolluk(N=2048,S=1.5):      # bordo zemin, altın ve krem bordür, baklava göbek (kut/buro_liste.py); ilmek adımı 9,4 mm
    p = N/S; q = lambda v: np.floor(v/0.0094+1e-6)*0.0094; X, Y = np.meshgrid((np.arange(N)+0.5)/p,(np.arange(N)+0.5)/p); x, y = q(X), q(Y); u = 0.75-np.abs(x-0.75); yy = np.abs(y%0.75-0.375); y3 = np.abs(y%0.125-0.0625); BR, KO, AL, LA, KR = [hx(h) for h in ("6d1a1c","3c0f14","b98a34","1d2f4a","d9c89a")]; al = lambda v,a,b: ((v > a) & (v < b)).astype(np.float32); alt = lambda v,a: (v < a).astype(np.float32)
    r = u*1.15+yy; A = np.zeros((N,N,3),np.float32)+KO; f = lambda k,A,c: A*(1-k[...,None])+c*k[...,None]
    A = f(alt(r,0.351),A,BR); A = f(al(r,0.335,0.352),A,AL); A = f(alt(r,0.236),A,LA); A = f(al(r,0.222,0.237),A,KR); A = f(alt(r,0.131),A,BR); A = f(al(r,0.120,0.131),A,AL); A = f(alt(r,0.046),A,KR); r2 = np.abs(u-0.40)*1.15+(0.375-yy); A = f(alt(r2,0.111),A,LA); A = f(al(r2,0.098,0.111),A,AL); A = f(alt(r2,0.041),A,KR)
    b = np.zeros_like(A)+LA; b = f(alt(np.abs(u-0.63)+y3,0.053),b,AL); b = f(alt(np.abs(u-0.63)+y3,0.025),b,BR); A = f((u > 0.55).astype(np.float32),A,b)
    for s,e in ((0.549,0.561),(0.700,0.712)): A = f(al(u,s,e),A,KR)
    A = f((u > 0.712).astype(np.float32),A,BR); A = f((u > 0.736).astype(np.float32),A,AL); t = gur(N,p*0.004,okt=2); g = gur(N,p*0.35,okt=3); orta_ = ara(np.abs(X-0.75),0.05,0.40,0.22,0.); il = 0.5+0.5*np.cos(2*np.pi*Y*106.67); A = A*(0.80+0.32*(t[...,None]))*(0.90+0.10*il[...,None]); A = kar(ara(g,0.45,0.8,0.,0.20)+orta_*0.7,A,hx("6a5a48")); yaz("yolluk",A,np.full((N,N),0.95,np.float32),(t*0.7+il*0.5)*0.0006,mpp=S/N)
def metal(N=512,S=1.0):
    p = N/S; g = gur(N,p*0.25,okt=2); g2 = gur(N,p*0.07,okt=2); a = 0.90+0.20*g; a = a*(1-0.22*ara(g2,0.58,0.80)); yaz("metal",orta(a),0.30+0.14*ara(g2,0.35,0.75),None,metal=1.0)
def deri(N=1024,S=0.6):
    p = N/S; n = 2600; P = RN.random((n,2))*N; from_ = np.concatenate([P+np.array([a,b])*N for a in (-1,0,1) for b in (-1,0,1)]); from scipy.spatial import cKDTree
    X, Y = np.meshgrid(np.arange(N),np.arange(N)); d, _ = cKDTree(from_).query(np.stack([X.ravel(),Y.ravel()],1),k=2); v = ((d[:,1]-d[:,0])/(N/np.sqrt(n))).reshape(N,N).astype(np.float32); g = gur(N,p*0.22,okt=2); a = 0.80+0.40*g; a = a*(1-0.30*ara(v,0.0,0.16,1.,0.)); yaz("deri",orta(a),0.42+0.12*g+0.10*ara(v,0.,0.16,1.,0.),ara(v,0.,0.30)*0.0004,mpp=S/N)
def kumas(N=512,S=0.5):
    p = N/S; X, Y = np.meshgrid(np.arange(N),np.arange(N)); q = 2*np.pi*64/N; il = 0.5+0.25*(np.cos(X*q)*np.sign(np.sin(Y*q/2+1e-3))+np.cos(Y*q)*np.sign(np.sin(X*q/2+1e-3))); g = gur(N,p*0.10,okt=2); a = (0.80+0.35*il)*(0.86+0.28*g); yaz("kumas",orta(a),np.full((N,N),0.93,np.float32),il.astype(np.float32)*0.0005,mpp=S/N)
def fayans(N=1024,S=1.2):      # 15 cm sırlı fayans, derz; her karoda ton farkı, sırda dalga
    p = N/S; q = N//8; i = np.arange(N)//q; xs = np.arange(N)%q; e = np.minimum(xs,q-1-xs); d = np.minimum(e[None,:]+0*e[:,None],e[:,None]+0*e[None,:]).astype(np.float32); dz = ara(d,1.4,2.4,1.,0.); pah = ara(d,2.4,8.0); rv = RN.random((8,8))[i[:,None],i[None,:]]; g = gur(N,p*0.07,okt=2); a = (0.86+0.30*rv)*(0.94+0.12*g)*(0.90+0.10*pah); c = np.repeat(orta(a)[...,None],3,2); c = kar(dz,c,hx("cfc4a8")*1.0); yaz("fayans",c,0.16+0.10*g+0.6*dz,pah*0.0012+g*0.0010-dz*0.0008,mpp=S/N)
HEPSI = (ahsap,boya,petrol,siva,duvar,karo,parke,yolluk,metal,deri,kumas,fayans)
if __name__ == "__main__":
    os.makedirs(OUT,exist_ok=True); sec = sys.argv[1].split(",") if len(sys.argv) > 1 else None; [f() for f in HEPSI if not sec or f.__name__ in sec]
