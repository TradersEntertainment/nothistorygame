# ordugah5.py — F1: meydanın küçük eşyası. Kökler yerde (y 0); çarpışma kutuları camp_day.gd'deki yerlerinde kalır.
from ordugah3 import *
from ordugah3 import _ates_yatagi, _ip_dugum
from ordugah4 import bez_serili
from batarya2 import _parca

def kagit2(ad="k", yazi=True, h="d9c9a0"):
    """aharlı kâğıt: sarı-krem, kenarı koyu; satır satır el yazısı (Arap harfi değil, yazı izi), altın cetvel. cev=(en,boy,1) metre"""
    def f(m):
        c = hx(h); d = m.ayir(m.cev); w = m.vek(d[0],d[1],0.); g = m.gur(w,14.,5,0.6); g2 = m.gur(w,120.,4,0.7); a = m.kar(m.ara(g,0.3,0.7),k_(c,0.86),k_(c,1.08)); a = m.kar(m.ara(g2,0.5,0.8,0.,0.25),a,k_(c,0.7)); yz = 0.
        if yazi:
            sat = m.cik(m.mat('FRACT',m.car(d[1],1/0.021)),0.5); dal = m.gur(m.vek(m.car(d[0],150.),m.car(m.mat('FLOOR',m.car(d[1],1/0.021)),3.7),1.),1.,3,0.6); kal = m.ara(m.mat('ABSOLUTE',m.cik(sat,m.car(m.cik(dal,0.5),0.9))),0.07,0.12,1.,0.); bos = m.ara(m.gur(m.vek(m.car(d[0],62.),m.car(m.mat('FLOOR',m.car(d[1],1/0.021)),5.1),7.),1.,2),0.43,0.46); ic_ = m.car(m.ara(m.mat('ABSOLUTE',d[0]),0.095,0.098,1.,0.),m.ara(m.mat('ABSOLUTE',d[1]),0.135,0.138,1.,0.)); yz = m.car(kal,bos,ic_); a = m.kar(m.car(yz,0.88),a,hx("231a14"))
        return m.son(a,0.86,0.,m.car(m.cik(g2,0.5),0.0004),1.0,bevel=0.)
    return bir("kagit2"+ad+str(yazi)+h,f)
def kilim2(h="6d2420", h2="1f3350", h3="c9ab6a", ad=""):
    """dokuma kilim: kızıl zemin, çivit göbek dizisi, sarı/ak kenar suyu; basamaklı baklavalar. cev = (boy, en, 1), en yarısı 0,5'e oranlı"""
    def f(m):
        c,c2,c3 = hx(h),hx(h2),hx(h3); d = m.ayir(m.cev); w = m.vek(d[0],d[1],0.); P = 0.012; bx = m.car(m.mat('FLOOR',m.car(d[0],1/P)),P); by = m.car(m.mat('FLOOR',m.car(d[1],1/P)),P); g = m.gur(w,6.,5,0.62); g2 = m.gur(w,90.,4,0.7); s1 = m.car(m.mat('SINE',m.car(d[0],900.)),m.mat('SINE',m.car(d[1],520.))); ey = m.mat('ABSOLUTE',by)
        u = m.mat('ABSOLUTE',m.car(m.cik(m.mat('FRACT',m.car(bx,1/0.36)),0.5),0.36)); bk = m.top_(u,m.car(ey,1.15)); a = m.kar(m.ara(bk,0.1375,0.1385,1.,0.),c,c2); a = m.kar(m.car(m.ara(bk,0.1375,0.1385,1.,0.),m.ara(bk,0.1135,0.1145)),a,c3); a = m.kar(m.ara(bk,0.0735,0.0745,1.,0.),a,c); a = m.kar(m.ara(bk,0.0375,0.0385,1.,0.),a,c3)
        kn = m.ara(ey,0.2035,0.2045); u2 = m.mat('ABSOLUTE',m.car(m.cik(m.mat('FRACT',m.car(bx,1/0.12)),0.5),0.12)); z2 = m.top_(u2,m.mat('ABSOLUTE',m.cik(ey,0.245))); a = m.kar(kn,a,c2); a = m.kar(m.car(kn,m.ara(z2,0.0355,0.0365,1.,0.)),a,c3); a = m.kar(m.car(kn,m.ara(z2,0.0175,0.0185,1.,0.)),a,c); ck = m.enb(m.ara(m.mat('ABSOLUTE',m.cik(ey,0.209)),0.0060,0.0065,1.,0.),m.ara(m.mat('ABSOLUTE',m.cik(ey,0.293)),0.0060,0.0065,1.,0.)); a = m.kar(ck,a,hx("d8c8a0"))
        a = m.kar(m.ara(g,0.34,0.70,0.40,0.),a,hx("3b2a1e")); a = m.kar(m.ara(g2,0.40,0.66,0.40,0.),a,hx("2a1a14")); a = m.kar(m.car(m.ara(m.gur(w,3.1,6,0.66),0.52,0.70),0.45),a,hx("8a7252")); a = m.kar(m.car(m.kuytu(0.05),0.6),a,hx("150c08"))
        return m.son(a,0.96,0.,m.top_(m.car(s1,0.0006),m.car(m.cik(g2,0.5),0.0014)),1.0,bevel=0.)
    return bir("kilim2"+h+h2+ad,f)
