# ordugah6.py — F1: esir alanı (kazık çit, siper yığınları, mangal), pazar tezgâhları ve malları, bezler. Kökler yerde (y 0), metre.
from ordugah5 import *
from ordugah5 import baharat_, _yaprak_kagit
from ordugah4 import patlican, sogan, lahana, havuc_demet, somun, kase, baharat, bez_serili, yaprak, _loft_eksen
from ordugah3 import _orgu_bas, _ip_dugum
from batarya2 import _parca, orgu
from ordugah1 import _komur, komur2
from batarya3 import kil2

# ------------------------------------------------------------------ esir alanı
def kazik_(tohum):
    """kazık çit panosu, 2,10 m: beş yontma kazık (adım 0,42; boy 2,35–2,75), arada ince destek, iki sırık, ip bağları. x 0…2,10, z 0; dışı -z"""
    def f():
        rng = random.Random(300+tohum); k = [kabuk2(h,soy=s,ad="kz%d"%i,yum=0.45) for i,(h,s) in enumerate((("57442f",0.55),("4a3a29",0.30),("634d34",0.75)))]; uc = mese2("a88555",gri=0.30,halka=0.9,ad="kzuc",balta=1.5,eski=0.7,ton=1.1); ip = ip2(ada=0.06,ad="kz")
        for i in range(5):
            x = 0.21+i*0.42; h = 2.42+rng.uniform(-0.10,0.22); r_ = rng.uniform(0.105,0.135); eg = rng.uniform(-0.045,0.045); ez = rng.uniform(-0.03,0.03); b = rng.uniform(-0.02,0.02); m = k[rng.randrange(3)]; U = h-0.40; P = [(x,-0.3,0),(x+eg*0.4+b,0.9,ez*0.4),(x+eg*0.9,U,ez)]
            dv = lambda t,s,q,r_=r_,x=x: 0.
            boru2(P,lambda t,r_=r_: r_*(1.06-0.14*t),m,9,adim=3); n = 7; bm = bmesh.new(); a0 = rng.uniform(0,1); hal = []
            for (yy,rr) in ((U-0.02,r_*0.965),(U+0.20,r_*0.62),(h-0.02,0.022)): hal.append([bm.verts.new((x+eg*(0.9+0.1*(yy-U)/0.4)+math.cos(TAU*q/n+a0)*rr,yy+(rng.uniform(-0.05,0.02) if yy < U else 0.),ez+math.sin(TAU*q/n+a0)*rr)) for q in range(n)])
            for a,c in zip(hal,hal[1:]):
                for q in range(n): j = (q+1)%n; bm.faces.new((a[q],a[j],c[j],c[q]))
            bm.faces.new(hal[-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,uc,ad="uc",eksen=1),25)
            if i < 4 and rng.random() < 0.75: x2 = x+0.21; hh = rng.uniform(1.5,2.15); boru2([(x2,-0.2,0.02),(x2+rng.uniform(-0.03,0.03),hh,0.01)],lambda t: 0.055-0.018*t,k[(i+1)%3],7,adim=1)
        for y,z in ((0.70,0.150),(1.72,0.135)):
            boru2([(-0.10,y+rng.uniform(-0.02,0.02),z),(1.05,y+rng.uniform(-0.03,0.03),z+0.01),(2.20,y+rng.uniform(-0.02,0.02),z)],lambda t: 0.042-0.006*t,k[0],8,adim=3)
            for i in (0,2,4): x = 0.21+i*0.42; _ip_sar2((x,y,0.075),0.155,0.115,ip,rng)
    return f
def _ip_sar2(c, rx, rz, ip, rng):
    """kazıkla sırığı birbirine bağlayan çapraz ip"""
    for s in (-1,1): boru2([(c[0]+math.cos(TAU*i/12)*rx*0.92,c[1]+s*0.045*math.cos(TAU*i/12)+0.012*s,c[2]+math.sin(TAU*i/12)*rz) for i in range(12)],0.0085,ip,5,kapali=True,yumusat=False)
def _sandik(L, H, W, od, D, rng, ip=None, kapak=True, tohum=0):
    """kalas sandık: köşe dikmeleri, yan tahtalar arası açık derz, demir köşebent, ip kulp"""
    n = max(2,round(H/0.19)); h = H/n
    for s in (-1,1):
        for i in range(n):
            kalas((L-0.02,h-0.010,0.026),(0,h*(i+0.5),s*(W/2-0.016)),od,(rng.uniform(-0.8,0.8),0,rng.uniform(-0.5,0.5)),pah=0.004,ham=0.002,tohum=tohum+i+s); kalas((0.026,h-0.010,W-0.055),(s*(L/2-0.016),h*(i+0.5),0),od,(0,0,rng.uniform(-0.8,0.8)),pah=0.004,ham=0.002,tohum=tohum+20+i+s)
        for x in (-1,1): kalas((0.075,H+0.004,0.022),(x*(L/2-0.055),H/2,s*(W/2+0.004)),od,pah=0.004,ham=0.0015,tohum=tohum+40+x+s)
        kalas((0.022,0.07,W-0.02),(s*(L/2+0.004),H*0.30,0),od,pah=0.004,ham=0.0015,tohum=tohum+50+s)
        for y in (0.045,H-0.045):
            for x in (-1,1): levha2([(-0.055,-0.028),(0.055,-0.028),(0.055,0.028),(-0.055,0.028)],0.004,(x*(L/2-0.052),y,s*(W/2+0.018)),D,pah=0.001); [percin((x*(L/2-0.052)+q,y,s*(W/2+0.020)),(90*s,0,0),D,0.007,0.005,6) for q in (-0.034,0.034)]
        if ip: boru2([(s*(L/2+0.006),H*0.66,-0.11),(s*(L/2+0.055),H*0.60,-0.06),(s*(L/2+0.058),H*0.59,0.06),(s*(L/2+0.006),H*0.66,0.11)],0.012,ip,6,adim=3)
    m = max(3,round(W/0.20)); w_ = W/m
    if kapak: [kalas((L+0.03,0.028,w_-0.007),(rng.uniform(-0.008,0.008),H+0.010,-W/2+w_*(q+0.5)),od,(rng.uniform(-0.6,0.6),0,0),pah=0.004,ham=0.002,n=4,tohum=tohum+60+q) for q in range(m)]
