# ordugah3.py — F1: ordugâh mutfağı. Tente, taş ocaklı kazanlar, dev kazan, tezgâh, çuvallar, askı, kütük, kümes, örme çit. Kökler yerde, metre.
from ordugah1 import *
from batarya2 import _parca
from ordugah1 import _komur

# ------------------------------------------------------------------ malzemeler
def tente2(h="cbbd9b", ad="", is_=1.0):
    """tente bezi: el dokuması keten, enleri dikişle birleşmiş; sırta doğru ocak isi, yağmur izi, yama. cev = (u boyuna, v ene, 1) metre"""
    def f(m):
        c = hx(h); d = m.ayir(m.cev); w = m.vek(d[0],d[1],0.); g = m.gur(w,1.3,6,0.62); g2 = m.gur(w,17.,5,0.68); i = m.gur(w,95.,4,0.72); s1 = m.car(m.mat('SINE',m.car(d[0],760.)),m.mat('SINE',m.car(d[1],760.)))
        ipl = m.gur(m.vek(m.car(d[0],14.),m.car(d[1],240.),0.),1.,3); ipl2 = m.gur(m.vek(m.car(d[0],240.),m.car(d[1],14.),4.),1.,3)
        a = m.kar(m.ara(g,0.30,0.70),k_(c,0.74),k_(c,1.12)); a = m.kar(m.ara(m.top_(m.car(ipl,0.5),m.car(ipl2,0.5)),0.40,0.62,0.30,0.),a,k_(c,0.55)); a = m.kar(m.ara(i,0.55,0.8,0.,0.25),a,k_(c,1.35)); a = m.kar(m.ara(g2,0.42,0.68,0.32,0.),a,k_(c,0.52))
        # en dikişleri: 0,78 m'de bir çift sıra; yanında kir
        q = m.mat('ABSOLUTE',m.cik(m.mat('FRACT',m.car(d[1],1/0.78)),0.5)); dk = m.ara(q,0.012,0.022,1.,0.); dk2 = m.ara(q,0.020,0.075,1.,0.); a = m.kar(m.car(dk2,0.42),a,k_(c,0.45)); a = m.kar(m.car(dk,0.75),a,k_(c,0.34))
        # yağmurun taşıdığı kir: aşağı (u) akan çizgiler; lekeler
        ak = m.car(m.ara(m.gur(m.vek(m.car(d[0],0.7),m.car(d[1],9.),2.),1.,5,0.62),0.52,0.70),0.45); a = m.kar(ak,a,hx("8b7752")); lk = m.gur(m.kay(w,m.vek(3.,7.,0.)),2.1,6,0.66); a = m.kar(m.car(m.ara(lk,0.58,0.66),0.38),a,hx("9a8560"))
        isl = m.car(m.ara(m.top_(m.mat('ABSOLUTE',d[0]),m.car(m.cik(m.gur(w,2.4,6,0.66),0.5),1.6)),0.15,1.75,1.,0.),is_); a = m.kar(m.car(isl,0.62),a,hx("3a2f25"))
        return m.son(a,0.93,0.,m.top_(m.car(s1,0.0004),m.car(m.cik(g2,0.5),0.0020),m.car(m.cik(i,0.5),0.0007),m.car(dk,0.0030)),1.0,bevel=0.)
    return bir("tente2"+h+ad+str(is_),f)
def sacak2(h="7d2320", h2="c49a4a"):
    """tente saçağı: kızıl yün, dilimli; dibinde sarı kaytan ve damla motif. cev = (boy, aşağı, 1) metre"""
    def f(m):
        c = hx(h); d = m.ayir(m.cev); w = m.vek(d[0],d[1],3.); g = m.gur(w,3.2,6,0.62); g2 = m.gur(w,48.,5,0.7); s1 = m.car(m.mat('SINE',m.car(d[0],900.)),m.mat('SINE',m.car(d[1],900.))); a = m.kar(m.ara(g,0.3,0.7),k_(c,0.66),k_(c,1.22)); a = m.kar(m.ara(g2,0.40,0.68,0.35,0.),a,k_(c,0.5)); a = m.kar(m.car(m.ara(m.gur(w,1.7,5),0.52,0.72),0.40),a,hx("9a5a48"))
        t = m.cik(m.mat('FRACT',m.car(d[0],1/0.30)),0.5); y1 = m.mat('ABSOLUTE',m.cik(d[1],0.055)); ky = m.ara(y1,0.010,0.014,1.,0.); tx = m.car(t,0.30); ty = m.cik(d[1],0.165); r = m.mat('SQRT',m.top_(m.car(tx,tx,1.9),m.car(ty,ty))); dm = m.car(m.ara(r,0.052,0.056,1.,0.),m.ara(r,0.036,0.040)); ic_ = m.ara(r,0.014,0.018,1.,0.)
        su = m.enb(ky,dm,ic_); a = m.kar(m.car(su,m.ara(g2,0.32,0.46,0.45,0.95)),a,hx(h2)); a = m.kar(m.car(m.ara(m.gur(w,6.,5,0.66),0.55,0.72),0.45),a,hx("5b4a38"))
        return m.son(a,0.93,0.,m.top_(m.car(s1,0.0004),m.car(m.cik(g2,0.5),0.0014),m.car(su,0.0016)),1.0,bevel=0.)
    return bir("sacak2"+h,f)
def kazan2(h="8f5636", is_y=0.62, ad="", kalay=False):
    """dövme bakır kazan: çekiç gözleri, dibinde kalın is, ağzına doğru yalamış alev; sızmış yemek. is_y: isin tepesi (m)"""
    def f(m):
        c = hx(h if not kalay else "8f8a80"); w = m.yer; d = m.ayir(w); ck = m.vor(m.kay(w,m.olc(m.n_renk(w,14.),(0.012,)*3)),26.,'SMOOTH_F1'); g = m.gur(w,5.,6,0.64); g2 = m.gur(w,34.,5,0.7); i = m.gur(w,150.,4,0.72)
        ok = m.ara(g,0.28,0.72); a = m.kar(ok,k_(c,1.10),k_(c,0.62)); a = m.kar(m.ara(g2,0.42,0.68,0.35,0.),a,k_(c,0.45)); a = m.kar(m.car(m.ara(m.gur(w,9.,5),0.56,0.70),0.35),a,hx("a86a44") if not kalay else hx("8a6a50"))
        ke = m.car(m.kenar(0.006,0.03,0.3),m.ara(g2,0.3,0.6)); a = m.kar(m.car(ke,0.75),a,k_(c,1.75))
        ak = m.car(m.ara(m.gur(m.vek(m.car(d[0],16.),m.car(d[1],1.6),m.car(d[2],16.)),1.,4,0.6),0.56,0.66),m.ara(d[1],is_y-0.05,is_y+0.35),0.0 if kalay else 0.55); a = m.kar(ak,a,hx("5b3a1c"))
        sl = m.ara(m.top_(d[1],m.car(m.cik(m.gur(w,7.,6,0.66),0.5),0.55),m.car(m.cik(m.gur(m.vek(m.car(d[0],12.),m.car(d[1],1.5),m.car(d[2],12.)),1.,4),0.5),0.45)),is_y-0.13,is_y+0.10,1.,0.) if not kalay else 0.; a = m.kar(m.car(sl,0.94) if not kalay else 0.,a,m.kar(m.ara(g2,0.35,0.7),hx("0f0d0c"),hx("2b2522")))
        a = m.kar(m.car(m.kuytu(0.035),0.7),a,hx("1a100a")); rg = m.karf(ok,0.34,0.56)
        return m.son(a,m.karf(sl,m.karf(g2,rg,0.6),0.86) if not kalay else m.karf(g2,0.34,0.55),m.karf(sl,0.95,0.15) if not kalay else 0.9,m.top_(m.car(ck,0.0060),m.car(m.cik(g2,0.5),0.0016),m.car(m.cik(i,0.5),0.0006),m.car(sl,m.cik(g2,0.5),0.005)),1.0,bevel=0.002)
    return bir("kazan2"+h+str(is_y)+ad+str(kalay),f)
