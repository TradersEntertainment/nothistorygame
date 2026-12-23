# zemin_katman.py : mevzinin dört zemin katmanı SIFIRDAN, yükseklikten (numpy). Renk, normal ve kuytu aynı biçimden çıkar: boyayla çizilmiş iz, çatlak yok.
#   python3 zemin_katman.py [önizleme.jpg] → /root/is/cikti/katman_renk.png (RGBA, A yükseklik) + katman_normal.png ; 2×2: 0 kesekli toprak, 1 ezilmiş yol, 2 samanlı, 3 taşlı döküntü
# Bir karo 2,1 m = 1024 px (2 mm/px), her yönde döşenir. Yükseklik birimi px (yatayla aynı): eğim gerçek.
import sys, numpy as np
from scipy.ndimage import gaussian_filter as gf, map_coordinates
from PIL import Image
N = 1024; Y, X = np.mgrid[0:N,0:N].astype(np.float32)
def fbm(rng, ilk, son, us=1.0):
    """döşenen gürültü: bandı [ilk, son] çevrim/karo; ort 0, std 1"""
    f = np.fft.rfft2(rng.standard_normal((N,N))); ky = np.fft.fftfreq(N)*N; kx = np.fft.rfftfreq(N)*N; k = np.hypot(ky[:,None],kx[None,:])
    f *= np.where((k >= ilk)&(k <= son),1.0/np.maximum(k,1e-3)**(1.0+us),0); g = np.fft.irfft2(f,(N,N)); return ((g-g.mean())/g.std()).astype(np.float32)
bul = lambda a,s: gf(a,s,mode="wrap")
sm = lambda a,b,x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
class Yer:
    def __init__(s, taban): s.h = taban.astype(np.float32).copy(); s.t = np.zeros((N,N),np.float32); s.r = np.zeros((N,N),np.int8); s.zem = s.h.copy(); q = np.random.default_rng(7); s.wx,s.wy,s.wh = fbm(q,24,130,0.5),fbm(q,24,130,0.5),fbm(q,30,200,0.3)
    def koy(s, x, y, R, sekil, ton, tur):
        w = int(np.ceil(R*1.7))+2; ix = np.arange(int(x)-w,int(x)+w+1); iy = np.arange(int(y)-w,int(y)+w+1); I = np.ix_(iy%N,ix%N)
        dx, dy = np.meshgrid(ix-x,iy-y); e = min(R*0.13,0.95) if tur == 1 else 0.0; dx,dy = dx+s.wx[I]*e,dy+s.wy[I]*e; g = sekil(dx,dy)+s.wh[I]*e*0.36; g[np.hypot(dx,dy) > R*1.5] = -99; g += float(s.zem[int(y)%N,int(x)%N]); m = g > s.h[I]
        a = s.h[I]; a[m] = g[m]; s.h[I] = a; a = s.t[I]; a[m] = ton; s.t[I] = a; a = s.r[I]; a[m] = tur; s.r[I] = a
def kesek(rng, R, H):
    """kuru toprak topağı: yontuk yüzlü, tepesi yatık, dibi toprağa gömülü"""
    n = rng.integers(5,8); a = np.sort(rng.uniform(0,2*np.pi,n)+np.arange(n)*2*np.pi/n)*0.5+np.arange(n)*np.pi/n; c = R*rng.uniform(0.72,1.10,n); e = H/R*rng.uniform(1.3,2.6,n); tx,ty = rng.uniform(-0.28,0.28,2)
    def f(dx,dy):
        q = H*0.13; g = np.exp(-(H*0.88+tx*dx+ty*dy)/q)          # yumuşak en-küçük: köşeler ovulmuş toprak gibi yuvarlak
        for i in range(n): g = g+np.exp(np.clip(-(c[i]-dx*np.cos(a[i])-dy*np.sin(a[i]))*e[i]/q,-60,60))
        return np.minimum(-q*np.log(g),H*2.4*(1.42-np.hypot(dx,dy)/R))-H*0.20
    return f
def tas(rng, R, H):
    q = rng.uniform(0,np.pi); o = rng.uniform(0.62,0.95); f3 = rng.uniform(0,6.28); u,v = np.cos(q),np.sin(q)
    def f(dx,dy):
        p,r = dx*u+dy*v,(-dx*v+dy*u)/o; d = np.hypot(p,r)/R; d = d*(1+0.07*np.cos(3*np.arctan2(r,p)+f3)); return H*np.sqrt(np.clip(1-d**2.4,0,1))-H*0.30-np.where(d >= 1,99,0)
    return f