def denk(L=0.92, H=0.62, W=0.74, h="7d6c4c", tohum=1):
    """denk: bezine sarılı, ipe vurulmuş balya; köşeleri yumuşak, ipin altında boğuk"""
    rng = random.Random(tohum); b = bez2(h,is_=0.0,ad="dnk%d"%tohum,dokum=520.); ip = ip2(ada=0.05,ad="dnk"); bm = bmesh.new(); bmesh.ops.create_cube(bm,size=2.0); bmesh.ops.subdivide_edges(bm,edges=bm.edges[:],cuts=9,use_grid_fill=True); XB = (-0.24*L,0.24*L); ZB = (0.,)
    for v in bm.verts:
        q = v.co.copy(); n = q.normalized(); k = max(abs(q.x),abs(q.y),abs(q.z)); u = Vector((math.copysign(abs(q.x)**0.9,q.x),math.copysign(abs(q.y)**0.9,q.y),math.copysign(abs(q.z)**0.9,q.z))); c = (abs(q.x)**5+abs(q.y)**5+abs(q.z)**5)**0.2; u = q/c; p = Vector((u.x*L/2,u.y*H/2,u.z*W/2)); bg = sum(math.exp(-((p.x-x)/0.035)**2) for x in XB)+sum(math.exp(-((p.z-z)/0.035)**2) for z in ZB); s = 1+0.05*NS(p*4.5+Vector((tohum,0,0)))+0.02*NS(p*14)-0.055*min(1.,bg); s += 0.035*math.sin(p.x*26+p.y*9)*max(0.,1-bg)*0.4; v.co = Vector((p.x*s,p.y*s+H/2 if p.y > -H*0.42 else 0.005,p.z*s))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); ekle(bm,b,ad="denk",eksen=0)
    def halka(ek, d):
        P = []
        for i in range(28):
            a = TAU*i/28; ca,sa = math.cos(a),math.sin(a); c = (abs(ca)**5+abs(sa)**5)**0.2; P.append((d,max(0.012,H/2+sa/c*H/2*0.958),ca/c*W/2*0.958) if ek == "x" else (ca/c*L/2*0.958,max(0.012,H/2+sa/c*H/2*0.958),d))
        boru2(P,0.0105,ip,5,kapali=True,yumusat=False)
    [halka("x",x) for x in XB]; [halka("z",z) for z in ZB]; [topak((x,H*0.965,0.),0.022,rng,ip,k=0.3,yas=0.8,sub=1) for x in XB]
def siper_a():
    """siper yığını A: 1,20 x 1,10 x 0,90 sandık; üstünde (0,20; 1,12) denk, tepesi 1,86"""
    rng = random.Random(61); od = mese2("7a5c3c",gri=0.45,camur=0.5,halka=1.0,ad="snd",eski=0.8,ton=1.2); D = demir2("33302d",pas=0.7,ad="snd"); ip = ip2(ada=0.05,ad="snd"); _sandik(1.20,1.08,0.90,od,D,rng,ip,True,200)
    with ic((0.16,1.115,0.03),(0,9,0)): denk(0.90,0.72,0.76,"7d6c4c",1)
def siper_b():
    """siper yığını B: iki sıra sandık, üstünde 0,9 x 0,8 x 0,8 sandık, omzunda kıvrılmış halat"""
    rng = random.Random(62); od = mese2("6b5136",gri=0.55,camur=0.5,halka=1.0,ad="snd2",eski=0.8,ton=1.2); od2 = mese2("8a6a44",gri=0.35,camur=0.2,halka=1.0,ad="snd3",eski=0.7,ton=1.2); D = demir2("33302d",pas=0.7,ad="snd"); ip = ip2(ada=0.06,ad="snd"); _sandik(1.20,1.08,0.90,od,D,rng,ip,True,230)
    with ic((0.18,1.112,0.04),(0,10,0)): _sandik(0.86,0.76,0.74,od2,D,rng,ip,True,260)
    for k in range(4): boru2([(-0.46+math.cos(TAU*i/18)*(0.115-0.006*k),1.128+k*0.021,0.14+math.sin(TAU*i/18)*(0.115-0.006*k)) for i in range(18)],0.012,ip,6,kapali=True,yumusat=False)
def siper_c():
    """siper yığını C: üst üste üç denk ve yan yatmış küçük sandık"""
    rng = random.Random(63); od2 = mese2("8a6a44",gri=0.35,camur=0.2,halka=1.0,ad="snd3",eski=0.7,ton=1.2); D = demir2("33302d",pas=0.7,ad="snd")
    with ic((0.,0.,0.)): denk(1.16,0.60,0.88,"86754f",2)
    with ic((0.05,0.57,0.),(0,5,0)): denk(1.05,0.56,0.80,"6f6147",3)
    with ic((0.12,1.10,0.02),(0,14,0)): _sandik(0.84,0.72,0.70,od2,D,rng,ip2(ada=0.05,ad="snd"),True,290)
def mangal():
    """ayaklı demir mangal: çanak r 0,42, ağzı y 0,78; üç ayak, halka; içi kömür (kor oyunda)"""
    D = demir2("2f2d2b",pas=0.5,ad="mng",ol=1.3); rng = random.Random(64); k = komur2("mg",0.4); dv = lambda t,y,q: q*(1+0.010*math.sin(3*t))
    torna2([(0.,0.48),(0.14,0.485),(0.28,0.53),(0.37,0.62),(0.415,0.75),(0.432,0.765),(0.436,0.785),(0.420,0.79),(0.402,0.755),(0.355,0.635),(0.26,0.56),(0.,0.53)],(0,0,0),D,n=26,aci=50,dv=dv); boru2([(math.cos(TAU*i/22)*0.30,0.19,math.sin(TAU*i/22)*0.30) for i in range(22)],0.012,D,6,kapali=True,yumusat=False)
    for i in range(3): a = TAU*i/3+0.5; c,s = math.cos(a),math.sin(a); boru2([(c*0.36,-0.02,s*0.36),(c*0.29,0.20,s*0.29),(c*0.33,0.46,s*0.33),(c*0.425,0.72,s*0.425)],0.016,D,7,adim=3); boru2([(c*0.43,0.72,s*0.43),(c*0.50,0.70,s*0.50),(c*0.50,0.62,s*0.50),(c*0.45,0.60,s*0.45)],0.009,D,6,adim=2)
    for i in range(12): a = TAU*i/12; percin((math.cos(a)*0.418,0.735,math.sin(a)*0.418),(90,90-math.degrees(a),0),D,0.009,0.006,6)
    torna2([(0.385,0.690),(0.,0.700)],(0,0,0),kara("14110f"),n=20,bak="ust")
