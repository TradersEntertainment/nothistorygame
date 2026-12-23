# batarya_zemin.py [harita|ao|toprak|ova] — mevzinin yeri: ağ (bat_yer.glb), maske (R kuytu gölgesi, G çamur/nem, B saman/kuru ot, A is-barut-kül), boya
# (R ezilmiş toprak, G iri taş, B ton) ve iz kabartması; bat_toprak.glb: eşya diplerindeki toprak yığını, taş, kuru ot (ayrı ağ).
# Alan: x −17…17, z −15…19 (34 m). Çarpışma levhası (y 0) değişmez; ağ düzlükte y ≈ 0, düşman yanında toprak set.
import sys, math, os, json, time; sys.path.insert(0,'/root/is/blender/toplar')
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
X0,Z0,S = -17.,-15.,34.; N = 3072; NM = 1024; OUT = "/root/is/cikti/"; rs = np.random.default_rng(1453)
def gur(n, m, ok=6, pur=0.55, tohum=0):
    """n×n fbm, en iri dalga boyu m metre; 0..1 (ort 0,5)"""
    r = np.random.default_rng(1000+tohum); t = np.zeros((n,n)); a = 1.; s_ = 0.; yy,xx = np.mgrid[0:n,0:n]/n*BOL[2]; yy += BOL[1]-Z0; xx += BOL[0]-X0
    for o in range(ok):
        g = max(2,int(S/m*2**o)); 
        if g > n/2: break
        G = r.random((g+4,g+4)); t += a*map_coordinates(G,[yy/S*g+1,xx/S*g+1],order=3,mode='reflect'); s_ += a; a *= pur
    t /= s_; k = (n,m,ok,pur,tohum); BOY.setdefault(k,(t.mean(),t.std())); t = (t-BOY[k][0])/(BOY[k][1]*5)+0.5; return np.clip(t,0,1)
BOY = {}          # gürültünün ortası ve yayılımı bütün alandan: orta bölge aynı değerleri alsın
BOL = [X0,Z0,S]; ORTA = [-9.,-7.6,20.]          # etkin bölge; ORTA: kareye giren yer, iz haritası burada 6,5 mm/px
def sm(x,a,b): t = np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def izgara(n): u = (np.arange(n)+0.5)/n*BOL[2]; return np.meshgrid(u+BOL[0],u+BOL[1])      # [z][x]
def set_y(x, z, g=0.5, g2=0.5):
    """toprak setin yüksekliği (m): gabionların ardında, düşman yanında; yanlarda alçak set (z < 3)"""
    ax = np.abs(x); on = sm(ax,4.55,6.2)*(1-sm(ax,14.6,16.4)); H = 1.50*on*(0.82+0.42*g); ic = np.where(ax < 8.75,-7.05,-7.95); p = np.where(z > -8.75,sm(z,ic+0.12,-8.75) if False else 1-sm(z,-8.75,ic),sm(z,-12.4,-8.95)**0.85); y = H*p
    yn = sm(ax,13.35,14.35)*(1-sm(ax,14.75,16.6)); boy = sm(z,-9.4,-7.0)*(1-sm(z,1.6,3.0)); y2 = 1.05*yn*boy*(0.78+0.5*g2); return np.maximum(y,y2)
def cizgi(n, P, w, x, z):
    """kırık çizgiye uzaklık (m), çizgi boyunca yol (m)"""
    d = np.full(x.shape,1e9); s = np.zeros(x.shape); L = 0.
    for (a,b) in zip(P,P[1:]):
        vx,vz = b[0]-a[0],b[1]-a[1]; l = math.hypot(vx,vz); t = np.clip(((x-a[0])*vx+(z-a[1])*vz)/l**2,0,1); q = np.hypot(x-a[0]-t*vx,z-a[1]-t*vz); k = q < d; d[k] = q[k]; s[k] = (L+t*l)[k]; L += l
    return d,s