def pilav2():
    """nohutlu pilav: ayrı ayrı taneler, tereyağı parlaklığı"""
    def f(m):
        w = m.yer; n = m.n_renk(w,60.); v = m.vor(m.kay(m.olc(w,(190.,190.,70.)),m.olc(n,(2.,)*3)),1.); r = m.ayir(m.vor(m.kay(m.olc(w,(190.,190.,70.)),m.olc(n,(2.,)*3)),1.,'F1',"Color"))[0]; v2 = m.vor(m.kay(m.olc(w,(70.,190.,190.)),m.olc(n,(2.,)*3)),1.); s = m.ara(m.gur(w,30.,3),0.47,0.53); vv = m.karf(s,v,v2); g = m.gur(w,9.,5)
        a = m.kar(r,hx("c9b37c"),hx("eadcb0")); a = m.kar(m.ara(vv,0.42,0.85),a,hx("6f5426")); a = m.kar(m.ara(g,0.42,0.68,0.,0.45),a,hx("b98a38")); a = m.kar(m.car(m.kuytu(0.03),0.6),a,hx("5a3f1a"))
        return m.son(a,m.karf(g,0.35,0.6),0.,m.top_(m.car(vv,-0.0040),m.car(m.cik(g,0.5),0.012)),1.0,bevel=0.)
    return bir("pilav2",f)
def yahni2(h="6e3716", h2="b0702c", ad=""):
    """koyu et suyu: yüzünde yağ gözleri, ince köpük"""
    def f(m):
        w = m.yer; g = m.gur(w,8.,5,0.6); v = m.vor(m.kay(w,m.olc(m.n_renk(w,20.),(0.02,)*3)),34.); r = m.ayir(m.vor(m.kay(w,m.olc(m.n_renk(w,20.),(0.02,)*3)),34.,'F1',"Color"))[0]; yg = m.car(m.ara(v,0.34,0.26),m.ara(r,0.45,0.5)); hl = m.car(m.ara(v,0.34,0.31),m.ara(v,0.26,0.29),m.ara(r,0.45,0.5)); a = m.kar(m.ara(g,0.3,0.7),k_(hx(h),0.7),hx(h)); a = m.kar(m.car(yg,0.8),a,hx(h2)); a = m.kar(m.car(hl,0.6),a,k_(hx(h2),1.6)); ko = m.car(m.ara(m.gur(w,26.,5,0.7),0.60,0.72),0.5); a = m.kar(ko,a,hx("c8a67a"))
        return m.son(a,m.karf(ko,0.10,0.6),0.,m.top_(m.car(yg,0.001),m.car(m.cik(g,0.5),0.006),m.car(ko,0.002)),1.0,bevel=0.)
    return bir("yahni2"+h+ad,f)
def boyali(ad, f): return bir(ad,f)
def meyve(ad, h, h2, kaba=0.4, sik=20., nokta=None, damar=0., kab=0.0015):
    """sebze kabuğu: iki ton, ince damar (lif boyunca), benek"""
    def f(m):
        c,c2 = hx(h),hx(h2); w = m.lif; g = m.gur(w,sik,5,0.6); l = m.gur(m.olc(w,(90.,6.,90.)),1.,4,0.65); i = m.gur(w,170.,4,0.72); a = m.kar(m.ara(g,0.32,0.68),c,c2); a = m.kar(m.car(m.ara(l,0.42,0.62,1.,0.),damar),a,k_(c,0.45)); a = m.kar(m.ara(i,0.56,0.76,0.,0.30),a,k_(c2,1.5)); a = m.kar(m.car(m.ara(m.gur(w,14.,5),0.58,0.70),0.35),a,hx("6a5238"))
        if nokta: v = m.vor(w,95.); r = m.ayir(m.vor(w,95.,'F1',"Color"))[0]; a = m.kar(m.car(m.ara(v,0.22,0.12),m.ara(r,0.55,0.6),0.7),a,hx(nokta))
        a = m.kar(m.car(m.kuytu(0.02),0.7),a,k_(c,0.25))
        return m.son(a,m.karf(g,kaba,min(1.,kaba+0.18)),0.,m.top_(m.car(m.cik(g,0.5),kab*2),m.car(m.cik(l,0.5),kab*damar*2),m.car(m.cik(i,0.5),kab*0.4)),1.0,bevel=0.)
    return bir("mey"+ad,f)
def ekmek2():
    """ordugâh somunu: taş fırında koyu kabuk, unlu, çatlağı açık"""
    def f(m):
        w = m.lif; d = m.ayir(w); g = m.gur(w,9.,6,0.64); g2 = m.gur(w,46.,5,0.7); i = m.gur(w,200.,3,0.7); a = m.kar(m.ara(g,0.30,0.72),hx("6b3d1a"),hx("b9783a")); a = m.kar(m.ara(m.gur(w,5.,4),0.52,0.70,0.,0.6),a,hx("3f220f")); cv = m.vor(m.kay(w,m.olc(m.n_renk(w,14.),(0.03,)*3)),13.,'DISTANCE_TO_EDGE'); ct = m.car(m.ara(cv,0.01,0.07,1.,0.),m.ara(m.gur(w,6.,3),0.42,0.58)); a = m.kar(m.car(ct,0.85),a,hx("d6ab6c"))
        un = m.car(m.ara(m.yon()[2],0.25,0.95),m.ara(g2,0.44,0.64),0.75); a = m.kar(un,a,hx("e0d3b8")); a = m.kar(m.car(m.kuytu(0.03),0.6),a,hx("2a1509"))
        return m.son(a,m.karf(un,0.72,0.95),0.,m.top_(m.car(m.cik(g,0.5),0.010),m.car(ct,-0.007),m.car(m.cik(g2,0.5),0.003),m.car(m.cik(i,0.5),0.0010)),1.0,bevel=0.)
    return bir("ekmek2",f)
def yagli2(h="7a5636"):
    """mutfak tezgâhının üstü: yağ emmiş, bıçak yaralı, un ve kan lekeli kalın kalas"""
    def is_(m,a,p,me,H):
        w = m.yer; ust = m.ara(m.yon()[2],0.75,0.92); d = m.ayir(w); g = m.gur(w,4.2,6,0.64); g2 = m.gur(w,30.,5,0.7); a = m.kar(m.car(ust,m.ara(g,0.36,0.62),0.72),a,hx("3b2514"))
        kes = 0.
        for q in range(4):
            ac = (0.35,-0.5,1.25,2.0)[q]; u = m.top_(m.car(d[0],math.cos(ac)),m.car(d[2],math.sin(ac)),m.car(m.cik(m.gur(w,2.6,2),0.5),0.05)); v = m.top_(m.car(d[0],-math.sin(ac)),m.car(d[2],math.cos(ac))); s = m.gur(m.vek(m.car(u,130.),m.car(v,3.2),7.*q+1.),1.,2,0.5); kes = m.enb(kes,m.car(m.ara(m.mat('ABSOLUTE',m.cik(s,0.5)),0.,0.014,1.,0.),m.ara(m.gur(m.kay(w,m.vek(q*3.,1.,2.)),5.,3),0.50,0.62)))
        yk = m.ara(m.uzak(w,(0.,0.90,-0.12),0.05,1.05,(1.,1.,2.2)),0.,1.,0.25,1.) if hasattr(m,"uzak") else 1.; kes = m.car(kes,ust,yk); a = m.kar(m.car(kes,0.75),a,hx("b08a5c")); un = m.car(ust,m.ara(m.gur(m.kay(w,m.vek(2.,5.,0.)),3.3,6,0.68),0.57,0.70),m.ara(g2,0.36,0.60),0.60); a = m.kar(un,a,hx("cfc4ac"))
        le = m.car(ust,m.ara(m.gur(m.kay(w,m.vek(8.,1.,3.)),6.,5,0.62),0.62,0.67),0.55); a = m.kar(le,a,hx("4a1d12"))
        return a,m.karf(m.car(ust,m.ara(g,0.36,0.62)),p,0.46),me,m.top_(H,m.car(kes,-0.0028)) if H is not None else m.car(kes,-0.0028)
    return giydir(lambda: mese2(h,gri=0.12,halka=1.0,ad="yagli",balta=0.7,eski=0.6,ton=1.1),is_)

