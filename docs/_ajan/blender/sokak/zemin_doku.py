# zemin_doku.py [asfalt|karo|granit|harita|hepsi] : zeminin dokularını kodla üretir (numpy; hazır fotoğraf yok) → out/z_*.png
#   z_asfalt (2,5 m döşenir), z_karo (2,4 m = 6×6 karo, döşenir), z_granit (1 m): _renk (sRGB) + _nh (R,G: eğim, B: yükseklik)
#   z_harita (80 m × 14,4 m, x'te döner): R ton, G su kıyısına uzaklık (0,5 + metre), B boya / lastik izi, 51 px/m
import sys, os, time; import numpy as np; from PIL import Image; from scipy import ndimage as nd
OUT = "/root/is/blender/sokak/out/"; os.makedirs(OUT,exist_ok=True); rg = np.random.default_rng(1453)
def gur(h,w,ol,okt=5,dus=0.5,iz=None,tohum=0):
    """döşenebilir fBm: ol = görüntü başına dalga sayısı (y,x)"""
    r = np.random.default_rng(tohum+7); t = np.zeros((h,w),np.float32); a = 1.; top = 0.; oy, ox = ol
    for k in range(okt):
        ny, nx = max(1,int(round(oy*2**k))), max(1,int(round(ox*2**k)))
        if ny*2 > h or nx*2 > w: break
        g = r.random((ny,nx)).astype(np.float32); g = np.pad(g,3,mode='wrap'); Y = (np.arange(h)+0.5)/h*ny-0.5+3; X = (np.arange(w)+0.5)/w*nx-0.5+3
        t += a*nd.map_coordinates(g,np.meshgrid(Y,X,indexing='ij'),order=3,mode='nearest').astype(np.float32); top += a; a *= dus
    t /= top; return t
def norm(a,p=1.): lo, hi = np.percentile(a,p), np.percentile(a,100-p); return np.clip((a-lo)/(hi-lo+1e-9),0,1)
def hucre(h,w,n,tohum,titre=0.9,olc=(1,1)):
    """döşenebilir Voronoi: en yakın/ikinci uzaklık ve hücre no"""
    from scipy.spatial import cKDTree
    r = np.random.default_rng(tohum); ny, nx = n; gy, gx = np.meshgrid(np.arange(ny),np.arange(nx),indexing='ij'); p = np.stack([(gy+0.5+titre*(r.random((ny,nx))-0.5))/ny*h,(gx+0.5+titre*(r.random((ny,nx))-0.5))/nx*w],-1).reshape(-1,2); no = np.arange(len(p)); P = []; N = []
    for dy in (-1,0,1):
        for dx in (-1,0,1): P.append(p+[dy*h,dx*w]); N.append(no)
    P = np.concatenate(P); N = np.concatenate(N); m = ((P > [-h*0.15,-w*0.15]) & (P < [h*1.15,w*1.15])).all(1); P, N = P[m], N[m]
    t = cKDTree(P); yy, xx = np.mgrid[0:h,0:w]; d, i = t.query(np.stack([yy.ravel()+.5,xx.ravel()+.5],-1),k=2,workers=2); return d[:,0].reshape(h,w).astype(np.float32), d[:,1].reshape(h,w).astype(np.float32), N[i[:,0]].reshape(h,w)
def srgb(a): return np.where(a <= 0.0031308,a*12.92,1.055*np.maximum(a,1e-9)**(1/2.4)-0.055)
def yaz(ad,renk,y,m_px,guc=1.):
    """y: metre cinsinden yükseklik; eğim R,G (dünya x, z), B: yükseklik 0..1"""
    dx = (np.roll(y,-1,1)-np.roll(y,1,1))/2*m_px*guc; dz = (np.roll(y,-1,0)-np.roll(y,1,0))/2*m_px*guc; n = np.stack([-dx,-dz,np.ones_like(dx)],-1); n /= np.linalg.norm(n,axis=-1,keepdims=True)
    Image.fromarray((srgb(np.clip(renk,0,1))*255+0.5).astype(np.uint8)).save(OUT+f"z_{ad}_renk.png"); nh = np.stack([n[...,0]*0.5+0.5,n[...,1]*0.5+0.5,norm(y,0.2)],-1); Image.fromarray((nh*255+0.5).astype(np.uint8)).save(OUT+f"z_{ad}_nh.png"); print("DOKU",ad,renk.shape,"ort",renk.mean((0,1)).round(3),"eğim",float(np.degrees(np.arccos(n[...,2])).mean().round(1)),flush=True)