def egri(P, n=26):
    P = [np.array(p,float) for p in P]; o = []
    for i in range(len(P)-1):
        a,b,c,d = P[max(0,i-1)],P[i],P[i+1],P[min(len(P)-1,i+2)]
        for k in range(n//(len(P)-1)): u = k*(len(P)-1)/n; o.append(0.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
    return o+[P[-1]]
TEKER = [[(10.8,19),(9.4,13.4),(8.6,9.2),(7.5,5.4),(6.9,2.2),(6.7,-1.2),(7.2,-4.6)],[(-7.5,19),(-8.4,13.0),(-7.6,8.6),(-5.9,4.4),(-5.6,0.4)],[(1.8,19),(1.4,14.),(0.4,10.),(0.,7.2)]]
YOL = [([(-2.7,2.3),(-2.45,0.),(-2.6,-3.0),(-2.2,-5.2)],70),([(3.7,-0.5),(3.0,-2.0),(2.7,-3.8),(2.0,-5.3)],60),([(2.8,5.4),(2.6,3.2),(2.5,0.6),(2.8,-3.0),(2.2,-5.2)],80),([(-2.8,5.6),(-2.4,3.4),(-2.5,0.)],50),([(-2.6,5.2),(0.,7.2),(2.8,5.2)],60),([(4.6,4.4),(3.4,5.6),(1.6,7.4)],36),([(-14.,13.7),(-7.,13.2),(0.,13.8),(7.,13.3),(14.,13.9)],230),([(-13.,12.7),(0.,12.8),(13.,12.6)],150),([(-8.5,10.),(-5.,7.),(-3.,5.4)],50),([(9.,10.),(7.,7.),(6.3,4.6),(6.1,2.2),(5.9,0.4)],110),([(4.7,1.0),(4.0,2.8),(3.6,4.8),(3.1,6.8),(2.6,9.0)],110),([(6.0,2.6),(4.6,3.1),(3.2,3.0)],40),([(4.4,-1.8),(3.6,-3.6),(2.9,-5.4)],50),([(6.4,3.6),(8.5,1.),(9.,-3.)],44),([(-4.6,2.),(-6.8,-0.5),(-6.8,-4.4)],46)]
def taban(u, v):
    """çizme tabanının işaretli uzaklığı (m): topuk, ince bel, tarak tek parça; u ileri, v dışa"""
    dd = lambda a,b: 0.0 if a is None else a
    y = lambda cu,cv,ru,rv: (np.hypot((u-cu)/ru,(v-cv)/rv)-1)*min(ru,rv)
    t,b,h = y(0.062,0.004,0.074,0.046),y(-0.018,-0.004,0.062,0.029),y(-0.092,0.0,0.042,0.035); k = 0.020
    mn = lambda a,c: (lambda q: a*q+c*(1-q)-k*q*(1-q))(np.clip(0.5+0.5*(c-a)/k,0,1)); return mn(mn(t,b),h)
def haritalar(orta=False):
    global rs, BOL
    rs = np.random.default_rng(1453); BOL[:] = ORTA if orta else [X0,Z0,S]; olc = BOL[2]/N
    x,z = izgara(N); g1 = gur(N,5.,6,0.55,1); g2 = gur(N,1.6,6,0.6,2); g3 = gur(N,0.35,4,0.6,3); H = 0.030*(g1-0.5)+0.022*(g2-0.5)+0.010*(g3-0.5); cam = np.zeros((N,N)); acik = np.zeros((N,N))
    gx = (gur(N,3.,3,0.5,4)-0.5)*0.5
    for t in TEKER:
        P = egri(t)
        for s in (-0.62,0.62):
            Q = []
            for i,p in enumerate(P): d = P[min(i+1,len(P)-1)]-P[max(i-1,0)]; d = d/np.linalg.norm(d); Q.append((p[0]-d[1]*s,p[1]+d[0]*s))
            d,yol = cizgi(N,Q,0.1,x+gx*0.9+(g2-0.5)*0.30,z); boy = sum(math.hypot(b[0]-a[0],b[1]-a[1]) for a,b in zip(Q,Q[1:])); gucu = (0.20+0.80*sm(g1*0.5+g2*0.5,0.36,0.62))*sm(boy-yol,0.2,4.5); H -= 0.058*np.exp(-(d/0.058)**4)*gucu; H += 0.026*np.exp(-((d-0.110)/0.042)**2)*gucu*(0.4+1.2*g3); cam = np.maximum(cam,0.52*np.exp(-(d/0.11)**2)*gucu); acik = np.maximum(acik,0.7*np.exp(-((d-0.12)/0.06)**2)*gucu)
    IZ = []                                  # izler en son, düz yere basılır: üst üste binen çukurlar toplanıp kabarcık dizisi olmasın
    def yuru(P, n):
        """n adım: her yürüyen kendi hattında, sol sağ ayak sırayla; adım 60-74 cm"""
        L_ = [0.]
        for p,q in zip(P,P[1:]): L_.append(L_[-1]+math.hypot(q[0]-p[0],q[1]-p[1]))
        px,pz = [p[0] for p in P],[p[1] for p in P]; k = 0
        while k < n:
            kac = int(rs.integers(4,11)); ad = rs.uniform(0.60,0.74); s0 = rs.uniform(0,max(0.1,L_[-1]-ad*kac)); yon = 1 if rs.random() < 0.55 else -1; yan = rs.normal(0,0.42); f = rs.uniform(0,6.28); der = rs.uniform(0.5,1.); k += kac
            for i in range(kac):
                q = s0+ad*i+rs.normal(0,0.03)
                if q > L_[-1]-0.02: break
                X_,Z_ = np.interp([q,q+0.02],L_,px),np.interp([q,q+0.02],L_,pz); a = math.atan2(Z_[1]-Z_[0],X_[1]-X_[0]); sl = 1 if i%2 else -1; o = yan+0.16*math.sin(q*1.3+f)+sl*yon*0.085; IZ.append((X_[0]-math.sin(a)*o,Z_[0]+math.cos(a)*o,a+(math.pi if yon < 0 else 0)+sl*0.13+rs.normal(0,0.07),der*rs.uniform(0.6,1.),sl,rs.uniform(0.92,1.06)))
    def ayak(H, px, pz, a, gc, sol, boy):
        w = int(0.26/olc)+1; j,i = int((px-BOL[0])/olc),int((pz-BOL[1])/olc)
        if j-w < 0 or i-w < 0 or j+w >= N or i+w >= N: return
        I = np.s_[i-w:i+w,j-w:j+w]; xx,zz = (x[I]-px)/boy,(z[I]-pz)/boy; u = xx*math.cos(a)+zz*math.sin(a); v = (-xx*math.sin(a)+zz*math.cos(a))*sol
        e = taban(u,v)+(g3[I]-0.5)*0.010; ic = 1-sm(e,-0.007,0.004); sil = gc*(0.45+0.55*sm(g2[I]*0.6+g3[I]*0.4,0.36,0.56)); dip = np.median(H0[I])-0.014-0.007*sm(-u,0.02,0.10)-0.004*sm(u,0.06,0.12)
        rim = 0.0068*np.exp(-((e-0.012)/0.009)**2)*(0.25+1.3*np.clip(g3[I]*1.2-0.2+0.35*np.sign(v)*sol+0.5*sm(-u,0.07,0.13),0,1))
        H[I] = H[I]*(1-ic*sil)+(dip+(H0[I]-np.median(H0[I]))*0.25)*ic*sil+rim*sil*(1-ic); cam[I] = np.maximum(cam[I],0.34*sil*ic)
    asi = np.zeros((N,N))
    for P,n in YOL:
        P = egri(P,30); d,_ = cizgi(N,P,0.5,x+gx,z); asi = np.maximum(asi,np.exp(-(d/0.62)**2))
        yuru(P,int(n*0.62))
    zk = z+gx*2.2+(g2-0.5)*1.1; asi = np.maximum(asi,sm(zk,11.9,12.9)*(1-sm(zk,14.4,15.8))*(0.55+0.45*sm(g1,0.36,0.60))); H -= 0.020*asi
    # topu yerine çeken kızağın sürükleme izi: iki geniş, dibi sıkışmış oluk, kenarında itilmiş toprak
    surt = np.zeros((N,N))
    for s in (-1.30,1.30):
        d = np.abs(x+gx*0.5-s-0.18*np.sin(z*0.55)); gc = sm(z,6.3,6.8)*(1-sm(z+(g1-0.5)*3.,13.0,16.5))*(0.55+0.45*sm(g2,0.35,0.6)); oluk = np.exp(-(d/0.21)**6)*gc; surt = np.maximum(surt,oluk); H -= 0.034*oluk; H += 0.026*np.exp(-((d-0.31)/0.07)**2)*gc*(0.5+0.9*g3)
    cam = np.maximum(cam,0.55*surt*sm(g2*0.6+g1*0.4,0.42,0.60))
    # ıslak: su fıçısının ve küpün dibi, sünger kovası; çukurda birikinti
    for px,pz,r in ((-3.4,1.0,0.85),(-3.05,0.95,0.55),(-3.4,-2.0,0.60),(8.9,8.9,1.2),(-7.7,9.4,1.0)): cam = np.maximum(cam,0.88*(1-sm(np.hypot(x-px,z-pz)+(g2-0.5)*1.3+(g3-0.5)*0.5,r*0.10,r)))
    cam = np.maximum(cam,0.55*sm(g1*0.6+g2*0.4,0.70,0.80)*(0.35+0.65*sm(np.abs(x),6.,11.)))      # seyrek çamur: iri yuvarlak leke yok
    kar = np.hypot(x*0.92,(z-4.2)); yay = np.exp(-((kar-2.55-(g2-0.5)*0.9)/0.62)**2)*sm(z,4.7,5.9)*(0.55+0.45*sm(g3,0.35,0.6))
    # saman: depo çevresi, çit dibi, yem yolu
    sam = 0.70*sm(g2*0.6+g3*0.4,0.62,0.72)*(1-asi)*sm(np.maximum(np.abs(x)-9.5,z-9.),0.,3.)
    for px,pz,r in ((-4.7,2.6,1.6),(-3.0,6.7,1.3),(6.2,2.5,1.2),(9.4,4.6,1.8),(-9.6,3.6,2.0),(0.8,10.6,1.2),(3.2,-5.3,1.1),(-3.2,-5.0,1.2),(0.6,-5.9,0.9),(3.4,0.4,1.0),(4.2,3.6,1.0),(-6.2,4.6,1.4),(5.6,7.4,1.2)): sam = np.maximum(sam,0.90*(1-sm(np.hypot((x-px)*0.8+(z-pz)*0.35,(z-pz)*1.1)+(g2-0.5)*3.4+(g3-0.5)*1.8,r*0.05,r*1.15))*(0.30+0.70*sm(g3*0.6+g2*0.4,0.42,0.60)))      # serpinti: yuvarlak leke değil, dağılmış, seyrelen
    # is/barut: ağız önü yelpazesi (düşman yanına), falya altı, dökülmüş barut izi; kül: meşale dibi
    r = np.hypot(x*1.25,(z+6.9)*0.80); isn = np.arctan2(x,-(z+4.6)); huz = map_coordinates(rs.random(64),[(isn/np.pi*0.5+0.5)*63],order=3,mode='nearest'); iss = 0.74*(1-sm(r+(g1-0.5)*1.8+(g2-0.5)*1.6+(huz-0.5)*2.4,0.3,3.0))*(1-sm(z,-6.0,-4.9))*(0.35+0.65*sm(g2*0.5+huz*0.5,0.34,0.66))      # ışın ışın, yama yama: düz kara levha asfalt gibi okunuyordu
    
    for px,pz,r0,k in ((-3.0,2.05,0.55,0.9),(-3.3,1.55,0.50,0.7),(0.95,3.3,0.8,0.6),(-0.95,3.3,0.8,0.6),(-8.62,-5.28,0.6,0.6),(8.40,-5.22,0.6,0.6),(-6.9,12.15,0.6,0.6),(6.9,12.15,0.6,0.6)): iss = np.maximum(iss,k*(1-sm(np.hypot(x-px,z-pz)+(g2-0.5)*0.8+(g3-0.5)*0.35,r0*0.2,r0)))
    iss = np.maximum(iss,0.40*yay)                      # topun arkasında kararmış yay (geri tepme ve ağızotu isi)
    d,_ = cizgi(N,egri([(-3.1,2.0),(-2.7,0.6),(-2.65,-1.5),(-2.2,-4.0),(-1.7,-5.1)],30),0.1,x+gx*0.5,z); iss = np.maximum(iss,0.40*np.exp(-(d/0.055)**2)*sm(g2,0.42,0.62))
    # boya: R ezilmiş toprak (çakılı gömülmüş), G iri taş (sepet, direk ve istif dibi), B ton (0 koyu, nemli … 1 açık, tozlu)
    import batarya_yer as YR
    dos = np.hypot(np.maximum(np.abs(x)-2.47,0),np.maximum(np.maximum(z-6.55,-5.36-z),0)); is_ = 1-sm(dos+(g1-0.5)*2.6+(g2-0.5)*1.2,0.35,2.7); yn = np.full((N,N),9.)
    for ku,p,ox,oy,oz,ry,rx,rz,s_ in YR.L:
        if oy > 0.2: continue
        r_ = {"SepetA":0.6,"SepetB":0.6,"SepetC":0.6,"SepetD":0.6,"SepetOrta":0.6,"SepetOrta2":0.6,"TorbaA":0.25,"TorbaB":0.25,"FiciSade":0.25,"FiciKapali":0.25,"FiciAcik":0.25,"GulleYatagi":0.8,"Kup":0.3,"SuFicisi":0.3,"Mesale":0.05,"Direk":0.06,"CitKazikA":0.05,"CitKazikB":0.05,"CitKazikC":0.05}.get(p)
        if r_ is not None: yn = np.minimum(yn,np.hypot(x-ox,z-oz)-r_)
    for sx in (-4.25,4.25): yn = np.minimum(yn,np.hypot(x-sx,z+6.5)-0.3)
    dn = yn+(g2-0.5)*0.55+(g3-0.5)*0.30; dip = 1-sm(dn,0.10,0.85); sy = set_y(x,z)
    yola = np.clip(asi*(0.35+1.3*sm(g1*0.45+g2*0.55,0.36,0.64))+0.5*(g3-0.5)*asi,0,1); toz = np.clip(np.maximum(np.maximum(0.95*is_,yola*0.95),0.9*surt)+0.30*(g2-0.5),0,1)*(1-0.85*dip)*(1-sm(sy,0.02,0.2))
    iri = np.clip(np.maximum(0.95*(1-sm(dn,0.35,1.25)),0.75*sm(sy,0.02,0.3))+0.5*(g3-0.5),0,1); iri = np.maximum(iri,0.8*sm(g1*0.35+g2*0.65,0.60,0.70)*(1-is_)*(1-asi))
    g0 = gur(N,9.,4,0.5,7); nem = np.zeros((N,N))
    for px,pz,r_ in ((2.9,4.7,1.3),(3.3,2.6,1.1),(-3.2,0.6,1.6),(3.0,-3.2,1.3),(6.4,5.4,1.2),(-3.4,-3.0,1.3),(5.0,-2.6,1.0)): nem = np.maximum(nem,1-sm(np.hypot((x-px)*0.85,z-pz)+(g2-0.5)*2.0+(g3-0.5)*0.7,r_*0.45,r_*1.05))          # su ve yağ dökülen iş yerleri
    ton = 0.60+0.62*(g0-0.5)+0.30*(sm(g0*0.35+g1*0.65,0.44,0.56)-0.5)+0.24*(g1-0.5)+0.20*(g2-0.5)-0.24*nem-0.22*is_-0.34*dip+0.09*yola*(1-is_)-0.10*surt-0.10*sm(sy,0.02,0.3); ton = np.clip(ton,0.02,1)
    k2 = lambda a: np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).resize((NM,NM),Image.LANCZOS)); 
    if not orta: Image.fromarray(np.stack([k2(toz),k2(iri),k2(ton)],2)).save(OUT+"bat_yer_boya.png")
    # topak: ayakla ezilmemiş toprağın iri taneleri (2-5 cm), izlerin içinde yok
    tp = np.zeros((N,N))
    for q in range(9000):
        px,pz = X0+S*rs.random(),Z0+S*rs.random(); r_ = rs.uniform(0.012,0.034); w = int(r_*1.3/olc)+2; j,i = int((px-BOL[0])/olc),int((pz-BOL[1])/olc)
        if j-w < 0 or i-w < 0 or j+w >= N or i+w >= N: continue
        e = np.hypot((x[i-w:i+w,j-w:j+w]-px)*(0.8+0.45*((q*0.618)%1)),z[i-w:i+w,j-w:j+w]-pz)/r_; tp[i-w:i+w,j-w:j+w] = np.maximum(tp[i-w:i+w,j-w:j+w],r_*0.55*np.sqrt(np.clip(1-e*e,0,1)))
    H += tp*(1-0.62*np.clip(asi+is_,0,1))*(0.35+0.65*sm(g2,0.40,0.62)); H0 = gaussian_filter(H,0.05/olc)
    for q in IZ:
        if not (abs(q[0]) < 2.62 and -5.45 < q[1] < 6.75): ayak(H,*q)          # döşemenin üstü ve toprağa taşan şeridi: iz yok
    G = np.gradient(H,olc); nz,nx = -G[0],-G[1]; k = 1.0; L_ = np.sqrt((nx*k)**2+(nz*k)**2+1); nrm = np.stack([nx*k/L_,nz*k/L_],2)*0.5+0.5; hh = np.clip((H-gaussian_filter(H,0.66/olc))/0.07+0.5,0,1)
    Image.fromarray((np.concatenate([nrm,hh[:,:,None]],2)*255+0.5).astype(np.uint8)).save(OUT+("bat_yer_iz.png" if orta else "bat_yer_izd.png"))
    if orta: print("ORTA iz",len(IZ),flush=True); return
    kuc = lambda a: np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).resize((NM,NM),Image.LANCZOS))
    np.savez(OUT+"bat_yer_maske.npz",cam=kuc(cam),sam=kuc(sam),iss=kuc(iss)); print("HARITA",cam.mean(),sam.mean(),iss.mean(),"iz",nrm.min(),nrm.max(),flush=True)