# ------------------------------------------------------------------ tente
def _ip_dugum(c, r, ip, eks="x", n=3, k=0.013):
    """direğe sarılmış ip: n tur"""
    for q in range(n):
        P = []
        for i in range(10):
            a = TAU*i/10; u,v = math.cos(a)*r,math.sin(a)*r; s = (q-(n-1)/2)*k*1.9+0.01*math.sin(a+q)
            P.append((c[0]+s,c[1]+u,c[2]+v) if eks == "x" else ((c[0]+u,c[1]+s,c[2]+v) if eks == "y" else (c[0]+u,c[1]+v,c[2]+s)))
        boru2(P,k*0.62,ip,4,kapali=True,yumusat=False)
SAC = 3.42; TZ = 2.52
def _tente_y(x, z):
    """bezin yüksekliği: sırt 4,03; saçak direği x ±3,0'da 3,10; arada sarkma, uçta düşüş"""
    a = abs(x); t = min(1.,a/3.0); zz = z/TZ; y = 4.03+(3.115-4.03)*t
    if a > 3.0: y -= (a-3.0)*0.42
    kn = 0.5+0.5*math.cos(z*math.pi/2.0)      # kirişlerin (z ±2) üstünde gergin, ortada bol
    y -= math.sin(math.pi*t)*(0.10+0.075*(1-abs(zz))+0.02*math.sin(z*3.1+x))*(0.75+0.25*kn)
    y += 0.014*math.sin(z*7.5+1.3*x)*t*(1.2-t)*2.2+0.018*NS(Vector((x*1.6,z*1.6,3.)))*min(1.,a*1.2)*(1 if a < 3.0 else 0.6)
    y -= 0.035*(1-math.cos(math.pi*min(1.,abs(zz)**6)))*0.5
    return y
def tente_direk():
    """tentenin çatkısı: dört direk (x ±3, z ±2), iki alın kirişi, iki saçak kirişi, dikmeler, sırt sırığı; ip bağları"""
    k = kabuk2("5b4732",soy=0.85,ad="tnt",yum=0.6); ip = ip2(ada=0.06,ad="tnt"); rng = random.Random(3); tas = gulle2("8d8270",0.7,"tt")
    for sx in (-1,1):
        for sz in (-1,1):
            x,z = sx*3.0,sz*2.0; boru2([(x,-0.25,z),(x+0.02*sx,1.4,z-0.012*sz),(x,3.05,z),(x-0.01*sx,3.17,z)],lambda t: 0.076-0.018*t,k,10,adim=3)
            for i in range(5): a = TAU*i/5+rng.uniform(-0.3,0.3); topak((x+math.cos(a)*0.125,0.02,z+math.sin(a)*0.125),rng.uniform(0.045,0.08),rng,tas)
            _ip_dugum((x,2.955,z),0.075,ip,"y"); boru2([(x-sx*0.02,2.40,z),(x-sx*0.36,2.80,z),(x-sx*0.62,2.985,z)],0.030,k,7,adim=1)
    for sz in (-1,1):
        z = sz*2.0; boru2([(-3.42,2.985,z+0.07*sz),(-1.2,3.000,z+0.065*sz),(1.3,2.99,z+0.07*sz),(3.42,3.005,z+0.065*sz)],lambda t: 0.060-0.012*t,k,9,adim=4)
        boru2([(0.0,2.96,z+0.035*sz),(0.015,3.45,z+0.02*sz),(0.,3.99,z)],lambda t: 0.052-0.008*t,k,8,adim=2); _ip_dugum((0.,3.03,z+0.05*sz),0.070,ip,"y"); _ip_dugum((0.,3.86,z),0.062,ip,"y",2)
        for s in (-1,1): boru2([(s*0.92,3.03,z+0.05*sz),(s*0.06,3.62,z+0.03*sz)],0.028,k,7)
    boru2([(0,3.965,-2.60),(0.02,3.945,-0.6),(-0.02,3.95,0.9),(0,3.965,2.60)],lambda t: 0.050-0.008*t,k,9,adim=4)
    for sx in (-1,1): boru2([(sx*3.0,3.055,-2.55),(sx*3.01,3.035,0),(sx*3.0,3.06,2.55)],lambda t: 0.050-0.008*t,k,8,adim=4)
    # kuzey köşelerinin germe ipi ve kazığı (yol yok)
    for sx in (-1,1):
        a,b = (sx*3.02,3.02,-2.06),(sx*3.10,0.10,-3.72); boru2([a,((a[0]+b[0])/2,(a[1]+b[1])/2-0.06,(a[2]+b[2])/2),b],0.0105,ip,5,adim=4); boru2([(b[0],-0.2,b[2]+0.05),(b[0]+0.01*sx,0.24,b[2]-0.06)],lambda t: 0.026-0.004*t,k,7); _ip_dugum((b[0],0.12,b[2]-0.02),0.030,ip,"y",2,0.010)
