# bulut.py : mevzinin göğüne bulut katmanı (kodla, eş dikdörtgen 3072 x 1536; yalnız üst yarı dolu). ProceduralSkyMaterial.sky_cover TOPLAYARAK
# ekler: doku "bulut - gök" farkıdır (sıcak beyaz), alfa bulutun kalınlığı. Gündüz: bulut.py <çıktı> -120 (güneş sol arkada); akşam: AKSAM=1 bulut.py <çıktı> 60. → assets/models/g/batarya/bat_bulut.webp
import numpy as np, sys
import os; AKSAM = os.environ.get('AKSAM') == '1'      # alçak güneş: altı ve güneşe bakan yanı altın, tepesi mor
from PIL import Image
W,H = 3072,1536; rng = np.random.default_rng(1453); G = rng.random((256,256))
def nz(x, y):
    xi,yi = np.floor(x).astype(int),np.floor(y).astype(int); fx,fy = x-xi,y-yi; fx = fx*fx*fx*(fx*(fx*6-15)+10); fy = fy*fy*fy*(fy*(fy*6-15)+10); g = lambda a,b: G[(yi+b)&255,(xi+a)&255]
    return (g(0,0)*(1-fx)+g(1,0)*fx)*(1-fy)+(g(0,1)*(1-fx)+g(1,1)*fx)*fy
def fbm(x, y, o, k=0.5):
    s = 0.; a = 1.; t = 0.; c,s_ = np.cos(0.6),np.sin(0.6)
    for i in range(o): s = s+a*nz(x+17.3*i,y+9.1*i); t += a; a *= k; x,y = (c*x-s_*y)*2.03,(s_*x+c*y)*2.03
    return s/t
def kabar(x, y, o):                                  # kabarık (küme bulut) gürültüsü
    s = 0.; a = 1.; t = 0.
    for i in range(o): s = s+a*(1-np.abs(2*nz(x+31.7*i,y+5.3*i)-1)); t += a; a *= 0.52; x,y = x*2.07+3.1,y*2.07-1.7
    return s/t
u,v = np.meshgrid((np.arange(W)+0.5)/W,(np.arange(H)+0.5)/H); th = v*np.pi; ph = (u-0.5)*2*np.pi; dy = np.cos(th); dx = np.sin(th)*np.sin(ph); dz = -np.sin(th)*np.cos(ph)
# küme bulutlar: her biri düz tabanlı, topak topak yığın; topakların küresinden yön, güneşten ışık. (boylam, yükseklik) düzleminde kurulur
az = np.radians(float(sys.argv[2]) if len(sys.argv) > 2 else 30.); el = np.arcsin(np.clip(dy,-1,1)); X,Z = dx/np.maximum(dy+0.12,0.03),dz/np.maximum(dy+0.12,0.03)
wx,wy = fbm(np.cos(ph)*6+20,np.sin(ph)*6+20+el*7,5,0.55)-0.5,fbm(np.cos(ph)*6+60+el*7,np.sin(ph)*6+40,5,0.55)-0.5
ince = fbm(np.cos(ph)*17+80,np.sin(ph)*17+90+el*21,5,0.6)-0.5
AL = np.zeros((H,W)); IS = np.zeros((H,W)); DR = np.full((H,W),-1e9)
KB = []
for q in range(60):                                  # hepsi ufka yakın kuşakta: karenin üst kenarında kesilen dev bulut yırtık okunuyordu
    e = np.radians(2.5+17.5*rng.random()**1.35); KB.append((rng.uniform(-np.pi,np.pi),e,(0.050+0.40*np.sin(e))*rng.uniform(0.60,1.30)))
KA = []
for q in sorted(KB,key=lambda q: -q[2]):             # üst üste binen iki bulut mantar gibi okunuyordu: aralık bırak
    if all(abs((q[0]-k[0]+np.pi)%(2*np.pi)-np.pi)*np.cos(q[1]) > (q[2]+k[2])*1.05 or abs(q[1]-k[1]) > (q[2]+k[2])*0.62 for k in KA): KA.append(q)
KB = KA; KB.sort(key=lambda q: q[1],reverse=True)            # yüksektekiler yakın ama arkada kalmaz: ufka yakınlar önce örtülür
SE = np.radians(float(os.environ.get('SE','17' if AKSAM else '36')))          # güneş yüksekliği
def bul(a, r):                                       # hızlı bulanıklık (üç kutu geçişi)
    for _ in range(3):
        for e in (0,1):
            p = np.pad(a,[(r+1,r) if k == e else (0,0) for k in (0,1)],mode='edge'); c = np.cumsum(p,axis=e); a = (np.take(c,range(2*r+1,c.shape[e]),e)-np.take(c,range(0,c.shape[e]-2*r-1),e))/(2*r+1)
    return a