def asfalt(N=2048,L=2.0):
    """aşınmış asfalt: köşeli kırma taş (6-16 mm) koyu nötr bitüme gömülü; her tanenin üstü hafif eğik düzlük → ıslakken tane tane parlar"""
    px = N/L; dolgu = gur(N,N,(9,9),7,0.6,tohum=1); ince = gur(N,N,(330,330),2,0.6,tohum=9); y = (dolgu-0.5)*0.0030+(ince-0.5)*0.0007; c = np.full((N,N,3),0.0125,np.float32)*np.array([1.,1.,1.02],np.float32)*(0.7+0.6*ince)[...,None]; yy, xx = np.mgrid[0:N,0:N].astype(np.float32)
    for n, tn, var, yk, bos in ((132,3,0.52,0.0030,0.17),(236,5,0.80,0.0017,0.20)):      # iri taş, arasını dolduran ince taş
        d, d2, no = hucre(N,N,(n,n),tn,0.98); r = np.random.default_rng(tn); M = n*n; h_ = N/n; ic = (d2-d)/h_; gor = r.random(M) < var; pay = bos*(0.6+0.9*r.random(M)); t = np.clip((ic-pay[no])/0.16,0,1)*gor[no]; t = t*t*(3-2*t)
        eg = r.normal(0,0.115,(M,2)); gom = 0.55+0.45*r.random(M); P = np.zeros((M,2),np.float32); say = np.bincount(no.ravel(),minlength=M)+1e-6      # tane merkezi (dönel ortalama: kenardaki taneler için yakın kopya)
        ry = np.random.default_rng(tn); gy, gx = np.meshgrid(np.arange(n),np.arange(n),indexing='ij'); cy = (gy+0.5+0.98*(ry.random((n,n))-0.5))/n*N; cx = (gx+0.5+0.98*(ry.random((n,n))-0.5))/n*N; dy = (yy+.5-cy.ravel()[no]+N/2)%N-N/2; dx = (xx+.5-cx.ravel()[no]+N/2)%N-N/2
        ust = yk*gom[no]*t+t*(eg[no,0]*dy+eg[no,1]*dx)/px; y = np.where(t > 0,np.maximum(y,y*(1-t)+ust+0.0002*(ince-0.5)*t),y)
        R = np.array([(0.040,0.040,0.041),(0.058,0.057,0.056),(0.030,0.031,0.033),(0.078,0.076,0.072),(0.046,0.043,0.040),(0.130,0.126,0.118)],np.float32)[r.choice(6,M,p=(.28,.22,.24,.11,.12,.03))]*(0.75+0.5*r.random(M))[:,None]; c = c*(1-t[...,None]*0.92)+R[no]*(t*0.92)[...,None]*(0.85+0.3*ince)[...,None]
    c *= (0.80+0.40*dolgu)[...,None]; yaz("asfalt",c,y,px,1.0)