def tente_bez():
    """tentenin bezi: tek kat, iki yüzü de görünür (oyunda çift yüz). Saçaklar aşağı sarkar"""
    b = tente2(); s = sacak2(); Nx,Nz = 34,18; bm = bmesh.new(); X = [-SAC+2*SAC*i/Nx for i in range(Nx+1)]; Z = [-TZ+2*TZ*j/Nz for j in range(Nz+1)]; g = [[bm.verts.new((x,_tente_y(x,z)+0.055,z)) for z in Z] for x in X]
    for i in range(Nx):
        for j in range(Nz): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
    bm.normal_update()
    if sum(f.normal.y for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    ekle(bm,b,eksen=0,ad="bez",cev=lambda f,l: (l.vert.co.x*1.06,l.vert.co.z+0.39,1.))
    # yama
    for px,pz,w_,r_ in ((-1.75,0.62,0.30,8),(1.35,-1.15,0.26,-14),(2.35,1.0,0.22,5)):
        bm = bmesh.new(); vs = []
        for i in range(5):
            for j in range(5): u,v = (i/4-0.5)*w_,(j/4-0.5)*w_*1.25; a = math.radians(r_); x,z = px+u*math.cos(a)-v*math.sin(a),pz+u*math.sin(a)+v*math.cos(a); vs.append(bm.verts.new((x,_tente_y(x,z)+0.061,z)))
        for i in range(4):
            for j in range(4): bm.faces.new((vs[i*5+j],vs[i*5+j+1],vs[(i+1)*5+j+1],vs[(i+1)*5+j]))
        bm.normal_update(); [bmesh.ops.reverse_faces(bm,faces=bm.faces) for _ in (0,) if sum(f.normal.y for f in bm.faces) < 0]; ekle(bm,tente2("a3936f",ad="ym",is_=0.4),eksen=0,ad="yama",cev=lambda f,l: (l.vert.co.x+9.,l.vert.co.z*1.0+0.2,1.))
    # saçaklar: dilimli etek (dilim 0,30 m)
    def etek(P, dis):
        """P: üst kenar noktaları (sıralı), dis: dışa doğru birim"""
        L = [0.]
        for a,b_ in zip(P,P[1:]): L.append(L[-1]+(Vector(b_)-Vector(a)).length)
        n = max(2,round(L[-1]/0.30)); bl = L[-1]/n; N = n*6; bm = bmesh.new(); g = []; k = 0; T_ = {}
        for i in range(N+1):
            q = L[-1]*i/N
            while k < len(P)-2 and L[k+1] < q: k += 1
            t = (q-L[k])/max(1e-6,L[k+1]-L[k]); p = Vector(P[k]).lerp(Vector(P[k+1]),t); fr = (q/bl)%1.; der = 0.185+0.125*math.sin(math.pi*min(1.,max(0.,fr)))**0.7 if 0.02 < fr < 0.98 else 0.185; st = []
            for j in range(4):
                v = j/3*der; sal = (0.030*math.sin(q*5.2+0.8)+0.018*math.sin(q*11.+2.))*(j/3)**1.2; vv = bm.verts.new(p+Vector((dis[0]*(0.012+sal),-v,dis[2]*(0.012+sal)))); T_[vv] = (q/bl*0.30,v,1.); st.append(vv)
            g.append(st)
        for i in range(N):
            for j in range(3): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
        bm.normal_update()
        if sum(f.normal.dot(Vector(dis)) for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
        ekle(bm,s,eksen=0,ad="sacak",cev=lambda f,l: T_[l.vert])
    for sx in (-1,1): etek([(sx*SAC,_tente_y(sx*SAC,z)+0.055,z) for z in Z],(sx,0,0))
    for sz in (-1,1): etek([(x,_tente_y(x,sz*TZ)+0.055,sz*TZ) for x in X],(0,0,sz))

# ------------------------------------------------------------------ ocak ve kazanlar
def _tas_duvar(x, z0, z1, h, rng, mt, en=0.20):
    """kuru taş ocak duvarı"""
    y = 0.0; s = 0
    while y < h-0.03:
        z = z0+rng.uniform(-0.04,0.02); hh = rng.uniform(0.095,0.135)
        while z < z1-0.02:
            L = rng.uniform(0.13,0.24); L = min(L,z1-z+0.03); topak_(x+rng.uniform(-0.015,0.015),y+hh/2,z+L/2,en*rng.uniform(0.9,1.12)/2,hh*0.56,L*0.55,rng,mt); z += L*0.97
        y += hh*0.93; s += 1
def topak_(x, y, z, a, b, c, rng, mt):
    """köşeli moloz taş"""
    bm = bmesh.new(); bmesh.ops.create_cube(bm,size=2.0); bmesh.ops.subdivide_edges(bm,edges=bm.edges[:],cuts=1,use_grid_fill=True); f = Vector((rng.uniform(-9,9),)*3)
    for v in bm.verts:
        n = v.co.normalized(); q = v.co*0.62+n*0.52; q = q*(1+0.16*NS(q*1.3+f)); v.co = Vector((q.x*a,q.y*b,q.z*c))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,mt,(x,y,z),(rng.uniform(-6,6),rng.uniform(-9,9),rng.uniform(-6,6)),eksen=0,ad="mtas"),38)
