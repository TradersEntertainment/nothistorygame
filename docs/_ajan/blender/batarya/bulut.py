# bulut.py : mevzinin göğüne bulut katmanı (kodla, eş dikdörtgen 2048 x 1024; yalnız üst yarı dolu). ProceduralSkyMaterial.sky_cover TOPLAYARAK
# ekler: doku "bulut - gök" farkıdır (sıcak beyaz), alfa bulutun kalınlığı. Güneş yönü 20o'nun gündüzü. → assets/models/g/batarya/bat_bulut.webp
import numpy as np, sys
import os; AKSAM = os.environ.get('AKSAM') == '1'      # alçak güneş: altı ve güneşe bakan yanı altın, tepesi mor
from PIL import Image
W,H = 2048,1024; rng = np.random.default_rng(1453); G = rng.random((256,256))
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
for q in range(34):
    e = np.radians(2.5+34*rng.random()**1.7); KB.append((rng.uniform(-np.pi,np.pi),e,(0.060+0.44*np.sin(e))*rng.uniform(0.55,1.35)))
KB.sort(key=lambda q: q[1],reverse=True)            # yüksektekiler yakın ama arkada kalmaz: ufka yakınlar önce örtülür
for a0,e0,b in KB[::-1]:
    n = rng.integers(16,30); PX = rng.normal(0,0.52,n); PH = np.abs(rng.normal(0,0.26,n))*np.exp(-(PX/0.75)**2); PR = 0.15+0.20*rng.random(n)*np.exp(-(PX/0.9)**2)
    dph = (ph-a0+np.pi)%(2*np.pi)-np.pi; m = (np.abs(dph)*np.cos(e0) < b*2.4)&(np.abs(el-e0) < b*1.5); 
    if not m.any(): continue
    x = dph[m]*np.cos(e0)/b+wx[m]*0.55+ince[m]*0.16; y = (el[m]-e0)/b+wy[m]*0.42+ince[m]*0.14; al = np.zeros(x.shape); z = np.full(x.shape,-9.); n1 = np.zeros(x.shape); n2 = np.zeros(x.shape)
    for px,py,pr in zip(PX,PH,PR):
        d2 = ((x-px)**2+(y-py)**2)/pr**2; al = np.maximum(al,np.clip((1-d2)*1.35,0,1)); zz = np.where(d2 < 1,np.sqrt(np.maximum(1-d2,0))*pr+0.25*py,-9.); u_ = zz > z; z[u_] = zz[u_]; n1[u_] = ((x-px)/pr)[u_]; n2[u_] = ((y-py)/pr)[u_]
    tab = np.clip((y+0.07)/0.13,0,1); al = al*tab*tab*(3-2*tab); al = al*np.clip(1.25-0.5*np.abs(ince[m])*2,0,1)
    sx = np.sin(az-a0); lam = np.clip(0.30+0.62*n1*sx-0.30*n2+0.40*(0.30-np.clip(y,0,0.6)/0.6)+0.22*np.cos(az-a0)+0.50*ince[m],0,1) if AKSAM else np.clip(0.36+0.46*n2+0.30*n1*sx+0.25*(np.clip(y,0,0.6)/0.6-0.35)+0.55*ince[m],0,1); a_ = AL[m]; AL[m] = al+a_*(1-al); IS[m] = np.where(al+a_ > 1e-4,(lam*al+IS[m]*a_*(1-al))/np.maximum(al+a_*(1-al),1e-4),lam)
al,isik = AL,np.clip(IS,0,1)**0.9
tuy = np.clip((fbm(X*0.55+9+Z*0.4,Z*2.6-X*0.8,5,0.55)-0.56)/0.22,0,1)**1.4*0.26*np.clip((0.80-dy)/0.35,0,1)           # yüksek tüy bulut
gol,ayd = (np.array([0.085,0.030,0.050]),np.array([0.92,0.36,0.10])) if AKSAM else (np.array([0.30,0.24,0.10]),np.array([0.82,0.64,0.36])); renk = gol+(ayd-gol)*isik[...,None]; tp = tuy*(1-al); renk = (renk*al[...,None]+ayd*0.8*tp[...,None])/np.maximum(al+tp,1e-4)[...,None]
uf = np.clip(dy/0.30,0,1)[...,None]; renk = renk*(0.30+0.70*uf); A = 1-(1-al*0.95)*(1-tuy*(1-al)); A = A*np.clip((dy-0.012)/0.07,0,1); A[dy <= 0] = 0
srgb = np.where(renk < 0.0031308,renk*12.92,1.055*np.power(np.maximum(renk,1e-6),1/2.4)-0.055)
Image.fromarray((np.clip(np.dstack([srgb,A]),0,1)*255+0.5).astype(np.uint8),"RGBA").save(sys.argv[1],quality=88,method=6,exact=False)
if len(sys.argv) > 3:                               # önizleme: 20o göğünün üstüne topla
    t = np.clip(dy,0,1)**0.5; ust,ufk = (np.array([0.033,0.051,0.156]),np.array([0.74,0.215,0.07])) if AKSAM else (np.array([0.07,0.24,0.57]),np.array([0.58,0.72,0.84])); g = ufk+(ust-ufk)*t[...,None]; r = np.clip(g+renk*A[...,None],0,1); Image.fromarray((np.where(r < 0.0031308,r*12.92,1.055*r**(1/2.4)-0.055)*255).astype(np.uint8)[:H//2]).save(sys.argv[3],quality=90)