def mangal_kor():
    """mangalın közü (kor gölgelendiricisiyle çizilir)"""
    rng = random.Random(65); k = komur2("mg",0.4)
    for i in range(62): a = rng.uniform(0,TAU); q = math.sqrt(rng.random()); _komur((math.cos(a)*q*0.36,0.70+0.075*(1-q*q)+rng.uniform(0,0.035),math.sin(a)*q*0.36),rng,k,rng.uniform(0.028,0.050))
def kamp_atesi():
    """açık kamp ateşi: is bağlamış moloz taş halka (r 0,50), kül yatağı, çatılı uçları kömürleşmiş kütükler, kenarda yedek odun"""
    rng = random.Random(67); k = kabuk2("4a3929",soy=0.5,ad="kmp",yum=0.5); yn = bir("yanik",lambda m: m.son(m.kar(m.ara(m.gur(m.yer,22.,5,0.6),0.35,0.65),hx("0d0b0a"),hx("2c2622")),0.9,0.,m.car(m.vor(m.yer,34.),0.004),1.0,bevel=0.)); uc = mese2("a07c50",gri=0.2,halka=1.0,ad="kmpuc",eski=0.5)
    kl = bir("kulyat",lambda m: m.son(m.kar(m.ara(m.gur(m.yer,9.,6,0.62),0.35,0.68),hx("4b4640"),hx("8c857a")),0.97,0.,m.car(m.gur(m.yer,40.,4),0.004),1.0,bevel=0.)); N = 24
    loft([[(math.cos(TAU*i/N)*r_*(1+0.10*NS(Vector((math.cos(TAU*i/N)*1.6,math.sin(TAU*i/N)*1.6,r_*2)))),y+0.012*NS(Vector((math.cos(TAU*i/N)*3,math.sin(TAU*i/N)*3,r_*5))),math.sin(TAU*i/N)*r_*(1+0.10*NS(Vector((math.cos(TAU*i/N)*1.6,math.sin(TAU*i/N)*1.6,r_*2))))) for i in range(N)] for r_,y in ((0.72,-0.015),(0.56,0.018),(0.34,0.050),(0.12,0.066),(0.01,0.068))],kl,ad="kul")
    for i in range(12): a = TAU*i/12+rng.uniform(-0.10,0.10); r_ = 0.53+rng.uniform(-0.025,0.03); tas_((math.cos(a)*r_,0.055,math.sin(a)*r_),rng.uniform(0.095,0.135),rng,a)
    for i in range(6): a = TAU*i/6+0.3; c,s_ = math.cos(a),math.sin(a); L = rng.uniform(0.50,0.66); h = rng.uniform(0.20,0.30); p0 = (c*L,0.045+0.02*(i%2),s_*L); p1 = (-c*0.03+0.02*s_,h,-s_*0.03-0.02*c); q = [p0[j]+(p1[j]-p0[j])*0.55 for j in range(3)]; rr = rng.uniform(0.042,0.058); boru2([p0,q],lambda t,rr=rr: rr*(1-0.06*t),k,8,adim=1,uc=True); boru2([[p0[j]+(p1[j]-p0[j])*0.52 for j in range(3)],p1],lambda t,rr=rr: rr*(0.97-0.45*t),yn,7,adim=2,uc=True)
    for i in range(3): boru2([(0.86+0.10*i,0.05+(0.09 if i == 1 else 0.),-0.30+0.04*i),(0.80+0.11*i,0.05+(0.09 if i == 1 else 0.),0.28-0.03*i)],0.050,k,8,adim=1,uc=True)
def tas_(p, r, rng, a):
    m = bir("ocaktasi",lambda m_: _tas_m(m_)); bm = bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1.); t = Vector((rng.uniform(0,9),rng.uniform(0,9),rng.uniform(0,9)))
    for v in bm.verts: n = v.co.normalized(); q = n*(1+0.32*NS(n*0.9+t)+0.10*NS(n*2.6+t)); q = Vector((max(-0.72,min(0.72,q.x)),max(-0.70,min(0.62,q.y)),max(-0.78,min(0.78,q.z)))); v.co = Vector((q.x*r*1.0,q.y*r*0.85,q.z*r*1.35))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,m,p,(rng.uniform(-14,14),-math.degrees(a),rng.uniform(-14,14)),eksen=1,ad="ktas"),32)
def _tas_m(m):
    w = m.yer; g = m.gur(w,7.,6,0.62); g2 = m.gur(w,46.,5,0.7); a = m.kar(m.ara(g,0.3,0.7),hx("5f5a52"),hx("948c7e")); a = m.kar(m.ara(g2,0.40,0.66,0.45,0.),a,hx("3f3a34")); d = m.ayir(w); r_ = m.mat('SQRT',m.top_(m.car(d[0],d[0]),m.car(d[1],d[1]))) if False else m.gur(w,3.,3); a = m.kar(m.ara(m.gur(w,4.5,5,0.6),0.46,0.62,0.,0.85),a,hx("171411")); return m.son(a,0.94,0.,m.top_(m.car(m.cik(g,0.5),0.010),m.car(m.cik(g2,0.5),0.003)),1.0,bevel=0.)