def _ates_yatagi(rng, r_=0.36, z=0.52):
    """ocağın içi: kül, köz parçaları, çatılmış yarma odun (uçları kömürleşmiş)"""
    kl = kul2(); k = komur2("m",0.5); od = mese2("7a5a3a",gri=0.2,halka=1.0,ad="yan",kes=1.0); kd = kabuk2("3a2d20",soy=0.1,ad="yan")
    bm = bmesh.new(); N = 18; hal = []
    for j in range(5): t = j/4; hal.append([bm.verts.new((math.cos(TAU*i/N)*r_*1.25*t*(1+0.15*NS(Vector((i*0.8,1.,j)))),0.065*(1-t*t)-0.012*t+0.008*NS(Vector((i*0.9,j*1.3,2.))),math.sin(TAU*i/N)*z*1.25*t*(1+0.15*NS(Vector((i*0.8,4.,j)))))) for i in range(N)] if j else [bm.verts.new((0,0.07,0))])
    for j in range(4):
        for i in range(N): q = (i+1)%N; bm.faces.new((hal[0][0],hal[1][q],hal[1][i]) if j == 0 else (hal[j][i],hal[j][q],hal[j+1][q],hal[j+1][i]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); ekle(bm,kl,ad="kul",eksen=0)
    for i in range(34): a = rng.uniform(0,TAU); q = math.sqrt(rng.random())*0.85; _komur((math.cos(a)*q*r_*0.8,0.075+rng.uniform(-0.01,0.03),math.sin(a)*q*z*0.8),rng,k,rng.uniform(0.022,0.044))
    for i,(a,L,h) in enumerate(((12,0.95,0.02),(-24,0.88,0.05),(82,0.55,0.10),(158,0.80,0.075),(-62,0.62,0.13))):
        q = math.radians(a+90); d = Vector((math.cos(q),0.10*(-1)**i,math.sin(q))); c = Vector((rng.uniform(-0.05,0.05),0.09+h,rng.uniform(-0.08,0.08))); r1 = rng.uniform(0.034,0.052); p0,p1 = c-d*L*0.5,c+d*L*0.5
        boru2([p0[:],(c+Vector((0.01,0.,0.)))[:],p1[:]],r1,kd if i%2 else od,7,adim=1)
def _kulp(cx, y, r_, D, s=1, bk=None):
    """kazanın yanındaki kalın halka kulp ve perçinli yaması"""
    q = 0. if s > 0 else math.pi; px = cx+math.cos(q)*(r_+0.006); levha2([(-0.060,-0.05),(0.060,-0.05),(0.070,0.),(0.045,0.055),(-0.045,0.055),(-0.070,0.)],0.012,(px,y,0),bk or D,(0,90,0),pah=0.004)
    for z in (-0.040,0.040): percin((px+s*0.008,y-0.015,z),(0,0,-90*s),D,0.011,0.008,6)
    boru2([(px+s*0.004,y+0.030,-0.030),(px+s*0.030,y+0.040,-0.012),(px+s*0.030,y+0.040,0.012),(px+s*0.004,y+0.030,0.030)],0.012,D,6,adim=2)
    boru2([(px+s*(0.026+0.030*(1-math.cos(TAU*i/14))*0.55),y+0.040-0.075*(1-math.cos(TAU*i/14))/1.0*0.9,math.sin(TAU*i/14)*0.075) for i in range(14)],0.0125,D,6,kapali=True,yumusat=False)
def kazan_(tur):
    def f():
        rng = random.Random(100+tur); tas = gulle2("877a66",1.0,"mk%d"%tur); tas = giydir(lambda: gulle2("877a66",1.0,"mk"),_isle); D = demir2("33302d",pas=0.55,ad="kzn",ol=1.2); bk = kazan2(("8f5636","945c3a","87502f")[tur],0.66,ad=str(tur)); kly = kazan2(kalay=True,ad="ic")
        for s in (-1,1): _tas_duvar(s*0.475,-0.50,0.50,0.40,rng,tas)
        _tas_duvar(0,0,0,0,rng,tas)
        for z in (-0.24,0.26): boru2([(-0.60,0.425,z),(0,0.418,z+0.01),(0.60,0.428,z)],0.016,D,6,adim=2)
        for i in range(5): topak((rng.choice((-1,1))*rng.uniform(0.60,0.78),0.02,rng.uniform(-0.55,0.55)),rng.uniform(0.03,0.07),rng,tas)
        _ates_yatagi(rng)
        dv = lambda t,y,q: q*(1+0.006*math.sin(2*t+tur)+0.012*NS(Vector((math.cos(t)*1.7,y*3.,math.sin(t)*1.7+tur))))
        torna2([(0.,0.435),(0.20,0.440),(0.36,0.480),(0.470,0.575),(0.510,0.70),(0.505,0.82),(0.468,0.945),(0.440,1.030),(0.437,1.075),(0.462,1.112),(0.492,1.128),(0.498,1.140),(0.488,1.150),(0.455,1.146)],(0,0,0),bk,n=34,aci=60,dv=dv)
        torna2([(0.455,1.146),(0.425,1.105),(0.420,1.060),(0.440,0.985),(0.455,0.945)],(0,0,0),kly,n=34,aci=60,dv=dv,bak="ic")
        for s in (-1,1): _kulp(0,0.955,0.468,D,s,bk)
        for i in range(12): a = TAU*i/12+0.13; percin((math.cos(a)*0.441,1.052,math.sin(a)*0.441),(90,90-math.degrees(a),0),bk,0.010,0.007,6)
        ys = 0.985; bm = bmesh.new(); N = 26; hal = []; tum = {0:0.085,1:0.0,2:0.0}[tur]; ic_m = (pilav2(),yahni2(),yahni2("a8792f","d9b45c","c"))[tur]
        for j in range(8):
            t = j/7; q = 0.437*t; hal.append([bm.verts.new((math.cos(TAU*i/N)*q,ys+tum*(1-t**2.2)+(0.018 if tur == 0 else 0.0025)*NS(Vector((math.cos(TAU*i/N)*q*9,math.sin(TAU*i/N)*q*9,tur*3.)))*(1-t**6),math.sin(TAU*i/N)*q)) for i in range(N)] if j else [bm.verts.new((0,ys+tum,0))])
        for j in range(7):
            for i in range(N): q = (i+1)%N; bm.faces.new((hal[0][0],hal[1][q],hal[1][i]) if j == 0 else (hal[j][i],hal[j][q],hal[j+1][q],hal[j+1][i]))
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,ic_m,ad="icerik",eksen=0),80)
        if tur == 0:
            nh = meyve("nohut","b98f45","d9b56c",0.6)
            for i in range(26): a = rng.uniform(0,TAU); q = 0.40*math.sqrt(rng.random()); topak((math.cos(a)*q,ys+tum*(1-(q/0.437)**2.2)+0.006,math.sin(a)*q),0.0105,rng,nh)
        if tur == 1:
            et = meyve("et","5a2a16","8a4a28",0.45,30.); sg = meyve("arpacik","b9803e","dcae6c",0.35,16.)
            for i in range(24): a = rng.uniform(0,TAU); q = 0.38*math.sqrt(rng.random()); topak((math.cos(a)*q,ys+0.004,math.sin(a)*q),rng.uniform(0.020,0.036),rng,et if i%3 else sg)
        sp = mese2("8d6f46",gri=0.22,halka=0.7,ad="sap",balta=0.5,yag=[((0,0.9,0),0.5,1.)])
        if tur != 2:      # kepçe / kürek: ağız kenarına yaslı
            a = (0.6,2.3)[tur]; c,s_ = math.cos(a),math.sin(a); boru2([(c*-0.02,ys-0.02,s_*-0.02),(c*0.40,1.165,s_*0.40),(c*0.95,1.46,s_*0.95)],lambda t: 0.015+0.003*t,sp,7,adim=2)
        else:             # tahta kapak: yarı açık
            with ic((0.10,1.158,-0.05),(0,20,-3)):
                for i,(w_,l) in enumerate(((0.16,0.62),(0.17,0.86),(0.165,0.90),(0.17,0.80),(0.15,0.52))): kalas((w_-0.004,0.024,l),(-0.33+i*0.166,0,0),mese2("6e5236",gri=0.35,ad="kpk",halka=1.0,eski=0.6),pah=0.006,ham=0.003,n=2,tohum=70+i)
                kalas((0.74,0.026,0.06),(0,0.024,0.18),mese2("6e5236",gri=0.35,ad="kpk",halka=1.0,eski=0.6),pah=0.005,ham=0.002,n=2,tohum=77); kalas((0.74,0.026,0.06),(0,0.024,-0.18),mese2("6e5236",gri=0.35,ad="kpk",halka=1.0,eski=0.6),pah=0.005,ham=0.002,n=2,tohum=78); boru2([(-0.02,0.035,-0.07),(0,0.085,0),(0.02,0.035,0.07)],0.011,ip2(ada=0.05,ad="kpk"),6,adim=3)
    return f
def _isle(m,a,p,me,H):
    """ocak taşı: içe bakan ve üst yüzü is bağlamış"""
    w = m.yer; g = m.gur(w,9.,5,0.66); i = m.uzak(m.kay(w,m.olc(m.n_renk(w,5.),(0.10,)*3)),(0.,0.40,0.),0.40,0.72,(1.,0.8,0.8)); a = m.kar(m.car(i,m.ara(g,0.25,0.5),0.92),a,m.kar(g,hx("100d0b"),hx("2f2620"))); return a,p,me,H
def dev_kazan():
    """Kadri'nin dev kazanı: ağız çapı 1,56, boy 1,30; dört ayaklı demir sacayak, üç dev kulp, içinde keşkek; dibinde ateş"""
    rng = random.Random(7); bk = kazan2("8a5233",0.80,ad="dev"); kly = kazan2(kalay=True,ad="devic"); D = demir2("33302d",pas=0.6,ad="dev",ol=1.4); dv = lambda t,y,q: q*(1+0.005*math.sin(2*t+1)+0.014*NS(Vector((math.cos(t)*1.5,y*2.4,math.sin(t)*1.5))))
    torna2([(0.,0.36),(0.30,0.365),(0.55,0.42),(0.72,0.54),(0.795,0.70),(0.80,0.86),(0.755,1.02),(0.715,1.13),(0.712,1.19),(0.745,1.24),(0.782,1.262),(0.790,1.280),(0.775,1.294),(0.735,1.288)],(0,0,0),bk,n=44,aci=60,dv=dv)
    torna2([(0.735,1.288),(0.695,1.235),(0.690,1.18),(0.715,1.10),(0.735,1.04)],(0,0,0),kly,n=44,aci=60,dv=dv,bak="ic")
    y0 = 1.135; q = 0.712
    for i in range(20): a = TAU*i/20+0.1; percin((math.cos(a)*(q+0.004),y0+0.02,math.sin(a)*(q+0.004)),(90,90-math.degrees(a),0),bk,0.013,0.010,6)
    for a in (0,180):
        with ic((0,0,0),(0,a+20,0)): _kulp(0,1.035,0.752,D,1,bk)
    torna2([(0.795,-0.020),(0.812,-0.018),(0.812,0.018),(0.795,0.020)],(0,0.80,0),D,n=44,aci=40)
    for i in range(4):
        a = TAU*i/4+0.55; c,s = math.cos(a),math.sin(a); boru2([(c*0.86,-0.03,s*0.86),(c*0.80,0.25,s*0.80),(c*0.815,0.55,s*0.815),(c*0.818,0.80,s*0.818)],0.022,D,7,adim=2)
    boru2([(math.cos(TAU*i/24)*0.70,0.335,math.sin(TAU*i/24)*0.70) for i in range(24)],0.017,D,6,kapali=True,yumusat=False)
    for i in range(4): a = TAU*i/4+0.55; boru2([(math.cos(a)*0.70,0.335,math.sin(a)*0.70),(math.cos(a)*0.81,0.36,math.sin(a)*0.81)],0.017,D,6)
    _ates_yatagi(rng,0.55,0.62); ks = yahni2("b08a4a","dcc07c","ksk"); bm = bmesh.new(); N = 30; hal = []
    for j in range(8): t = j/7; r_ = 0.722*t; hal.append([bm.verts.new((math.cos(TAU*i/N)*r_,1.075+0.010*NS(Vector((math.cos(TAU*i/N)*r_*6,math.sin(TAU*i/N)*r_*6,1.)))*(1-t**6),math.sin(TAU*i/N)*r_)) for i in range(N)] if j else [bm.verts.new((0,1.078,0))])
    for j in range(7):
        for i in range(N): k = (i+1)%N; bm.faces.new((hal[0][0],hal[1][k],hal[1][i]) if j == 0 else (hal[j][i],hal[j][k],hal[j+1][k],hal[j+1][i]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,ks,ad="icerik",eksen=0),80)
    sp = mese2("8d6f46",gri=0.22,halka=0.7,ad="sap",balta=0.5); boru2([(0.05,1.0,0.02),(-0.42,1.40,0.52),(-0.80,1.74,0.94)],lambda t: 0.024-0.003*t,sp,8,adim=2)