TAS = np.array([[0.50,0.455,0.39],[0.58,0.535,0.46],[0.43,0.375,0.31],[0.62,0.575,0.50],[0.50,0.40,0.305],[0.40,0.37,0.335]],np.float32)
def yapi(rng, yer, alan, nb, no, nk, nt, Rb=(13,27), Rt=(5,11)):
    """alan: öbek ağırlığı; nb iri kesek, no orta, nk ufak (irilerin dibine dökülür), nt çakıl"""
    P = alan.ravel()/alan.sum(); sec = lambda k: [(i%N,i//N) for i in rng.choice(N*N,k,p=P)]
    L = [(x+0.5,y+0.5,rng.uniform(*Rb)*(0.75+0.5*rng.random()**2)) for x,y in sec(nb)]
    for x,y,R in L: yer.koy(x,y,R,kesek(rng,R,R*rng.uniform(0.42,0.66)),rng.normal(0,1),1)
    M = [(x+0.5,y+0.5,rng.uniform(5.0,11.0)) for x,y in sec(no//2)]
    for i in range(no-no//2): x,y,R = L[rng.integers(len(L))]; a = rng.uniform(0,6.283); d = R*(1.0+rng.exponential(0.75)); M.append((x+np.cos(a)*d,y+np.sin(a)*d,rng.uniform(4.0,9.0)))
    for x,y,R in M: yer.koy(x,y,R,kesek(rng,R,R*rng.uniform(0.45,0.72)),rng.normal(0,1),1)
    U = L+M
    for i in range(nk): x,y,R = U[rng.integers(len(U))]; a = rng.uniform(0,6.283); d = R*(0.9+rng.exponential(0.9)); r = rng.uniform(1.6,3.6); yer.koy(x+np.cos(a)*d,y+np.sin(a)*d,r,kesek(rng,r,r*rng.uniform(0.5,0.8)),rng.normal(0,1),1)
    for x,y in sec(nt): R = rng.uniform(*Rt)*(0.7+0.6*rng.random()**3); yer.koy(x+0.5,y+0.5,R,tas(rng,R,R*rng.uniform(0.5,0.8)),rng.integers(0,len(TAS)),2)
def catlak(rng, n, kal, der, mas):
    """gerçek oluk: döşenen Voronoi sınırı, bükülmüş; yalnız `mas` olan yerde"""
    p = rng.uniform(0,N,(n,2)); wx,wy = X+fbm(rng,3,40,0.6)*7,Y+fbm(rng,3,40,0.6)*7; d1 = np.full((N,N),1e9,np.float32); d2 = d1.copy()
    for a,b in p:
        d = np.hypot((wx-a+N/2)%N-N/2,(wy-b+N/2)%N-N/2); k = d < d1; d2 = np.where(k,d1,np.minimum(d2,d)); d1 = np.where(k,d,d1)
    u = d2-d1; g = kal*sm(0.25,0.8,mas); return -der*(1-sm(0.0,1.0,u/np.maximum(g,0.3)))*sm(0.1,0.5,mas)
def bitir(rng, yer, renk, oran, ton_g=0.05, dip=0.30):
    h = yer.h; hy = bul(h,0.7)                   # kenarlar hafif yuvarlak, yine de net
    dy,dx = (np.roll(hy,-1,0)-np.roll(hy,1,0))/2,(np.roll(hy,-1,1)-np.roll(hy,1,1))/2; nn = np.stack([-dx,-dy,np.ones_like(dx)],-1); nn /= np.linalg.norm(nn,axis=-1,keepdims=True)
    ao = 1.0-np.clip((bul(h,2.2)-h)*0.16,-0.10,0.42)-np.clip((bul(h,7)-h)*0.055,-0.12,0.34)-np.clip((bul(h,22)-h)*0.018,-0.08,0.18)
    c = np.asarray(renk,np.float32)[None,None]*(1+fbm(rng,1,7,0.8)[...,None]*np.array([0.055,0.055,0.050])+fbm(rng,60,300,0.0)[...,None]*0.016)
    k = yer.r == 1; c = np.where(k[...,None],c*(1.055+ton_g*np.clip(yer.t,-2,2)[...,None]*np.array([1,0.98,0.93])),c)
    k = yer.r == 2; ts = TAS[np.clip(yer.t,0,len(TAS)-1).astype(int)]*(1+fbm(rng,20,120,0.5)[...,None]*0.03); c = np.where(k[...,None],ts*oran,c)
    c = c*(1+np.clip(nn[...,2:3]-0.86,-0.5,0.14)*0.35)          # dik yüz bir ton koyu
    ko = np.clip(ao,0.30,1.14)[...,None]; c = c*(ko**np.array([0.95,1.02,1.10]))      # kuytu soğumaz, kızıl kahveye koyulur
    return h,nn,c
def saman(rng, yer, n, mas):
    P = mas.ravel()/mas.sum(); rn = np.zeros((N,N,3),np.float32); al = np.zeros((N,N),np.float32)
    for i in rng.choice(N*N,n,p=P):
        x,y = i%N,i//N; a = rng.uniform(0,6.283); L = rng.uniform(10,46); b = rng.normal(0,0.007); s = np.arange(0,L,0.6); t = a+b*s; px,py = x+np.cumsum(np.cos(t))*0.6,y+np.cumsum(np.sin(t))*0.6
        kl = rng.uniform(0.8,1.35); yk = 0.5+rng.uniform(0,1.2)+yer.zem[y,x]; to = np.array([0.60,0.495,0.315])*rng.uniform(0.74,1.10)*(np.array([1,1,1]) if rng.random() > 0.25 else np.array([0.88,0.90,0.80]))
        for ox in range(-2,3):
            for oy in range(-2,3):
                X_,Y_ = np.floor(px+ox).astype(int),np.floor(py+oy).astype(int); d = np.hypot(X_+0.5-px,Y_+0.5-py); g = yk+0.8*np.sqrt(np.clip(1-(d/kl)**2,0,1)); m = (d < kl)&(g > yer.h[Y_%N,X_%N]); I = (Y_[m]%N,X_[m]%N)
                yer.h[I] = g[m]; rn[I] = to; al[I] = 1
    return rn,al
def yonga(rng, yer, n, mas, rn, al):
    """keserden çıkan yonga: yassı, açık, iki ucu kırık"""
    P = mas.ravel()/mas.sum()
    for i in rng.choice(N*N,n,p=P):
        x,y = i%N,i//N; L = rng.uniform(7,24); W = rng.uniform(2.0,5.2); w = int(L)+3; ix = np.arange(x-w,x+w+1); iy = np.arange(y-w,y+w+1); I = np.ix_(iy%N,ix%N); dx,dy = np.meshgrid(ix-x,iy-y); a = rng.uniform(0,6.283); u = dx*np.cos(a)+dy*np.sin(a); v = -dx*np.sin(a)+dy*np.cos(a)+0.004*u*u*rng.normal(0,1); eg = rng.normal(0,0.35)
        ic = (np.abs(u+eg*v) < L*(0.92+0.08*np.sin(v*2.1)))&(np.abs(v) < W*(1-0.35*np.clip(u/L,0,1)))
        yk = float(yer.zem[y,x])+1.5+rng.uniform(0,1.6)+rng.normal(0,0.05)*u+rng.normal(0,0.14)*v; m = ic&(yk > yer.h[I]); q = yer.h[I]; q[m] = yk[m] if np.ndim(yk) else yk; yer.h[I] = q
        to = np.array([0.66,0.525,0.345])*rng.uniform(0.70,1.12); q = rn[I]; q[m] = (to*(1+0.10*np.sin(v*2.6+rng.uniform(0,6))[...,None]))[m]; rn[I] = q; q = al[I]; q[m] = 1; al[I] = q
def surtme(rng, n):
    """sürüklenen ayak, kasa, halat: sığ paralel çizikler"""
    o = np.zeros((N,N),np.float32)
    for i in range(n):
        x,y = rng.uniform(0,N,2); a = rng.uniform(0,6.283); L = rng.uniform(40,170); e = rng.normal(0,0.006); w = int(L)+8; ix = np.arange(int(x)-w,int(x)+w+1); iy = np.arange(int(y)-w,int(y)+w+1); I = np.ix_(iy%N,ix%N); dx,dy = np.meshgrid(ix-x,iy-y); u = dx*np.cos(a)+dy*np.sin(a); v = -dx*np.sin(a)+dy*np.cos(a)+e*u*u*0.5; g = np.zeros_like(u)
        for k in range(rng.integers(2,5)): c = rng.uniform(-9,9); g = np.minimum(g,-rng.uniform(0.7,1.8)*np.exp(-((v-c)/rng.uniform(1.2,2.6))**2))
        o[I] = np.minimum(o[I],g*np.clip(1-np.abs(u)/L,0,1)**0.5)
    return o
def uret():
    O = []
    # 0: kesekli kuru toprak. Kesekler öbek öbek, arası süpürülmüş düz
    rng = np.random.default_rng(1453); ob = fbm(rng,2,6,0.4); a = sm(-0.2,1.5,ob)+0.035; y = Yer(fbm(rng,2,9,1.0)*3.2+fbm(rng,14,160,0.75)*0.42); yapi(rng,y,a,64,300,1700,34); O.append((*bitir(rng,y,(0.500,0.402,0.282),0.92),ob))
    # 1: ezilmiş yol: sığ dalga; gömük çakıl, ufalanmış kesek, sürtme çiziği, tek tük saman; kurumuş yerde kılcal çatlak. Gölgede de okunan üç boy ayrıntı
    rng = np.random.default_rng(1077); ob = fbm(rng,2,5,0.5); t = fbm(rng,2,7,1.0)*4.2+fbm(rng,12,50,0.9)*1.05+fbm(rng,50,220,0.5)*0.42; t += catlak(rng,90,2.4,3.4,sm(-0.2,1.3,ob))+surtme(rng,46); y = Yer(t); yapi(rng,y,sm(-0.6,1.5,-ob)+0.12,10,210,1500,150,(7,13),(2.6,8)); rn,al = saman(rng,y,120,sm(-0.5,1.6,-ob)+0.10)
    h,nn,c = bitir(rng,y,(0.284,0.229,0.170),0.66,0.07); c = c*(1+0.17*np.clip(fbm(rng,2,8,0.6),-1.6,1.6)[...,None]*np.array([1.0,0.97,0.92])); c = np.where(al[...,None] > 0,rn*0.62,c); O.append((h,nn,c,ob))
    # 2: samanlı kuru toprak
    rng = np.random.default_rng(1977); ob = fbm(rng,2,6,0.5); y = Yer(fbm(rng,2,9,1.0)*3.0+fbm(rng,14,160,0.75)*0.40); yapi(rng,y,sm(-0.5,1.5,ob)+0.05,16,120,700,14); rn,al = saman(rng,y,820,sm(-0.9,1.6,ob)+0.10); yonga(rng,y,230,sm(-0.6,1.4,ob)+0.04,rn,al)
    h,nn,c = bitir(rng,y,(0.478,0.392,0.268),0.92); c = np.where(al[...,None] > 0,rn*(c.mean(-1,keepdims=True)/0.38)**0.6,c); O.append((h,nn,c,ob))
    # 3: taşlı döküntü: iri kesek, taş
    rng = np.random.default_rng(2904); ob = fbm(rng,2,6,0.4); y = Yer(fbm(rng,2,9,1.0)*4.0+fbm(rng,14,160,0.75)*0.55); yapi(rng,y,sm(-1.0,1.4,ob)+0.10,120,520,2300,110,(14,32),(6,17)); O.append((*bitir(rng,y,(0.492,0.386,0.262),0.90),ob))
    return O
if __name__ == "__main__":
    C = "/root/is/cikti/"; R = Image.new("RGBA",(2*N,2*N)); M = Image.new("RGB",(2*N,2*N)); on = []
    for i,(h,nn,c,ob) in enumerate(uret()):
        a = 0.45+0.060*ob+np.clip((h-bul(h,30))/26.0,-0.35,0.45)          # A: karışım yüksekliği (geniş öbek + topak)
        b8 = lambda q: (np.clip(q,0,1)*255+0.5).astype(np.uint8); q = ((i%2)*N,(i//2)*N)
        R.paste(Image.fromarray(np.dstack([b8(c),b8(a)]),"RGBA"),q); M.paste(Image.fromarray(b8(nn*0.5+0.5)),q)
        print(i,"renk",c.mean((0,1)).round(3),"A",a.mean().round(3),a.std().round(3),"nstd",nn[...,:2].std((0,1)).round(3),flush=True)
        L = np.array([0.52,-0.35,0.78]); L /= np.linalg.norm(L); on.append(np.clip(c*(0.42+1.05*np.clip((nn*np.array([1,1,1])*np.array([-L[0],L[1],L[2]])).sum(-1),0,1))[...,None],0,1))
    R.save(C+"katman_renk.png"); M.save(C+"katman_normal.png")
    if len(sys.argv) > 1: g = np.vstack([np.hstack(on[:2]),np.hstack(on[2:])]); Image.fromarray((np.clip(g,0,1)**0.85*255).astype(np.uint8)).save(sys.argv[1],quality=92)