def karo(N=2048,L=2.4,n=6):
    """40 cm'lik beton karo: pahlı kenar, derz, aşınma, köşe kırığı; her karo hafif eğik ve ayrı tonda"""
    px = N/L; r = np.random.default_rng(21); yy, xx = np.mgrid[0:N,0:N].astype(np.float32)/N*n; w1 = (gur(N,N,(24,24),4,0.55,tohum=31)-0.5)*0.022; w2 = (gur(N,N,(24,24),4,0.55,tohum=32)-0.5)*0.022; iy, ix = np.floor(yy).astype(int)%n, np.floor(xx).astype(int)%n; fy, fx = (yy+w1)-np.floor(yy), (xx+w2)-np.floor(xx)
    kx = np.minimum(fx,1-fx)*0.4; ky = np.minimum(fy,1-fy)*0.4; k = np.minimum(kx,ky)-0.0035; kose = np.hypot(kx,ky); kr = (r.random((n,n,4))**3*0.055)[iy,ix]; kc = np.select([(fx < .5)&(fy < .5),(fx >= .5)&(fy < .5),(fx < .5)&(fy >= .5)],[kr[...,0],kr[...,1],kr[...,2]],kr[...,3])
    kg = gur(N,N,(40,40),4,0.6,tohum=33); k = np.minimum(k,(kx+ky)-kc*(0.7+0.6*kg)); yz = np.clip(k/0.006,0,1); ust = yz*yz*(3-2*yz)
    eg = (r.normal(0,0.006,(n,n,2)))[iy,ix]; yk = r.normal(0,0.0012,(n,n))[iy,ix]; duz = gur(N,N,(14,14),6,0.55,tohum=34); kum = gur(N,N,(300,300),3,0.65,tohum=35); d, d2, no = hucre(N,N,(210,210),36); goz = np.clip(1-d/(px*0.0026*(0.4+1.2*np.random.default_rng(3).random(210*210)))[no],0,1)*(np.random.default_rng(4).random(210*210) < 0.16)[no]
    y = ust*(0.0075+yk+((fx-.5)*eg[...,0]+(fy-.5)*eg[...,1])*0.4+(duz-0.5)*0.0022)+(kum-0.5)*0.0005*ust-goz*0.0012*ust+(1-ust)*(gur(N,N,(90,90),4,0.6,tohum=37)-0.5)*0.003
    tn = (0.80+0.36*r.random((n,n)))[iy,ix]; tb = np.array([(0.150,0.146,0.138),(0.132,0.134,0.136),(0.162,0.150,0.132)],np.float32)[r.integers(0,3,(n,n))][iy,ix]; c = tb*tn[...,None]*(0.72+0.55*duz)[...,None]*(0.90+0.2*kum)[...,None]; lek = np.clip((gur(N,N,(5,5),6,0.6,tohum=38)-0.5)*4,0,1); c *= (1-0.35*lek)[...,None]; c = c*(1-goz[...,None]*0.5)
    derz = np.array([0.022,0.021,0.018],np.float32)*(0.6+0.9*gur(N,N,(120,120),4,0.6,tohum=39))[...,None]; yos = np.clip((gur(N,N,(7,7),5,0.6,tohum=40)-0.52)*7,0,1)[...,None]; derz = derz*(1-yos)+np.array([0.020,0.032,0.010],np.float32)*yos; u = np.clip(k/0.003+0.3,0,1)[...,None]; c = derz*(1-u)+c*u; kir = np.clip(1-k/0.03,0,1)[...,None]*0.28; yaz("karo",c*(1-kir),y,px,0.9)
def granit(N=1024,L=1.):
    px = N/L; d, d2, no = hucre(N,N,(150,150),51); r = np.random.default_rng(52); p = np.array([(0.17,0.165,0.155),(0.10,0.10,0.105),(0.22,0.21,0.195),(0.055,0.055,0.06),(0.15,0.13,0.115)],np.float32)[r.integers(0,5,150*150)][no]; g = gur(N,N,(5,5),6,0.55,tohum=53); c = p*(0.6+0.7*g)[...,None]; c *= (1-0.4*np.clip((gur(N,N,(3,3),6,0.6,tohum=54)-0.5)*4,0,1))[...,None]; y = (g-0.5)*0.006+(gur(N,N,(60,60),4,0.6,tohum=55)-0.5)*0.0018; yaz("granit",c,y,px,0.9)