# ------------------------------------------------------------------ tezgâh, çuval, askı, kütük
def tezgah():
    """mutfak tezgâhı 2,40 x 0,90, üstü 0,900: üç kalın kalas, iki çatal ayak, alt sırık; önünde asılı bez"""
    ust = yagli2(); od = mese2("6b4d33",gri=0.40,camur=0.6,halka=1.0,ad="tzg",eski=0.8,ton=1.2); D = demir2(pas=0.6,ad="tzg")
    for i,(z,w_) in enumerate(((-0.303,0.290),(-0.003,0.296),(0.300,0.292))): kalas((2.40+0.03*(i%2),0.072,w_),(0.012*(i-1),0.864,z),ust,pah=0.010,ham=0.0035,n=8,tohum=90+i)
    for x in (-0.86,0.86):
        kalas((0.10,0.075,0.84),(x,0.790,0),od,pah=0.010,ham=0.004,tohum=94)
        for s in (-1,1): kalas((0.085,0.83,0.075),(x,0.385,s*0.27),od,(-13*s,0,0),pah=0.010,ham=0.005,tohum=95+s)
        kalas((0.055,0.075,0.64),(x+0.02,0.27,0),od,pah=0.008,ham=0.004,tohum=97)
        for z in (-0.32,-0.02,0.30): civi((x,0.902,z+0.03),(0,0,0),D,0.012,0.004)
    kalas((1.92,0.080,0.060),(0,0.30,0.),od,pah=0.009,ham=0.005,tohum=98)
def cuval(tohum, acik=False, h=0.62, rr=0.27):
    """dik duran kendir çuval; ağzı bağlı ya da dışa kıvrılmış, içi pirinç"""
    def f():
        b = bez2(("9a8258","8c7650","a18a63")[tohum%3],is_=0.0,ad="cv%d"%tohum,dokum=620.,kat=(13,h*0.62,h*0.98,0.010) if not acik else None); ip = ip2(ada=0.05,ad="cv"); fz = tohum*1.7; N = 26
        dv = lambda t,y,q: q*(1+0.050*math.cos(2*t+fz)+0.035*NS(Vector((math.cos(t)*1.4+fz,y*4.,math.sin(t)*1.4)))+0.045*max(0.,math.cos(4*t+fz))*max(0.,1-y/0.2))
        if not acik:
            pr = [(0.,0.),(rr*0.80,0.),(rr*0.98,0.045),(rr*1.05,0.16),(rr*1.02,0.30),(rr*0.90,h*0.68),(rr*0.62,h*0.82),(rr*0.27,h*0.905),(rr*0.20,h*0.935),(rr*0.24,h*0.965),(rr*0.42,h*1.04),(rr*0.50,h*1.09),(rr*0.46,h*1.095),(rr*0.20,h*1.0),(0.,h*0.985)]
            torna2(pr,(0,0,0),b,n=N,aci=70,dv=lambda t,y,q: dv(t,y,q)*(1+(0.16*math.sin(6*t+fz)+0.08*math.sin(13*t))*max(0.,min(1.,(y-h*0.70)/(h*0.25)))))
            for k in range(3): boru2([(math.cos(TAU*i/14)*(rr*0.225+0.006),h*0.925+k*0.013+0.004*math.sin(i*2.+k),math.sin(TAU*i/14)*(rr*0.225+0.006)) for i in range(14)],0.0065,ip,5,kapali=True,yumusat=False)
            boru2([(rr*0.22,h*0.93,0.02),(rr*0.45,h*0.90,0.05),(rr*0.60,h*0.80,0.08)],0.006,ip,5,adim=2)
        else:
            torna2([(0.,0.),(rr*0.80,0.),(rr*0.98,0.045),(rr*1.06,0.16),(rr*1.05,0.30),(rr*1.0,h*0.66),(rr*1.0,h*0.70),(rr*1.16,h*0.66),(rr*1.22,h*0.70),(rr*1.20,h*0.76),(rr*1.08,h*0.79),(rr*0.94,h*0.77),(rr*0.92,h*0.66)],(0,0,0),b,n=N,aci=70,dv=dv); pv = _pirinc(); bm = bmesh.new(); hal = []
            for j in range(6): t = j/5; q = rr*0.96*t; hal.append([bm.verts.new((math.cos(TAU*i/N)*q*(1+0.05*math.cos(2*TAU*i/N+fz)),h*0.70+0.055*(1-t**2)+0.010*NS(Vector((math.cos(TAU*i/N)*q*9,math.sin(TAU*i/N)*q*9,fz))),math.sin(TAU*i/N)*q)) for i in range(N)] if j else [bm.verts.new((0,h*0.70+0.055,0))])
            for j in range(5):
                for i in range(N): k = (i+1)%N; bm.faces.new((hal[0][0],hal[1][k],hal[1][i]) if j == 0 else (hal[j][i],hal[j][k],hal[j+1][k],hal[j+1][i]))
            bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,pv,ad="pirinc",eksen=0),80)
            sp = mese2("8d6f46",gri=0.15,halka=0.8,ad="kcv",balta=0.5)      # tahta kepçe: ağzı pirince gömülü
            with ic((0.05,h*0.77,0.03),(-34,40,0)): torna2([(0.,-0.10),(0.045,-0.08),(0.058,-0.02),(0.055,0.05),(0.048,0.05),(0.048,-0.02),(0.03,-0.07),(0.,-0.085)],(0,0,0),sp,n=12,kapali=True,aci=50,dv=lambda t,y,q: q*(1-0.5*max(0.,math.sin(t))*(y > 0.0))); boru2([(0,0.03,-0.050),(0,0.13,-0.058),(0,0.20,-0.052)],0.012,sp,7,adim=1)
    return f
def _pirinc():
    def f(m): w = m.yer; n = m.n_renk(w,60.); k1 = m.kay(m.olc(w,(210.,210.,80.)),m.olc(n,(2.5,)*3)); v = m.vor(k1,1.); r = m.ayir(m.vor(k1,1.,'F1',"Color"))[0]; g = m.gur(w,12.,4); a = m.kar(r,hx("c4b48c"),hx("e9dfc2")); a = m.kar(m.ara(v,0.45,0.9),a,hx("7a663f")); return m.son(a,0.75,0.,m.top_(m.car(v,-0.0032),m.car(m.cik(g,0.5),0.006)),1.0,bevel=0.)
    return bir("pirinc2",f)