def ag_ve_ao():
    import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
    from araz import C4, T, R, ic, grup, GRUP; from mathutils import Matrix, Vector, noise
    import batarya as BT, batarya2 as BT2, batarya3 as BT3, esya as ES, batarya_yer as YR
    t0 = time.time(); xs = list(np.arange(-17,17.01,0.85)); zs = [-15,-14,-13.2,-12.5,-11.8,-11.1,-10.4,-9.8,-9.3,-8.9,-8.5,-8.1,-7.75,-7.4,-7.05,-6.6,-6.0,-5,-3.8,-2.6,-1.4,-0.2,0.8,1.6,2.3,3.0,4.2,5.6,7,8.6,10.2,11.8,13.4,15,16.8,19]
    nn = lambda x,z,k,o=0.: noise.noise(Vector((x*k+o,z*k-o*0.7,o)))
    V = []; 
    for z in zs:
        for x in xs: xx = x+(0.16*nn(x,z,1.3,5.) if abs(x) < 16.9 else 0); y = float(set_y(np.array(xx),np.array(z),0.5+0.9*nn(xx,z,0.55),0.5+0.9*nn(xx,z,0.6,3.))); y += 0.16*nn(xx,z,1.7,8.)*min(1.,y/0.5)+0.010*nn(xx,z,0.8,2.); V.append((xx,y,z))
    nx = len(xs); F = [(j*nx+i,(j+1)*nx+i,(j+1)*nx+i+1,j*nx+i+1) for j in range(len(zs)-1) for i in range(nx-1)]
    me = bpy.data.meshes.new("Yer"); me.from_pydata([tuple(C4 @ Vector(v)) for v in V],[],F); me.update(); o = bpy.data.objects.new("Yer",me); bpy.context.scene.collection.objects.link(o)
    if me.polygons[0].normal.z < 0: me.flip_normals()
    uv = me.uv_layers.new(name="UV")
    for l in me.loops: v = V[l.vertex_index]; uv.data[l.index].uv = ((v[0]-X0)/S,1-(v[2]-Z0)/S)
    me.polygons.foreach_set("use_smooth",[True]*len(me.polygons)); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=OUT+"bat_yer.glb",use_selection=True,export_format='GLB',export_yup=True,export_materials='NONE',export_tangents=True); print("YER",len(F)*2,"ucgen",flush=True)
    # eşyayı yerine koy (her parça bir kez kurulur, kopyalanır)
    hz = {}; ur = {}; ur.update(BT.LISTE); ur.update(BT2.LISTE); ur.update(BT3.LISTE); ur.update(BT3.ALET); ur.update(ES.LISTE); sc = bpy.context.scene
    def koy(ad, M):
        if ad not in hz: GRUP.clear(); grup("x"); ur[ad](); hz[ad] = [(q.data,q.matrix_world.copy()) for q in GRUP["x"]]; [bpy.data.objects.remove(q) for q in GRUP["x"]]
        for d,m in hz[ad]: q = bpy.data.objects.new("k",d); sc.collection.objects.link(q); q.matrix_world = C4 @ M @ C4.inverted() @ m
    for ku,p,x,y,z,ry,rx,rz,s in YR.L:
        if p in ("KovaKulp","SancakA","SancakB"): continue
        koy(p,T((x,y,z)) @ R(rx,ry,rz) @ Matrix.Scale(s,4))
    koy("Iskele",Matrix.Identity(4)); koy("Siperlik",T((0,4.3,-6.5)))
    for x in (4.25,-4.25): koy("Bocurgat",T((x,1.16,-6.03)))
    for d,m in hz["Iskele"]: q = bpy.data.objects.new("k",d); sc.collection.objects.link(q); q.matrix_world = Matrix.Scale(-1,4,(1,0,0)) @ m
    for sx in (-1.3,1.3): bpy.ops.mesh.primitive_cube_add(size=1,location=C4 @ Vector((sx,0.36,0))); bpy.context.object.scale = (0.62,9.2,0.72)
    bpy.ops.mesh.primitive_cube_add(size=1,location=C4 @ Vector((0,0.4,0))); bpy.context.object.scale = (2.0,8.6,0.5); bpy.ops.mesh.primitive_cylinder_add(radius=1.05,depth=8.6,location=C4 @ Vector((0,1.6,0)),rotation=(math.pi/2,0,0))
    print("SAHNE",len(sc.objects),round(time.time()-t0),"sn",flush=True)
    m = bpy.data.materials.new("ao"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); a = nt.nodes.new("ShaderNodeAmbientOcclusion"); a.samples = 24; a.inputs["Distance"].default_value = 1.15; e = nt.nodes.new("ShaderNodeEmission"); c = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(a.outputs["AO"],e.inputs[0]); nt.links.new(e.outputs[0],c.inputs[0]); im = bpy.data.images.new("ao",NM,NM); im.colorspace_settings.name = 'Non-Color'; q = nt.nodes.new("ShaderNodeTexImage"); q.image = im; nt.nodes.active = q; o.data.materials.append(m)
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 8; sc.cycles.use_denoising = False; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; sc.render.bake.margin = 4; bpy.ops.object.bake(type='EMIT'); p = np.zeros(NM*NM*4,np.float32); im.pixels.foreach_get(p); ao = p.reshape(NM,NM,4)[::-1,:,0]; ao = gaussian_filter(ao,0.7); np.save(OUT+"bat_yer_ao.npy",ao); print("AO",ao.min(),ao.mean(),round(time.time()-t0),"sn",flush=True)
def ova():
    """mevzinin çevresindeki ovanın (x −78…78, z −66…46) boyası ve maskesi: araba yolları, yanık yelpaze, gülle çukurları, kuru ot"""
    W,D,OX,OZ = 156.,112.,-78.,-66.; nx,nz = 1024,736; u = (np.arange(nx)+0.5)/nx*W+OX; w = (np.arange(nz)+0.5)/nz*D+OZ; x,z = np.meshgrid(u,w); r = np.random.default_rng(29)
    def g(m, ok, pur, toh):
        q = np.random.default_rng(toh); t = np.zeros((nz,nx)); a = 1.; s_ = 0.; yy,xx = (z-OZ),(x-OX)
        for o in range(ok): G = q.random((int(D/m*2**o)+6,int(W/m*2**o)+6)); t += a*map_coordinates(G,[yy/m*2**o+1,xx/m*2**o+1],order=3,mode='reflect'); s_ += a; a *= pur
        t /= s_; return np.clip((t-t.mean())/(t.std()*5)+0.5,0,1)
    g1,g2,g3 = g(34.,4,0.5,1),g(11.,5,0.55,2),g(3.2,4,0.6,3); yol = np.zeros((nz,nx)); cam = np.zeros((nz,nx)); gx = (g(14.,2,0.5,4)-0.5)*7
    for P in ([(-78,21),(-50,19),(-20,17.5),(10,18.5),(40,17),(78,20)],[(14,46),(10,32),(8,18)],[(-60,20),(-50,10),(-44,2)],[(50,18),(45,9),(42,2)],[(-18,18),(-24,2),(-27,-12),(-20,-30)],[(18,18),(25,4),(30,-10),(34,-30),(28,-52)],[(78,-20),(54,-17),(38,-9),(27,1)],[(66,-64),(50,-40),(36,-26),(30,-10)],[(20,-6),(38,-22),(60,-26),(78,-34)]):
        E = egri(P,40); boy = sum(math.hypot(q[0]-p_[0],q[1]-p_[1]) for p_,q in zip(E,E[1:])); son = lambda s_: 1-sm(s_,boy-14.,boy-1.) if P[-1][0] != 78 else 1.
        for s_ in (-0.9,0.9): d,l_ = cizgi(nx,E,0.1,x+gx*0.25+s_,z+gx*0.2+(s_ if P[-1][0] == 78 else 0)); cam = np.maximum(cam,0.95*np.exp(-(d/0.36)**2)*sm(g2,0.22,0.48)*son(l_))
        d,l_ = cizgi(nx,E,0.1,x+gx*0.25,z+gx*0.2); yol = np.maximum(yol,np.exp(-((d+(g3-0.5)*1.4)/2.2)**4)*(0.55+0.45*g2)*son(l_))
    yan = (1-sm(np.hypot(x*1.25,(z+10)*0.62)+(g2-0.5)*13+(g3-0.5)*5,2.,17.))*(1-sm(z,-8.,-3.)); iss = 0.85*yan; ton = 0.52+1.25*(g1-0.5)+0.80*(g2-0.5)+0.24*(g3-0.5); iri = 0.75*sm(g2*0.6+g3*0.4,0.52,0.66)
    for i in range(26):
        cx,cz = (r.uniform(-74,74),r.uniform(-64,-18)); q = r.uniform(0.9,2.6); d = np.hypot(x-cx,(z-cz)*1.1)+(g3-0.5)*1.6; iss = np.maximum(iss,(0.95)*(1-sm(d,q*0.35,q*0.95))); ton += 0.34*np.exp(-((d-q*1.35)/(q*0.38))**2); ton -= 0.18*np.exp(-(d/(q*2.6))**2); iri = np.maximum(iri,np.exp(-((d-q*1.4)/(q*0.6))**2))
    for i in range(34):                                  # seken güllelerin sürdüğü yarıklar: koyu oluk, iki yanında savrulmuş açık toprak
        cx,cz = r.uniform(-72,72),r.uniform(-60,-15); a_ = r.uniform(-0.55,0.55); b_ = r.uniform(2.2,7.5); u_ = (x-cx)*math.sin(a_)+(z-cz)*math.cos(a_); w_ = (x-cx)*math.cos(a_)-(z-cz)*math.sin(a_)+(g3-0.5)*0.9
        uc = np.clip(1-np.abs(u_)/b_,0,1)**0.6; q = 0.42*uc+0.02; iss = np.maximum(iss,0.80*np.exp(-(w_/q)**2)*(uc > 0)); ton += 0.42*np.exp(-((np.abs(w_)-q*1.9)/(q*0.9))**2)*(uc > 0)*uc; iri = np.maximum(iri,0.8*np.exp(-((np.abs(w_)-q*1.9)/(q*1.1))**2)*(uc > 0))
    # ordugâhın ateş yerleri (arkada)
    for cx,cz in ((-30,30),(-52,34),(33,33),(56,31),(-12,38)): d = np.hypot(x-cx,z-cz)+(g3-0.5)*1.2; iss = np.maximum(iss,0.9*(1-sm(d,0.4,1.6))); yol = np.maximum(yol,0.8*(1-sm(d,2.,6.)))
    ot = np.clip(sm(g1*0.55+g2*0.45,0.47,0.62)*1.0+0.25*(g3-0.5),0,1)*(1-yol)*(1-np.clip(iss*1.3,0,1)); ton = np.clip(ton+0.10*yol-0.12*ot,0.05,1)
    k = lambda a: (np.clip(a,0,1)*255).astype(np.uint8); Image.fromarray(np.stack([k(np.ones_like(x)),k(cam),k(ot*0.92),np.maximum(k(iss),1)],2)).save(OUT+"bat_ova_maske.png"); Image.fromarray(np.stack([k(yol),k(iri),k(ton)],2)).save(OUT+"bat_ova_boya.png"); print("OVA",ot.mean(),iss.mean(),ton.mean())