def kamp_kor():
    """kamp ateşinin közü (kor gölgelendiricisiyle)"""
    rng = random.Random(68); k = komur2("kmp",0.35)
    for i in range(74): a = rng.uniform(0,TAU); q = math.sqrt(rng.random()); _komur((math.cos(a)*q*0.36,0.060+0.080*(1-q*q)+rng.uniform(0,0.030),math.sin(a)*q*0.36),rng,k,rng.uniform(0.030,0.058))
def mesale():
    """ordugâh meşalesi: kök demir kâsenin ağzı; aşağı 3 m yontma direk, dövme demir çatal kafes, içinde ziftli bez ve çıra"""
    rng = random.Random(69); D = demir2("2b2927",pas=0.6,ad="msl",ol=1.2); k = kabuk2("4f3d2a",soy=0.75,ad="msl",yum=0.6); yn = bir("zift",lambda m: m.son(m.kar(m.ara(m.gur(m.yer,26.,5,0.6),0.35,0.65),hx("0b0908"),hx("30241a")),0.6,0.,m.car(m.gur(m.yer,40.,5),0.006),1.0,bevel=0.))
    boru2([(0,-3.0,0),(0.012,-1.9,0.01),(-0.008,-0.9,-0.006),(0,-0.17,0)],lambda t: 0.048-0.010*t,k,8,adim=2); torna2([(0.034,-0.30),(0.046,-0.29),(0.050,-0.17),(0.030,-0.155),(0.,-0.155)],(0,0,0),D,n=12,aci=40)
    torna2([(0.,-0.160),(0.060,-0.150),(0.092,-0.110),(0.098,-0.075),(0.090,-0.075),(0.080,-0.108),(0.,-0.140)],(0,0,0),D,n=14,aci=50)
    for i in range(6): a = TAU*i/6; c,s_ = math.cos(a),math.sin(a); boru2([(c*0.094,-0.09,s_*0.094),(c*0.112,-0.03,s_*0.112),(c*0.120,0.035,s_*0.120),(c*0.136,0.060,s_*0.136)],0.0065,D,5,adim=2)
    boru2([(math.cos(TAU*i/14)*0.116,0.0,math.sin(TAU*i/14)*0.116) for i in range(14)],0.0065,D,5,kapali=True,yumusat=False); topak((0,-0.045,0),0.082,rng,yn,k=0.22,yas=0.9,sub=2); [boru2([(math.cos(a)*0.05,-0.08,math.sin(a)*0.05),(math.cos(a+0.5)*0.035,0.055+0.02*(q%2),math.sin(a+0.5)*0.035)],0.012,yn,5,adim=1) for q,a in enumerate((0.2,1.5,2.7,3.9,5.1))]
def esir_tahta():
    """çadırın saçağından iki iple sarkan tahta: 1,30 x 0,35, kök tahtanın ortası; ipler 0,62 yukarı"""
    od = mese2("8f6e45",gri=0.35,halka=1.0,ad="est",balta=0.6,eski=0.9,ton=1.1); ip = ip2(ada=0.05,ad="est")
    for i,y in enumerate((-0.088,0.088)): kalas((1.30-0.03*i,0.168,0.030),(0.008*i,y,0),od,(0,0,0.5*(-1)**i),pah=0.005,ham=0.0025,n=6,tohum=310+i)
    for s in (-1,1): kalas((0.055,0.33,0.018),(s*0.50,0,-0.024),od,pah=0.004,ham=0.0015,tohum=313+s); boru2([(s*0.50,0.15,0.),(s*0.53,0.40,-0.02),(s*0.55,0.64,-0.05)],0.0085,ip,5,adim=3); _ip_dugum((s*0.50,0.178,0.),0.022,ip,"z",2,0.010)
def hasir():
    """çadırın içindeki yatak: saman şilte, üstünde keçe örtü"""
    rng = random.Random(66); sm = saman2("a08a54",ad="hsr"); kc = bez2("5e4a3c",is_=0.0,ad="kece",dokum=300.); bm = bmesh.new(); n,m = 14,8; g = []
    for i in range(n+1): g.append([bm.verts.new((1.80*(i/n-0.5),max(0.,0.095*(1-abs(2*i/n-1)**5)*(1-abs(2*j/m-1)**4)+0.02*NS(Vector((i*0.6,j*0.8,1.))))-0.01,0.78*(j/m-0.5))) for j in range(m+1)])
    for i in range(n):
        for j in range(m): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
    bm.normal_update(); [bmesh.ops.reverse_faces(bm,faces=bm.faces) for _ in (0,) if sum(f.normal.y for f in bm.faces) < 0]; ekle(bm,sm,ad="silte",eksen=0); ortu(1.15,0.66,kc,(0.28,0.082,0.02),4,0.006,0.03,2.2,(0.10,0.08,0.06),20,12)
def ortulu_mal():
    """gece tezgâhı: malların üstüne çekilmiş, ipe vurulmuş kaba bez. 2,30 x 0,95, kök tezgâhın yüzü"""
    b = bez2("7a6a50",is_=0.0,ad="ort",dokum=420.); ip = ip2(ada=0.05,ad="ort"); L,W = 2.30,0.95; nx,nz = 34,16; bm = bmesh.new(); g = []; T = ((-0.75,-0.05,0.30,0.30),(-0.15,0.10,0.24,0.34),(0.40,-0.10,0.34,0.30),(0.88,0.05,0.22,0.26))
    def yk(x,z): e = min(1.,(L/2-abs(x))/0.10)*min(1.,(W/2-abs(z))/0.10); return 0.012+max(0.,e)*(max(h*math.exp(-(((x-cx)/r_)**2+((z-cz)/(r_*1.0))**2)**1.5) for cx,cz,h,r_ in T)*0.95+0.045+0.018*NS(Vector((x*7,z*7,1.)))+0.010*math.sin(x*22+z*15))
    for i in range(nx+1): g.append([bm.verts.new((L*(i/nx-0.5)*(1+0.012*NS(Vector((i*0.4,j*0.4,2.)))),yk(L*(i/nx-0.5),W*(j/nz-0.5)),W*(j/nz-0.5)*(1+0.02*NS(Vector((i*0.4,j*0.4,5.)))))) for j in range(nz+1)])
    for i in range(nx):
        for j in range(nz): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
    bm.normal_update(); [bmesh.ops.reverse_faces(bm,faces=bm.faces) for _ in (0,) if sum(f.normal.y for f in bm.faces) < 0]; ekle(bm,b,ad="ortu",eksen=0)
    for x in (-0.45,0.13,0.68): boru2([(x+0.05*z,yk(x+0.05*z,z*0.99)+0.008,z) for z in [W*(j/16-0.5) for j in range(17)]],0.0085,ip,5,adim=1)