def ortu(L, W, mt, p=(0,0,0), a=0., kal=0.006, dal=0.010, tohum=0., sark=None, nx=30, nz=16, olc=1.0):
    """serili kumaş; sark=(ön, arka, yan) metre: masadan aşağı sarkan pay"""
    bm = bmesh.new(); g = []; T_ = {}; so,sa_,sy = sark or (0,0,0); X = [-L/2-sy+(L+2*sy)*i/nx for i in range(nx+1)]; Z = [-W/2-sa_+(W+so+sa_)*j/nz for j in range(nz+1)]
    for x in X:
        st = []
        for z in Z:
            ex,ez = max(0.,abs(x)-L/2),max(0.,z-W/2,-W/2-z); q = NS(Vector((x*5+tohum,z*5,1.))); y = dal*max(0.,q)+kal; px,pz = x,z
            if ex > 0: px = math.copysign(L/2+0.010+0.030*min(1.,ex/0.2)*(1+0.6*math.sin(z*17+tohum)),x); y -= ex
            if ez > 0: pz = math.copysign(W/2+0.010+0.030*min(1.,ez/0.2)*(1+0.7*math.sin(x*15+tohum)),z); y -= ez
            if ex > 0 and ez > 0: y = kal-max(ex,ez)*1.0; px += math.copysign(ez*0.15,x); pz += math.copysign(ex*0.15,z)
            v = bm.verts.new((px,y,pz)); T_[v] = (x*olc,z*olc,1.); st.append(v)
        g.append(st)
    for i in range(nx):
        for j in range(nz): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
    bm.normal_update()
    if sum(f.normal.y for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    with ic(p,(0,a,0)): return ekle(bm,mt,eksen=0,ad="ortu",cev=lambda f_,l: T_[l.vert])
def _yaprak_kagit(p, a, en=0.22, boy=0.30, ad="k", yazi=True, kvr=0.012):
    mt = kagit2(ad,yazi); bm = bmesh.new(); g = []; T_ = {}
    for i in range(7):
        st = []
        for j in range(8): x,z = en*(i/6-0.5),boy*(j/7-0.5); v = bm.verts.new((x,0.0015+kvr*(max(0.,j/7-0.72)**2*9+max(0.,abs(i/6-0.5)-0.35)**2*20),z)); T_[v] = (x,z,1.); st.append(v)
        g.append(st)
    for i in range(6):
        for j in range(7): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
    bm.normal_update(); [bmesh.ops.reverse_faces(bm,faces=bm.faces) for _ in (0,) if sum(f.normal.y for f in bm.faces) < 0]
    with ic(p,(0,a,0)): ekle(bm,mt,eksen=0,ad="kagit",cev=lambda f_,l: T_[l.vert])
def tomar(p, L, r_, a, mt=None, dik=0., bag=True):
    """dürülü kâğıt: ucunda sarım görünür, ortası kaytanla bağlı"""
    m = mt or kagit2("t",False,"cbb88a"); kz = ip2("7a2420",ada=0.03,ad="kyt")
    with ic(p,(0,a,dik)):
        torna2([(r_*0.30,-L/2+0.004),(r_*0.42,-L/2),(r_*0.60,-L/2+0.005),(r_*0.80,-L/2),(r_,-L/2+0.002),(r_,L/2-0.002),(r_*0.80,L/2),(r_*0.60,L/2-0.005),(r_*0.42,L/2),(r_*0.30,L/2-0.004)],(0,r_,0),m,(0,0,90),n=16,aci=50,dv=lambda t,y,q: q*(1+0.05*math.sin(t+1)))
        if bag: boru2([(0.004,r_+math.cos(TAU*i/12)*(r_+0.002),math.sin(TAU*i/12)*(r_+0.002)) for i in range(12)],0.0022,kz,4,kapali=True,yumusat=False)
def hokka(p, D=None, s=1.0):
    D = D or bakir2("a08040")
    with ic(p): torna2([(0.,0.),(0.034*s,0.),(0.038*s,0.010*s),(0.036*s,0.042*s),(0.028*s,0.050*s),(0.018*s,0.052*s),(0.018*s,0.060*s),(0.022*s,0.062*s),(0.014*s,0.060*s),(0.013*s,0.046*s)],(0,0,0),D,n=20,aci=50); torna2([(0.0135*s,0.050*s),(0.,0.050*s)],(0,0,0),kara("050505"),n=12,bak="ust")

# ------------------------------------------------------------------ tabela, direk
def tabela():
    """yol tabelası: tek direk (r 0,06) tahtanın ALTINDA biter; iki kol tahtayı taşır, yazı açık kalır. Tahta 1,80 x 0,46, ortası y 2,00, yüzü z ±0,030"""
    k = kabuk2("54422f",soy=0.85,ad="tbl",yum=0.5); od = mese2("a98756",gri=0.22,halka=1.0,ad="tbl2",balta=0.5,eski=0.6,ton=1.1); D = demir2("33302d",pas=0.55,ad="tbl"); ip = ip2(ada=0.05,ad="tbl"); rng = random.Random(41); tas = gulle2("877a66",1.0,"tb")
    boru2([(0,-0.3,0),(0.012,0.9,0.006),(0,1.70,0)],lambda t: 0.066-0.012*t,k,10,adim=3); boru2([(-0.80,1.715,0.004),(0.02,1.700,-0.004),(0.80,1.722,0.)],0.036,k,8,adim=3); _ip_dugum((0,1.70,0),0.062,ip,"y",3,0.014)
    for s in (-1,1): boru2([(s*0.03,1.34,0),(s*0.42,1.685,0)],0.026,k,7); boru2([(s*0.70,1.67,0),(s*0.705,2.05,0),(s*0.70,2.34,0)],0.028,k,7,adim=1); boru2([(s*0.70,2.34,0),(s*0.70,2.36,0)],0.022,k,6); [_ip_dugum((s*0.70,y,0),0.036,ip,"y",2,0.011) for y in (1.725,)]
    for i,(y,h) in enumerate(((1.855,0.150),(2.005,0.146),(2.152,0.148))): kalas((1.82-0.03*(i%2),h-0.004,0.058),(0.012*(i-1),y,0.),od,(0,0,0.25*(i-1)),pah=0.007,ham=0.0025,n=8,tohum=130+i)
    for s in (-1,1):
        levha2([(-0.022,-0.235),(0.022,-0.235),(0.022,0.235),(-0.022,0.235)],0.066,(s*0.80,2.003,0),D,pah=0.003)
        for y in (1.85,2.0,2.15): [percin((s*0.80,y,q*0.034),(90*q,0,0),D,0.010,0.007,6) for q in (-1,1)]
    for i in range(7): a = TAU*i/7+rng.uniform(-0.3,0.3); topak_(math.cos(a)*0.15,0.03,math.sin(a)*0.15,rng.uniform(0.05,0.085),rng.uniform(0.04,0.065),rng.uniform(0.05,0.08),rng,tas)
def bayrak_direk():
    """meydanın bayrak direği: 7 m, dibi taş örgülü, ipi ve makarası, tepesinde yaldızlı topuz"""
    k = kabuk2("6a5236",soy=1.0,ad="byr",yum=0.7); ip = ip2(ada=0.05,ad="byr"); D = demir2("33302d",pas=0.55,ad="byr"); al = bakir2("b08a3c"); rng = random.Random(43); tas = gulle2("8a7d69",1.0,"byt")
    boru2([(0,-0.4,0),(0.01,2.0,0.012),(-0.008,4.6,0),(0,6.92,0)],lambda t: 0.098-0.045*t,k,14,adim=4); torna2([(0.050,6.88),(0.062,6.90),(0.060,6.94),(0.030,6.97),(0.026,7.00),(0.080,7.05),(0.098,7.12),(0.080,7.19),(0.030,7.235),(0.022,7.26),(0.044,7.30),(0.044,7.34),(0.018,7.38),(0.,7.46)],(0,0,0),al,n=20,aci=50)
    for y in (0.62,2.3): torna2([(0.094,y-0.03),(0.104,y-0.03),(0.104,y+0.03),(0.094,y+0.03)],(0,0,0),D,n=18,aci=30,dv=lambda t,y_,q: q-0.0035*max(0,y_-0.6))
    boru2([(0.085,1.05,0.05),(0.095,3.0,0.055),(0.070,5.2,0.045),(0.050,6.75,0.030)],0.0085,ip,5,adim=4); _ip_dugum((0.0,1.12,0),0.105,ip,"y",5,0.013); boru2([(-0.02,1.10,0.10),(0.01,1.10,0.155)],0.014,D,6); boru2([(-0.02,1.00,0.10),(0.01,0.98,0.150)],0.014,D,6)
    boru2([(0.01,1.12,0.135),(0.05,0.90,0.145),(0.02,0.72,0.140),(-0.03,0.88,0.145),(0.,1.10,0.135)],0.0085,ip,5,adim=4)
    for h,rr,n in ((0.09,0.34,9),(0.24,0.27,7),(0.38,0.20,6)):
        for i in range(n): a = TAU*i/n+h*9+rng.uniform(-0.1,0.1); topak_(math.cos(a)*rr,h,math.sin(a)*rr,rng.uniform(0.10,0.14),rng.uniform(0.08,0.10),rng.uniform(0.10,0.14),rng,tas)
def bayrak_bez():
    """sancak bezi (oyunda dalgalanır): uçkuru x 0, uçar kenarı +x; 1,75 x 1,10; y -1,10…0. UV2 yok: dalga gölgelendiricide VERTEX.x ile"""
    def f(m):
        c = hx("8a1f1c"); d = m.ayir(m.cev); w = m.vek(d[0],d[1],0.); g = m.gur(w,2.6,6,0.62); g2 = m.gur(w,60.,5,0.7); s1 = m.car(m.mat('SINE',m.car(d[0],1100.)),m.mat('SINE',m.car(d[1],1100.))); a = m.kar(m.ara(g,0.3,0.7),k_(c,0.78),k_(c,1.18)); a = m.kar(m.ara(g2,0.4,0.68,0.3,0.),a,k_(c,0.55)); ky = m.mat('MINIMUM',m.cik(0.55,m.mat('ABSOLUTE',m.top_(d[1],0.55))),m.cik(1.75,d[0])); sr = m.car(m.ara(m.mat('ABSOLUTE',m.cik(ky,0.085)),0.026,0.029,1.,0.),0.9); a = m.kar(sr,a,hx("c79b46")); t = m.car(m.cik(m.mat('FRACT',m.car(d[0],1/0.14)),0.5),0.14); r = m.mat('SQRT',m.top_(m.car(t,t),m.car(m.cik(ky,0.085),m.cik(ky,0.085)))); a = m.kar(m.car(m.ara(r,0.017,0.020,1.,0.),0.9),a,c)
        # göbek: üç yuvarlak (Osmanlı çintemanisi)
        for cx,cy in ((0.72,-0.44),(0.98,-0.44),(0.85,-0.665)): x_ = m.cik(d[0],cx); y_ = m.cik(d[1],cy); q = m.mat('SQRT',m.top_(m.car(x_,x_),m.car(y_,y_))); y2 = m.cik(d[1],cy-0.018); q2 = m.mat('SQRT',m.top_(m.car(x_,x_),m.car(y2,y2))); a = m.kar(m.car(m.ara(q,0.098,0.101,1.,0.),0.92),a,hx("d3ab55")); a = m.kar(m.ara(q2,0.056,0.059,1.,0.),a,c); a = m.kar(m.ara(q2,0.026,0.029,1.,0.),a,hx("d3ab55"))
        sl = m.car(m.ara(d[0],1.2,1.75),m.ara(m.gur(w,9.,5,0.66),0.5,0.66),0.5); a = m.kar(sl,a,hx("9b7a5e"))
        return m.son(a,0.92,0.,m.top_(m.car(s1,0.0003),m.car(m.cik(g2,0.5),0.0010),m.car(sr,0.0010)),1.0,bevel=0.)
    mt = bir("bayrak2",f); bm = bmesh.new(); g = []; T_ = {}
    for i in range(29):
        st = []
        for j in range(15): x,y = 1.75*i/28,-1.10*j/14; v = bm.verts.new((x,y,0)); T_[v] = (x,y,1.); st.append(v)
        g.append(st)
    for i in range(28):
        for j in range(14): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
    ekle(bm,mt,eksen=0,ad="bez",cev=lambda f_,l: T_[l.vert])

# ------------------------------------------------------------------ hattat ve tercüman
def hattat_masa():
    """hattatın alçak yazı masası (1,2 x 0,35 x 0,6; kök masanın yerdeki ortası), altında kilim: kâğıt, kamış kalem, divit, tomarlar, mum"""
    od = mese2("5d3b24",gri=0.06,halka=0.7,ad="htt",balta=0.2,eski=0.5,ton=1.1); rng = random.Random(51); bk = bakir2("a88a48"); km = saman2("a88a4a",ad="kmsk"); md = post2("d8cba6")
    ortu(2.3,1.35,kilim2(),(-0.10,0.0,-0.42),0,0.012,0.010,1.7,olc=0.46)
    for i,(z,w_) in enumerate(((-0.198,0.196),(0.,0.194),(0.199,0.198))): kalas((1.20,0.032,w_),(0.004*(i-1),0.334,z),od,pah=0.006,ham=0.0015,n=6,tohum=140+i)
    for s in (-1,1):      # kemer oyuklu yan tablalar
        levha2([(-0.26,-0.156),(-0.17,-0.156),(-0.15,-0.05),(-0.08,0.02),(0.,0.045),(0.08,0.02),(0.15,-0.05),(0.17,-0.156),(0.26,-0.156),(0.27,0.156),(-0.27,0.156)],0.034,(s*0.52,0.162,0),od,(0,90,0),pah=0.005)
    kalas((1.02,0.07,0.024),(0,0.275,-0.23),od,pah=0.005,ham=0.0015,tohum=145); kalas((1.02,0.05,0.022),(0,0.10,0.),od,pah=0.005,ham=0.0015,tohum=146)
    y = 0.351; _yaprak_kagit((-0.20,y,0.02),8,0.24,0.33,"a"); _yaprak_kagit((-0.43,y,-0.05),-14,0.20,0.28,"b"); _yaprak_kagit((-0.42,y+0.003,-0.02),21,0.20,0.28,"b2")
    for i in range(7): _yaprak_kagit((0.12+rng.uniform(-0.006,0.006),y+i*0.0022,-0.12+rng.uniform(-0.006,0.006)),4+rng.uniform(-4,4),0.20,0.27,"ds",i == 6,0.004)
    hokka((0.36,y,-0.05),bk,1.15); boru2([(0.05,y+0.006,0.15),(0.24,y+0.007,0.19)],0.0045,km,6); boru2([(0.32,y+0.006,0.10),(0.50,y+0.007,0.04)],0.0045,km,6); boru2([(0.362,y+0.03,-0.05),(0.42,y+0.19,-0.12)],0.0045,km,6)
    kutu((0.24,0.035,0.055),(0.44,y+0.018,-0.19),bk,(0,8,0),pah=0.012,seg=2); kase((0.50,y,0.14),0.036,0.022,kil2("7a5a44",ad="rh"),baharat_("rih","a08a5c","c4b084"),0.7,0.006)
    # mum ve şamdan
    torna2([(0.,0.),(0.052,0.),(0.055,0.006),(0.030,0.016),(0.012,0.024),(0.011,0.060),(0.020,0.066),(0.030,0.070),(0.020,0.074),(0.014,0.086),(0.,0.086)],(-0.54,y,0.19),bk,n=20,aci=50); torna2([(0.011,0.084),(0.0115,0.150),(0.006,0.158),(0.,0.156)],(-0.54,y,0.19),md,n=12,aci=60)
    for i,(x,z,a) in enumerate(((-0.86,-0.44,12),(-0.94,-0.36,3),(-0.90,-0.40,-6))): tomar((x,0.014+(0.062 if i == 2 else 0.),z),0.42,0.034,a)
def baharat_(ad, h, h2):
    from ordugah4 import baharat
    return baharat(ad,h,h2)
from ordugah4 import kase
def tercuman_masa():
    """tercüman masası 1,8 x 0,75 x 0,9 (kök yerdeki orta; oyuncu +z'de): kilim örtülü; defterler, tomarlar, divit, mühür, terazi; önünde asılı 1,60 x 0,45 tahta (yüzü z 0,485)"""
    od = mese2("5d3b24",gri=0.10,halka=0.8,ad="trc",balta=0.3,eski=0.5); rng = random.Random(52); bk = bakir2("a88a48"); tb = mese2("a98756",gri=0.20,halka=1.0,ad="tbl2",balta=0.5,eski=0.6,ton=1.1); D = demir2("33302d",pas=0.5,ad="trc"); ip = ip2(ada=0.04,ad="trc"); km = saman2("a88a4a",ad="kmsk"); dr = deri2("4a2418",ad="cilt"); dr2 = deri2("26352a",ad="cilt2"); sy = kagit2("syf",False,"cdbb92")
    for sx in (-1,1):
        for sz in (-1,1): kalas((0.075,0.70,0.075),(sx*0.80,0.35,sz*0.36),od,pah=0.007,ham=0.002,tohum=150+sx*2+sz)
        kalas((0.05,0.07,0.66),(sx*0.80,0.16,0),od,pah=0.006,ham=0.002,tohum=156+sx)
    kalas((1.56,0.07,0.05),(0,0.16,0),od,pah=0.006,ham=0.002,tohum=159); kalas((1.78,0.035,0.88),(0,0.722,0),od,pah=0.007,ham=0.002,n=6,tohum=160)
    ortu(1.80,0.90,kilim2("20385c","6d2420","c9ab6a","t"),(0,0.740,0),0,0.006,0.004,3.1,(0.022,0.30,0.26),40,22); y = 0.750
    def defter(p,a,en,boy,k,c):
        with ic(p,(0,a,0)): kutu((en,0.006,boy),(0,0.003,0),c,pah=0.002,seg=1); kutu((en-0.012,k-0.012,boy-0.014),(-0.003,k/2,0),sy,pah=0.002,seg=1); kutu((en,0.006,boy),(0,k-0.003,0),c,pah=0.002,seg=1); boru2([(en/2-0.002,0.004,-boy/2),(en/2+0.006,k/2,-boy/2+0.001),(en/2-0.002,k-0.004,-boy/2)],0.002,c,4); kutu((0.006,k*0.9,boy-0.004),(en/2,k/2,0),c,pah=0.002,seg=1)
    defter((-0.62,y,-0.12),12,0.21,0.29,0.050,dr); defter((-0.61,y+0.051,-0.11),-9,0.19,0.27,0.038,dr2); defter((-0.60,y+0.090,-0.12),25,0.16,0.23,0.030,dr)
    # açık defter
    with ic((-0.08,y,0.10),(0,-5,0)):
        for s in (-1,1):
            bm = bmesh.new(); g = []; T_ = {}
            for i in range(8):
                t = i/7; x = s*0.19*t; h = 0.010+0.022*math.sin(math.pi*min(1.,t*0.9+0.08))*(1-t*0.5); st = []
                for j in range(5): z = 0.27*(j/4-0.5); v = bm.verts.new((x,h,z)); T_[v] = (x-s*0.095,z,1.); st.append(v)
                g.append(st)
            for i in range(7):
                for j in range(4): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
            bm.normal_update(); [bmesh.ops.reverse_faces(bm,faces=bm.faces) for _ in (0,) if sum(f.normal.y for f in bm.faces) < 0]; ekle(bm,kagit2("def%d"%s),eksen=0,ad="syf",cev=lambda f_,l: T_[l.vert]); kutu((0.195,0.018,0.275),(s*0.100,0.010,0),sy,pah=0.004,seg=1)
        kutu((0.41,0.005,0.29),(0,0.003,0),dr,pah=0.001,seg=1)
    for i,(x,z,a,h) in enumerate(((0.40,-0.24,8,0.),(0.42,-0.155,3,0.),(0.41,-0.20,-3,0.054),(0.70,-0.10,72,0.),(0.13,-0.29,-12,0.))): tomar((x,y+h,z),0.36,0.030,a,kagit2("t",False,"cbb88a") if i%2 else kagit2("t2",False,"b9a273"))
    hokka((0.36,y,0.08),bk,1.2); boru2([(0.362,y+0.035,0.08),(0.44,y+0.20,0.02)],0.0045,km,6); boru2([(0.18,y+0.006,0.27),(0.38,y+0.007,0.23)],0.0045,km,6); _yaprak_kagit((0.56,y,0.20),-16,0.22,0.30,"trm")
    torna2([(0.,0.),(0.018,0.),(0.018,0.012),(0.010,0.018),(0.009,0.045),(0.015,0.055),(0.012,0.068),(0.,0.072)],(0.76,y,0.24),bk,n=14,aci=50); torna2([(0.,0.),(0.026,0.),(0.028,0.006),(0.,0.010)],(0.70,y,0.31),bir("mum_kiz",lambda m: m.son(m.kar(m.gur(m.yer,60.,4),hx("5e1410"),hx("8a2018")),0.35,0.,m.car(m.gur(m.yer,40.,3),0.003),1.0,bevel=0.)),n=14,aci=60)
    # öne asılı tahta
    for i,(yy,h) in enumerate(((0.370,0.148),(0.520,0.150),(0.670,0.146))): kalas((1.62,h-0.004,0.026),(0,yy,0.468),tb,(0,0,0.2*(i-1)),pah=0.005,ham=0.002,n=8,tohum=165+i)
    for s in (-1,1): levha2([(-0.018,-0.225),(0.018,-0.225),(0.018,0.225),(-0.018,0.225)],0.008,(s*0.76,0.520,0.483),D,pah=0.002); boru2([(s*0.62,0.735,0.468),(s*0.62,0.770,0.45),(s*0.62,0.772,0.36)],0.008,ip,5,adim=2); [percin((s*0.76,yq,0.487),(90,0,0),D,0.008,0.005,6) for yq in (0.37,0.52,0.67)]

# ------------------------------------------------------------------ örs, gülle tezgâhı, yay sehpası, ocak
def ors():
    """örs: kalın kütük (r 0,30, boy 1,02), demir örs yüzü y 1,262; yanında kıskaç ve su kovası. Kızgın demir oyundan"""
    k = kabuk2("4a392a",soy=0.04,ad="ors"); ic_ = mese2("8a6844",gri=0.4,halka=1.4,ad="ors",kes=1.4,eski=0.9,ton=1.0); D = demir2("3d3b39",pas=0.25,ad="orsd",ol=1.3); D2 = demir2("2f2c2a",pas=0.5,ad="orsk"); dv = lambda t,y,q: q*(1+0.03*math.sin(3*t+2)+0.03*NS(Vector((math.cos(t)*1.6,y*1.2,math.sin(t)*1.6+3))))
    torna2([(0.330,-0.05),(0.318,0.10),(0.300,0.55),(0.298,0.995),(0.288,1.012)],(0,0,0),k,n=26,aci=60,dv=dv); torna2([(0.288,1.012),(0.274,1.022),(0.14,1.020),(0.,1.022)],(0,0,0),ic_,n=26,aci=50,dv=dv)
    for y in (0.24,0.90): torna2([(0.296,y-0.024),(0.313,y-0.024),(0.313,y+0.024),(0.296,y+0.024)],(0,0,0),D2,n=26,aci=30,dv=dv)
    # örs gövdesi: ayak, bel, tabla; boynuz +x'e
    bm = bmesh.new(); L = [(-0.150,0.15,1.022,0.085),(-0.150,0.15,1.045,0.085),(-0.105,0.105,1.075,0.050),(-0.095,0.095,1.120,0.046),(-0.150,0.120,1.165,0.066),(-0.205,0.145,1.195,0.074),(-0.210,0.148,1.262,0.075)]; H = []
    for a,b,y,w_ in L: H.append([bm.verts.new(q) for q in ((a,y,-w_),(b,y,-w_),(b,y,w_),(a,y,w_))])
    for p_,q_ in zip(H,H[1:]):
        for i in range(4): j = (i+1)%4; bm.faces.new((p_[i],p_[j],q_[j],q_[i]))
    bm.faces.new(H[-1]); bm.faces.new(H[0][::-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bmesh.ops.bevel(bm,geom=bm.edges[:],offset=0.007,segments=2,affect='EDGES',profile=0.6); keskin(ekle(bm,D,ad="ors",eksen=0),40)
    boru2([(0.12,1.215,0),(0.20,1.222,0),(0.28,1.233,0),(0.345,1.246,0)],lambda t: 0.052*(1-t)**0.75+0.008,D,14,adim=3)
    for i in range(4): a = TAU*i/4+0.78; boru2([(math.cos(a)*0.17,1.055,math.sin(a)*0.10),(math.cos(a)*0.20,1.028,math.sin(a)*0.13)],0.009,D2,6)
    with ic((0.33,0.0,0.10),(0,-20,0)): boru2([(0.,0.02,0.),(-0.015,0.50,0.02),(-0.02,0.86,0.)],0.010,D2,6,adim=2); boru2([(0.05,0.02,0.02),(0.0,0.50,0.03),(-0.03,0.86,0.01)],0.010,D2,6,adim=2)
def gulle_tezgah():
    """hatıra gülle tezgâhı 1,6 x 0,8 x 0,8 (kök yerdeki orta; yüzü +z): kaba kalas, beş taş gülle, arkasında direğe asılı 1,30 x 0,36 tahta (ortası (0,10; 1,60; -0,30))"""
    od = mese2("6b4d33",gri=0.45,camur=0.5,halka=1.0,ad="tzg",eski=0.8,ton=1.2); tb = mese2("a98756",gri=0.22,halka=1.0,ad="tbl2",balta=0.5,eski=0.6,ton=1.1); k = kabuk2("54422f",soy=0.85,ad="tbl",yum=0.5); D = demir2("33302d",pas=0.55,ad="tbl"); ip = ip2(ada=0.05,ad="tbl"); rng = random.Random(53); g = gulle2("a49c8c",1.0,"htr"); sm = saman2("a08a54",ad="gls")
    for i,(z,w_) in enumerate(((-0.265,0.258),(0.,0.262),(0.266,0.260))): kalas((1.62-0.03*(i%2),0.055,w_),(0.01*(i-1),0.772,z),od,pah=0.008,ham=0.003,n=6,tohum=170+i)
    for x in (-0.62,0.62):
        for s in (-1,1): boru2([(x*1.06,-0.05,s*0.34),(x,0.72,s*0.22)],0.038,k,8)
        kalas((0.075,0.06,0.70),(x,0.720,0),od,pah=0.006,ham=0.003,tohum=175); boru2([(x*1.03,0.30,-0.29),(x*1.03,0.31,0.29)],0.024,k,7)
    boru2([(-0.68,0.33,0.02),(0.68,0.32,0.)],0.026,k,7,adim=2)
    for i in range(5):
        r_ = (0.098,0.135,0.098,0.135,0.098)[i]; x,z = -0.58+i*0.285,0.06*((i%2)*2-1); topak((x,0.800+r_*0.97,z),r_,rng,g,k=0.05,yas=0.99,sub=3)
        torna2([(0.038,0.808),(0.060,0.806),(0.068,0.816),(0.060,0.826),(0.040,0.824)],(x,0.,z),sm,n=14,kapali=True,aci=70,dv=lambda t,y,q: q*(1+0.10*math.sin(9*t)))
    boru2([(0.10+0.52,-0.2,-0.355),(0.10+0.525,1.0,-0.352),(0.10+0.52,1.86,-0.352)],lambda t: 0.036-0.006*t,k,8,adim=2); boru2([(0.10-0.52,-0.2,-0.355),(0.10-0.515,1.0,-0.352),(0.10-0.52,1.84,-0.352)],lambda t: 0.036-0.006*t,k,8,adim=2)
    for i,y in enumerate((1.51,1.69)): kalas((1.32,0.176,0.030),(0.10,y,-0.300),tb,(0,0,0.3*(-1)**i),pah=0.006,ham=0.002,n=6,tohum=178+i)
    for s in (-1,1): [percin((0.10+s*0.52,y,-0.284),(90,0,0),D,0.010,0.007,6) for y in (1.51,1.69)]; _ip_dugum((0.10+s*0.52,1.80,-0.352),0.034,ip,"y",3,0.012)
def yay_sehpa():
    """talim yerinin yay sehpası (1,4 x 1,0 x 0,25): iki çatal ayak, üst sırık, üç Osmanlı yayı ve sadak. Kök yerdeki orta, yüzü +z"""
    k = kabuk2("54422f",soy=0.85,ad="tbl",yum=0.5); ip = ip2(ada=0.05,ad="tbl"); yy = mese2("5a2e1a",gri=0.0,halka=0.4,ad="yay",balta=0.0,eski=0.2); dr = deri2("5a2a1c",ad="sdk"); bn = kemik_("bn"); kr = ip2("d8ccb0",ada=0.02,ad="kiris"); km = saman2("b09656",ad="okc"); ty = post2("cfc4b0")
    for s in (-1,1): boru2([(s*0.66,-0.05,0.12),(s*0.62,1.06,-0.015)],0.026,k,7); boru2([(s*0.66,-0.05,-0.12),(s*0.62,1.06,0.015)],0.026,k,7); _ip_dugum((s*0.622,1.0,0),0.044,ip,"x",3,0.012)
    boru2([(-0.72,1.03,0),(0.02,1.018,0.),(0.72,1.035,0)],0.024,k,8,adim=3); boru2([(-0.64,0.34,0),(0.64,0.33,0.)],0.020,k,7,adim=2)
    for i in range(3):      # refleks yay: kabza içe, kollar öne, uçlar geriye
        with ic((-0.38+i*0.38,0.66,0.045+0.012*(i%2)),(4,0,(-7,3,-3)[i])):
            P = [(0.20*math.cos(math.pi*(t-0.5)*1.05)-0.055*math.exp(-((t-0.5)/0.09)**2)-0.10*max(0.,abs(t-0.5)-0.40)*(-9),(t-0.5)*1.06,0.) for t in [j/22 for j in range(23)]]; R_ = lambda t: 0.0105+0.0075*math.exp(-((t-0.5)/0.07)**2)+0.004*math.sin(math.pi*min(1.,max(0.,(abs(t-0.5)-0.08)/0.3)))
            boru2(P,R_,yy,8,adim=1); boru2([P[0],P[-1]],0.0024,kr,4); [boru2([P[j],P[j+1]],0.0135,bn,8) for j in (1,20)]; boru2([P[10],P[11],P[12]],0.0205,dr,8,adim=1)
    with ic((0.0,0.,0.)): torna2([(0.,0.30),(0.055,0.30),(0.060,0.32),(0.075,0.80),(0.080,0.86),(0.074,0.865),(0.069,0.80)],(-0.54,0.02,0.055),dr,n=16,aci=50,dv=lambda t,y,q: q*(1-0.42*abs(math.sin(t))))
    rng = random.Random(54)
    for i in range(7): a = i*2.4; q = 0.014*math.sqrt(i); x,z = -0.54+math.cos(a)*q*1.7,0.055+math.sin(a)*q; boru2([(x,0.45,z),(x+rng.uniform(-0.012,0.012),1.02+rng.uniform(-0.03,0.03),z)],0.0040,km,5); [levha2([(0.,-0.05),(0.014,-0.035),(0.014,0.045),(0.,0.055)],0.0012,(x,0.955,z),ty,(0,b,0),pah=0.0004) for b in (0,120,240)]
def kemik_(ad): return bir("kemik"+ad,lambda m: m.son(m.kar(m.gur(m.yer,30.,5,0.6),hx("b7a684"),hx("e2d8bd")),0.5,0.,m.car(m.gur(m.yer,60.,3),0.0008),1.0,bevel=0.001))
def ok_sepeti():
    """talimin ok sepeti (r 0,16 boy 0,6)"""
    rng = random.Random(55); sp = orgu(16,0.15,0.028,ad="oks"); km = saman2("b09656",ad="okc"); ty = post2("cfc4b0"); kn = kabuk2("6a5233",soy=0.4,ad="spk",yum=0.5)
    torna2([(0.,0.),(0.125,0.),(0.135,0.05),(0.150,0.30),(0.158,0.55),(0.162,0.575),(0.152,0.58),(0.145,0.55),(0.13,0.30)],(0,0,0),sp,n=22,aci=60); boru2([(math.cos(TAU*i/22)*0.154,0.575+0.003*math.sin(i*2.6),math.sin(TAU*i/22)*0.154) for i in range(22)],0.010,kn,6,kapali=True,yumusat=False); torna2([(0.138,0.42),(0.,0.41)],(0,0,0),kara("171009"),n=14,bak="ust")
    for i in range(11): a = i*2.4; q = 0.030*math.sqrt(i); e = rng.uniform(0.02,0.05); x,z = math.cos(a)*q,math.sin(a)*q; u = (x+math.cos(a)*e,0.93+rng.uniform(-0.05,0.05),z+math.sin(a)*e); boru2([(x*0.7,0.05,z*0.7),u],0.0042,km,5); [levha2([(0.,-0.05),(0.014,-0.035),(0.014,0.045),(0.,0.055)],0.0012,(u[0],u[1]-0.06,u[2]),ty,(0,b+i*20,0),pah=0.0004) for b in (0,120,240)]
def oturma_ocagi():
    """üç azabın çevresinde oturduğu yer ocağı: taş halka, kül, köz, çatılı odun, demir sacayakta küçük bakır; üç ahşap çanak"""
    rng = random.Random(56); tas = giydir(lambda: gulle2("877a66",1.0,"oc"),lambda m,a,p,me,H: (m.kar(m.car(m.uzak(m.kay(m.yer,m.olc(m.n_renk(m.yer,6.),(0.05,)*3)),(0.,0.05,0.),0.24,0.44,(1.,1.6,1.)),0.9),a,hx("14100d")),p,me,H)); D = demir2("33302d",pas=0.55,ad="sac")
    for i in range(12): a = TAU*i/12+rng.uniform(-0.1,0.1); topak_(math.cos(a)*0.43,0.045,math.sin(a)*0.43,rng.uniform(0.07,0.11),rng.uniform(0.06,0.09),rng.uniform(0.07,0.10),rng,tas)
    _ates_yatagi(rng,0.30,0.32); od = mese2("8a6a44",gri=0.15,halka=0.8,ad="cnk",balta=0.2,eski=0.4); yh = yahni2("a8792f","d9b45c","c"); pl = pilav2()
    for i in range(3): a = i*2.1; kase((math.cos(a)*0.80,0.004,math.sin(a)*0.80),0.115,0.062,od,(yh,pl,yh)[i],0.66,(0.,0.018,0.)[i],n=22)
def fener():
    """asılı fener: demir çatkı, arkası ışıklı deri/keten yüz. Kök asılma noktası (y 0), gövde y -0,14…-0,44"""
    D = demir2("33302d",pas=0.4,ad="fnr"); b = bir("fenerbez",lambda m: m.son(m.kar(m.ara(m.gur(m.yer,30.,5,0.66),0.35,0.7),hx("b98c4e"),hx("e8cf98")),0.8,0.,m.car(m.gur(m.yer,60.,3),0.001),1.0,bevel=0.)); boru2([(0.020*math.cos(TAU*i/10),-0.020+0.020*math.sin(TAU*i/10),0) for i in range(10)],0.0035,D,5,kapali=True,yumusat=False); boru2([(0,-0.038,0),(0,-0.075,0)],0.004,D,5)
    torna2([(0.,-0.070),(0.028,-0.080),(0.050,-0.112),(0.100,-0.135),(0.116,-0.140),(0.112,-0.147),(0.,-0.142)],(0,0,0),D,n=8,aci=20,dv=None); torna2([(0.098,-0.430),(0.100,-0.300),(0.092,-0.150)],(0,0,0),b,n=8,aci=20); torna2([(0.,-0.445),(0.112,-0.445),(0.114,-0.430),(0.095,-0.428)],(0,0,0),D,n=8,aci=20)
    for i in range(8): a = math.pi/2+TAU*i/8; boru2([(math.cos(a)*0.100,-0.432,math.sin(a)*0.100),(math.cos(a)*0.102,-0.300,math.sin(a)*0.102),(math.cos(a)*0.095,-0.145,math.sin(a)*0.095)],0.0045,D,4,adim=1)
    torna2([(0.1025,-0.305),(0.1065,-0.305),(0.1065,-0.293),(0.1015,-0.293)],(0,0,0),D,n=8,aci=20)
def fener_direk():
    """fener ipinin direği: 3,72 m yontma sırık, dibi taşla beslenmiş, tepesinde çatal ve ip sarımı (ip y 3,60'tan geçer), bir gergi ipi"""
    rng = random.Random(81); k = kabuk2("54422f",soy=0.85,ad="fdr",yum=0.5); ip = ip2(ada=0.05,ad="fdr"); boru2([(0,-0.35,0),(0.018,1.0,-0.012),(-0.014,2.3,0.010),(0,3.56,0)],lambda t: 0.056-0.018*t,k,9,adim=3); boru2([(0,3.50,0),(0.012,3.62,0.045),(0.0,3.72,0.060)],0.020,k,6,adim=2,uc=True); boru2([(0,3.50,0),(-0.012,3.61,-0.045),(0.0,3.70,-0.058)],0.019,k,6,adim=2,uc=True)
    _ip_dugum((0,3.49,0),0.042,ip,"y",4,0.010)
    from ordugah6 import tas_
    for i in range(6): a = TAU*i/6+rng.uniform(-0.2,0.2); tas_((math.cos(a)*0.125,0.035,math.sin(a)*0.125),rng.uniform(0.060,0.088),rng,a)
LISTE = {"Tabela":_parca(tabela),"BayrakDirek":_parca(bayrak_direk),"BayrakBez":_parca(bayrak_bez),"HattatMasa":_parca(hattat_masa),"TercumanMasa":_parca(tercuman_masa),"Ors":_parca(ors),"GulleTezgah":_parca(gulle_tezgah),"YaySehpa":_parca(yay_sehpa),"OkSepeti":_parca(ok_sepeti),"OturmaOcagi":_parca(oturma_ocagi),"Fener":_parca(fener),"FenerDirek":_parca(fener_direk)}
