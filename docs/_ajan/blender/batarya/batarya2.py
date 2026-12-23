# batarya2.py — "sepet" kümesi: toprak dolu örme sepetler (gabion), kum torbası, kazık, çalı demeti, ok. Taban y=0.
from batarya import *
from batarya import _tuy
def bukum(l, f):
    """kurulmuş parçaların noktalarını eğ: f(Vector Godot düzeni, parça çerçevesi) -> Vector. Doku koordinatı eğilmeden önceki yerde kalır"""
    E = C4 @ KOK[-1]; Ei = E.inverted()
    for o in l:
        M = Ei @ o.matrix_world; Mi = M.inverted()
        for v in o.data.vertices: v.co = Mi @ f(M @ v.co)
def orgu(n=16, rr=0.62, sira=0.044, ad=""):
    """örme söğüt duvar: n dikme; her sıra bir dikmenin önünden, ötekinin arkasından geçer (tuğla gibi şaşırtmalı şişkin boğumlar). cev: (açı, boy, r)"""
    def f(m):
        d = m.ayir(m.cev); w = m.yer; ca,sa = m.mat('COSINE',d[0]),m.mat('SINE',d[0]); cv = m.vek(ca,sa,m.car(d[1],1.6))
        y = m.top_(d[1],m.car(m.cik(m.gur(cv,1.7,3),0.5),0.10),m.car(m.cik(m.gur(cv,6.,3),0.5),0.020)); t = m.mat('DIVIDE',y,sira); no = m.mat('FLOOR',t); fr = m.mat('FRACT',t); hs = lambda k: m.mat('FRACT',m.car(m.mat('SINE',m.top_(m.car(no,k),float(len(ad)))),437.585)); r1,r2,r3 = hs(12.989),hs(78.233),hs(39.42)
        kl = m.karf(r1,0.36,0.52); u = m.mat('ABSOLUTE',m.cik(fr,m.karf(r3,0.44,0.56))); dal = m.mat('SQRT',m.enb(0.,m.cik(1.,m.mat('POWER',m.mat('DIVIDE',u,kl),2.))))
        faz = m.top_(m.car(d[0],n/2.),m.car(no,math.pi)); s = m.mat('SINE',faz); on = m.ara(s,-0.55,0.75)                       # 1: önde şişkin, 0: dikmenin arkasında
        dg = m.car(m.mat('ABSOLUTE',m.cik(m.mat('FRACT',m.top_(m.car(d[0],n/TAU),0.25,m.car(m.cik(m.gur(m.vek(ca,sa,m.car(d[1],3.)),2.,2),0.5),0.16))),0.5)),TAU*rr/n)      # dikme eksenine uzaklık (m)
        dw = m.karf(m.gur(cv,3.,2),0.019,0.028); dk = m.mat('DIVIDE',dg,dw); dkh = m.mat('SQRT',m.enb(0.,m.cik(1.,m.car(dk,dk))))
        H1 = m.top_(m.car(dal,sira*0.50),m.car(on,0.030),-0.020); H2 = m.top_(m.car(dkh,0.030),-0.014); H1 = m.top_(H1,m.car(m.mat('LESS_THAN',dal,0.03),-0.06)); onde = m.mat('GREATER_THAN',H1,H2); H = m.enb(H1,H2,-0.026)
        ug = m.vek(m.car(d[0],rr*6.),m.car(no,3.17),m.car(fr,1.4)); lf = m.gur(ug,1.,5,0.62); ince = m.gur(m.vek(m.car(d[0],rr*11.),m.car(d[1],360.),0.),1.,4,0.7)
        a = m.kar(r2,hx("66503a"),hx("8a7350")); a = m.kar(m.ara(r1,0.70,0.74),a,hx("a58a5e")); a = m.kar(m.ara(r3,0.74,0.78),a,hx("4b3d2f")); a = m.kar(m.ara(lf,0.34,0.62,0.62,0.),a,hx("3a2c20")); a = m.kar(m.ara(ince,0.42,0.70,0.40,0.),a,hx("2f2318")); a = m.kar(m.ara(m.gur(ug,2.6,4,0.6),0.55,0.72,0.,0.45),a,hx("9a8f7c"))
        dt = m.gur(m.vek(m.car(d[0],70.),m.car(d[1],4.),0.),1.,4,0.65); sd = m.kar(m.ara(dt,0.35,0.65),hx("4a3a29"),hx("8d7450")); a = m.kar(onde,sd,a)
        gri = m.car(m.ara(m.gur(w,3.4,5,0.6),0.44,0.66),0.50); a = m.kar(gri,a,m.kar(ince,hx("6b655b"),hx("a09786")))
        kuy = m.ara(H,-0.016,0.020,1.,0.); a = m.kar(m.car(kuy,0.86),a,hx("120c07")); kn = m.car(m.ara(m.mat('ABSOLUTE',m.cik(dg,m.mat('MULTIPLY',dw,1.25))),0.,0.018,1.,0.),onde,m.ara(on,0.,0.6,1.,0.25)); a = m.kar(m.car(kn,0.62),a,hx("1a120a"))
        sz = m.car(m.ara(H,-0.024,-0.012,1.,0.),m.ara(m.gur(w,7.,4),0.44,0.56)); a = m.kar(sz,a,m.kar(m.gur(w,60.,4),hx("3d2f20"),hx("6d573c")))      # aralıktan sızan toprak
        zz = m.ayir(m.dunya)[2]; g8 = m.gur(w,7.,5,0.62); cm = m.car(m.ara(m.top_(zz,m.car(m.cik(g8,0.5),-0.40)),0.01,0.19,1.,0.),0.66,m.karf(kuy,1.,0.35)); a = m.kar(cm,a,m.kar(ince,hx("6b563c"),hx("8d7555"))); tz = m.car(m.ara(m.ayir(m.dunya)[2],1.05,1.75),m.ara(g8,0.46,0.60),0.55); a = m.kar(tz,a,hx("7d6545")); a = m.kar(m.car(m.kuytu(0.12),0.45),a,hx("120c07"))
        return m.son(a,0.90,0.,m.top_(m.car(H,1.15),m.car(m.cik(ince,0.5),0.0022),m.car(m.cik(lf,0.5),0.005)),1.0,bevel=0.)
    return bir("orgu"+str(n)+str(sira)+ad,f)