def ot_harita(N=512):
    """çiğnenmeyen kenarlardaki nisan otu, 0-1; yol, tekerlek ve is lekesinde yok"""
    u = (np.arange(N)+0.5)/N*S; x,z = np.meshgrid(u+X0,u+Z0); q = np.random.default_rng(91)
    def g(m, ok):
        t = np.zeros((N,N)); a = 1.
        for o in range(ok): G = q.random((int(S/m*2**o)+6,)*2); t += a*map_coordinates(G,[(z-Z0)/m*2**o+1,(x-X0)/m*2**o+1],order=3,mode='reflect'); a *= 0.55
        return np.clip((t-t.mean())/(t.std()*5)+0.5,0,1)
    n_ = 0.55*g(5.2,3)+0.45*g(1.3,3); ds = np.hypot(np.maximum(np.abs(x)-7.4,0),np.maximum(np.abs(z-1.)-7.6,0))
    M = sm(ds*0.24+(n_-0.5)*3.0,0.62,1.12)*sm(z,-7.4,-5.8); k = lambda f: np.asarray(Image.open(OUT+f).resize((N,N),Image.LANCZOS)).astype(float)/255
    b,m_ = k("bat_yer_boya.png"),k("bat_yer_maske.png"); M *= (1-0.92*sm(b[...,0],0.35,0.85))*(1-np.clip(m_[...,1]*1.4,0,1))*(1-np.clip(m_[...,3]*1.5,0,1))
    Image.fromarray((M*255).astype(np.uint8)).save(OUT+"bat_yer_ot.png"); print("OT",M.mean()); return M