# ------------------------------------------------------------------ pazar
def pazar_tezgah():
    """pazar tezgâhı 2,40 x 1,06, üstü 0,900; dört dikme (±1,1; ±0,55), arkası 2,34 önü 2,02 (tente eğimi), kirişler. Alıcı -z'de"""
    ust = mese2("7a5c3c",gri=0.35,halka=1.0,ad="pzu",eski=0.8,ton=1.2,camur=0.1); od = mese2("6b4d33",gri=0.45,camur=0.6,halka=1.0,ad="pzt",eski=0.8,ton=1.2); k = kabuk2("54422f",soy=0.85,ad="pz",yum=0.5); ip = ip2(ada=0.05,ad="pz")
    for i in range(5): kalas((2.40+0.03*(i%2),0.045,0.205),(0.01*(i%3-1),0.877,-0.424+i*0.212),ust,(0,0,0),pah=0.006,ham=0.0025,n=7,tohum=320+i)
    for x in (-0.95,0.95): kalas((0.07,0.07,1.00),(x,0.818,0),od,pah=0.006,ham=0.003,tohum=326); [kalas((0.075,0.84,0.07),(x,0.395,s*0.30),od,(-10*s,0,0),pah=0.008,ham=0.004,tohum=328+s) for s in (-1,1)]; kalas((0.05,0.06,0.72),(x,0.24,0),od,pah=0.006,ham=0.003,tohum=331)
    kalas((1.95,0.06,0.05),(0,0.27,0),od,pah=0.006,ham=0.003,tohum=333); kalas((2.36,0.12,0.026),(0,0.79,-0.505),od,pah=0.006,ham=0.003,tohum=334)
    for x in (-1.1,1.1):
        for z,h in ((-0.55,2.03),(0.55,2.23)): boru2([(x,-0.2,z),(x+0.012,1.1,z-0.008),(x,h,z)],lambda t: 0.036-0.007*t,k,8,adim=2); _ip_dugum((x,h-0.05,z),0.036,ip,"y",3,0.011)
        boru2([(x,2.000,-0.72),(x,2.215,0.78)],0.024,k,7)
    for z,h in ((-0.55,2.035),(0.55,2.225)): boru2([(-1.32,h,z+0.03),(0,h-0.012,z+0.03),(1.32,h,z+0.03)],0.025,k,7,adim=2)
def pazar_tente():
    """pazar tentesi (boyası oyunda çarpanla): 2,80 x 1,80, önü 2,07 arkası 2,27; iki kiriş arasında sarkar; önünde dilimli etek, enine çubuklu"""
    def f(m):
        c = hx("cdbf9f"); d = m.ayir(m.cev); w = m.vek(d[0],d[1],0.); g = m.gur(w,1.7,6,0.62); g2 = m.gur(w,40.,5,0.7); s1 = m.car(m.mat('SINE',m.car(d[0],800.)),m.mat('SINE',m.car(d[1],800.))); a = m.kar(m.ara(g,0.3,0.7),k_(c,0.80),k_(c,1.16)); a = m.kar(m.ara(g2,0.42,0.68,0.35,0.),a,k_(c,0.60))
        t = m.cik(m.mat('FRACT',m.car(d[0],1/0.42)),0.5); sr = m.ara(m.mat('ABSOLUTE',t),0.108,0.116,1.,0.); a = m.kar(m.car(sr,0.85),a,hx("efe6cf")); ic_ = m.ara(m.mat('ABSOLUTE',m.cik(m.mat('ABSOLUTE',t),0.150)),0.010,0.014,1.,0.); a = m.kar(m.car(ic_,0.7),a,k_(c,0.42)); lk = m.gur(m.kay(w,m.vek(3.,7.,0.)),2.4,6,0.66); a = m.kar(m.car(m.ara(lk,0.55,0.68),0.45),a,hx("7d6a4c")); ak = m.car(m.ara(m.gur(m.vek(m.car(d[0],9.),m.car(d[1],0.7),2.),1.,5,0.62),0.52,0.70),0.4); a = m.kar(ak,a,hx("77654a")); q = m.mat('ABSOLUTE',m.cik(m.mat('FRACT',m.car(d[0],1/0.84)),0.5)); dk = m.ara(q,0.010,0.018,1.,0.); a = m.kar(m.car(dk,0.6),a,k_(c,0.38))
        return m.son(a,0.94,0.,m.top_(m.car(s1,0.0004),m.car(m.cik(g2,0.5),0.0014),m.car(dk,0.002)),1.0,bevel=0.)
    mt = bir("pzten",f); L = 1.40; Z0,Z1 = -0.74,1.00; bm = bmesh.new(); T_ = {}; g = []; nx,nz = 24,10
    def yk(x,z): t = (z+0.55)/1.1; y = 2.065+0.19*t; ic_ = math.sin(math.pi*min(1.,max(0.,t))); return y-0.055*ic_*(1-0.4*abs(x/L)**3)-(0.05*max(0.,-t)*4 if t < 0 else 0.)-(0.06*max(0.,t-1)*3)+0.012*math.sin(x*9+z*5)*ic_-0.02*(1-math.cos(x*math.pi/1.1*1.0))*0.4
    for i in range(nx+1):
        st = []; x = -L+2*L*i/nx
        for j in range(nz+1): z = Z0+(Z1-Z0)*j/nz; v = bm.verts.new((x,yk(x,z),z)); T_[v] = (x,z,1.); st.append(v)
        fr = ((x+L)/0.28)%1.; der = 0.13+0.085*math.sin(math.pi*fr)**0.8
        for q in (0.5,1.0): v = bm.verts.new((x,yk(x,Z0)-der*q,Z0-0.012-0.02*q*math.sin(x*11))); T_[v] = (x,Z0-der*q,1.); st.insert(0,v)
        g.append(st)
    for i in range(nx):
        for j in range(nz+2): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
    bm.normal_update(); [bmesh.ops.reverse_faces(bm,faces=bm.faces) for _ in (0,) if sum(f.normal.y for f in bm.faces) < 0]; ekle(bm,mt,eksen=0,ad="bez",cev=lambda f_,l: T_[l.vert])