def _sepet_m(k): return orgu(16 if k != 2 else 18,0.62,(0.044,0.040,0.050,0.046)[k%4],ad="b"*k)
def _toprak(): return toprak2("7d6546",ad="bt")
def _otm(m):
    a = m.kar(m.rnd,hx("7d7a40"),hx("a5945f")); d = m.ayir(m.cev)[1]; return m.son(m.kar(m.ara(d,0.,0.10,0.75,0.),a,hx("4a4426")),0.88,0.,bevel=0.)
def ot_obegi(p, n, boy, rng, yay=0.05):
    """kuru ot öbeği: sivri yapraklar, iki yüzlü"""
    mt = bir("ot_bt",_otm); bm = bmesh.new(); yb = {}
    for _ in range(n):
        a = rng.uniform(0,TAU); q = yay*rng.random()**0.6; b = Vector((math.cos(a)*q,-0.015,math.sin(a)*q)); L = boy*rng.uniform(0.55,1.1); e = Vector((math.cos(a),0,math.sin(a)))*rng.uniform(0.15,0.75)*L; g = Vector((-math.sin(a+0.6),0,math.cos(a+0.6)))*rng.uniform(0.0035,0.0065)
        c = [b-g,b+g,b+e*0.35+Vector((0,L*0.62,0))+g*0.8,b+e*0.35+Vector((0,L*0.62,0))-g*0.8]; u = b+e+Vector((0,L*rng.uniform(0.75,0.95),0))
        for s in (1,-1):
            v = [bm.verts.new(x) for x in c]; w = bm.verts.new(u); v2 = v if s > 0 else v[::-1]; bm.faces.new(v2); bm.faces.new((v[3],v[2],w) if s > 0 else (v[2],v[3],w))
    ekle(bm,mt,p,duz=True,eksen=1,ad="ot",cev=lambda f,l: (0.,max(0.,l.vert.co.y),0.))