YAMA = ((-6.65,8.55,3.05,5.3,4,-0.17),(-3.55,7.55,1.5,1.1,-7,0.13),(6.6,9.9,2.6,1.5,6,-0.14),(1.9,10.0,1.7,1.0,-5,0.11),(3.25,6.35,2.3,1.7,-3,-0.12),(-4.5,6.75,1.9,2.1,3,0.09),(-3.2,12.9,2.6,1.1,-2,-0.09),(3.4,9.6,3.2,1.15,4,-0.10),(-5.6,11.9,2.4,1.6,-3,0.07),(-9.8,7.4,4.6,0.95,1,-0.08),(12.8,8.4,2.0,2.6,6,0.06),(19.5,11.5,5.2,1.1,-2,-0.09),(-17.5,12.6,2.6,1.3,5,-0.07),(-25.,8.2,3.6,1.2,-4,0.06),(29.,9.,2.4,2.2,3,-0.08),(-33.,11.,4.2,1.1,2,-0.09),(36.,12.4,3.,1.3,-5,0.06))
# Su yükseltiden çıkar: yol bombesi + tekerlek izi + dalgalanma; seviyenin altı dolar. CUKUR: (x, z, yarı boy x, yarı boy z, cm). + derin, - tümsek (kuru kalması gereken yer)
CUKUR = ((-7.4,8.3,1.7,0.85,4.6),(-3.7,9.85,1.35,0.52,5.2),(-4.55,6.55,0.85,0.34,3.0),(-7.4,11.0,1.75,0.78,5.0),(-2.62,6.35,0.62,0.40,-1.6),(6.3,10.1,1.3,0.34,3.0),(-0.35,6.15,2.0,0.62,2.3),(1.5,5.75,1.2,0.40,1.2),(-1.6,5.7,1.1,0.40,1.0),(-0.55,7.3,1.35,1.25,4.2),(-1.45,9.5,1.25,1.7,3.8),(-0.6,11.9,2.3,0.74,4.4),(2.2,7.95,1.05,0.36,2.8),(-3.6,8.1,1.2,0.6,-1.6),(-5.5,10.95,1.75,0.62,6.2),(2.3,10.95,1.4,0.42,3.0),(3.3,6.95,1.7,0.55,-2.2),                      # tamirhanenin önü: tek birikinti, ışıklı ağzı gösterir
 (-3.15,12.62,1.75,0.78,4.4),(5.5,11.75,2.7,0.80,4.2),(0.7,11.35,1.6,0.42,3.4),(9.6,8.35,2.4,0.32,2.2),(14.8,7.0,2.2,0.40,2.2),(13.0,11.8,2.2,0.32,2.2),
 (-11.8,8.3,2.4,0.45,2.0),(-9.4,12.4,1.6,0.30,1.0),(20.5,8.4,2.6,0.4,2.2),(-19.,11.8,2.4,0.4,2.2),(27.,11.6,2.6,0.4,2.2),(-27.,8.2,2.6,0.4,2.2))