def _kasa(p, a, en=0.50, boy=0.36, h=0.10):
    od = mese2("8a6a44",gri=0.30,halka=0.9,ad="kasa",eski=0.6,ton=1.2)
    with ic(p,(0,a,0)):
        for s in (-1,1): kalas((en,h,0.014),(0,h/2,s*boy/2),od,pah=0.003,ham=0.001,tohum=340+s); kalas((0.014,h,boy),(s*en/2,h/2,0),od,pah=0.003,ham=0.001,tohum=343+s)
        kutu((en,0.012,boy),(0,0.008,0),od,pah=0.002,seg=1)
def _yigin_meyve(p, a, en, boy, fn, r_, rng, kat=2, h0=0.02):
    """kasaya dizili meyve: alt sıra ızgara, üst sıralar aralara oturur"""
    with ic(p,(0,a,0)):
        for k in range(kat):
            nx,nz = int(en/(2*r_))-k,int(boy/(2*r_))-k
            for i in range(nx):
                for j in range(nz):
                    if k == kat-1 and rng.random() < 0.25: continue
                    fn(((i-(nx-1)/2)*2*r_+rng.uniform(-1,1)*r_*0.12,h0+r_*(1+k*1.45),(j-(nz-1)/2)*2*r_+rng.uniform(-1,1)*r_*0.12),r_*rng.uniform(0.92,1.03),rng)
def elma(h,h2,ad):
    m = lambda: meyve("elma"+ad,h,h2,0.28,9.,nokta="d9c28a",damar=0.5,kab=0.0006)
    def f(p,r_,rng):
        with ic(p,(rng.uniform(-35,35),rng.uniform(0,360),rng.uniform(-35,35))): torna2([(0.,-0.88*r_),(0.50*r_,-0.80*r_),(0.90*r_,-0.30*r_),(1.0*r_,0.16*r_),(0.88*r_,0.62*r_),(0.42*r_,0.86*r_),(0.,0.60*r_)],(0,0,0),m(),n=9,aci=80); boru2([(0,0.58*r_,0),(0.06*r_,1.12*r_,0.03*r_)],0.0022,kabuk2("3d2c1c",ad="sap",yum=1.),4)
    return f
def nar(p,r_,rng):
    with ic(p,(rng.uniform(-50,50),rng.uniform(0,360),rng.uniform(-50,50))): torna2([(0.,-0.95*r_),(0.45*r_,-0.86*r_),(0.90*r_,-0.40*r_),(1.0*r_,0.05*r_),(0.88*r_,0.50*r_),(0.50*r_,0.86*r_),(0.24*r_,0.98*r_),(0.22*r_,1.16*r_),(0.34*r_,1.34*r_),(0.,1.05*r_)],(0,0,0),meyve("nar","7a1c1c","b8503a",0.35,8.,nokta="d8a070",damar=0.3,kab=0.001),n=10,aci=60)
def ayva(p,r_,rng):
    with ic(p,(rng.uniform(-60,60),rng.uniform(0,360),rng.uniform(-60,60))): torna2([(0.,-0.90*r_),(0.30*r_,-0.95*r_),(0.82*r_,-0.55*r_),(1.0*r_,-0.05*r_),(0.86*r_,0.45*r_),(0.40*r_,1.02*r_),(0.,1.05*r_)],(0,0,0),meyve("ayva","a88a28","dcc152",0.55,12.,damar=0.2,kab=0.0012),n=9,aci=80,dv=lambda t,y,q: q*(1+0.05*math.sin(3*t)))
def mal_meyve():
    """tezgâh yüzünde: elma, ayva, nar kasaları, incir ve üzüm sepeti; kök tezgâhın yüzü"""
    rng = random.Random(71)
    for x,z,a,fn,r_ in ((-0.88,-0.20,3,elma("8a2018","c8683a","k"),0.036),(-0.30,-0.22,-2,ayva,0.043),(0.30,-0.20,2,nar,0.046),(0.88,-0.22,-3,elma("6f7a2a","b0b050","y"),0.036)):
        with ic((x,0,z),(7,a,0)): _kasa((0,0.006,0),0,0.50,0.38,0.085); _yigin_meyve((0,0.012,0),0,0.48,0.36,fn,r_,rng,2,0.008)
    uz = meyve("uzum","2a1a30","5a3a58",0.30,20.,kab=0.0005); sp = orgu(20,0.17,0.019,ad="ssp")
    for cx,cz in ((-0.55,0.26),(0.55,0.26)):
        with ic((cx,0,cz)): torna2([(0.,0.004),(0.130,0.002),(0.160,0.030),(0.182,0.082),(0.190,0.090),(0.184,0.100),(0.172,0.092),(0.150,0.034),(0.125,0.012),(0.,0.012)],(0,0,0),sp,n=24,aci=70)
        for i in range(84): a = i*2.39996; q = 0.0172*math.sqrt(i); topak((cx+math.cos(a)*q,0.055+0.055*(1-(q/0.165)**2)+rng.uniform(-0.006,0.012),cz+math.sin(a)*q),0.0160,rng,uz,k=0.08,yas=1.0,sub=1)