def topak(p, r0, rng, mt, k=0.35, yas=0.7, sub=1):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=r0); f = Vector((rng.uniform(-9,9),)*3)
    for v in bm.verts: v.co *= 1+k*NS(v.co*(1.1/r0)+f); v.co.y *= yas
    return ekle(bm,mt,p,(rng.uniform(0,40),rng.uniform(0,360),0),ad="topak")
def sepet(tohum=1, h=1.70, rr=0.62, karin=0.03, N=24, bos=0.05, yarik=None, ot=2, tepe=0.12, dik=1.0, uzak=False):
    """toprak dolu örme sepet. karin: ortada şişkinlik; bos: dikme uçlarının ağızdan çıkması; yarik: (açı, yarı açı, y0, y1) örgünün patladığı yer"""
    rng = random.Random(tohum); s = _sepet_m(tohum); D = kabuk2("5d4a33",soy=0.55,ad="dik"); n = 16; f0 = tohum*3.3; K = rr
    sis = lambda t,y,q: q*(1+0.030*math.sin(2*t+f0+y)+0.022*NS(Vector((math.cos(t)*1.4,y*1.6,math.sin(t)*1.4+f0))))+(0.014 if y > 0.02 else 0.)*(1 if int(round((t-math.pi/2)/(TAU/N)))%2 == 0 else -1)
    Y = [0.,0.07*h,0.21*h,0.375*h,0.55*h,0.73*h,0.88*h,h-0.03] if not uzak else [0.,0.33*h,0.7*h,h]; pr = [(rr*(0.95+karin*2.2*math.sin(math.pi*min(1.,(y/h)*0.92+0.06))**1.3+0.03*(1-y/h)),y) for y in Y]
    pr += [(rr*0.92,h-0.01),(rr*0.90,h-0.16)] if not uzak else [(rr*0.90,h-0.10)]
    o = torna2(pr,(0,0,0),s,n=N if not uzak else 14,aci=70,dv=sis if not uzak else None)
    if yarik:                                        # patlak: o dilimde örgü yok, kenarları dışa kıvrık
        a0,ya,y0,y1 = yarik; bm = bmesh.new(); bm.from_mesh(o.data); sil = []
        for f in bm.faces:
            c = f.calc_center_median(); a = (math.atan2(c.z,c.x)-a0+math.pi)%TAU-math.pi; ken = ya*(0.75+0.5*NS(Vector((c.y*5.,tohum,0))))
            if abs(a) < ken and y0 < c.y < y1: sil.append(f)
        bmesh.ops.delete(bm,geom=sil,context='FACES'); bm.to_mesh(o.data); bm.free()
        for v in o.data.vertices:
            a = (math.atan2(v.co.z,v.co.x)-a0+math.pi)%TAU-math.pi; g = max(0.,1-abs(abs(a)-ya)/0.5)*max(0.,min(1.,(v.co.y-y0+0.2)/0.4)); v.co.x *= 1+0.16*g; v.co.z *= 1+0.16*g
    if not uzak:
        for i in range(n):                           # dikmelerin sivri uçları
            t = math.pi/2+TAU*i/n; q = sis(t,h,rr*0.945); b = rng.uniform(0.03,0.20)*(1 if rng.random() < 0.8 else 0.1)+bos; e = rng.uniform(-0.04,0.06); boru2([(math.cos(t)*q,h-0.10,math.sin(t)*q),(math.cos(t+0.02)*(q+e),h+b,math.sin(t+0.02)*(q+e))],lambda u: 0.019*(1-0.45*u),D,5,uc=True)
        for k in range(2):                           # ağızda burma bağ: iki dal birbirine dolanır
            Kn = 20; boru2([(math.cos(TAU*i/Kn)*(sis(math.pi/2,h,rr*0.955)+0.018*math.cos(math.pi*i+math.pi*k)),h-0.022+0.020*math.sin(math.pi*i/1.+math.pi*k+0.6),math.sin(TAU*i/Kn)*(rr*0.955+0.018*math.cos(math.pi*i+math.pi*k))) for i in range(Kn)],0.0175,D,3,kapali=True,yumusat=False)
        for i in range(6):                           # örgüden taşan uçlar
            t = rng.uniform(0,TAU); y = rng.uniform(0.20,h-0.20); q = rr*(0.95+karin*2.2*math.sin(math.pi*min(1.,(y/h)*0.92+0.06))**1.3+0.03*(1-y/h))-0.012; L = rng.uniform(0.10,0.24); boru2([(math.cos(t)*q,y,math.sin(t)*q),(math.cos(t+L*0.9)*(q+0.05),y+rng.uniform(-0.01,0.05),math.sin(t+L*0.9)*(q+0.05)),(math.cos(t+L*1.8)*(q+0.12),y+rng.uniform(-0.07,0.05),math.sin(t+L*1.8)*(q+0.12))],lambda u: 0.0125*(1-0.55*u),D,4,adim=2,uc=False)
    bm = bmesh.new(); hal = [[bm.verts.new((0.04,h+tepe,0.03))]]; Kn = 16 if not uzak else 9; R_ = rr*0.93      # toprak tümseği: ağızdan taşar
    for j,(q,y) in enumerate(((0.28,0.90),(0.52,0.66),(0.74,0.38),(0.92,0.06),(1.005,-0.10)) if not uzak else ((0.55,0.6),(0.99,0.0))):
        hal.append([bm.verts.new((math.cos(TAU*i/Kn)*q*R_,h+tepe*y-0.015+(0.11*NS(Vector((math.cos(TAU*i/Kn)*q*2.6,tohum*1.7,math.sin(TAU*i/Kn)*q*2.6)))+0.05*NS(Vector((math.cos(TAU*i/Kn)*q*8,tohum*2.7,math.sin(TAU*i/Kn)*q*8))))*(1-j*0.16),math.sin(TAU*i/Kn)*q*R_)) for i in range(Kn)])
    for i in range(Kn): bm.faces.new((hal[0][0],hal[1][(i+1)%Kn],hal[1][i]))
    for a,b in zip(hal[1:],hal[2:]):
        for i in range(Kn): bm.faces.new((a[i],a[(i+1)%Kn],b[(i+1)%Kn],b[i]))
    bm.normal_update(); [f.normal_flip() for f in bm.faces if f.normal.y < 0]; ekle(bm,_toprak(),eksen=0,ad="toprak")
    if not uzak:
        for _ in range(5):
            t = rng.uniform(0,TAU); q = rng.uniform(0.10,0.46); topak((math.cos(t)*q,h+tepe*(1-q*1.5)+0.01,math.sin(t)*q),rng.uniform(0.028,0.060),rng,gulle2("8b8171",0.6,"cak") if rng.random() < 0.6 else _toprak())
        for _ in range(ot): t = rng.uniform(0,TAU); q = rng.uniform(0.22,0.50); ot_obegi((math.cos(t)*q,h+tepe*(1-q*1.7)-0.01,math.sin(t)*q),rng.randint(7,10),rng.uniform(0.16,0.30),rng)