KGOL = ((0.95,4.12,0.75,0.20,3),(-2.0,15.45,0.95,0.17,2),(-0.55,15.62,0.60,0.15,-3),(-6.4,4.2,0.6,0.20,4),(7.6,4.1,0.7,0.20,-3),(3.4,16.2,0.8,0.24,3),(-3.,15.8,0.7,0.20,-5),(-9.,16.6,0.9,0.24,0),(10.5,16.0,0.9,0.24,4))      # kaldırımda
CIZGI = tuple((x,z0,x,z1) for x,z0,z1 in ((2.45,5.12,6.95),(7.55,5.12,6.95),(12.75,5.12,6.95),(-9.7,5.12,6.95),(-14.9,5.12,6.95),(6.95,13.05,14.86),(12.15,13.05,14.86),(-7.0,13.05,14.86),(-12.2,13.05,14.86),(17.6,13.05,14.86),(23.,13.05,14.86)))+((2.45,6.95,12.75,6.95),(-14.9,6.95,-9.7,6.95),(6.95,13.05,23.,13.05),(-12.2,13.05,-7.0,13.05))
ROGAR = ((-4.9,8.05),(5.2,7.9),(13.6,10.6),(-17.5,10.8))
def harita(W=4096,H=736,X0=-40.,Z0=3.2,Lx=80.,Lz=14.375):
    """R ton (0,5 ortası) · G su derinliği: 0,5 + cm/4 (+ su, - kuru) · B 0,5 ortası; üstü aşınmış park boyası, altı lastik izi"""
    px = W/Lx; x = X0+(np.arange(W)+.5)/px; z = Z0+(np.arange(H)+.5)/px; Z, X = np.meshgrid(z,x,indexing='ij'); g = lambda o,k,t: gur(H,W,(max(1,round(o*Lz/Lx*1.)) if o*Lz/Lx >= 1 else 1,o),k,0.55,tohum=t)
    ip = lambda a,b,v: (lambda t: t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1)); buyuk = norm(g(14,5,61)); orta = norm(g(48,5,62)); ince = norm(g(200,4,63)); yol = (Z > 4.95) & (Z < 15.05)
    ton = 0.50+0.30*(buyuk-0.5)+0.20*(orta-0.5)+0.08*(ince-0.5)
    for zz in (6.65,8.15,11.75,13.25): ton += 0.09*np.exp(-((Z-zz-0.12*np.sin(X*0.21)-0.10*(orta-0.5))/0.26)**2)*(0.45+0.8*buyuk)       # teker izi: cilalı, biraz açık
    for zz in (7.4,12.5): ton -= 0.07*np.exp(-((Z-zz)/0.36)**2)*(0.4+0.9*orta)                                                                  # orta hat: yağ damlası
    w1, w2 = (norm(g(90,4,64))-0.5)*0.16, (norm(g(90,4,65))-0.5)*0.16
    for (cx,cz,lx,lz,a,t) in YAMA:      # yama: kesik kenarlı, katran derzli
        ca, sa = np.cos(np.radians(a)), np.sin(np.radians(a)); u = (X-cx)*ca+(Z-cz)*sa+w1*0.9; v = -(X-cx)*sa+(Z-cz)*ca+w2*0.9; q1, q2 = np.abs(u)-lx/2+0.16, np.abs(v)-lz/2+0.16; q = np.hypot(np.maximum(q1,0),np.maximum(q2,0))+np.minimum(np.maximum(q1,q2),0)-0.16; ton += t*1.35*ip(0.03,-0.04,q)
    for cx,cz in ROGAR: d = np.hypot(X-cx,Z-cz); ton -= 0.16*np.exp(-((d-0.46)/0.30)**2)*(0.6+0.8*orta)      # rögarın çevresindeki çökme
    e2, e3 = norm(g(170,4,67))-0.5, norm(g(520,3,68))-0.5
    # yükselti (cm). Dalgalanma yol boyunca uzun, enine kısa: silindirin ve tekerleğin bıraktığı biçim
    u1 = norm(gur(H,W,(5,13),3,0.5,tohum=81))-0.5; u2 = norm(gur(H,W,(13,40),3,0.5,tohum=82))-0.5; u3 = norm(gur(H,W,(36,130),3,0.55,tohum=83))-0.5; u4 = norm(gur(H,W,(110,440),3,0.6,tohum=84))-0.5
    kiv = 0.10*np.sin(X*0.21)+0.16*(orta-0.5); y_ = 1.7*(1-np.clip(np.abs(Z-10.)/5.05,0,1)**2)+3.0*u1+2.0*u2+0.95*u3+0.42*u4
    for zz in (6.65,8.15,11.75,13.25): y_ -= 0.85*np.exp(-((Z-zz-kiv)/0.30)**2)
    for cx,cz in ROGAR: y_ -= 0.7*np.exp(-((np.hypot(X-cx,Z-cz)-0.42)/0.22)**2)
    for cx,cz,rx,rz,cm in CUKUR: y_ -= cm*np.exp(-(((X-cx)/rx)**2+((Z-cz-0.12*(orta-0.5))/rz)**2)**1.25)
    dr = np.where(yol,-0.62-y_,-9.)      # su derinliği (cm): seviye -0,62
    ky = 1.3*u2+0.8*u3+0.4*u4+0.9; kd = np.full((H,W),0.,np.float32)
    for cx,cz,rx,rz,a_ in KGOL: kd = np.maximum(kd,1.9*np.exp(-(((X-cx)/rx)**2+((Z-cz)/rz)**2)))
    dr = np.where(yol,dr,kd-ky-0.30)
    akar = lambda zz,fa: (0.10-np.abs(Z-zz)-0.075*(norm(gur(H,W,(1,34),4,0.6,tohum=fa))-0.35)*1.6-0.02*e2)*9.; dr = np.where(yol,np.maximum(dr,np.maximum(akar(5.045,71),akar(14.915,72))),dr)      # bordür dibinde akan ince su
    bor = ((Z > 4.76)&(Z < 4.965))|((Z > 14.995)&(Z < 15.16)); dr = np.where(bor,-1.6,dr); dr = nd.gaussian_filter(dr.astype(np.float32),0.7)
    boya_ = np.zeros((H,W),np.float32)
    for xa,za,xb,zb in CIZGI: d = np.maximum(np.abs(X-(xa+xb)/2)-abs(xb-xa)/2,np.abs(Z-(za+zb)/2)-abs(zb-za)/2)-0.05+0.012*e3; boya_ = np.maximum(boya_,ip(0.012,-0.012,d))
    boya_ *= ip(0.30,0.62,0.55*norm(g(150,5,73))+0.45*buyuk)*0.9; iz = np.zeros((H,W),np.float32)
    for x0,z0,a0,k,L in ((0.2,9.9,-0.52,0.13,5.2),(9.0,7.6,0.22,-0.06,6.),(-12.5,11.4,-0.10,0.03,7.)):      # lastik izi: iki paralel yay, başı ve sonu silik
        for of in (-0.68,0.68):
            t = np.linspace(0,L,int(L*160)); a = a0+k*t; xs = x0+np.cumsum(np.cos(a))/160-np.sin(a)*of; zs = z0+np.cumsum(np.sin(a))/160+np.cos(a)*of
            for o_ in np.linspace(-0.075,0.075,13): i = np.round((xs-np.sin(a)*o_-X0)*px-.5).astype(int)%W; j_ = np.clip(np.round((zs+np.cos(a)*o_-Z0)*px-.5).astype(int),0,H-1); np.maximum.at(iz,(j_,i),(ip(0,0.9,t)*ip(L,L*0.55,t)*(0.75+0.25*np.cos(o_*105.))).astype(np.float32))
    iz = nd.gaussian_filter(iz,0.6)*(0.55+0.6*orta); B = np.clip(0.5+0.5*boya_-0.5*iz*(boya_ < 0.1),0,1)
    G_ = np.clip(0.5+dr/4.,0,1); Image.fromarray((np.stack([np.clip(ton,0,1),G_,B],-1)*255+0.5).astype(np.uint8)).save(OUT+"z_harita.png"); print("HARITA",W,H,"su oranı %.3f"%float((G_[yol] > 0.5).mean()),flush=True)