def mal_sebze():
    rng = random.Random(72); patlican((-0.95,0.,-0.28),14,0.215,0.040,1.0); patlican((-0.93,0.,-0.18),-9,0.205,-0.034,1.0); patlican((-0.97,0.,-0.07),22,0.200,0.030,0.95); patlican((-0.95,0.062,-0.22),4,0.205,0.030,0.95); patlican((-0.92,0.062,-0.12),24,0.195,0.030,0.92)
    lahana((-0.42,0.,-0.26),0.092); lahana((-0.20,0.,-0.22),0.098); lahana((-0.33,0.150,-0.22),0.086); havuc_demet((0.22,0.,-0.30),150,rng,6); havuc_demet((0.20,0.,-0.12),168,rng,5); sp = orgu(20,0.17,0.019,ad="ssp")
    with ic((0.80,0,-0.20)):
        torna2([(0.,0.004),(0.130,0.002),(0.160,0.030),(0.182,0.082),(0.190,0.090),(0.184,0.100),(0.172,0.092),(0.150,0.034),(0.125,0.012),(0.,0.012)],(0,0,0),sp,n=24,aci=70)
        for i in range(20): a = i*2.4; q = 0.031*math.sqrt(i); sogan((math.cos(a)*q,0.010+0.052*max(0.,1-(q/0.15)**2)+(0.018 if i < 6 else 0.),math.sin(a)*q),rng.uniform(0.031,0.038),rng.uniform(0,360),rng.uniform(15,75))
    pr = meyve("pirasa","8d9a5e","dfe0c0",0.5,12.,damar=1.0); py = meyve("pirasay","2f4522","557038",0.55,20.,damar=1.0)
    for i in range(9): z = 0.16+0.040*(i%5); y = 0.020+0.034*(i//5); a = Vector((0.40,y,z)); u = Vector((0.02,y+0.004,z+rng.uniform(-0.01,0.01))); boru2([a[:],u[:]],0.0165,pr,7); [yaprak([u[:],(u+Vector((-0.12,0.015,rng.uniform(-0.03,0.03))))[:],(u+Vector((-0.24-rng.uniform(0,0.06),-0.002,rng.uniform(-0.06,0.06))))[:]],0.015,py,0.005) for _ in range(2)]
def mal_ekmek():
    rng = random.Random(73); bez_serili(1.05,0.62,(-0.55,0.,-0.08),3); bez_serili(0.95,0.60,(0.62,0.,-0.06),-4,"9a8c6c","2a3a52")
    for i,(x,z,y) in enumerate(((-0.92,-0.22,0),(-0.70,-0.24,0),(-0.47,-0.21,0),(-0.25,-0.23,0),(-0.82,-0.02,0),(-0.58,0.00,0),(-0.35,-0.01,0),(-0.80,-0.14,0.055),(-0.56,-0.13,0.055),(-0.34,-0.13,0.055),(-0.68,-0.12,0.112),(-0.45,-0.12,0.112))): somun((x,0.008+y,z),i*47,0.108+0.006*(i%3),0.058)
    m = ekmek2()      # pide: yassı, parmak izli, üst üste
    for i,(x,z) in enumerate(((0.36,-0.18),(0.80,-0.14),(0.58,0.08))):
        for k in range(5): torna2([(0.,0.),(0.135,0.),(0.150,0.006),(0.148,0.018),(0.128,0.022),(0.105,0.014),(0.,0.013)],(x+rng.uniform(-0.01,0.01),0.010+k*0.019,z+rng.uniform(-0.01,0.01)),m,(rng.uniform(-1.5,1.5),i*30+k*37,rng.uniform(-1.5,1.5)),n=20,aci=70,dv=lambda t,y,q: q*(1+0.05*math.cos(2*t)+0.02*math.sin(7*t)))
def balik(p, a, L=0.30, tur=0, yat=80):
    """yan yatmış balık: gövde, kuyruk, yüzgeç, göz"""
    s = bir("balik%d"%tur,lambda m: _balik_m(m,tur)); N = 14; yz = meyve("yuzgec%d"%tur,("3a4a56","5a4a42")[tur],("7a8890","a08a78")[tur],0.3,60.,damar=1.0); kr = kara("060606")
    with ic(p,(0,a,0)):
        with ic((0,0.030*L/0.30,0),(yat,0,0)):
            P = [(L*(i/(N-1)-0.5)*0.86,0.,0.) for i in range(N)]; prf = [0.06,0.30,0.55,0.78,0.92,1.0,1.0,0.94,0.83,0.68,0.50,0.33,0.20,0.15]; bm = bmesh.new(); hal = []; n = 12
            for (x,_,_),r_ in zip(P,prf): hal.append([bm.verts.new((x,math.cos(TAU*k/n)*r_*L*(0.155 if tur == 0 else 0.19),math.sin(TAU*k/n)*r_*L*0.085)) for k in range(n)])
            for u,v in zip(hal,hal[1:]):
                for k in range(n): j = (k+1)%n; bm.faces.new((u[k],u[j],v[j],v[k]))
            bm.faces.new(hal[0][::-1]); bm.faces.new(hal[-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,s,ad="balik",eksen=0,cev=lambda f,l: (l.vert.co.x/L,l.vert.co.y/L,1.)),80); E = L*0.43
            levha2([(E-0.01,-0.010*L/0.3),(E+0.07*L/0.3,-0.052*L/0.3),(E+0.045*L/0.3,0.),(E+0.07*L/0.3,0.052*L/0.3),(E-0.01,0.010*L/0.3)],0.003,(0,0,0),yz,pah=0.0008); levha2([(-0.05*L/0.3,0.045*L/0.3),(0.02*L/0.3,0.078*L/0.3),(0.06*L/0.3,0.036*L/0.3)],0.003,(0,0,0),yz,pah=0.0008)
            for q in (-1,1): topak((-L*0.355,0.012*L/0.3,q*L*0.036),0.0055*L/0.3,random.Random(1),kr,k=0.,yas=1.,sub=1)
def _balik_m(m,tur):
    d = m.ayir(m.cev); w = m.yer; g = m.gur(w,30.,4,0.6); pl = m.vor(m.olc(m.cev,(46.,60.,1.)),1.); u = d[1]; a = m.kar(m.ara(u,-0.02,0.10),hx(("c9ccc6","c8a890")[tur]),hx(("31454f","8a4a3a")[tur])); a = m.kar(m.car(m.ara(pl,0.35,0.6),0.35),a,hx("20282c")); a = m.kar(m.ara(g,0.55,0.75,0.,0.3),a,hx("e8ece8")); a = m.kar(m.car(m.ara(d[0],-0.33,-0.28,1.,0.),0.35),a,hx("4a4a44")); return m.son(a,m.karf(g,0.16,0.34),0.35,m.top_(m.car(pl,-0.0012),m.car(m.cik(g,0.5),0.001)),1.0,bevel=0.)
def mal_balik():
    rng = random.Random(74); ye = meyve("havyap","2f3d18","5d7030",0.7,30.,damar=0.6); od = mese2("6d5338",gri=0.4,halka=1.0,ad="kasa2",eski=0.7)
    for cx in (-0.60,0.60):
        kalas((1.05,0.022,0.62),(cx,0.012,-0.12),od,pah=0.004,ham=0.0015,n=6,tohum=350)
        for i in range(26): x,z = cx+rng.uniform(-0.48,0.48),-0.12+rng.uniform(-0.26,0.26); a = rng.uniform(0,TAU); yaprak([(x,0.028,z),(x+math.cos(a)*0.06,0.040,z+math.sin(a)*0.06),(x+math.cos(a)*0.13,0.026,z+math.sin(a)*0.13)],0.030,ye,0.006)
        for i in range(8): balik((cx-0.38+i*0.108+rng.uniform(-0.01,0.01),0.030+0.012*(i%2),-0.15+rng.uniform(-0.02,0.02)),82+rng.uniform(-8,8),0.34 if cx < 0 else 0.27,0 if cx < 0 else 1,80)
        for i in range(6): balik((cx-0.30+i*0.115,0.085,-0.12+rng.uniform(-0.02,0.02)),98+rng.uniform(-8,8),0.33 if cx < 0 else 0.26,0 if cx < 0 else 1,78)
def mal_kap():
    """bakır ve toprak kap: kazan, tencere, ibrik, sahan, çömlek"""
    bk = kazan2("9a5e3c",-1.0,ad="pzb"); bk2 = kazan2("a8703c",-1.0,ad="pzb2"); kl = kil2("8a5a3c",ad="pz"); kl2 = kil2("6e4a34",ad="pz2"); D = demir2(pas=0.4,ad="pzk"); kr = kara("171009")
    for x,z,s,m in ((-0.92,-0.10,1.0,bk),(-0.48,0.10,0.8,bk2)): torna2([(q*s,y*s) for q,y in ((0.,0.),(0.10,0.),(0.165,0.030),(0.190,0.090),(0.182,0.150),(0.168,0.180),(0.186,0.196),(0.190,0.202),(0.176,0.200),(0.158,0.180),(0.172,0.148),(0.180,0.090),(0.155,0.036),(0.,0.014))],(x,0,z),m,n=26,aci=60); [boru2([(x+q*0.180*s,0.15*s,-0.04*s+z),(x+q*0.225*s,0.165*s,z),(x+q*0.180*s,0.15*s,0.04*s+z)],0.008*s,m,6,adim=3) for q in (-1,1)]
    for i,(x,z,s,m) in enumerate(((-0.12,-0.18,1.0,bk2),(0.95,0.05,1.1,bk))):      # ibrik
        with ic((x,0,z),(0,30+i*140,0),(s,)*3) if False else ic((x,0,z),(0,30+i*140,0)):
            torna2([(q*s,y*s) for q,y in ((0.,0.),(0.055,0.),(0.060,0.008),(0.042,0.022),(0.082,0.080),(0.092,0.120),(0.078,0.165),(0.040,0.205),(0.028,0.245),(0.040,0.285),(0.044,0.290),(0.030,0.300),(0.012,0.325),(0.010,0.335),(0.015,0.345),(0.,0.356))],(0,0,0),m,n=22,aci=60); boru2([(0.080*s,0.10*s,0),(0.130*s,0.13*s,0),(0.128*s,0.20*s,0),(0.165*s,0.255*s,0)],lambda t,s=s: (0.017-0.009*t)*s,m,8,adim=4); boru2([(-0.036*s,0.262*s,0),(-0.105*s,0.262*s,0),(-0.125*s,0.17*s,0),(-0.082*s,0.09*s,0)],0.0075*s,m,7,adim=4)
    for k in range(4): torna2([(0.,0.),(0.115,0.),(0.150,0.020),(0.168,0.024),(0.166,0.030),(0.146,0.026),(0.112,0.008),(0.,0.008)],(0.22+0.006*k,0.002+k*0.013,-0.20-0.004*k),(bk,bk2)[k%2],n=24,aci=50)
    for x,z,s,m in ((0.58,-0.24,1.0,kl),(0.76,0.16,1.15,kl2),(0.42,0.14,0.85,kl)): torna2([(q*s,y*s) for q,y in ((0.,0.),(0.055,0.),(0.095,0.060),(0.105,0.120),(0.085,0.175),(0.050,0.205),(0.048,0.225),(0.064,0.240),(0.052,0.240),(0.038,0.222),(0.040,0.205))],(x,0,z),m,n=22,aci=60); torna2([(0.040*s,0.20*s),(0.,0.19*s)],(x,0,z),kr,n=12,bak="ust"); boru2([(x+0.050*s,0.215*s,z),(x+0.105*s,0.20*s,z),(x+0.112*s,0.14*s,z),(x+0.098*s,0.10*s,z)],0.0085*s,m,6,adim=3)
LISTE = {"KazikA":_parca(kazik_(1)),"KazikB":_parca(kazik_(2)),"SiperA":_parca(siper_a),"SiperB":_parca(siper_b),"SiperC":_parca(siper_c),"Mangal":_parca(mangal),"MangalKor":_parca(mangal_kor),"KampAtesi":_parca(kamp_atesi),"KampKor":_parca(kamp_kor),"Mesale":_parca(mesale),"EsirTahta":_parca(esir_tahta),"Hasir":_parca(hasir),"OrtuluMal":_parca(ortulu_mal),
 "PazarTezgah":_parca(pazar_tezgah),"PazarTente":_parca(pazar_tente),"MalMeyve":_parca(mal_meyve),"MalSebze":_parca(mal_sebze),"MalEkmek":_parca(mal_ekmek),"MalBalik":_parca(mal_balik),"MalKap":_parca(mal_kap)}