def _parca(f):
    def g():
        with kok(): f()
    return g
def _son(k): return GRUP[kit._aktif[0]][k:]
def _say(): return len(GRUP.get(kit._aktif[0],[]))
def sepet_a():
    """sağlam, dik; ağzından toprak taşar, iki ok saplı"""
    sepet(1,1.72,0.62,0.025,ot=2,tepe=0.13); od = mese2("a08457",gri=0.35,ad="okg",balta=0.,halka=0.4,kes=0.); t = _tuy(); ok((0.08,1.12,-0.66),(0.18,0.42,-1),od,t,0.56); ok((-0.34,0.62,-0.555),(-0.30,0.30,-1),od,t,0.50,don=1.)
def sepet_b():
    """karnı şişmiş, yana yatmış"""
    k = _say(); sepet(2,1.60,0.61,0.085,ot=1,tepe=0.10,bos=0.02); bukum(_son(k),lambda v: Vector((v.x+0.055*v.y*v.y,v.y*(1-0.05*max(0.,v.x)),v.z-0.02*v.y*v.y)))
def sepet_c():
    """gülle yemiş: önü patlak, örgüsü saçılmış, toprağı dökülmüş"""
    rng = random.Random(33); k = _say(); A0 = -math.pi/2+0.25; sepet(3,1.58,0.62,0.05,yarik=(A0,0.62,0.30,1.60),ot=0,tepe=0.02,bos=0.0); bukum(_son(k),lambda v: Vector((v.x,v.y-(0.34 if v.y > 0.8 else 0.34*max(0.,v.y-0.35)/0.45)*max(0.,(v.x*math.cos(A0)+v.z*math.sin(A0))/0.62)**1.0,v.z)))
    torna2([(0.50,0.),(0.545,0.4),(0.53,0.9),(0.48,1.20),(0.30,1.34)],(0,0,0),_toprak(),n=20,aci=80,dv=lambda t,y,q: q*(1+0.10*NS(Vector((math.cos(t)*3,y*4,math.sin(t)*3)))))      # içteki sıkışmış toprak
    bm = bmesh.new(); g = []; S,A = 9,11             # dökülen toprak: yarıktan yere yelpaze
    for i in range(S+1):
        u = i/S; h = 1.22*(1-u)**1.45; d = 0.40+u*0.90; w = 0.60+0.16*u; sat = []
        for j in range(A):
            a = A0+(j/(A-1)-0.5)*2*w*(1.15-0.25*u); ken = abs(j/(A-1)-0.5)*2; q = d+0.10*NS(Vector((a*3,u*4,3.))); y = h*(1-0.55*ken**2)+0.07*NS(Vector((math.cos(a)*q*4,math.sin(a)*q*4,1.)))*min(1.,h*3+0.3)-(0.05 if i == S else 0.)-0.06*ken**3; sat.append(bm.verts.new((math.cos(a)*q,max(-0.05,y),math.sin(a)*q)))
        g.append(sat)
    for a,b in zip(g,g[1:]):
        for j in range(A-1): bm.faces.new((a[j],a[j+1],b[j+1],b[j]))
    bm.normal_update(); [f.normal_flip() for f in bm.faces if f.normal.y < 0]; ekle(bm,_toprak(),eksen=0,ad="dokuntu"); D = kabuk2("5d4a33",soy=0.55,ad="dik")
    for _ in range(11): a = A0+rng.uniform(-0.75,0.75); q = rng.uniform(0.62,1.15); topak((math.cos(a)*q,0.02+max(0.,1.05-q)*0.55,math.sin(a)*q),rng.uniform(0.03,0.085),rng,gulle2("8b8171",0.6,"cak") if rng.random() < 0.5 else _toprak())
    for s in (-1,1):                                  # yarığın iki kenarında kırık, dışa açılmış dallar
        for i in range(8): y = 0.42+i*0.13+rng.uniform(-0.04,0.04); a = A0+s*(0.60+rng.uniform(-0.05,0.05)); q = 0.64; L = rng.uniform(0.14,0.34); e = Vector((math.cos(a-s*1.1),rng.uniform(-0.55,0.25),math.sin(a-s*1.1))); b = Vector((math.cos(a)*q,y,math.sin(a)*q)); c = b+e*L*0.5; d = b+e*L+Vector((math.cos(a),rng.uniform(-0.6,0.1),math.sin(a)))*L*0.45; boru2([tuple(b-e*0.05),tuple(c),tuple(d)],lambda u: 0.0145*(1-0.35*u),D,4,adim=2)