def cuvallar():
    """üç çuval sırası (z ±0,8): biri açık pirinç; 0,7 x 0,6 x 2,3 çarpışma kutusunun içinde"""
    for i,(z,x,a,t) in enumerate(((-0.80,0.03,False,1),(0.02,-0.02,True,2),(0.78,0.02,False,3))):
        with ic((x,0,z),(0,i*70,3*(-1)**i)): cuval(t,a,0.64 if i != 1 else 0.60,0.275)()
    with ic((0.02,0.0,-0.36),(0,130,0)): pass
def _orgu_bas(P, r_, mt, sap, rng, n=9):
    """ipe dizilmiş baş (soğan, sarımsak): P üst nokta"""
    for i in range(n):
        y = P[1]-0.10-i*0.062; a = i*2.4; q = r_*0.95; topak_soyma((P[0]+math.cos(a)*q,y,P[2]+math.sin(a)*q),r_*rng.uniform(0.88,1.08),mt,a,rng)
    boru2([(P[0],P[1]+0.02,P[2]),(P[0]+0.006,P[1]-0.10-n*0.031,P[2]),(P[0],P[1]-0.08-n*0.062,P[2])],lambda t: 0.017-0.006*t,sap,6,adim=3)
def topak_soyma(p, r_, mt, a, rng):
    """soğan/sarımsak başı: basık küre, sapı içe-yukarı"""
    with ic(p,(0,-math.degrees(a),0)):
        with ic((0,0,0),(0,0,38)): torna2([(0.,-0.86*r_),(0.35*r_,-0.82*r_),(0.80*r_,-0.50*r_),(1.0*r_,-0.02*r_),(0.88*r_,0.42*r_),(0.50*r_,0.74*r_),(0.20*r_,0.98*r_),(0.12*r_,1.30*r_)],(0,0,0),mt,n=12,aci=60)
def aski():
    """tentenin arka kirişinin altındaki asma sırığı (x ±1,65, y 2,62): kepçe, kevgir, soğan ve sarımsak örgüleri, ot demetleri, tava"""
    rng = random.Random(12); k = kabuk2("54422f",soy=0.8,ad="as",yum=0.5); ip = ip2(ada=0.05,ad="as"); D = demir2("33302d",pas=0.5,ad="as"); bk = bakir2("8a5536"); sp = saman2("9a8258",ad="as")
    sg = meyve("sogan","8a4a22","c98a4a",0.35,9.,damar=0.8); sr = meyve("sarim","cfc4ae","efe8d8",0.6,14.,damar=0.5); ot = meyve("kuruot","5a5a34","8a8450",0.9,30.,damar=1.0)
    boru2([(-1.72,2.62,0),(-0.4,2.605,0.01),(0.8,2.60,0),(1.72,2.625,0)],lambda t: 0.030-0.005*t,k,8,adim=4)
    for x in (-1.45,1.45): boru2([(x,2.62,0),(x+0.01,2.82,0.005),(x,3.02,0)],0.010,ip,5,adim=1); _ip_dugum((x,2.62,0),0.036,ip,"x",3,0.012)
    cengel = lambda x: boru2([(x,2.655,0),(x,2.60,0.036),(x,2.54,0.02),(x,2.500,0.012),(x,2.480,0.028),(x,2.497,0.045)],0.0055,D,5,adim=2)
    # kepçe
    x = -1.15; cengel(x); boru2([(x,2.47,0.03),(x,2.20,0.030),(x,1.92,0.035)],0.0075,D,6,adim=1); torna2([(0.,-0.075),(0.05,-0.065),(0.085,-0.025),(0.092,0.012),(0.086,0.012),(0.078,-0.025),(0.045,-0.058),(0.,-0.066)],(x,1.875,0.115),bk,n=18,kapali=True,aci=50); boru2([(x,1.94,0.035),(x,1.89,0.026)],0.009,D,6)
    # kevgir
    x = -0.80; cengel(x); boru2([(x,2.47,0.03),(x,2.24,0.030),(x,2.00,0.03)],0.0075,D,6,adim=1); torna2([(0.,-0.006),(0.095,-0.004),(0.118,0.012),(0.114,0.016),(0.093,0.004),(0.,0.002)],(x,1.885,0.036),bk,(82,0,0),20,kapali=True,aci=40)
    for i in range(18): a = i*2.4; q = 0.021*math.sqrt(i); torna2([(0.0055,0.),(0.,0.0006)],(x+math.cos(a)*q,1.885+math.sin(a)*q,0.0405),kara(),(90,0,0),6)
    _orgu_bas((-0.36,2.60,0.01),0.042,sg,sp,rng,10); _orgu_bas((0.98,2.60,0.01),0.040,sg,sp,rng,8); _orgu_bas((0.30,2.60,0.01),0.028,sr,sp,rng,9)
    # tava
    x = 0.66; cengel(x); boru2([(x,2.475,0.03),(x,2.30,0.033),(x,2.115,0.03)],lambda t: 0.009+0.004*t,D,6,adim=1); torna2([(0.,-0.004),(0.145,-0.004),(0.170,0.034),(0.165,0.036),(0.142,0.004),(0.,0.004)],(x,1.955,0.030),D,(90,0,0),24,kapali=True,aci=40)
    # ot demetleri: baş aşağı
    for x,h_ in ((-0.02,0.34),(1.30,0.38),(-1.42,0.30)):
        for i in range(16): a = rng.uniform(0,TAU); q = rng.uniform(0.02,0.085); boru2([(x+math.cos(a)*0.012,2.57,math.sin(a)*0.012),(x+math.cos(a)*q*0.6,2.57-h_*0.55,math.sin(a)*q*0.6),(x+math.cos(a)*q,2.57-h_*rng.uniform(0.8,1.05),math.sin(a)*q)],lambda t: 0.0035+0.007*math.sin(math.pi*min(1.,t*1.1))**2,ot,4,adim=2)
        _ip_dugum((x,2.55,0),0.020,ip,"y",2,0.009)
def kutuk():
    """odun yarma kütüğü (r 0,30 boy 0,55), saplı balta, çevresinde yonga ve yarma odun"""
    rng = random.Random(15); k = kabuk2("4f3e2c",soy=0.15,ad="ktm"); ic_ = mese2("9a744a",gri=0.25,halka=1.4,ad="ktm",balta=1.4,kes=1.4,eski=0.8); D = demir2("3a3836",pas=0.35,ad="ktm"); sp = mese2("8d6f46",gri=0.22,halka=0.7,ad="sap",balta=0.5); od = mese2("a07a4e",gri=0.12,halka=1.1,ad="odn",kes=1.2,ton=1.0)
    dv = lambda t,y,q: q*(1+0.035*math.sin(3*t+1)+0.03*NS(Vector((math.cos(t)*1.6,y*1.5,math.sin(t)*1.6)))+0.18*max(0.,1-y/0.10)*max(0.,math.sin(3*t))**3)
    torna2([(0.335,-0.04),(0.312,0.06),(0.300,0.30),(0.300,0.525),(0.290,0.540)],(0,0,0),k,n=26,aci=60,dv=dv); torna2([(0.290,0.540),(0.278,0.548),(0.14,0.546),(0.,0.552)],(0,0,0),ic_,n=26,aci=50,dv=dv)
    with ic((0.02,0.545,-0.03),(0,-35,0)):
        P = Vector((0.80,0.42,0)); boru2([(-0.03,0.075,0.),(0.30,0.245,0.006),(0.60,0.355,0.),(0.70,0.375,0.)],lambda t: 0.0165+0.004*(t > 0.92),sp,8,adim=2); levha2([(-0.075,-0.095),(0.055,-0.045),(0.060,0.040),(0.02,0.055),(-0.05,0.050),(-0.085,0.02)],0.036,(0.0,0.035,0.),D,(0,0,62),pah=0.008)
    for i,(x,z,a) in enumerate(((0.62,0.10,20),(0.70,-0.12,64),(0.55,0.36,-30),(0.86,0.22,95),(-0.52,0.30,40),(0.66,0.06,150))):
        r_ = rng.uniform(0.06,0.085); P = [(-r_*0.8,0.)]+[(math.cos(math.radians(q))*r_*1.45-r_*0.8,math.sin(math.radians(q))*r_*1.45) for q in (-38,-13,13,38)]; levha2(P,rng.uniform(0.42,0.52),(x,r_*(0.72 if i < 5 else 2.0),z),od if i%3 else k,(0,a,rng.uniform(0,360) if i == 5 else 90),pah=0.006,eksen=2)
    for i in range(40): a = rng.uniform(0,TAU); q = rng.uniform(0.32,0.95); L = rng.uniform(0.02,0.07); levha2([(-L,-0.012),(L,-0.008),(L*0.9,0.014),(-L*0.9,0.010)],0.006,(math.cos(a)*q,0.008,math.sin(a)*q),od,(90+rng.uniform(-14,14),rng.uniform(0,360),0),pah=0.001)

