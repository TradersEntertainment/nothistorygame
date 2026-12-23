# batarya.py — Urban'ın dev topunun mevzisi: siperlik, iskele, bocurgat. Godot düzeni: x sağ, y yukarı, -z düşman (sur) yanı; ölçü metre.
# Siperlik yereli: menteşe ekseni sıfırda, pano aşağı sarkar, dış yüz -z. İskele yereli: topun kökü (z -6,5'te direkler).
from malzeme import *
from kit import _pah
def giydir(taban, ek):
    """hazır malzemenin çıkışına el koy: ek(m, renk, puruz, metal, kabart) -> aynı dörtlü. taban() ilk kez burada çağrılmalı (önbellek adı eşsiz olsun)"""
    asil = M2.son
    def son(s, renk, puruz=0.6, metal=0., kabart=None, guc=1., **k):
        r_,p_,m_,h_ = ek(s,renk,puruz,metal,0. if kabart is None else kabart); return asil(s,r_,p_,m_,h_,guc,**k)
    M2.son = son
    try: return taban()
    finally: M2.son = asil
def serit(P, w, t, mat, ek=(0,0,1), pah=0.002, ad="serit", ger=None):
    """dövme demir şerit: P orta çizgi (yüzeye değen alt), w en, t kalınlık, ek: yüzün dışarı yönü (ya da nokta başına liste). ger(i): en çarpanı"""
    bm = bmesh.new(); hal = []; P = [Vector(p) for p in P]; L = len(P)
    for i,p in enumerate(P):
        d = (P[min(i+1,L-1)]-P[max(i-1,0)]).normalized(); u = Vector(ek[i] if isinstance(ek[0],(tuple,list,Vector)) else ek).normalized(); u = (u-d*u.dot(d)).normalized(); y = d.cross(u); g = w/2*(ger(i) if ger else 1.)
        hal.append([bm.verts.new(p+y*a*g+u*b*t) for a,b in ((-1,0),(-1,0.72),(-0.86,1),(0.86,1),(1,0.72),(1,0))])
    for a,b in zip(hal,hal[1:]):
        for k in range(5): bm.faces.new((a[k],a[k+1],b[k+1],b[k]))
    bm.faces.new(hal[0][::-1]); bm.faces.new(hal[-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    # açık alt yüz: yüzeye yapışık, görünmez
    o = keskin(ekle(bm,mat,ad=ad),35); return o
def ok(p, yon, mat, tel, L=0.62, r=0.0058, don=0., kirik=False, dem=None):
    """yüzeye saplanmış ok: p saplandığı nokta, yon dışarı doğru gövde yönü. Uçta üç kaz tüyü ve kertik"""
    p = Vector(p); y = Vector(yon).normalized(); u = y.cross(Vector((0.31,0.9,0.22))).normalized(); w = y.cross(u); boru2([tuple(p-y*0.035),tuple(p+y*L*0.5+Vector((0,-0.004*L,0))),tuple(p+y*L)],r,mat,5,adim=2,uc=True)
    if kirik: boru2([tuple(p+y*L*0.99),tuple(p+y*(L+0.035)+u*0.006)],lambda t: r*(1-0.85*t),mat,4,uc=False); return
    for k in range(3):
        a = don+TAU*k/3; e = u*math.cos(a)+w*math.sin(a); bm = bmesh.new(); n = e.cross(y)*0.0009
        q = [p+y*(L-0.155)+e*r*0.7,p+y*(L-0.120)+e*0.021,p+y*(L-0.030)+e*0.024,p+y*(L-0.022)+e*r*0.7]
        for s in (1,-1): v = [bm.verts.new(c+n*s) for c in q]; bm.faces.new(v if s > 0 else v[::-1])
        ekle(bm,tel,duz=True,ad="tuy")
def _tuy(h="b9ad95"):
    return bir("tuy"+h,lambda m: m.son(m.kar(m.gur(m.olc(m.loc,(40.,4.,4.)),1.,3),hx(h),hx("5a4a3a")),0.9,0.,bevel=0.))
# ------------------------------------------------------------------ siperlik
SEN, SBOY = 7.4, 4.1
KUSAK = (-0.80,-2.13,-3.50)                          # iç kuşakların ve dış demirin y'si
MIL_R = 0.085
YARA = [(-2.05,-2.75,0.17),(1.32,-1.55,0.13),(2.62,-3.05,0.15),(-0.62,-3.62,0.11),(-3.05,-1.35,0.10)]      # gülle/taş darbesi (x, y, yarıçap), dış yüz
def _siper_ek(tohum_):
    def ek(m, a, p, me, H):
        d = m.ayir(m.yer); w = m.yer; dis = m.mat('LESS_THAN',d[2],-0.012); lif = m.ayir(m.lif); lf = m.gur(m.vek(m.car(lif[0],5.),m.car(lif[1],80.),m.car(lif[2],80.)),1.,4,0.7)
        # is: açık siperlikte namlu alevi içten vurur; alt orta en koyu, kenarı gürültüyle yırtık
        gx = m.gur(m.olc(w,(1.,0.55,1.)),1.7,6,0.66); uz = m.mat('SQRT',m.top_(m.car(m.mat('POWER',d[0],2.),0.42),m.car(m.mat('POWER',m.cik(d[1],-3.15),2.),0.62)))
        iss = m.ara(m.top_(uz,m.car(m.cik(gx,0.5),2.9)),0.35,2.05,1.,0.); iss = m.car(iss,m.karf(dis,0.80,0.42),m.ara(lf,0.30,0.62,0.55,1.)); a = m.kar(iss,a,m.kar(lf,hx("0e0c0b"),hx("2a2420"))); p = m.karf(iss,p,0.95)
        # yaralar: ezik çanak, çevresinde lif boyunca kopmuş açık odun
        for x,y,r in YARA:
            q = m.kay(w,m.olc(m.n_renk(w,16.),(0.045,0.09,0.)));
            dx = m.ayir(q); u = m.cik(dx[0],x+0.022); v = m.car(m.cik(dx[1],y+0.045),0.62); dd = m.mat('DIVIDE',m.mat('SQRT',m.top_(m.car(u,u),m.car(v,v))),r)
            can = m.car(m.ara(dd,0.25,1.0,1.,0.),dis); hal = m.car(m.ara(dd,0.70,1.75,1.,0.),dis,m.ara(lf,0.44,0.60)); a = m.kar(m.car(hal,0.80),a,m.kar(lf,hx("8f6f45"),hx("c3a273"))); a = m.kar(m.car(m.ara(dd,0.10,0.75,1.,0.),dis,0.75),a,m.kar(lf,hx("1c130c"),hx("4d3822"))); H = m.top_(H,m.car(can,-0.034),m.car(hal,m.cik(lf,0.5),0.016))
        # ok delikleri: küçük karanlık yarık
        ov = m.vor(m.vek(d[0],m.car(d[1],0.55),0.),3.1); oc = m.ayir(m.vor(m.vek(d[0],m.car(d[1],0.55),0.),3.1,'F1',"Color")); od = m.car(m.ara(ov,0.030,0.052,1.,0.),m.mat('GREATER_THAN',oc[0],0.45),dis); ok_ = m.car(m.ara(ov,0.05,0.12,1.,0.),m.mat('GREATER_THAN',oc[0],0.45),dis,m.ara(lf,0.46,0.6)); a = m.kar(m.car(ok_,0.5),a,hx("a98a5e")); a = m.kar(m.car(od,0.92),a,hx("0c0805")); H = m.top_(H,m.car(od,-0.010))
        # demir kuşaktan aşağı akan pas ve mürekkep karası
        akx = m.gur(m.vek(m.car(d[0],26.),m.car(d[1],0.9),0.),1.,4,0.6)
        for y in KUSAK: dy = m.cik(y,d[1]); ak = m.car(m.ara(dy,0.02,0.10),m.ara(dy,m.karf(akx,0.12,0.85),0.03,0.,1.),m.ara(akx,0.50,0.66),dis,0.55); a = m.kar(ak,a,m.kar(lf,hx("2a1a12"),hx("50321d")))
        return a,p,me,H
    return ek
def siperlik():
    """7,4 x 4,1 m kapak: 17 yontma meşe kalas, içte üç kuşak + payandalar, dışta dövme demir şeritler, menteşe halkaları"""
    rng = random.Random(41); D = demir2("37332f",ol=1.5,pas=0.62,ad="sip"); Dk = demir2("37332f",ol=1.0,pas=0.55,ad="civ"); oda = mese2("a08457",gri=0.35,ad="okg",balta=0.,halka=0.4,kes=0.); tuy = _tuy()
    m1 = giydir(lambda: mese2("6d5538",gri=0.80,halka=1.7,camur=0.35,ad="sip1",pah=0.007,eski=0.8,ton=1.7,yarik=0.02,camur_h=0.5),_siper_ek(1)); m2 = mese2("5f4a31",gri=0.45,halka=1.5,ad="sip2",pah=0.006,eski=0.5,ton=1.3)
    N = 17; w = [rng.uniform(0.36,0.52) for _ in range(N)]; t = SEN/sum(w); w = [q*t for q in w]; x = -SEN/2; TON = [0.62,0.20,0.86,0.41,0.70,0.05,0.55,0.93,0.33,0.76,0.12,0.60,0.90,0.258,0.66,0.44,0.80]
    with kok():
        kx = []
        for i,b in enumerate(w):
            ust = -0.135+rng.uniform(-0.03,0.015); alt = -SBOY+rng.uniform(-0.055,0.05); z = rng.uniform(-0.013,0.013); xm = x+b/2; L = ust-alt; kal = 0.115+rng.uniform(-0.008,0.012)
            if i == 12: alt += 0.42; L = ust-alt      # ucu kopmuş kalas
            o = kalas((b-rng.uniform(0.006,0.018),L,kal),(xm,(ust+alt)/2,z),m1,(0,rng.uniform(-0.7,0.7),rng.uniform(-0.10,0.10)),pah=0.020,ham=0.010,n=6,tohum=300+i,yuv=0.55); ton_ver(o,TON[i])
            if i == 12:                               # kopuk ucun kıymıkları
                for k in range(7): xx = xm-b/2+0.03+(b-0.06)*(k+0.5)/7; h = rng.uniform(0.06,0.34); ton_ver(kalas((0.050,h+0.06,kal*rng.uniform(0.35,0.8)),(xx+rng.uniform(-0.01,0.01),alt-h/2+0.03,z+rng.uniform(-0.02,0.02)),m1,(rng.uniform(-3,3),0,rng.uniform(-4,4)),pah=0.012,ham=0.012,n=1,tohum=340+k,incel=(0.35,0.35) if False else (1.,1.)),TON[i])
            kx.append((xm,b,z-kal/2,z+kal/2)); x += b
        ic_z = 0.062
        for k,y in enumerate(KUSAK): ton_ver(kalas((SEN-0.10-0.06*k,0.205-0.01*k,0.105),(rng.uniform(-0.03,0.03),y,ic_z+0.0525),m2,(0,0,rng.uniform(-0.35,0.35)),pah=0.018,ham=0.012,n=10,tohum=360+k,yuv=0.6),(0.5,0.15,0.75)[k])
        # payandalar: kuşak aralarında K düzeni, uçları kuşağa diş açılıp gömülü
        for s in (-1,1):
            for (xa,ya),(xb,yb),th in (((3.38,KUSAK[2]+0.08),(2.08,KUSAK[1]-0.08),1),((2.00,KUSAK[1]+0.08),(0.72,KUSAK[0]-0.08),2)):
                A,B = Vector((s*xa,ya,0)),Vector((s*xb,yb,0)); d = B-A; ton_ver(kalas((0.155,d.length+0.10,0.085),tuple((A+B)/2+Vector((0,0,ic_z+0.0445))),m2,(0,0,-math.degrees(math.atan2(d.x,d.y))),pah=0.014,ham=0.009,n=5,tohum=370+th+3*s),0.3+0.2*th)
                for q in (A.lerp(B,0.045),A.lerp(B,0.955)): torna2([(0.021,0.),(0.018,0.012),(0.,0.014)],(q.x,q.y,ic_z+0.087),m2,(90,0,0),7)
        for k,y in enumerate(KUSAK):                  # iç yüz: kuşağa çakılı kavelalar + dışa perçin karşılığı
            for i,(xm,b,_,_) in enumerate(kx):
                if i%2 == k%2: torna2([(0.021,0.),(0.018,0.010),(0.,0.012)],(xm+rng.uniform(-0.04,0.04),y+rng.uniform(-0.05,0.05),ic_z+0.105),m2,(90,0,0),6)
        for k,y in enumerate(KUSAK):                  # dış demir şeritler: kalasların boyuna uyup dalgalanır
            P = [(-SEN/2+0.02,y+0.006,kx[0][2]-0.001)]
            for xm,b,zd,_ in kx: P += [(xm,y+rng.uniform(-0.006,0.006),zd-0.001)]
            P += [(SEN/2-0.02,y-0.004,kx[-1][2]-0.001)]; serit(P,0.098,0.011,D,(0,0,-1))
            for xm,b,zd,_ in kx:
                for u in (-0.27,0.27): civi((xm+u*b+rng.uniform(-0.02,0.02),y+rng.uniform(-0.018,0.018),zd-0.0105),(-90,0,0),Dk,0.027,0.017)
        for i,(xm,b,zd,_) in enumerate(kx):           # şerit aralarında seyrek iri çiviler
            for y in (-1.45,-2.82): 
                if rng.random() < 0.55: civi((xm+rng.uniform(-0.10,0.10),y+rng.uniform(-0.15,0.15),zd),(-90,0,0),Dk,0.022,0.013)
        for x in (-3.42,-2.60,-0.87,0.87,2.60,3.42):   # menteşe: dışta mızrak uçlu şerit, milin çevresini dolanır, içte kısa kuyruk
            zd = min(q[2] for q in kx if abs(q[0]-x) < 0.45)-0.012; zi = max(q[3] for q in kx if abs(q[0]-x) < 0.45); R_ = MIL_R+0.004; Y0 = -1.55 if abs(x) < 3 else -1.15
            P = [(x,Y0,zd),(x,Y0+0.10,zd),(x,Y0+0.20,zd),(x,-0.62,zd),(x,-0.17,zd)]; E = [(0,0,-1)]*5
            for g in range(0,9): a = math.radians(200-g*27.5); P.append((x,math.sin(a)*R_*1.,math.cos(a)*R_)); E.append((0,math.sin(a),math.cos(a)))
            P += [(x,-0.17,zi+0.001),(x,-0.45,zi+0.001)]; E += [(0,0,1)]*2
            serit(P,0.115,0.013,D,E,ger=lambda i: (0.12,0.95,0.62)[i] if i < 3 else 0.80 if i < 14 else 0.7)
            for y in (Y0+0.10,-1.00,-0.42,-0.22):
                if y > Y0: civi((x,y,zd-0.012),(-90,0,0),Dk,0.028,0.018)
            civi((x,-0.33,zi+0.013),(90,0,0),Dk,0.024,0.012)
        for s in (-1,1):                              # kaldırma halkaları: alt uçta gözlü cıvata
            zd = kx[-1 if s > 0 else 0][2]; torna2([(0.050,0.),(0.047,0.010),(0.020,0.014)],(s*3.50,-3.72,zd),D,(-90,0,0),10); kit.simit(0.050,0.012,(s*3.50,-3.72,zd-0.045),D,(0,0,90),n=14,m=6)
        # onarım: kurşun/demir yama ve çapraz çakılmış taze tahta
        ton_ver(kalas((0.86,0.17,0.034),(-2.02,-3.02,min(q[2] for q in kx if abs(q[0]+2.02) < 0.5)-0.018),mese2("9a7b4e",gri=0.10,halka=0.9,ad="yama",eski=0.3),(0,0,14),pah=0.006,ham=0.005,n=3,tohum=388),0.05)
        for u in (-0.33,0.02,0.34): civi((-2.02+u,-3.02+u*0.25,min(q[2] for q in kx if abs(q[0]+2.02) < 0.5)-0.035),(-90,0,0),Dk,0.017,0.010)
        for k in range(15):                           # oklar: dış yüzde, düşman yukarıdan attı
            xx = rng.uniform(-3.5,3.5); yy = -0.5-3.3*rng.random()**0.8; zd = min([q[2] for q in kx if abs(q[0]-xx) < q[1]/2+0.02] or [-0.06]); y_ = (rng.uniform(-0.30,0.30),rng.uniform(0.15,0.62),-1.); ok((xx,yy,zd),y_,oda,tuy,rng.uniform(0.42,0.66) if k%4 else rng.uniform(0.10,0.22),don=rng.uniform(0,2),kirik=k%4 == 0)
# ------------------------------------------------------------------ iskele (sağ yarı pişer, sol yarı ayna)
DX, DZ = 4.25, -6.5
KIR_Y = 5.50                                          # başlık kirişinin ekseni
KOL_Y = KIR_Y+0.16+0.12                               # makara kolunun ekseni
MAK_ON, MAK_ARKA, MAK_R = -7.72, -6.085, 0.115        # kol uçlarındaki makaraların z'si
BOC = (DX,1.16,-6.03)                                 # bocurgat ekseni
IP_R = 0.021
def makara(p, D, m, r=MAK_R, en=0.052):
    """yivli ahşap makara, ekseni x; ortada demir göbek"""
    torna2([(0.016,-en/2),(r+0.020,-en/2),(r+0.022,-en*0.36),(r-0.004,-en*0.10),(r-0.004,en*0.10),(r+0.022,en*0.36),(r+0.020,en/2),(0.016,en/2)],p,m,(0,0,90),18,aci=35)
def iskele():
    D = demir2("37332f",ol=1.5,pas=0.62,ad="isk"); od = mese2("6a5236",gri=0.72,halka=2.0,camur=0.6,ad="isk1",pah=0.010,eski=0.9,ton=1.0,yarik=0.02,camur_h=0.6); od2 = mese2("725a3c",gri=0.60,halka=1.4,ad="isk2",pah=0.007,eski=0.6,ton=1.4); mk = mese2("4f3b26",gri=0.15,halka=0.8,ad="mak",yag=[((DX,KOL_Y,MAK_ON),0.3,0.7),((DX,KOL_Y,MAK_ARKA),0.3,0.7)]); ip = ip2("8f7a55",ada=0.13,ad="isk"); rng = random.Random(77)
    with kok():
        # taban kirişi + direk + takozlar
        ton_ver(kalas((0.40,0.26,2.10),(DX,0.075,DZ-0.72),od,(0,0.8,0),pah=0.030,ham=0.016,n=6,tohum=401),0.60)
        ton_ver(kalas((0.37,KIR_Y-0.16-0.19,0.37),(DX,(KIR_Y-0.16+0.19)/2,DZ),od,(0,0.6,0),pah=0.036,ham=0.017,n=9,tohum=402,yuv=0.6),0.30)
        kalas((0.13,0.10,0.34),(DX-0.02,0.245,DZ+0.30),od2,(-16,4,0),pah=0.012,ham=0.006,n=1,tohum=403)      # kama
        # başlık kirişi (iki yarı ortada boy eklemesiyle birleşir: x=0'da demir kelepçe)
        ton_ver(kalas((9.70,0.32,0.31),(0,KIR_Y,DZ),od,(0,0,0),pah=0.034,ham=0.016,n=18,tohum=404,yuv=0.6),0.55)
        for x in (0.30,): 
            for f in (0,1,2,3): serit([[(x,KIR_Y-0.162,DZ-0.165),(x,KIR_Y+0.165,DZ-0.165)],[(x,KIR_Y+0.163,DZ-0.165),(x,KIR_Y+0.163,DZ+0.165)],[(x,KIR_Y+0.162,DZ+0.163),(x,KIR_Y-0.165,DZ+0.163)],[(x,KIR_Y-0.163,DZ+0.165),(x,KIR_Y-0.163,DZ-0.165)]][f],0.085,0.011,D,((0,0,-1),(0,1,0),(0,0,1),(0,-1,0))[f])
            for z,rx in ((DZ+0.175,90),(DZ-0.177,-90)): [percin((x,KIR_Y+y,z),(rx,0,0),D,0.017,0.010,7) for y in (-0.09,0.09)]
        # geçme kavelaları: direk zıvanası
        for x,y in ((DX-0.07,KIR_Y-0.05),(DX+0.08,KIR_Y+0.05)):
            for z,rx in ((DZ+0.154,90),(DZ-0.154,-90)): torna2([(0.024,0.),(0.022,0.020),(0.,0.023)],(x,y,z),od2,(rx,0,0),8)
        # göğüsleme: direk ile kiriş arasında, üstü pahlı
        A,B = Vector((DX-0.10,4.64,DZ)),Vector((DX-0.92,KIR_Y-0.10,DZ)); d = B-A; ton_ver(kalas((0.20,d.length+0.16,0.155),tuple((A+B)/2),od2,(0,0,-math.degrees(math.atan2(d.x,d.y))),pah=0.018,ham=0.010,n=4,tohum=405,eg=lambda t: (0.05*math.sin(math.pi*t),0)),0.45)
        for q in (A.lerp(B,0.14),A.lerp(B,0.88)): 
            for z,rx in ((DZ+0.077,90),(DZ-0.077,-90)): torna2([(0.021,0.),(0.019,0.016),(0.,0.018)],(q.x,q.y,z),od2,(rx,0,0),7)
        # ön payanda (düşman yanı): direğin 3,5 m'sinden taban kirişinin ucuna
        A,B = Vector((DX,3.55,DZ-0.12)),Vector((DX,0.16,DZ-1.58)); d = B-A; ton_ver(kalas((0.205,d.length+0.10,0.215),tuple((A+B)/2),od,(-math.degrees(math.atan2(d.z,-d.y)),0,0),pah=0.020,ham=0.013,n=8,tohum=406),0.70)
        serit([(DX-0.10,3.42,DZ-0.20),(DX-0.104,3.42,DZ+0.188)],0.07,0.010,D,(-1,0,0)) if False else None
        # menteşe mili ve askıları
        torna2([(0.,-4.12),(MIL_R*0.98,-4.12)]+[(MIL_R*(1+0.03*math.sin(k*2.1)),-4.12+8.24*k/16) for k in range(1,16)]+[(MIL_R,4.12),(0.,4.12)],(0,4.3,DZ),mese2("5c4630",gri=0.45,halka=1.4,ad="mil",eski=0.5),(0,0,90),12,aci=60)
        for i,x in enumerate((0.0,1.74,3.02)):
            if x == 3.02: continue
            ton_ver(kalas((0.155,KIR_Y-0.16-4.3+0.20+0.05,0.135),(x,(KIR_Y-0.16+4.3-0.20)/2+0.02,DZ),od2,(0,0,rng.uniform(-0.5,0.5)),pah=0.014,ham=0.008,n=4,tohum=410+i),(0.2,0.66,0.4)[i])
            for z,e in ((DZ+0.068,1),(DZ-0.068,-1)): serit([(x,4.62,z),(x,4.12,z)],0.10,0.009,D,(0,0,e)); [percin((x,y,z+e*0.009),(90*e,0,0),D,0.015,0.009,7) for y in (4.56,4.45)]; torna2([(0.030,0.),(0.028,0.012),(0.,0.016)],(x+0.045,KIR_Y-0.215,z),od2,(90*e,0,0),7)
        # iki çapraz: kiriş ile mil arası
        for a,b,th in (((0.12,4.42),(1.62,5.26),1),((3.60,5.30),(1.86,4.42),2)):
            A,B = Vector((*a,DZ+0.01)),Vector((*b,DZ+0.01)); d = B-A; ton_ver(kalas((0.120,d.length+0.05,0.075),tuple((A+B)/2),od2,(0,0,-math.degrees(math.atan2(d.x,d.y))),pah=0.012,ham=0.008,n=4,tohum=420+th),0.2+0.3*th)
        # makara kolu: iki yanak + ara takozlar, kirişe kertilip halatla bağlı
        for s in (-1,1):
            ton_ver(kalas((0.066,0.240,2.42),(DX+s*0.074,KOL_Y,-6.86),od2,(0,s*0.25,0),pah=0.013,ham=0.007,n=7,tohum=430+s),0.5+0.3*s)
            for z in (MAK_ON,MAK_ARKA): torna2([(0.034,0.),(0.031,0.010),(0.,0.014)],(DX+s*0.107,KOL_Y+0.045,z),D,(0,0,-90*s),9)
        for z in (-7.98,-7.10,-5.74): kalas((0.084,0.20,0.13),(DX,KOL_Y-0.01,z),od2,pah=0.008,ham=0.005,n=1,tohum=int(-z*100))
        for z in (MAK_ON,MAK_ARKA): makara((DX,KOL_Y+0.045,z),D,mk)
        for k,(z,e) in enumerate(((DZ-0.10,0.02),(DZ-0.055,0.0),(DZ-0.01,-0.01),(DZ+0.035,0.012),(DZ+0.08,-0.015))):      # kol bağı: kirişle kolu sarar
            x0,x1,y0,y1 = DX-0.130,DX+0.130,KIR_Y-0.185,KOL_Y+0.142; boru2([(x0,y0+0.05,z),(x0-0.004,(y0+y1)/2,z+e),(x0,y1-0.05,z+e),(x0+0.05,y1,z),(x1-0.05,y1+0.002,z-e),(x1,y1-0.05,z),(x1+0.004,(y0+y1)/2,z-e),(x1,y0+0.05,z),(x1-0.05,y0,z),(x0+0.05,y0,z+e)],0.0185,ip,5,adim=1,kapali=True,yumusat=False)
        # sabit halat: arka makaradan ön makaraya kolun üstünden; önde makaranın çevresini döner. Hareketli uç burada başlar
        yy = KOL_Y+0.045+MAK_R+IP_R*0.9; R_ = MAK_R+IP_R*0.9; P = [(DX,BOC[1]+0.0,MAK_ARKA+R_)] ; P = [(DX,BOC[1]+0.10,MAK_ARKA+R_-0.004),(DX,2.6,MAK_ARKA+R_+0.004),(DX,4.2,MAK_ARKA+R_+0.002),(DX,KOL_Y-0.10,MAK_ARKA+R_)]
        for a in (0,30,60,90): P.append((DX,KOL_Y+0.045+math.sin(math.radians(a))*R_,MAK_ARKA+math.cos(math.radians(a))*R_))
        P += [(DX,yy-0.006,-6.9)]
        for a in (90,120,150,180): P.append((DX,KOL_Y+0.045+math.sin(math.radians(a))*R_,MAK_ON+math.cos(math.radians(a))*R_))
        boru2(P,IP_R,ip,8,yumusat=False,uc=False)
        # bocurgat yanakları: direğin iki yanına cıvatalı
        for s in (-1,1):
            o = kalas((0.085,0.30,0.80),(DX+s*0.229,BOC[1],-6.27),od,(0,0,0),pah=0.014,ham=0.008,n=3,tohum=440+s); ton_ver(o,0.5+0.3*s)
            for z,y in ((-6.40,0.08),(-6.60,-0.07)): torna2([(0.030,0.),(0.026,0.012),(0.012,0.016),(0.,0.016)],(DX+s*0.272,BOC[1]+y,z),D,(0,0,-90*s),6)
            torna2([(0.058,0.),(0.086,0.),(0.084,0.008),(0.060,0.010)],(DX+s*0.2715,BOC[1],BOC[2]),D,(0,0,-90*s),14)      # yatak pulu
        # mandal: sol yanakta, dişliye düşen dil
        boru2([(DX-0.30,BOC[1]+0.10,BOC[2]-0.21),(DX-0.31,BOC[1]+0.135,BOC[2]-0.10),(DX-0.31,BOC[1]+0.128,BOC[2]-0.012)],lambda t: 0.013-0.004*t,D,6,adim=2)
        # direk dibinde sıkıştırılmış taş ve toprak
        for k in range(9):
            a = rng.uniform(0,TAU); q = rng.uniform(0.25,0.42); r0 = rng.uniform(0.05,0.12); bm = bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1 if r0 < 0.08 else 2,radius=r0)
            for v in bm.verts: v.co *= 1+0.40*NS(v.co*9+Vector((k*3.1,1,0))); v.co.y *= 0.7
            ekle(bm,gulle2("8d8270",0.5,"dip"),(DX+math.cos(a)*q,r0*0.35,DZ+math.sin(a)*q),(0,rng.uniform(0,360),0),ad="tas")
def bocurgat():
    """dönen tambur; yerel sıfır eksende, eksen x. Halat sarımı, uçlarda kol yuvalı başlıklar, bir başta mandal dişlisi"""
    D = demir2("37332f",ol=1.3,pas=0.50,ad="boc"); od = mese2("6b5134",gri=0.40,halka=1.0,ad="boc1",eski=0.6,balta=0.6); kl = mese2("8a6c44",gri=0.25,halka=0.7,ad="kol",balta=0.5,yag=[((0,0.38,0),0.2,0.7),((0,-0.38,0),0.2,0.7)]); ip = ip2("8f7a55",ada=0.13,ad="isk")
    with kok():
        torna2([(0.,-0.44),(0.098,-0.44),(0.128,-0.425),(0.132,-0.315),(0.118,-0.285),(0.056,-0.280),(0.056,-0.185),(0.086,-0.180),(0.086,0.180),(0.056,0.185),(0.056,0.280),(0.118,0.285),(0.132,0.315),(0.128,0.425),(0.098,0.44),(0.,0.44)],(0,0,0),od,(0,0,-90),16,aci=35)
        for s in (-1,1): torna2([(0.128,-0.022),(0.1385,-0.020),(0.1385,0.020),(0.128,0.022)],(s*0.405,0,0),D,(0,0,-90),16); torna2([(0.120,-0.014),(0.1345,-0.012),(0.1345,0.012),(0.120,0.014)],(s*0.300,0,0),D,(0,0,-90),16)
        for i in range(8): x = -0.158+0.0425*i; simit_x(0.086+IP_R*0.85,IP_R,(x,0,0),ip,12,4)
        for s,a in ((-1,38),(1,-52)):
            with ic((s*0.355,0,0),(a,0,0)): boru2([(0,-0.43,0),(0.002,-0.2,0),(0,0.05,0.002),(0,0.42,0)],lambda t: 0.021+0.006*math.sin(math.pi*t),kl,8,adim=2)
        for i in range(8):                            # mandal dişleri
            with ic((-0.300,0,0),(45*i,0,0)): levha2([(-0.026,0.),(0.022,0.),(-0.018,0.030)],0.022,(0,0.130,0),D,(0,90,0),pah=0.)
def simit_x(RR, rr, p, mat, n=14, k=5):
    with ic(p,(0,0,90)): return boru2([(math.cos(TAU*i/n)*RR,0.010*i/n-0.005 if False else 0.,math.sin(TAU*i/n)*RR) for i in range(n)],rr,mat,k,kapali=True,yumusat=False)
def halat_boy():
    """birim halat: (0,0,0) -> (0,-1,0) arası 1 m; oyunda boyuna uzatılır, doku boyunca akar"""
    ip = ip2("8f7a55",ada=0.13,ad="isk")
    with kok(): boru2([(0,0,0),(0,-0.5,0),(0,-1,0)],IP_R,ip,8,yumusat=False,uc=False)
def halat_dugum():
    """halkaya vurulan düğüm; yerel sıfır halka merkezi, halat yukarı (+y) gider"""
    ip = ip2("8f7a55",ada=0.13,ad="isk")
    with kok():
        boru2([(0.012,0.30,0),(0.010,0.12,0.004),(0.030,0.045,0.012),(0.020,-0.022,0.),(-0.018,-0.030,-0.004),(-0.034,0.030,0.),(-0.012,0.11,0.018),(0.030,0.145,0.010),(0.022,0.175,-0.026),(-0.020,0.17,-0.018),(-0.030,0.14,0.024),(-0.016,0.06,0.040),(-0.010,-0.06,0.052)],lambda t: IP_R*(1-0.12*t),ip,6,adim=2)
        for y in (0.20,0.225,0.25): boru2([(math.cos(TAU*i/9)*0.030+0.006,y+0.006*math.sin(TAU*i/9),math.sin(TAU*i/9)*0.030) for i in range(9)],0.0085,ip,4,kapali=True,yumusat=False)
LISTE = {"Siperlik":siperlik,"Iskele":iskele,"Bocurgat":bocurgat,"HalatBoy":halat_boy,"HalatDugum":halat_dugum}