def sepet_d():
    """alçak, geniş; ağzı ezik"""
    k = _say(); sepet(4,1.18,0.68,0.06,ot=3,tepe=0.15,bos=0.0); bukum(_son(k),lambda v: Vector((v.x,v.y-0.16*max(0.,v.y-0.55)/0.6*max(0.,(0.8*v.x+0.6*v.z)/0.62),v.z)))
def sepet_u(tohum):
    def f(): sepet(5+tohum,1.65,0.62,0.05,uzak=True,tepe=0.16)
    return f
def sepet_orta(tohum):
    """çevre sırası: aynı örgü, daha az nokta"""
    def f():
        rng = random.Random(50+tohum); h,rr = (1.62,0.62) if tohum == 0 else (1.45,0.64); s = _sepet_m(tohum); D = kabuk2("5d4a33",soy=0.55,ad="dik"); kr = (0.03,0.07)[tohum]; N = 16
        pr = [(rr*(0.95+kr*2.2*math.sin(math.pi*min(1.,q*0.92+0.06))**1.3+0.03*(1-q)),h*q) for q in (0.,0.25,0.55,0.82,1.0)]+[(rr*0.90,h-0.10)]; torna2(pr,(0,0,0),s,n=N,aci=75,dv=lambda t,y,q: q*(1+0.035*math.sin(2*t+tohum*2+y)))
        for i in range(8): t = TAU*i/8+rng.uniform(-0.12,0.12); q = rr*0.945; b = rng.uniform(0.06,0.24); boru2([(math.cos(t)*q,h-0.08,math.sin(t)*q),(math.cos(t+0.03)*(q+rng.uniform(-0.03,0.07)),h+b,math.sin(t+0.03)*q)],lambda u: 0.021*(1-0.5*u),D,3,uc=False)
        boru2([(math.cos(TAU*i/14)*rr*0.965,h-0.012+0.016*math.sin(i*2.6),math.sin(TAU*i/14)*rr*0.965) for i in range(14)],0.026,D,3,kapali=True,yumusat=False)
        bm = bmesh.new(); Kn = 11; hal = [[bm.verts.new((0.05,h+0.16,0.02))]]
        for j,(q,y) in enumerate(((0.45,0.11),(0.80,0.045),(1.0,-0.03))): hal.append([bm.verts.new((math.cos(TAU*i/Kn)*q*rr*0.92,h+y+0.10*NS(Vector((math.cos(TAU*i/Kn)*q*2.6,tohum*1.7+4,math.sin(TAU*i/Kn)*q*2.6)))*(1-j*0.25),math.sin(TAU*i/Kn)*q*rr*0.92)) for i in range(Kn)])
        for i in range(Kn): bm.faces.new((hal[0][0],hal[1][(i+1)%Kn],hal[1][i]))
        for a,b in zip(hal[1:],hal[2:]):
            for i in range(Kn): bm.faces.new((a[i],a[(i+1)%Kn],b[(i+1)%Kn],b[i]))
        bm.normal_update(); [f.normal_flip() for f in bm.faces if f.normal.y < 0]; ekle(bm,_toprak(),eksen=0,ad="toprak"); ot_obegi((0.18,h+0.08,-0.12),7,0.26,rng)
    return f