# ------------------------------------------------------------------ kümes, çit
def cit_pano(tohum):
    """örme (dal) çit panosu: x 0…1,5, boy 0,62; dört kazık, arasından geçen dallar"""
    def f():
        rng = random.Random(200+tohum); k = kabuk2("54422f",soy=0.6,ad="ct",yum=0.5); d = [kabuk2(h,soy=0.35,ad="ctd%d"%i,yum=0.5) for i,h in enumerate(("5b4630","4a3a29","67523a"))]; X = [0.06,0.44,0.82,1.20]
        for i,x in enumerate(X): boru2([(x,-0.15,0),(x+rng.uniform(-0.01,0.01),0.35,0),(x+rng.uniform(-0.02,0.02),0.66+rng.uniform(-0.05,0.05),0)],lambda t: 0.024-0.006*t,k,7,adim=1)
        n = 13
        for j in range(n):
            y = 0.055+j*0.042+rng.uniform(-0.006,0.006); s = 1 if j%2 else -1; x0 = rng.uniform(-0.04,0.02); x1 = 1.5+rng.uniform(-0.02,0.06); r_ = rng.uniform(0.012,0.019); P = [(x0,y+rng.uniform(-0.01,0.01),-s*0.012)]
            for i,x in enumerate(X): P.append((x,y+rng.uniform(-0.008,0.008),s*(0.032 if i%2 else -0.032)))
            P.append((x1,y+rng.uniform(-0.01,0.01),s*0.012)); boru2(P,lambda t,r_=r_: r_*(1-0.35*t),d[j%3],5,adim=2)
    return f
def kumes():
    """tavuk kümesi: 1,4 x 1,1, duvar 0,85, saz çatı 1,55; kapısı +z, tüneği, merdiveni; ayaklı"""
    rng = random.Random(23); od = mese2("6d5338",gri=0.5,halka=1.0,ad="kms",eski=0.7,ton=1.2); k = kabuk2("4f3d2a",soy=0.6,ad="kms",yum=0.4); sz = saman2("8f7c4e",ad="kms"); kr = kara("0d0a08")
    for sx in (-1,1):
        for sz_ in (-1,1): boru2([(sx*0.64,-0.1,sz_*0.48),(sx*0.63,0.55,sz_*0.475),(sx*0.63,1.02,sz_*0.47)],0.034,k,7,adim=1)
    kalas((1.32,0.035,1.02),(0,0.235,0),od,pah=0.006,ham=0.004,tohum=1)
    for i in range(4): kalas((1.30,0.165,0.024),(0,0.335+i*0.170,-0.465),od,(rng.uniform(-1,1),0,rng.uniform(-0.8,0.8)),pah=0.006,ham=0.004,tohum=10+i)
    for s in (-1,1):
        for i in range(4): kalas((0.024,0.165,0.94),(s*0.635,0.335+i*0.170,0),od,(0,0,rng.uniform(-1,1)),pah=0.006,ham=0.004,tohum=20+i+s*3)
        kalas((0.40,0.66,0.024),(s*0.43,0.60,0.465),od,pah=0.006,ham=0.004,tohum=30+s)
    kalas((0.50,0.16,0.024),(0,0.85,0.465),od,pah=0.006,ham=0.004,tohum=33); kutu((0.48,0.52,0.02),(0,0.52,0.30),kr,pah=0.002,seg=1); boru2([(-0.62,0.42,0.12),(0.62,0.43,0.13)],0.018,k,6)
    kalas((0.24,0.026,0.62),(0,0.115,0.74),od,(24,0,0),pah=0.005,ham=0.003,tohum=35)
    for i in range(4): kalas((0.24,0.020,0.024),(0,0.05+i*0.058,0.93-i*0.125),od,(24,0,0),pah=0.004,ham=0.002,tohum=36+i)
    # saz çatı: iki yüz, kat kat; saçakta uçları dağınık
    for s in (-1,1):
        for kat in range(3):
            t0,t1 = kat/3-0.05*(kat > 0),(kat+1)/3+0.09; bm = bmesh.new(); N = 20; g = []
            for i in range(N+1):
                x = -0.84+1.68*i/N; st = []
                for j,(t,yk) in enumerate(((t0,0.030+0.012*kat),(t1,0.058+0.012*(2-kat)),(t1+0.02*rng.uniform(-1,1),0.006))): t = max(0.,t); st.append(bm.verts.new((x*(1+0.01*rng.uniform(-1,1)),1.50-t*0.60+yk+0.010*NS(Vector((x*6,t*5,s*3.))),s*(0.02+t*0.70))))
                g.append(st)
            for i in range(N):
                for j in range(2): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
            bm.normal_update()
            if sum(f.normal.y for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
            ekle(bm,sz,ad="saz",eksen=1,cev=lambda f,l: (l.vert.co.x*3.,l.vert.co.y*1.4+0.2,0.5))
        for i in range(60): x = rng.uniform(-0.83,0.83); boru2([(x,0.955,s*0.700),(x+rng.uniform(-0.02,0.02),0.885+rng.uniform(-0.03,0.02),s*rng.uniform(0.73,0.775))],0.006,sz,3,uc=False)
        for x in (-0.55,0.,0.55): boru2([(x,1.565,0),(x+0.02,1.28,s*0.36),(x,1.03,s*0.70)],0.016,k,6,adim=2)
    boru2([(-0.88,1.575,0),(0,1.56,0),(0.88,1.58,0)],0.028,k,7,adim=2)
    for sx in (-1,1):
        bm = bmesh.new(); v = [bm.verts.new(q) for q in ((sx*0.60,0.98,-0.50),(sx*0.60,0.98,0.50),(sx*0.60,1.46,0.))]; bm.faces.new(v); bm.normal_update(); [bmesh.ops.reverse_faces(bm,faces=bm.faces) for _ in (0,) if bm.faces[:][0].normal.x*sx < 0]; ekle(bm,od,ad="alin",eksen=1)
LISTE = {"TenteDirek":_parca(tente_direk),"TenteBez":_parca(tente_bez),"KazanA":_parca(kazan_(0)),"KazanB":_parca(kazan_(1)),"KazanC":_parca(kazan_(2)),"DevKazan":_parca(dev_kazan),"Tezgah":_parca(tezgah),"Cuvallar":_parca(cuvallar),"Aski":_parca(aski),"Kutuk":_parca(kutuk),"CitPanoA":_parca(cit_pano(1)),"CitPanoB":_parca(cit_pano(2)),"Kumes":_parca(kumes)}