def catlak(W=4096,H=1024,X0=-14.,Z0=4.95,Lx=32.,Lz=10.1,K=4):
    # Yakın alanın çatlakları (7,8 mm): kalınlığı 2-13 mm arasında değişir, dallanır, incelerek biter. R koyu yarık, G ufalanmış açık kenar
    from PIL import ImageDraw
    r = np.random.default_rng(41); im = Image.new("L",(W*K,H*K),0); ke = Image.new("L",(W,H),0); D, E = ImageDraw.Draw(im), ImageDraw.Draw(ke); sx, sz = W*K/Lx, H*K/Lz
    def kol(p0,yon,L,k0,der):
        n = max(8,int(L/0.028)); a = yon; P = [np.array(p0,float)]; adim = L/n; faz = r.uniform(0,6.28,4); sap = 0.
        for q in range(n):
            if r.random() < 0.42: sap = r.normal(0,0.62)      # agrega tanesinin çevresinden dolanır
            sap *= 0.80; a = yon+0.38*np.sin(q*adim*2.3+faz[0])+0.22*np.sin(q*adim*7.1+faz[3])+sap; P.append(P[-1]+adim*np.array([np.cos(a),np.sin(a)]))
        for q in range(n):
            u = q/n; bas = min(1.,u/0.12+(0.65 if der else 0.05)); k = k0*bas*(1-u)**0.55*(0.62+0.30*np.sin(q*0.31+faz[1])+0.22*np.sin(q*0.83+faz[2])+r.normal(0,0.10)); k = max(k,0.0016*(1-u)+0.0004)
            (x0,z0),(x1,z1) = P[q],P[q+1]; t = P[q+1]-P[q]; t = t/np.linalg.norm(t); m = np.array([-t[1],t[0]])*k/2; f = lambda c: ((c[0]-X0)*sx,(c[1]-Z0)*sz); D.polygon([f(P[q]+m),f(P[q+1]+m+t*0.002),f(P[q+1]-m+t*0.002),f(P[q]-m)],fill=255)
            g = max(1,int(k*2.6/Lx*W)); E.line([tuple(v/K for v in f(P[q])),tuple(v/K for v in f(P[q+1]))],fill=int(150*min(1,k/0.008)),width=g)
            if der < 2 and q > n*0.10 and q < n*0.85 and r.random() < (0.030 if der == 0 else 0.018)*28*adim: kol(P[q+1],a+r.choice((-1,1))*r.uniform(0.5,1.25),L*r.uniform(0.10,0.32)*(1-0.5*u),k*r.uniform(0.45,0.8),der+1)
    for cx,cz,a,L,k in ((-2.9,9.3,0.22,3.8,0.014),(6.4,10.9,2.75,3.4,0.016),(-7.9,10.7,0.45,2.6,0.013),(11.2,6.7,0.12,3.6,0.015),(1.1,12.7,0.05,2.8,0.012),(-12.6,8.4,0.4,2.6,0.013)): kol((cx,cz),a,L,k,0)
    R = np.asarray(im.resize((W,H),Image.BOX)).astype(np.float32)/255; G = nd.gaussian_filter(np.asarray(ke).astype(np.float32)/255,1.2)
    # yama derzi: katran şerit (8-20 mm), yer yer silik; harita() ile aynı kenar
    X = X0+(np.arange(W)+.5)*Lx/W; Z = Z0+(np.arange(H)+.5)*Lz/H; Z, X = np.meshgrid(Z,X,indexing='ij'); h_, w_ = 736, 4096; al = lambda t,o,k: nd.map_coordinates((norm(gur(h_,w_,(max(1,round(o*14.375/80.)) if o*14.375/80. >= 1 else 1,o),k,0.55,tohum=t))-0.5)*0.16,[(Z-3.2)*51.2-.5,(X+40.)*51.2-.5],order=1,mode='nearest'); w1, w2 = al(64,90,4), al(65,90,4); kl = norm(gur(H,W,(16,48),4,0.6,tohum=91)); T_ = np.zeros((H,W),np.float32)
    for (cx,cz,lx,lz,a,t) in YAMA:
        ca, sa = np.cos(np.radians(a)), np.sin(np.radians(a)); u = (X-cx)*ca+(Z-cz)*sa+w1*0.9; v = -(X-cx)*sa+(Z-cz)*ca+w2*0.9; q1, q2 = np.abs(u)-lx/2+0.16, np.abs(v)-lz/2+0.16; q = np.hypot(np.maximum(q1,0),np.maximum(q2,0))+np.minimum(np.maximum(q1,q2),0)-0.16; g_ = 0.006+0.018*np.clip((kl-0.30)/0.45,0,1); T_ = np.maximum(T_,np.clip((g_/2-np.abs(q))/0.009+0.5,0,1)*np.clip(g_/0.009,0,1)*np.clip((kl-0.24)/0.12,0,1))
    Image.fromarray((np.stack([R,G,T_],-1)*255+0.5).clip(0,255).astype(np.uint8)).save(OUT+"z_catlak.png"); print("CATLAK",W,H,"yarık %.4f"%float((R > 0.3).mean()),flush=True)
t = time.time(); n = sys.argv[1] if len(sys.argv) > 1 else "hepsi"
for a,f in (("asfalt",asfalt),("karo",karo),("granit",granit),("harita",harita),("catlak",catlak)):
    if n in (a,"hepsi"): f(); print("SN",a,round(time.time()-t),flush=True)