def torba(tohum):
    """kum torbası 0,62 x 0,38 x 0,17: dikişli iki yüz, köşelerde kulak, altı yassı; boyu x"""
    def f():
        b = bez2("8a7755",is_=0.35,ad="kum%d"%tohum); L,W,T_ = 0.31,0.19,0.085; ff = Vector((tohum*2.7,tohum*1.1,0)); Nx,Nz = 7,5; bm = bmesh.new(); K = {}
        def nok(i,j,s):
            ken = i in (0,Nx) or j in (0,Nz); k = (i,j,0 if ken else s)
            if k in K: return K[k]
            u,w = 2*i/Nx-1,2*j/Nz-1; u = math.copysign(abs(u)**0.8,u); w = math.copysign(abs(w)**0.85,w); kul = (abs(u)**6)*(abs(w)**6); X = u*L*(1-0.07*(1-w*w)*0-0.06*abs(w)**3*(1-kul)+0.05*kul); Z = w*W*(1-0.10*abs(u)**3+0.16*kul)
            tt = max(0.,(1-abs(u)**3.4)*(1-abs(w)**3.0))**0.55; kir = 0.014*NS(Vector((u*2.2,w*2.0,s*3.))+ff)+0.010*math.sin(9*u+4*w+tohum*2+3*NS(Vector((u,w,tohum))))*(1-tt)
            y = 0.050+(s*T_*tt*(1.12+0.35*NS(Vector((u*1.3,w*1.3,5.))+ff)) if s > 0 else -0.050*tt**0.5)+kir*(1. if s > 0 else 0.2)-0.012*kul; K[k] = bm.verts.new((X,max(0.,y),Z)); return K[k]
        for s_ in (1,-1):
            for i in range(Nx):
                for j in range(Nz): v = [nok(i,j,s_),nok(i,j+1,s_),nok(i+1,j+1,s_),nok(i+1,j,s_)]; bm.faces.new(v if s_ > 0 else v[::-1])
        ekle(bm,b,eksen=0,ad="torba",cev=lambda f,l: (l.vert.co.x+0.4,l.vert.co.z*1.0+l.vert.co.y+0.2,1.))
    return f