for a0,e0,b in KB[::-1]:
    n = rng.integers(16,30); PX = rng.normal(0,0.52,n); PH = np.abs(rng.normal(0,0.26,n))*np.exp(-(PX/0.75)**2); PR = 0.15+0.20*rng.random(n)*np.exp(-(PX/0.9)**2)
    qx,qy,qr = PX,PH,PR                               # karnabahar: her topağın üst yarısında üç küçük, onların üstünde ikişer minik topak
    for kac,or_ in ((3,0.50),(2,0.52)):
        t_ = np.repeat(np.arange(len(qx)),kac); ac_ = rng.uniform(-0.15,np.pi+0.15,len(t_)); uz_ = rng.uniform(0.70,0.98,len(t_)); r2 = qr[t_]*or_*rng.uniform(0.75,1.2,len(t_)); qx,qy,qr = qx[t_]+np.cos(ac_)*qr[t_]*uz_,qy[t_]+np.sin(ac_)*qr[t_]*uz_,r2
        PX,PH,PR = np.r_[PX,qx],np.r_[PH,qy],np.r_[PR,qr]
    dc = (ph[0]-a0+np.pi)%(2*np.pi)-np.pi; ci = np.nonzero(np.abs(dc)*np.cos(e0) < b*2.4)[0]; ci = ci[np.argsort(dc[ci])]; ri = np.nonzero(np.abs(el[:,0]-e0) < b*1.5)[0]
    if len(ci) < 4 or len(ri) < 4: continue
    m = np.ix_(ri,ci); xb = np.broadcast_to(dc[ci]*np.cos(e0)/b,(len(ri),len(ci))); yb = np.broadcast_to(((el[ri,0]-e0)/b)[:,None],xb.shape)
    x = xb+wx[m]*0.22+ince[m]*0.09; y = yb+wy[m]*0.18+ince[m]*0.09; HH = np.zeros(x.shape); K = 34.
    for px,py,pr in zip(PX,PH,PR):
        d = np.sqrt((x-px)**2+(y-py)**2)/pr; HH += np.exp(K*np.where(d < 1,np.sqrt(np.maximum(1-d*d,0))*pr,-(d-1)*pr*1.6))
    HH = np.log(np.maximum(HH,1e-9))/K                # yumuşak birleşim: topaklar birbirine erir, dikiş izi kalmaz
    HH = HH+0.030*(kabar((xb*0.8+yb*0.6)*7.3+a0*3,(yb*0.8-xb*0.6)*7.7,3)-0.62)
    tab = np.clip((y+0.09)/0.17,0,1); tab = tab*tab*(3-2*tab); al = np.clip((HH+0.012)/0.095,0,1); al = al*al*(3-2*al)*tab
    px_ = 2*np.pi/W*np.cos(e0)/b; r1 = max(int(0.014/px_),1); Hs = bul(HH,r1); gy,gx = np.gradient(Hs,px_); gy = -gy          # satır aşağı iner, y yukarı
    nz_ = 1/np.sqrt(1+gx*gx+gy*gy); n1,n2 = -gx*nz_,-gy*nz_; dl = az-a0; L = np.array([np.sin(dl)*np.cos(SE),np.sin(SE),-np.cos(dl)*np.cos(SE)])
    lam = n1*L[0]+n2*L[1]+nz_*L[2]; ao = np.clip((bul(HH,max(int(0.075/px_),2))-HH)/0.10,-1,1); ic = np.clip(HH/0.22,0,1); arka = max(np.cos(dl),0.)
    lam = (0.40 if AKSAM else 0.16)+(0.60 if AKSAM else 0.66)*lam-(0.30 if AKSAM else 0.42)*ao+(0.42 if AKSAM else 0.62)*(np.clip(yb+0.05,0,0.6)/0.6-0.30)*(0.35 if AKSAM else 1.)+arka*(0.62*(1-ic)**1.5-0.02); lam = np.clip(lam,0,1)
    a_ = AL[m]; AL[m] = al+a_*(1-al); IS[m] = np.where(al+a_ > 1e-4,(lam*al+IS[m]*a_*(1-al))/np.maximum(al+a_*(1-al),1e-4),lam)
al,isik = AL,np.clip(IS,0,1)**0.9
tuy = np.clip((fbm(X*0.55+9+Z*0.4,Z*2.6-X*0.8,5,0.55)-0.56)/0.22,0,1)**1.4*0.17*np.clip((0.80-dy)/0.35,0,1)           # yüksek tüy bulut
gol,ayd = (np.array([0.235,0.082,0.105]),np.array([0.94,0.38,0.12])) if AKSAM else (np.array([0.27,0.205,0.085]),np.array([0.78,0.61,0.32])); renk = gol+(ayd-gol)*isik[...,None]; tp = tuy*(1-al); renk = (renk*al[...,None]+ayd*0.8*tp[...,None])/np.maximum(al+tp,1e-4)[...,None]
uf = np.clip(dy/0.30,0,1)[...,None]; renk = renk*(0.30+0.70*uf); A = 1-(1-al*0.95)*(1-tuy*(1-al)); A = A*np.clip((dy-0.012)/0.07,0,1); A[dy <= 0] = 0
srgb = np.where(renk < 0.0031308,renk*12.92,1.055*np.power(np.maximum(renk,1e-6),1/2.4)-0.055)
Image.fromarray((np.clip(np.dstack([srgb,A]),0,1)*255+0.5).astype(np.uint8),"RGBA").save(sys.argv[1],quality=88,method=6,exact=False)
if len(sys.argv) > 3:                               # önizleme: 20o göğünün üstüne topla
    t = np.clip(dy,0,1)**0.5; ust,ufk = (np.array([0.033,0.051,0.156]),np.array([0.74,0.215,0.07])) if AKSAM else (np.array([0.07,0.24,0.57]),np.array([0.58,0.72,0.84])); g = ufk+(ust-ufk)*t[...,None]; r = np.clip(g+renk*A[...,None],0,1); Image.fromarray((np.where(r < 0.0031308,r*12.92,1.055*r**(1/2.4)-0.055)*255).astype(np.uint8)[:H//2]).save(sys.argv[3],quality=90)