def toprak():
    """eşya diplerindeki toprak yığını, taşlar ve kuru ot (iki ağ: Toprak, Ot). Köşe rengi: R diplerde koyuluk (1 açık), G taş, B ton"""
    import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
    from araz import C4; from mathutils import Vector, noise; import batarya_yer as YR, random
    r = random.Random(414); V = []; F = []; C = []; OV = []; OF = []; OC = []; ON = []
    nn = lambda x,z,k,o=0.: noise.noise(Vector((x*k+o,z*k-o*0.7,o)))
    yer = lambda x,z: float(set_y(np.array(x),np.array(z)))
    def tas(x,z,b,y0=None):
        """köşeli taş: bozulmuş sekizyüzlü (14 üçgen), üçte biri gömülü"""
        y = (yer(x,z) if y0 is None else y0)+b*0.12; a0 = r.uniform(0,6.28); n = len(V); t = r.uniform(0.35,0.95); ex = r.uniform(0.75,1.3)
        ust = r.uniform(0.45,0.75)*b; V.append((x+r.uniform(-.2,.2)*b,y+ust,z+r.uniform(-.2,.2)*b)); C.append((0.95,1.,t))
        for i in range(5): a = a0+i*1.2566+r.uniform(-.25,.25); q = b*r.uniform(0.62,0.85); V.append((x+math.cos(a)*q*ex,y+ust*r.uniform(0.55,0.95),z+math.sin(a)*q/ex)); C.append((0.95,1.,t))
        for i in range(5): a = a0+i*1.2566+r.uniform(-.25,.25); q = b*r.uniform(0.85,1.05); V.append((x+math.cos(a)*q*ex,y-b*0.25,z+math.sin(a)*q/ex)); C.append((0.35,1.,t*0.8))
        for i in range(5): j = (i+1)%5; F.extend([(n,n+1+j,n+1+i),(n+1+i,n+1+j,n+6+j),(n+1+i,n+6+j,n+6+i)])
    def halka(x,z,rx,h,g,seg=14,rz=None,ry=0.,kat=4,ic=0.10,y0=None,tn=0.45,ac=0.):
        """taban çevresine yığılmış, basılmış toprak: içi eşyanın içinde, dışı yere iner"""
        rz = rx if rz is None else rz; n = len(V); o = r.uniform(0,50); c,s_ = math.cos(ry),math.sin(ry); P = ((-ic,1.0,0.30),(0.10,0.80,0.42),(0.42,0.34,0.72),(1.0,-0.12,1.0)) if kat == 4 else ((-ic,1.0,0.30),(0.35,0.55,0.60),(1.0,-0.12,1.0))
        for j,(q,hh,k) in enumerate(P):
            for i in range(seg):
                a = 2*math.pi*i/seg+(0.5*j*2*math.pi/seg); n1 = nn(math.cos(a)*1.2+o,math.sin(a)*1.2,1.0); n2 = nn(math.cos(a)*2.6+o,math.sin(a)*2.6+j,1.3,3.); gg = q*g*(1+0.75*n1) if q > 0 else q; e = 4. if rz != rx else 2.; ca,sa = math.cos(a),math.sin(a); m = (abs(ca)**e+abs(sa)**e)**(-1/e); u,v = ca*m*(rx+gg),sa*m*(rz+gg)
                X,Z = x+u*c+v*s_,z-u*s_+v*c; Y = (yer(X,Z) if y0 is None else y0); V.append((X,Y+hh*h*(1+0.8*n2) if hh > 0 else Y-0.025,Z)); C.append((1-(1-k)*(1-ac),0.,tn,min(1.,max(0.,hh*h*(1+0.8*n2)/0.04)) if hh > 0 else 0.))
        m = len(P)
        for j in range(m-1):
            for i in range(seg):
                a,b = n+j*seg+i,n+j*seg+(i+1)%seg; A,B = a+seg,b+seg; F.append((a,b,A) if False else (a,A,b)); F.append((b,A,B))
    def ot(x,z,b,sayi=6,y0=None):
        y = yer(x,z) if y0 is None else y0; kuru = r.random()
        for i in range(sayi):
            a = r.uniform(0,6.28); e = r.uniform(0.010,0.017)*b/0.22; l = b*r.uniform(0.55,1.15); yat = r.uniform(0.25,0.85); px,pz = x+r.uniform(-.05,.05),z+r.uniform(-.05,.05); dx,dz = math.cos(a),math.sin(a); n = len(OV); t = min(1,max(0,kuru+r.uniform(-.25,.25)))
            for q,w,k in ((0.,1.,0.),(0.55,0.75,0.6),(1.,0.05,1.)):
                h = l*q*(1-0.30*yat*q); u = l*yat*q*q*0.9
                for s_ in ((-1,1) if q < 1 else (0,)): OV.append((px+dx*u-dz*e*w*s_,y-0.01+h,pz+dz*u+dx*e*w*s_)); OC.append((k,t,0.)); ON.append((dx*0.35,0.9,dz*0.35))
            OF.extend([(n,n+1,n+2),(n+1,n+3,n+2),(n+2,n+3,n+4)])
    KY = 1.      # küreğin ağzı yerel +z yönünde
    for ku,p,x,y,z,ry,rx,rz,s_ in YR.L:
        if y > 0.2 and p != "Direk": continue
        a = math.radians(ry)
        if p[:5] == "Sepet":
            on = abs(x) < 12.5; halka(x,z,0.62*s_,r.uniform(0.22,0.32) if on else r.uniform(0.15,0.24),r.uniform(0.50,0.72) if on else r.uniform(0.42,0.60),18 if on else 11,kat=4 if on else 3,tn=0.72,ac=0.62)
            for i in range(5 if on else 2): b = r.uniform(0,6.28) if not on else r.uniform(0.2,2.9); q = r.uniform(0.70,1.15); tas(x+(math.cos(b)*q if on else -math.copysign(1,x)*abs(math.sin(b))*q),z+(math.sin(b)*q if on else math.cos(b)*q),r.uniform(0.035,0.10))
            for i in range(2): b = r.uniform(0.1,3.0); q = r.uniform(0.62,0.95); ot(x+(math.cos(b)*q if on else -math.copysign(1,x)*math.sin(b)*q),z+(math.sin(b)*q if on else math.cos(b)*q),r.uniform(0.14,0.27))
        elif p[:5] == "Torba" and y < 0.05: halka(x,z,0.31,0.065,0.20,10,0.17,a,3)
        elif p in ("FiciSade","FiciKapali","FiciAcik","SuFicisi","Kup"): halka(x,z,0.235 if p[0] == "F" else 0.27,0.075,0.24,12,kat=3)
        elif p == "GulleYatagi":
            halka(x,z,0.80,0.095,0.36,24,1.12,a,3)
            for i in range(9): b = r.uniform(0,6.28); tas(x+math.cos(b)*r.uniform(1.0,1.3),z+math.sin(b)*r.uniform(1.3,1.6),r.uniform(0.02,0.05))
        elif p == "Kova": halka(x,z,0.135,0.040,0.13,10,kat=3)
        elif p == "HalatYer": halka(x,z,0.44,0.045,0.24,18,kat=3,ic=0.05)
        elif p == "KurekYer" and y < 0.05: halka(x+0.50*math.sin(a)*KY,z+0.50*math.cos(a)*KY,0.15,0.040,0.13,10,0.20,a,3); halka(x-0.35*math.sin(a)*KY,z-0.35*math.cos(a)*KY,0.05,0.030,0.10,10,0.30,a,3)
        elif p == "Tomruk" and y < 0.2: halka(x,z,0.10,0.070,0.22,16,0.80,a,3)
        elif p in ("Mesale","Direk") or p[:8] == "CitKazik":
            b_ = 1.0 if p == "Mesale" else (1.25 if p == "Direk" else 0.8); halka(x,z,0.055*b_,0.10*b_,0.20*b_,10,kat=3,ic=0.03)
            for i in range(5 if p[0] != "C" else 3): b = i*6.28/5+r.uniform(-.4,.4); q = r.uniform(0.11,0.19)*b_; tas(x+math.cos(b)*q,z+math.sin(b)*q,r.uniform(0.035,0.075)*b_)
            if p[0] != "M":
                for i in range(3): b = r.uniform(0,6.28); ot(x+math.cos(b)*0.15,z+math.sin(b)*0.15,r.uniform(0.16,0.30))
        elif p in ("Sehpa","SehpaYatik"):
            for u,v in ((-0.68,0.),(0.68,0.)) if p == "Sehpa" else ((0.,-0.9),(0.,0.9)): halka(x+u*math.cos(a)+v*math.sin(a),z-u*math.sin(a)+v*math.cos(a),0.06,0.05,0.13,8,kat=3,ic=0.03)
    for x,z in ((5.105,-5.25),(6.02,-5.15)):              # atış tahtasının ayakları: çakılınca kabaran toprak, sıkıştırma taşı
        halka(x,z,0.05,0.13,0.27,12,kat=3,ic=0.03)
        for i in range(7): b = i*6.28/7+r.uniform(-.4,.4); q = r.uniform(0.10,0.24); tas(x+math.cos(b)*q,z+math.sin(b)*q,r.uniform(0.035,0.085))
        for i in range(2): b = r.uniform(0,6.28); ot(x+math.cos(b)*0.2,z+math.sin(b)*0.2,r.uniform(0.14,0.26))
    # iskele ayağı: iri takoz taş ve yığın; döşeme kenarına savrulmuş toprak
    for sx in (-4.25,4.25):
        halka(sx,-6.50,0.26,0.12,0.42,14)
        for i in range(8): b = r.uniform(0,6.28); q = r.uniform(0.34,0.70); tas(sx+math.cos(b)*q,-6.5+math.sin(b)*q,r.uniform(0.04,0.11))
    def serit(P, h, g, tasma=1.):
        """döşeme kenarına dayanmış alçak toprak şeridi: P orta çizgisi, dışa doğru iner"""
        n = len(V); k = len(P); UST = 0.080; m = 6
        for i,(x,z,nx,nz) in enumerate(P):
            v1 = nn(x,z,1.7,4.); v2 = nn(x,z,0.7,9.); v3 = nn(x,z,4.1,2.); hh = max(0.015,h*(0.75+1.3*v1+0.9*v2)); gg = g*(1.35+0.9*v2+0.9*v3); uc = min(1.,min(i,k-1-i)/3.)
            hh = h*(0.40+1.1*max(0.,v1+0.25)+0.7*max(0.,v2)); tas_ = max(0.,v1-0.24)*1.1*g*tasma*uc      # toprak kalasın dibinde kalır, üstüne yalnız birkaç yerde azıcık taşar: ucu ve kalınlığı okunsun
            for q,y,c_,ke in ((-0.05-tas_,0.030 if tas_ > 0.01 else 0.0,0.20 if tas_ <= 0.01 else 0.9,0. if tas_ > 0.01 else 1.),(0.012,0.004+tas_*0.10,0.24,1.),(0.085,hh*0.90*uc,0.80,1.),(0.085+0.34*gg,hh*0.72*uc,0.92,1.),(0.085+0.70*gg,hh*0.24*uc,0.97,0.75),(0.085+1.05*gg,-0.012,1.,0.)): V.append((x+nx*q,y,z+nz*q)); C.append((c_,0.,0.46,ke*uc))
        for i in range(k-1):
            for j in range(m-1): a = n+i*m+j; F.append((a,a+1,a+m)); F.append((a+1,a+m+1,a+m))
    zz = np.arange(-5.1,6.4,0.24); serit([(2.44,z,1,0) for z in zz],0.075,0.30); serit([(-2.44,z,-1,0) for z in zz],0.075,0.30); serit([(x,6.52,0,1) for x in np.arange(-2.4,2.45,0.24)],0.065,0.32,0.30)
    for x,z,q in ((2.44,6.50,0.06),(-2.44,6.52,0.06)): halka(x,z,q,0.092,0.24,14,kat=4,ic=q*0.98)          # açıkta kalan kalas köşeleri
    for sx in (-1,1): serit([(x,-6.47+sx*0.125,0,sx) for x in np.arange(-4.0,4.05,0.30)],0.050,0.24,0.35)          # siperlik eşiğinin iki yanı
    halka(-7.95,3.15,0.30,0.44,0.62,16,kat=4,ic=0.29,tn=0.62); halka(-7.35,2.86,0.16,0.20,0.40,12,kat=4,ic=0.155,tn=0.66)          # kazılmış toprak yığını
    for i in range(16): b = r.uniform(0,6.28); q = r.uniform(0.55,1.15); tas(-7.85+math.cos(b)*q,3.1+math.sin(b)*q,r.uniform(0.02,0.055))
    # setin sırtında, çit boyunca, yan sepetlerin önünde kuru ot; açıklıkta taş öbekleri
    for i in range(100):
        x = r.uniform(-15.6,15.6); z = r.uniform(-12.2,-7.9)
        if abs(x) > 4.8 and yer(x,z) > 0.25 and nn(x,z,0.6,7.) > -0.10: ot(x,z,r.uniform(0.16,0.34),5)
    for i in range(60):
        x = math.copysign(r.uniform(13.6,16.2),r.random()-0.5); z = r.uniform(-8.,3.); ot(x,z,r.uniform(0.16,0.32),5)
    for i in range(70):
        x = r.uniform(-12.2,12.2); z = 11.6+r.gauss(0,0.16) if i%2 else r.uniform(15.4,18.4)
        if nn(x,z,0.5,3.) > -0.15: ot(x,z,r.uniform(0.14,0.30),6)
    for i in range(30): x,z = r.uniform(-0.6,4.2),r.uniform(-6.35,-5.1); tas(x,z,r.uniform(0.012,0.040))          # siperlikle namlu arası: kopan taş, ezilmiş ot
    for i in range(7): ot(r.uniform(0.2,4.4),-6.42+r.gauss(0,0.10),r.uniform(0.08,0.17),5)
    for i in range(34):
        x,z = math.copysign(r.uniform(5.2,12.3),r.random()-0.5),r.uniform(-4.9,11.)
        if nn(x,z,0.45,11.) > 0.02:
            for q in range(2): tas(x+r.gauss(0,0.22),z+r.gauss(0,0.22),r.uniform(0.018,0.06))
            if abs(x) > 8.2: ot(x+0.2,z,r.uniform(0.10,0.20),5)
    # mevzinin çiğnenmeyen kenarları: ot haritası (gölgelendirici de okur) ve aynı yerlere dikili sık kısa saplar (sap başına tek üçgen)
    M = ot_harita(); n_ = M.shape[0]; say = 0
    for i in range(9000):
        x = r.uniform(-13.0,13.0); z = r.uniform(-6.4,14.0); p_ = M[min(n_-1,int((z-Z0)/S*n_)),min(n_-1,int((x-X0)/S*n_))]
        if r.random() > p_**1.5 or say > 900: continue
        say += 1; y = yer(x,z); kuru = r.random()**2
        for k_ in range(8):
            a = r.uniform(0,6.28); l = r.uniform(0.045,0.13)*(0.6+0.6*p_); e = r.uniform(0.007,0.012); yat = r.uniform(0.2,0.8); px,pz = x+r.gauss(0,.07),z+r.gauss(0,.07); dx,dz = math.cos(a),math.sin(a); n = len(OV); t = min(1,max(0,kuru+r.uniform(-.2,.2)))
            for w,k in ((-1,0.15),(1,0.15),(0,1.)): u = l*yat*0.6 if k == 1. else 0.; OV.append((px+dx*u-dz*e*w,y-0.006+(l if k == 1. else 0.),pz+dz*u+dx*e*w)); OC.append((k,t,0.)); ON.append((dx*0.35,0.9,dz*0.35))
            OF.append((n,n+1,n+2))
    print("ot öbeği",say)
    for ad,v,f,c,nr in (("Toprak",V,F,C,None),("Ot",OV,OF,OC,ON)):
        me = bpy.data.meshes.new(ad); me.from_pydata([tuple(C4 @ Vector(q)) for q in v],[],f); me.update(); o = bpy.data.objects.new(ad,me); bpy.context.scene.collection.objects.link(o)
        ca = me.color_attributes.new(name="Col",type='FLOAT_COLOR',domain='POINT'); ca.data.foreach_set("color",[u for q in c for u in (*q,*((1.,) if len(q) < 4 else ()))]); me.color_attributes.active_color = ca; me.color_attributes.render_color_index = 0
        uv = me.uv_layers.new(name="UV")
        for l in me.loops: q = v[l.vertex_index]; uv.data[l.index].uv = (q[0]*0.1,q[2]*0.1)
        if ad == "Toprak":
            fl = [p_ for p_ in me.polygons if (me.vertices[p_.vertices[0]].co.z is not None) and p_.normal.z < -0.15]; print("ters",len(fl)); 
            for p_ in fl: p_.flip()
            me.polygons.foreach_set("use_smooth",[c[p_.vertices[0]][1] < 0.5 for p_ in me.polygons])
        else: me.polygons.foreach_set("use_smooth",[True]*len(me.polygons)); me.normals_split_custom_set_from_vertices([tuple(C4.to_3x3() @ Vector(q)) for q in nr])
        me.update(); print(ad,len(f),"ucgen",flush=True)
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=OUT+"bat_toprak.glb",use_selection=True,export_format='GLB',export_yup=True,export_materials='NONE',export_tangents=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False)
def birlestir():
    q = np.load(OUT+"bat_yer_maske.npz"); ao = np.load(OUT+"bat_yer_ao.npy"); Image.fromarray(np.stack([(np.clip(ao,0,1)*255).astype(np.uint8),q["cam"],q["sam"],np.maximum(q["iss"],1)],2)).save(OUT+"bat_yer_maske.png"); print("MASKE")
if __name__ == "__main__":
    a = sys.argv[1:] or ["harita","ao"]
    if "harita" in a or "boya" in a: haritalar()
    if "harita" in a: haritalar(True); BOL[:] = [X0,Z0,S]
    if "ao" in a: ag_ve_ao()
    if "toprak" in a: toprak()
    if "ova" in a: ova()
    birlestir()