def kazik(tohum):
    """sivri uçlu kabuklu kazık, 1,55 m; dibi yere gömülü"""
    def f():
        rng = random.Random(tohum); D = kabuk2("56452f",soy=0.5,ad="kz%d"%tohum); od = mese2("9a7d52",gri=0.35,halka=0.6,ad="kzu"); L = 1.55
        boru2([(0,-0.30,0),(0.012,0.4,0.006),(-0.008,0.9,-0.006),(0.004,L-0.26,0.)],lambda t: 0.055-0.008*t,D,8,adim=2,uc=False); torna2([(0.0475,-0.02),(0.044,0.02),(0.010,0.25),(0.,0.262)],(0.004,L-0.26,0),od,n=6,aci=20)
        boru2([(0.03,0.72,0.02),(0.085,0.80,0.05)],lambda t: 0.018*(1-0.2*t),D,5)
    return f
def cali():
    """çalı demeti (fasin): 1,9 m, iki yerinden halatla bağlı; ekseni x, yere yatık"""
    rng = random.Random(17); D = kabuk2("54442f",soy=0.35,ad="cl"); ip = ip2(ada=0.05,ad="bt"); L = 1.9
    torna2([(0.,-L*0.46),(0.115,-L*0.45),(0.125,0.),(0.115,L*0.45),(0.,L*0.46)],(0,0.155,0),toprak2("2c2218",ad="cl"),(0,0,90),8)
    for i in range(15): a = TAU*i/15+rng.uniform(-0.1,0.1); q = 0.128+0.012*(i%2); y0,z0 = 0.155+math.sin(a)*q,math.cos(a)*q; u,v = rng.uniform(-0.12,0.10),rng.uniform(-0.10,0.12); b = lambda k: k*rng.uniform(-1,1); boru2([(-L/2+u,y0+math.sin(a)*0.03+b(0.02),z0+math.cos(a)*0.03+b(0.02)),(-0.45,y0,z0),(0.45,y0,z0),(L/2+v,y0+math.sin(a)*0.04+b(0.02),z0+math.cos(a)*0.04+b(0.02))],lambda t: 0.028-0.010*t if i%2 else 0.018+0.010*t,D,5,adim=1)
    for x in (-0.45,0.45):
        for e in (0,0.024):
            with ic((x+e,0.155,0),(0,0,90)): boru2([(math.cos(TAU*k/10)*0.163,0,math.sin(TAU*k/10)*0.163) for k in range(10)],0.011,ip,4,kapali=True,yumusat=False)
def etek(tohum):
    """sepet dibine yığılmış toprak: örgüden dökülmüş, ayakla basılmış alçak halka; içi boş (sepet içinden geçer), kenarı yere iner"""
    def f():
        rng = random.Random(90+tohum); bm = bmesh.new(); N = 18; hal = []; ff = Vector((tohum*3.7,0,tohum*1.9))
        for j,(q,y) in enumerate(((0.52,0.17),(0.665,0.150),(0.76,0.075),(0.90,0.022),(1.06,-0.035))):
            sat = []
            for i in range(N):
                a = TAU*i/N; g = NS(Vector((math.cos(a)*1.3,0.4*j,math.sin(a)*1.3))+ff); g2 = NS(Vector((math.cos(a)*q*5,2.,math.sin(a)*q*5))+ff); k_ = 0.75+0.9*max(-0.5,g); r = 0.62+(q-0.62)*(k_ if j > 1 else 1.); sat.append(bm.verts.new((math.cos(a)*r,y*(k_ if j < 4 else 1.)+(0.020*g2 if j < 4 else 0.),math.sin(a)*r)))
            hal.append(sat)
        for a,b in zip(hal,hal[1:]):
            for i in range(N): bm.faces.new((a[i],a[(i+1)%N],b[(i+1)%N],b[i]))
        bm.normal_update(); [f_.normal_flip() for f_ in bm.faces if f_.normal.y < 0]; ekle(bm,_toprak(),eksen=0,ad="toprak")
        for _ in range(6): a = rng.uniform(0,TAU); q = rng.uniform(0.72,1.02); topak((math.cos(a)*q,0.015+max(0.,0.86-q)*0.4,math.sin(a)*q),rng.uniform(0.024,0.062),rng,gulle2("8b8171",0.6,"cak") if rng.random() < 0.55 else _toprak())
    return f
def kalas_uzun():
    """üst sıranın oturduğu yontma kalas: 2,7 x 0,27 x 0,075; ekseni x, altı y=0; iki ucu yarık"""
    m = mese2("6d5538",gri=0.72,halka=1.5,ad="skal",pah=0.008,eski=0.8,ton=1.6,yarik=0.02); kalas((2.7,0.075,0.27),(0,0.0375,0),m,pah=0.012,ham=0.010,n=9,tohum=77)
def ok_tek():
    """saplanmış ok: +y dışarı, saplandığı nokta sıfırda"""
    od = mese2("a08457",gri=0.35,ad="okg",balta=0.,halka=0.4,kes=0.); ok((0,0,0),(0.02,1,0.03),od,_tuy(),0.60)
LISTE = {"SepetA":_parca(sepet_a),"SepetB":_parca(sepet_b),"SepetC":_parca(sepet_c),"SepetD":_parca(sepet_d),"SepetOrta":_parca(sepet_orta(0)),"SepetOrta2":_parca(sepet_orta(1)),"SepetUzak":_parca(sepet_u(0)),"SepetUzak2":_parca(sepet_u(1)),"TorbaA":_parca(torba(1)),"TorbaB":_parca(torba(2)),"KazikA":_parca(kazik(1)),"KazikB":_parca(kazik(2)),"Cali":_parca(cali),"Ok":_parca(ok_tek),"EtekA":_parca(etek(1)),"EtekB":_parca(etek(2)),"Kalas":_parca(kalas_uzun)}
