# batarya3.py — "depo" kümesi: küp, su fıçısı, örtü, iri gülleler, gülle yatağı, harbi sehpası, meşale, ip çit, sancak direği, atış tahtası. Taban y=0.
from batarya2 import *
from batarya2 import _parca, _tuy
import esya as ES, esya2 as E2
def kil2(h="8a5f41", ad=""):
    """pişmiş toprak küp: çark izi, dökülen astar, sızmış yağ"""
    def f(m):
        c = hx(h); w = m.yer; d = m.ayir(w); g = m.gur(w,5.,6,0.62); g2 = m.gur(w,34.,5,0.7); cz = m.gur(m.vek(0.,m.car(d[1],70.),0.),1.,3,0.6); cz2 = m.gur(m.vek(m.car(d[0],2.),m.car(d[1],26.),m.car(d[2],2.)),1.,3,0.6)
        a = m.kar(m.ara(g,0.3,0.7),k_(c,0.72),k_(c,1.16)); a = m.kar(m.ara(cz,0.40,0.62,0.30,0.),a,k_(c,0.5)); a = m.kar(m.ara(g2,0.60,0.74,0.,0.5),a,hx("b59a78")); ast = m.ara(m.gur(w,3.2,6,0.62),0.53,0.57); a = m.kar(m.car(ast,0.22),a,m.kar(g2,hx("a28a69"),hx("b59d7a")))
        ac = m.mat('ARCTAN2',d[2],d[0]); ak = m.gur(m.vek(m.car(m.mat('COSINE',ac),4.),m.car(d[1],0.7),m.car(m.mat('SINE',ac),4.)),1.,4,0.55); yg = m.car(m.ara(m.top_(m.car(ak,1.),m.car(m.cik(d[1],0.62),0.35)),0.50,0.62),m.ara(d[1],0.02,0.25,0.3,1.)); a = m.kar(m.car(yg,0.80),a,m.kar(g2,hx("20160d"),hx("3b2816")))
        a = m.kar(m.car(m.kuytu(0.05),0.75),a,hx("160f09")); a = m.kar(m.car(m.kenar(0.008,0.03,0.3),0.6),a,hx("b98f68")); cm = m.car(m.ara(m.top_(m.ayir(m.dunya)[2],m.car(m.cik(g,0.5),-0.3)),0.02,0.24,1.,0.),0.85); a = m.kar(cm,a,m.kar(g2,hx("66523a"),hx("8d7555")))
        return m.son(a,m.karf(yg,m.karf(g2,0.72,0.9),0.30),0.,m.top_(m.car(m.cik(cz,0.5),0.0030),m.car(m.cik(cz2,0.5),0.006),m.car(m.cik(g2,0.5),0.0016),m.car(ast,0.0012)),1.0,bevel=0.004)
    return bir("kil2"+h+ad,f)
def kup():
    """zeytinyağı küpü: iki kulp, boynunda ip, ağzı yarım açık tahta kapak, üstünde kepçe sapı; dibi toprağa ve taşlara oturmuş"""
    k = kil2(); od = mese2("7a5c3b",gri=0.4,ad="kkp",halka=0.7); ip = ip2(ada=0.045,ad="kp"); rng = random.Random(4)
    pr = [(0.,-0.03),(0.15,-0.03),(0.175,0.0),(0.235,0.12),(0.315,0.28),(0.365,0.44),(0.372,0.55),(0.335,0.67),(0.255,0.76),(0.185,0.805),(0.170,0.840),(0.182,0.868),(0.212,0.885),(0.216,0.905),(0.196,0.915),(0.160,0.900),(0.150,0.840),(0.150,0.780)]
    torna2(pr,(0,0,0),k,n=20,aci=50,dv=lambda t,y,q: q*(1+0.012*math.sin(2*t+y*2)+0.008*math.sin(3*t))); torna2([(0.153,0.800),(0.,0.800)],(0,0,0),bir("yagy",lambda m: m.son(m.kar(m.gur(m.yer,9.,3),hx("3f3511"),hx("6a5a1e")),0.06,0.,bevel=0.)),n=16,bak="ust")
    for s in (0,math.pi): e = lambda q,y,da=0.: (math.cos(s+0.5+da)*q,y,math.sin(s+0.5+da)*q); boru2([e(0.172,0.835),e(0.235,0.862),e(0.305,0.835),e(0.332,0.760),e(0.318,0.690),e(0.300,0.655)],lambda t: 0.024-0.004*math.sin(math.pi*t),k,6,adim=2)
    for y in (0.822,0.838): boru2([(math.cos(TAU*i/16)*0.180,y+0.004*math.sin(3*TAU*i/16),math.sin(TAU*i/16)*0.180) for i in range(16)],0.0095,ip,4,kapali=True,yumusat=False)
    boru2([(0.180,0.826,0.03),(0.225,0.780,0.05),(0.262,0.70,0.055),(0.275,0.63,0.06)],0.0085,ip,5,adim=2)
    with ic((0.075,0.922,-0.035),(0,24,-4)):
        for i,(w_,l) in enumerate(((0.100,0.33),(0.108,0.36),(0.096,0.31))): kalas((w_-0.004,0.022,l),(-0.105+i*0.104,0,0),od,pah=0.005,ham=0.003,n=2,tohum=50+i)
        kalas((0.27,0.020,0.045),(0,0.021,0.02),od,pah=0.004,ham=0.002,n=2,tohum=55)
    sp = mese2("8d6f46",gri=0.22,halka=0.7,ad="sap",balta=0.5); boru2([(-0.10,0.70,-0.03),(-0.150,0.95,-0.09),(-0.205,1.22,-0.15)],lambda t: 0.011+0.002*t,sp,7,adim=2)
    for i in range(8): a = TAU*i/8+rng.uniform(-0.2,0.2); topak((math.cos(a)*0.24,0.015,math.sin(a)*0.24),rng.uniform(0.045,0.085),rng,gulle2("8d8270",0.5,"dip"))
def su_ficisi():
    """içme/soğutma suyu fıçısı 0,80 x 0,33; ağzı açık, su dolu; kenarına kepçe asılı"""
    h,rr = 0.80,0.315; m = mese2("6f553a",gri=0.55,halka=0.9,camur=0.6,ad="sufi",cubuk=(15,rr),eski=0.6,ton=1.3); D = demir2(pas=0.75,ad="siv"); f = ES._govde(h,rr,0.84,m,22,ic_y=0.66)
    torna2([(f(0.66)-0.021,0.665),(0.,0.665)],(0,0,0),su2(),n=20,bak="ust")
    for y in (0.05,0.20,h-0.20,h-0.05): q0,q1 = f(y-0.022),f(y+0.022); torna2([(q0-0.002,-0.022),(q0+0.006,-0.022),(q1+0.006,0.022),(q1-0.002,0.022)],(0,y,0),D,n=22,aci=40); percin((math.sin(y*9)*(f(y)+0.005),y,math.cos(y*9)*(f(y)+0.005)),(90*math.cos(y*9),0,-90*math.sin(y*9)),D,0.010,0.007,4)
    sp = mese2("8d6f46",gri=0.22,halka=0.7,ad="sap",balta=0.5); boru2([(0.10,0.60,0.12),(0.21,0.80,0.22),(0.32,1.02,0.315)],0.0125,sp,7,adim=2); boru2([(0.32,1.02,0.315),(0.338,1.052,0.330),(0.330,1.075,0.322)],lambda t: 0.0125*(1-0.3*t),sp,6,adim=2)
def fici_sade():
    """uzak istifin barut fıçısı (0,66 x 0,25): aynı ölçü, dörtte bir üçgen"""
    h,rr = 0.66,0.25; m = mese2("8a6741",gri=0.30,halka=0.8,camur=0.55,ad="fici",cubuk=(16,rr),eski=0.6,ton=1.5,kes=1.2); D = demir2(pas=0.6,ad="siv"); K = mese2("8a6c42",gri=0.15,halka=0.4,ad="cember"); f = lambda y: rr*(0.80+0.20*math.sin(math.pi*(0.08+0.84*y/h))**0.9)
    torna2([(f(0)-0.022,0.)]+[(f(h*q),h*q) for q in (0.,0.2,0.5,0.8,1.)]+[(f(h)-0.022,h),(f(h)-0.024,h-0.035),(0.,h-0.035)],(0,0,0),m,n=14,aci=40)
    for y,w,b,mt in ((0.10,0.050,0.006,D),(0.215,0.024,0.009,K),(h-0.215,0.024,0.009,K),(h-0.10,0.050,0.006,D)): q = f(y); torna2([(q-0.003,-w),(q+b,-w*0.8),(q+b,w*0.8),(q-0.003,w)],(0,y,0),mt,n=14,aci=60)
def iri_gulle(tohum):
    """80 kiloluk top güllesi: yarıçap 0,34, elde yontma"""
    def f():
        g = gulle2("9a9080",1.7,"iri"); bm = bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=16,v_segments=9,radius=0.337); s = Vector((tohum*3.1,tohum*1.7,2.))
        for v in bm.verts: q = v.co.normalized(); v.co = v.co+q*0.34*(0.020*NS(q*2+s)-0.055*max(0.,NS(q*2.2-s)-0.28))
        ekle(bm,g,(0,0.334,0),(17*tohum,40*tohum,0),ad="gulle")
    return f
def gulle_yatagi():
    """gülleleri tutan yarma kütükler: x -0,72…0,72, z -1,05…1,05 (merkez yığın ortası)"""
    k = kabuk2("54442f",soy=0.35,ad="yt",yum=0.4); od = mese2("8a6c44",gri=0.45,halka=1.0,ad="ytk"); rng = random.Random(6)
    for i,x in enumerate((-0.715,0.0,0.715)):
        r_ = (0.105,0.088,0.110)[i]; L = (2.10,1.96,2.14)[i]; boru2([(x+0.01,r_*0.72,-L/2),(x-0.012,r_*0.72,-L*0.2),(x+0.010,r_*0.72,L*0.2),(x-0.006,r_*0.72,L/2)],lambda t: r_*(1.04-0.10*t),k,10,adim=2,uc=False)
        for s in (-1,1): torna2([(r_*(1.03 if s < 0 else 0.93),0.),(r_*0.6,0.012),(0.,0.016)],(x+0.01 if s < 0 else x-0.006,r_*0.72,s*L/2),od,(90*s,0,0),10,aci=60)
    for z in (-1.10,1.11):
        for x in (-0.42,0.40): 
            with ic((x,0,z),(rng.uniform(-6,6),0,rng.uniform(-6,6))): boru2([(0,-0.12,0),(0.004,0.10,0),(0,0.27,0)],lambda t: 0.033-0.004*t,k,6,uc=False,adim=1); torna2([(0.029,0.),(0.018,0.008),(0.,0.010)],(0,0.27,0),od,n=6,aci=60)
def mesale():
    """demir kafesli meşale: 2,05 m kazık, üstte dört kollu kafes, içinde çıra ve kor. Alev yeri y=2.12"""
    k = kabuk2("4d3d2a",soy=0.6,ad="mes"); D = demir2("2b2826",pas=0.75,ad="mes"); od = mese2("3a2a1c",gri=0.05,halka=0.5,ad="cira")
    boru2([(0,-0.25,0),(0.014,0.55,0.008),(-0.010,1.20,-0.006),(0,1.78,0)],lambda t: 0.046-0.012*t,k,7,adim=1,uc=False); torna2([(0.030,1.60),(0.040,1.62),(0.042,1.80),(0.030,1.83),(0.,1.835)],(0,0,0),D,n=10,aci=40)
    for i in range(6): a = TAU*i/6; c,s = math.cos(a),math.sin(a); boru2([(c*0.026,1.80,s*0.026),(c*0.085,1.835,s*0.085),(c*0.125,1.93,s*0.125),(c*0.150,2.07,s*0.150),(c*0.172,2.11,s*0.172)],lambda t: 0.0085-0.002*t,D,4,adim=1)
    for q,y in ((0.128,1.94),(0.152,2.065)): boru2([(math.cos(TAU*i/14)*q,y,math.sin(TAU*i/14)*q) for i in range(12)],0.0080,D,4,kapali=True,yumusat=False)
    torna2([(0.,1.850),(0.070,1.855),(0.115,1.93),(0.105,1.985),(0.05,2.015),(0.,2.020)],(0,0,0),bir("korlu",lambda m: (lambda g: m.son(m.kar(m.ara(g,0.46,0.60),hx("14100d"),hx("b9481a")),0.95,0.,m.car(g,0.03),1.0,bevel=0.))(m.gur(m.yer,38.,4,0.7))),n=12,aci=80,dv=lambda t,y,q: q*(1+0.22*NS(Vector((math.cos(t)*3,y*20,math.sin(t)*3)))))
    rng = random.Random(3)
    for i in range(7): a = TAU*i/7; boru2([(math.cos(a)*0.03,1.90,math.sin(a)*0.03),(math.cos(a+0.5)*rng.uniform(0.05,0.13),rng.uniform(2.06,2.17),math.sin(a+0.5)*rng.uniform(0.05,0.13))],lambda t: 0.017-0.005*t,od,5,uc=True)
CIT_Y = (0.52,0.97)
def cit_kazik(tohum):
    """ip çitin kazığı, 1,22 m; iki halat sarımı (y 0,52 ve 0,97)"""
    def f():
        rng = random.Random(tohum); k = kabuk2("5a4833",soy=0.35+0.2*(tohum%3),ad="ck%d"%tohum,yum=0.35); od = mese2("94774d",gri=0.45,halka=0.5,ad="ckk"); ip = ip2("9a845c",ada=0.09,ad="cit"); H = 1.18+0.05*(tohum%3); b = lambda: rng.uniform(-0.016,0.016)
        boru2([(0,-0.25,0),(b(),0.30,b()),(b(),0.70,b()),(0,H-0.02,0)],lambda t: 0.052-0.010*t,k,7,adim=1,uc=False); torna2([(0.042,-0.022),(0.034,0.),(0.012,0.030),(0.,0.034)],(0,H,0),od,(rng.uniform(-8,8),0,rng.uniform(-8,8)),7,aci=30)
        for y in CIT_Y:
            for q in (-0.017,0.017): boru2([(math.cos(TAU*i/10)*0.062,y+q+0.010*math.sin(TAU*i/10),math.sin(TAU*i/10)*0.062) for i in range(8)],0.0155,ip,4,kapali=True,yumusat=False)
        if tohum%2: boru2([(0.055,CIT_Y[1]-0.02,0.03),(0.085,CIT_Y[1]-0.10,0.05),(0.078,CIT_Y[1]-0.22,0.045)],lambda t: 0.0135*(1+0.2*t),ip,5,adim=2)
    return f
def cit_ip(sark):
    """iki kazık arası (2,75 m, x 0…2,75) iki sıra sarkık halat"""
    def f():
        ip = ip2("9a845c",ada=0.09,ad="cit")
        for y,s in zip(CIT_Y,sark): boru2([(2.75*i/10,y-s*4*(i/10)*(1-i/10)+0.004*math.sin(i*2.3),0.058*math.cos(math.pi*i/10)) for i in range(11)],0.0155,ip,5,yumusat=False,uc=False)
    return f
def sehpa_yatik():
    """oyuncunun tokmağı için alçak sehpa: iki çatal kazık (z ±0,82), tokmak yerel z boyunca yatay yatar, ekseni y 0,66; aralarında ince bağ sırığı"""
    d1 = kabuk2("55442f",soy=0.30,ad="sd1",yum=0.62); d2 = kabuk2("5a4a34",soy=0.95,ad="sd2",yum=0.62); od = mese2("8a6f48",gri=0.45,halka=0.5,ad="kesik"); ip = ip2(ada=0.045,ad="seh"); rng = random.Random(31)
    for s in (-1,1):
        z = s*0.82; boru2([(0.05*s,-0.22,z+0.01),(0.025*s,0.18,z),(0.004*s,0.42,z-0.004),(0.,0.545,z)],lambda t: 0.050-0.008*t,d1,9,adim=2,uc=False)
        for e in (-1,1): boru2([(0.,0.52,z),(e*0.052,0.610,z+0.004),(e*0.078,0.690,z+0.006*s),(e*0.098,0.775+0.02*e*s,z+0.010*s)],lambda t: 0.034-0.010*t,d1,8,adim=2,uc=False); torna2([(0.025,-0.006),(0.017,0.006),(0.,0.009)],(e*0.098,0.775+0.02*e*s,z+0.010*s),od,(0,0,-14*e),8,aci=50)
        for i in range(5): a = TAU*i/5+rng.uniform(-0.3,0.3); topak((0.04*s+math.cos(a)*0.115,0.012,z+math.sin(a)*0.115),rng.uniform(0.035,0.065),rng,gulle2("8d8270",0.5,"dip"))
        for y in (0.292,0.312): boru2([(0.012*s+math.sin(TAU*i/8)*0.060,y+0.012*math.cos(TAU*i/8*2),z-s*0.0+math.cos(TAU*i/8)*0.060) for i in range(8)],0.0085,ip,4,kapali=True,yumusat=False)
    boru2([(0.055,0.300,-0.98),(0.062,0.296,-0.3),(0.058,0.304,0.3),(0.052,0.298,0.96)],lambda t: 0.026-0.004*t,d2,7,adim=2,uc=False)
def sehpa():
    """harbi sehpası: iki çatal dal kazık, üstte sırık, dipte ayak kütüğü. Tokmak 15° yatık gelir (cannon_crew: orta nokta y 1,4, z 0): y 1,10'da z -0,080;
    sırık (y 1,10, z 0,005) altına, dip ucu (y 0,144, z -0,336) kütüğün üstüne oturur. Yerel +z yana yaslanılır."""
    d1 = kabuk2("55442f",soy=0.30,ad="sd1",yum=0.62); d2 = kabuk2("5a4a34",soy=0.95,ad="sd2",yum=0.62); od = mese2("8a6f48",gri=0.45,halka=0.5,ad="kesik"); ip = ip2(ada=0.045,ad="seh"); y = 1.10; z = 0.005
    boru2([(-0.66,y+0.006,z),(-0.33,y-0.004,z+0.003),(0.,y,z),(0.33,y+0.003,z+0.002),(0.68,y-0.004,z)],lambda t: 0.043-0.004*t,d2,9,adim=2,uc=False)
    for s in (-1,1): torna2([(0.042 if s < 0 else 0.039,0.),(0.026,0.008),(0.,0.011)],(0.68 if s > 0 else -0.66,y+(0.006 if s < 0 else -0.004),z),od,(0,0,-90*s),9,aci=60)
    for s in (-1,1):
        x = s*0.46; boru2([(x+0.02*s,-0.22,z+0.05),(x+0.006*s,0.30,z+0.012),(x-0.008*s,0.70,z-0.006),(x,0.99,z+0.002)],lambda t: 0.052-0.007*t,d1,9,adim=2,uc=False)
        boru2([(x,0.95,z-0.004),(x+0.004,1.045,z-0.050),(x+0.008,1.13,z-0.066),(x+0.004,1.235,z-0.088)],lambda t: 0.034-0.008*t,d1,8,adim=2,uc=False); boru2([(x,0.95,z+0.006),(x-0.004,1.045,z+0.052),(x-0.010,1.14,z+0.070),(x-0.012,1.205,z+0.098)],lambda t: 0.031-0.007*t,d1,8,adim=2,uc=False)
        torna2([(0.027,-0.006),(0.018,0.006),(0.,0.009)],(x+0.004,1.235,z-0.088),od,(-12,0,0),8,aci=50); torna2([(0.025,-0.006),(0.017,0.006),(0.,0.009)],(x-0.012,1.205,z+0.098),od,(16,0,0),8,aci=50)
        for a in (24,-24): ca,sa = math.cos(math.radians(a)),math.sin(math.radians(a)); boru2([(x+math.sin(TAU*i/9)*0.052*sa*1.6,y-0.012+math.cos(TAU*i/9)*0.058,z+math.sin(TAU*i/9)*0.078*ca) for i in range(9)],0.0085,ip,4,kapali=True,yumusat=False)
        A,B = Vector((x+0.01*s,0.78,z+0.03)),Vector((x+0.11*s,-0.04,z+0.46)); boru2([tuple(A),tuple((A+B)/2+Vector((0.008,0.012,0))),tuple(B)],lambda t: 0.026-0.004*t,d2,7,adim=1,uc=True)
    boru2([(-0.74,0.064,-0.352),(-0.3,0.071,-0.338),(0.2,0.070,-0.336),(0.72,0.063,-0.346)],lambda t: 0.076-0.006*t,d2,10,adim=2,uc=False)
    for s,x,r_ in ((-1,-0.74,0.076),(1,0.72,0.070)): torna2([(r_,0.),(r_*0.8,0.010),(0.,0.014)],(x,0.064,-0.352 if s < 0 else -0.346),od,(0,0,-90*s),10,aci=60)
    for x in (-0.60,0.58): boru2([(x,-0.15,-0.440),(x+0.01,0.10,-0.436)],lambda t: 0.024-0.004*t,d1,6,uc=True)
def direk():
    """sancak direği: 4,6 m, dibinde taş yığını, üstünde pirinç alem"""
    k = mese2("6d5236",gri=0.45,halka=0.8,ad="dir",camur=0.5,balta=0.6); al = bakir2("9a7a35"); rng = random.Random(8)
    boru2([(0,-0.2,0),(0.012,1.2,0.),(-0.010,2.6,0.008),(0.004,3.9,0.),(0,4.55,0)],lambda t: 0.040-0.014*t,k,9,adim=1,uc=False); torna2([(0.028,4.50),(0.034,4.52),(0.030,4.56),(0.018,4.59),(0.040,4.63),(0.044,4.67),(0.026,4.71),(0.010,4.74),(0.012,4.80),(0.,4.90)],(0,0,0),al,n=12,aci=60)
    for i in range(9): a = TAU*i/9; topak((math.cos(a)*0.17,0.03,math.sin(a)*0.17),rng.uniform(0.06,0.12),rng,gulle2("8d8270",0.5,"dip"))
def _bez_sancak(tohum):
    """üç dilli sancak bezi: direk x=0'da, x 0…1,75 dalgalı; y 0 üst kenar, aşağı 1,05"""
    def f():
        zem,ince_ = (("7c1f1c","c9a34e"),("2f4a33","c9b27a"))[tohum]
        def ek(m):
            d = m.ayir(m.cev); u,v = d[0],d[1]; w = m.vek(u,v,float(tohum)); g = m.gur(w,2.2,5,0.6); g2 = m.gur(w,60.,4,0.7); s1 = m.car(m.mat('SINE',m.car(u,900.)),m.mat('SINE',m.car(v,900.))); a = m.kar(m.ara(g,0.3,0.7),k_(hx(zem),0.78),k_(hx(zem),1.20)); a = m.kar(m.ara(g2,0.40,0.70,0.35,0.),a,k_(hx(zem),0.5))
            ken = m.enb(m.ara(m.mat('ABSOLUTE',m.cik(v,0.085)),0.024,0.028,1.,0.),m.ara(m.mat('ABSOLUTE',m.cik(v,0.965)),0.024,0.028,1.,0.)); cx,cy = m.cik(u,0.66),m.cik(v,0.525); r = m.mat('SQRT',m.top_(m.car(cx,cx),m.car(cy,cy))); cx2 = m.cik(u,0.735); r2 = m.mat('SQRT',m.top_(m.car(cx2,cx2),m.car(cy,cy))); hil = m.car(m.ara(r,0.232,0.236,1.,0.),m.ara(r2,0.186,0.190)); su = m.enb(ken,hil); a = m.kar(m.car(su,m.ara(g2,0.34,0.46,0.55,0.95)),a,hx(ince_)); a = m.kar(m.ara(m.gur(w,5.,5,0.66),0.56,0.72,0.,0.5),a,hx("6a5a45")); a = m.kar(m.car(m.ara(u,0.08,0.0),0.6),a,hx("2a1a12"))
            return m.son(a,0.92,0.,m.top_(m.car(s1,0.0004),m.car(m.cik(g2,0.5),0.0012)),1.0,bevel=0.)
        mt = bir("sancak%d"%tohum,ek); Nx,Nz = 14,6; L,H = 1.75,1.05; bm = bmesh.new(); vs = []
        for i in range(Nx+1):
            for j in range(Nz+1):
                u,v = i/Nx,j/Nz; dil = max(0.,u-0.62)/0.38; b = 1-dil*(0.42*abs(math.sin(v*math.pi*1.5-0.0)) if False else 0.38*(1-abs(2*(v*3%1)-1))); X = u*L*(b if u > 0.62 else 1.); y = -v*H-0.10*u*u*L+0.03*math.sin(u*5); zz = 0.10*u*math.sin(u*8.0+v*0.9+tohum*2)+0.045*u*math.sin(u*15+v*2.5+tohum); vs.append((bm.verts.new((X*0.96,y,zz)),(X,v*H)))
        T_ = {q[0]:q[1] for q in vs}
        for i in range(Nx):
            for j in range(Nz): a,b,c,d = (vs[i*(Nz+1)+j][0],vs[(i+1)*(Nz+1)+j][0],vs[(i+1)*(Nz+1)+j+1][0],vs[i*(Nz+1)+j+1][0]); bm.faces.new((a,b,c,d))
        ekle(bm,mt,eksen=0,ad="bez",cev=lambda f_,l: (*T_[l.vert],1.)); ip = ip2(ada=0.03,ad="kp")
        for v in (0.03,0.35,0.68,0.97): boru2([(0.012,-v*H,0),(-0.03,-v*H+0.01,0.034),(-0.075,-v*H,0.),(-0.03,-v*H-0.01,-0.034)],0.007,ip,3,kapali=True,yumusat=False)
    return f
def kirinti_tas(tohum):
    """yere yarı gömülü taş ve gülle kıymığı öbeği (0,9 m)"""
    def f():
        rng = random.Random(70+tohum); g1 = gulle2("8d8270",0.5,"dip"); g2 = gulle2("a59b8a",0.45,"kir")
        for i in range(9): a = rng.uniform(0,TAU); q = 0.45*rng.random()**0.7; r0 = rng.uniform(0.018,0.050); topak((math.cos(a)*q,r0*0.12,math.sin(a)*q),r0,rng,g2 if i%3 == 0 else g1,0.45,0.65,1 if r0 > 0.036 else 0)
    return f
def kirinti_yonga():
    """balta yongası, kırık kalas ucu, kıymık"""
    rng = random.Random(81); m = mese2("a58558",gri=0.20,halka=0.6,ad="yon",balta=0.3); m2 = mese2("6d5538",gri=0.6,halka=0.9,ad="yon2")
    for i in range(12): a = rng.uniform(0,TAU); q = 0.50*rng.random()**0.7; L_ = rng.uniform(0.05,0.13); levha2([(-L_/2,-0.012),(L_*0.3,-0.018),(L_/2,0.002),(L_*0.2,0.017),(-L_*0.45,0.014)],0.006,(math.cos(a)*q,0.006,math.sin(a)*q),m if i%3 else m2,(90+rng.uniform(-14,14),rng.uniform(0,360),0),pah=0.)
    kalas((0.34,0.06,0.09),(0.12,0.022,-0.10),m2,(0,34,3),pah=0.008,ham=0.008,n=2,tohum=82)
def kirinti_saman(tohum):
    """dökülmüş saman/ot sapları: yere yatık, birkaçı havaya kıvrık"""
    def f():
        rng = random.Random(90+tohum); mt = bir("ot_sm",_otm_s); bm = bmesh.new()
        for _ in range(34):
            a = rng.uniform(0,TAU); q = 0.55*rng.random()**0.6; b = Vector((math.cos(a)*q,0.004+0.010*rng.random(),math.sin(a)*q)); d = rng.uniform(0,TAU); L_ = rng.uniform(0.10,0.30); e = Vector((math.cos(d),rng.uniform(0.,0.10),math.sin(d)))*L_; w = Vector((-math.sin(d),0.35,math.cos(d)))*rng.uniform(0.0025,0.0042); m_ = b+e*0.5+Vector((-math.sin(d)*0.02,0.004,math.cos(d)*0.02))
            v = [bm.verts.new(c) for c in (b-w,b+w,m_+w,m_-w,b+e)]; bm.faces.new((v[0],v[1],v[2],v[3])); bm.faces.new((v[3],v[2],v[4]))
        bm.normal_update()
        for f_ in bm.faces:
            if f_.normal.y < 0: f_.normal_flip()
        ekle(bm,mt,duz=True,eksen=0,ad="saman",cev=lambda f,l: (0.,0.2,0.))
    return f
def _otm_s(m): return m.son(m.kar(m.gur(m.loc,30.,3),hx("b39a5e"),hx("8a7443")),0.85,0.,bevel=0.)
def tahta():
    """atış tahtası: iki kazık, üç enli kalas, iki kuşak; yazı yüzü z +0,113. Yüz x ±0,66, y 1,43…2,27"""
    def is_(m,a,p,me,H):
        w = m.yer; g = m.gur(w,5.,6,0.65); yz = m.mat('GREATER_THAN',m.ayir(w)[2],0.108); a = m.kar(m.car(yz,m.ara(g,0.22,0.46,0.70,0.97)),a,m.kar(0.62,a,m.kar(g,hx("241a12"),hx("3d2c1e")))); tb = m.car(yz,m.ara(m.gur(m.kay(w,m.vek(4.,2.,0.)),3.2,6,0.68),0.50,0.72,0.,0.34)); return m.kar(m.car(tb,0.7),a,hx("a39a88")),m.karf(yz,p,0.80),me,H
    b = giydir(lambda: mese2("6a5238",gri=0.5,halka=1.0,ad="tahta",eski=0.4,ton=1.2),is_); m2 = mese2("6b5338",gri=0.6,halka=0.9,ad="thk",eski=0.4); k = kabuk2("55432f",soy=0.5,ad="thd",yum=0.55); D = demir2(pas=0.7,ad="siv"); od = mese2("94774d",gri=0.45,halka=0.5,ad="ckk")
    for i,(y,h_) in enumerate(((1.567,0.274),(1.850,0.288),(2.138,0.284))): kalas((1.36+0.02*(i%2),h_-0.006,0.034),(0.008*(i-1),y,0.0945),b,(0,0,(-0.25,0.15,0.3)[i]),pah=0.007,ham=0.004,n=5,tohum=500+i)
    for x in (-0.47,0.49): kalas((0.085,0.80,0.040),(x,1.853,0.057),m2,(0,0,1.5*x),pah=0.007,ham=0.004,n=4,tohum=510+int(x*10))
    for x in (-0.47,0.49):
        for y in (1.55,1.85,2.15): civi((x+0.012,y,0.1115),(90,0,0),D,0.011,0.006)
        boru2([(x*1.02,-0.3,-0.005),(x+0.01,0.7,0.),(x-0.008,1.5,-0.012),(x,2.33,-0.006)],lambda t: 0.050-0.010*t,k,8,adim=2,uc=False); torna2([(0.040,-0.015),(0.032,0.004),(0.,0.012)],(x,2.335,-0.006),od,n=8,aci=30)
    kalas((1.18,0.075,0.035),(0.01,0.72,-0.060),m2,(0,0,11),pah=0.007,ham=0.004,n=4,tohum=520)
def ortu():
    """barut fıçılarının üstüne atılmış sığır derisi/yelken bezi örtü. Yerel sıfır: fıçı kümesinin ortası (bak: DEPO_FICI)"""
    P,Nx,Nz = _ortu_coz(); bm = bmesh.new(); vs = [bm.verts.new(p) for p in P]
    for i in range(Nx-1):
        for j in range(Nz-1): bm.faces.new((vs[i*Nz+j],vs[i*Nz+j+1],vs[(i+1)*Nz+j+1],vs[(i+1)*Nz+j]))
    bm.normal_update()
    if sum(f.normal.y for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    ux = {v:(i//Nz,i%Nz) for i,v in enumerate(vs)}; b = giydir(lambda: bez2("968a74",is_=0.0,ad="ort",dokum=620.),lambda m,a,p,me,H: _ortu_kir(m,a,p,me,H)); ekle(bm,b,eksen=0,ad="ortu",cev=lambda f,l: (ux[l.vert][0]*ORT_D+1.,ux[l.vert][1]*ORT_D+1.,1.))
def _ortu_kir(m,a,p,me,H):
    w = m.yer; g = m.gur(w,3.4,6,0.64); a = m.kar(m.ara(g,0.46,0.66,0.,0.50),a,hx("5a432a")); y = m.ayir(w)[1]; cm = m.car(m.ara(m.top_(y,m.car(m.cik(g,0.5),-0.45)),0.02,0.30,1.,0.),0.75); a = m.kar(cm,a,hx("7a6446")); ek = m.ayir(m.cev); dk = m.enb(m.ara(m.mat('ABSOLUTE',m.cik(ek[0],1.62)),0.004,0.010,1.,0.),m.ara(m.mat('ABSOLUTE',m.cik(ek[1],1.80)),0.004,0.010,1.,0.)); a = m.kar(m.car(dk,0.34),a,hx("4a3d2c")); return a,p,me,m.top_(H,m.car(dk,0.0035),m.car(m.cik(m.gur(w,16.,4,0.6),0.5),0.010))
DEPO_FICI = [(-0.03,-0.33,0.),(0.04,0.27,40.)]      # örtünün altındaki dik fıçılar (x, z, dönüş)
ORT_D = 0.048; _ORT = [None]
def _ortu_coz():
    if _ORT[0]: return _ORT[0]
    Nx,Nz = 29,37; rng = np.random.default_rng(5); X = np.zeros((Nx,Nz,3)); X[:,:,0] = (np.arange(Nx)-(Nx-1)/2)[:,None]*ORT_D+0.02; X[:,:,2] = (np.arange(Nz)-(Nz-1)/2)[None,:]*ORT_D+0.05; X[:,:,1] = 0.74+0.06*rng.random((Nx,Nz))+0.05*np.sin(np.arange(Nx)*0.95)[:,None]*np.cos(np.arange(Nz)*0.80)[None,:]; a = 0.07; x,z = X[:,:,0].copy(),X[:,:,2].copy(); X[:,:,0] = x*math.cos(a)-z*math.sin(a); X[:,:,2] = x*math.sin(a)+z*math.cos(a); V = np.zeros_like(X)
    R_,Hh = 0.298,0.704
    def carp(X):
        for bx,bz,_ in DEPO_FICI:
            dx,dz = X[:,:,0]-bx,X[:,:,2]-bz; r = np.sqrt(dx*dx+dz*dz)+1e-9; ic_ = (r < R_)&(X[:,:,1] < Hh); yan = R_-r; ust = Hh-X[:,:,1]; u = ic_&(ust <= yan); y = ic_&~u; X[u,1] = Hh; X[y,0] += (dx/r*yan)[y]; X[y,2] += (dz/r*yan)[y]
        X[:,:,1] = np.maximum(X[:,:,1],0.012); return X
    for it in range(900):
        V *= 0.965; V[:,:,1] -= 9.8*0.008; O = X.copy(); X = X+V*0.008
        for _ in range(7):
            for (A,B,L) in ((np.s_[:-1,:],np.s_[1:,:],1.),(np.s_[:,:-1],np.s_[:,1:],1.),(np.s_[:-1,:-1],np.s_[1:,1:],2**0.5),(np.s_[:-1,1:],np.s_[1:,:-1],2**0.5),(np.s_[:-2,:],np.s_[2:,:],2.),(np.s_[:,:-2],np.s_[:,2:],2.)):
                d = X[B]-X[A]; l = np.linalg.norm(d,axis=2,keepdims=True)+1e-9; w = 0.5 if L == 1. else (0.07 if L < 1.5 else 0.003); c = d*(1-L*ORT_D/l)*0.5*w; dA = np.zeros_like(X); dA[A] += c; dA[B] -= c; X = X+dA
            X = carp(X)
        V = (X-O)/0.008; yr = X[:,:,1] < 0.02; V[yr] *= 0.3
    _ORT[0] = ([tuple(p) for p in X.reshape(-1,3)],Nx,Nz); return _ORT[0]
def ortu_fici():
    """yalnız önizleme: örtünün altındaki fıçılar"""
    for x,z,a in DEPO_FICI:
        with ic((x,0,z),(0,a,0)): ES.fici(False)
def balyoz():
    """Urban'ın balyozu: el yerelinde (kök üst avuç, +Z sap boyunca aşağı); baş yan yatık, tabanı z 1,055'te yere basar"""
    D = demir2("35322e",pas=0.30,ad="bly",asin=1.6); sp = mese2("8d6f46",gri=0.18,halka=0.7,ad="sap",balta=0.6,yag=()); ip = ip2(ada=0.045,ad="bly")
    boru2([(0.,0.,-0.165),(0.002,0.001,0.12),(-0.003,0.001,0.45),(0.002,-0.001,0.75),(0.,0.,0.955)],lambda t: 0.0205+0.0035*math.cos(6.2832*t)+0.003*t,sp,10,adim=2)
    torna2([(0.,0.),(0.018,0.004),(0.0235,0.014),(0.022,0.030)],(0.,0.,-0.182),sp,(90,0,0),10,aci=50)
    torna2([(0.,-0.128),(0.036,-0.126),(0.049,-0.118),(0.051,-0.092),(0.045,-0.080),(0.045,-0.034),(0.050,-0.026),(0.050,0.026),(0.045,0.034),(0.045,0.080),(0.052,0.092),(0.050,0.118),(0.037,0.126),(0.,0.128)],(0.,0.,1.002),D,(0,0,90),12,aci=28,dv=lambda t,y,q: q*(1+0.035*NS(Vector((math.cos(t)*2,y*18,math.sin(t)*2)))))
    for i in range(7): z = 0.895+i*0.0125; boru2([(math.cos(TAU*k/12)*0.0285,math.sin(TAU*k/12)*0.0285,z+0.004*math.sin(TAU*k/12)) for k in range(12)],0.0066,ip,4,kapali=True,yumusat=False)
LISTE = {"Kup":_parca(kup),"SuFicisi":_parca(su_ficisi),"IriGulleA":_parca(iri_gulle(1)),"IriGulleB":_parca(iri_gulle(2)),"IriGulleC":_parca(iri_gulle(3)),"GulleYatagi":_parca(gulle_yatagi),"Sehpa":_parca(sehpa),"Mesale":_parca(mesale),"CitKazikA":_parca(cit_kazik(1)),"CitKazikB":_parca(cit_kazik(2)),"CitKazikC":_parca(cit_kazik(3)),"CitIpA":_parca(cit_ip((0.10,0.07))),"CitIpB":_parca(cit_ip((0.05,0.13))),"Direk":_parca(direk),"SancakA":_parca(_bez_sancak(0)),"SancakB":_parca(_bez_sancak(1)),"Tahta":_parca(tahta),"KirintiTasA":_parca(kirinti_tas(1)),"KirintiTasB":_parca(kirinti_tas(2)),"KirintiYonga":_parca(kirinti_yonga),"KirintiSamanA":_parca(kirinti_saman(1)),"KirintiSamanB":_parca(kirinti_saman(2)),"Ortu":_parca(ortu),"FiciSade":_parca(fici_sade),"SehpaYatik":_parca(sehpa_yatik),"_OrtuFici":ortu_fici}
def _halka_ip(rx, rz, y, rng, ip, rr=0.021, n=24, e=(0.,0.)):
    boru2([(e[0]+math.cos(TAU*k/n)*rx*(1+rng.uniform(-0.018,0.018)),y+rng.uniform(-0.004,0.004),e[1]+math.sin(TAU*k/n)*rz*(1+rng.uniform(-0.018,0.018))) for k in range(n)],rr,ip,6,kapali=True,yumusat=False)
def halat_yer():
    """yere yığılmış çekme halatı: üç kat kangal, ucu toprağa uzanır"""
    ip = ip2("84704e",ada=0.050,ad="hy"); rng = random.Random(77)
    for kat,(rs_,y) in enumerate((((0.46,0.415,0.37,0.325),0.020),((0.438,0.392,0.347),0.056),((0.42,0.374),0.092))):
        for i,q in enumerate(rs_): _halka_ip(q,q*0.93,y,rng,ip,e=(rng.uniform(-0.012,0.012),rng.uniform(-0.012,0.012)))
    boru2([(0.40,0.112,0.05),(0.36,0.120,0.24),(0.20,0.118,0.40),(-0.10,0.105,0.47),(-0.38,0.050,0.52),(-0.60,0.021,0.62),(-0.80,0.020,0.86),(-0.78,0.020,1.14),(-0.98,0.021,1.36),(-1.25,0.020,1.40)],0.021,ip,6,adim=4)
    for i in range(5): z = i*0.012; boru2([(-1.19-z,0.021+0.026*math.cos(TAU*k/8),1.395+0.026*math.sin(TAU*k/8)) for k in range(8)],0.006,ip,4,kapali=True,yumusat=False)
def halat_kangal():
    """duvara asılı kangal: ağaç çivide, belinden sarılmış. Kök çivinin dibi, +Z odaya"""
    ip = ip2("84704e",ada=0.050,ad="hy"); rng = random.Random(78); sp = mese2("8d6f46",gri=0.3,halka=0.7,ad="sap",balta=0.6)
    boru2([(0,0,-0.02),(0,0.008,0.07),(0,0.022,0.135)],lambda t: 0.017-0.003*t,sp,8,adim=1)
    for i in range(6):
        w,h,z = 0.120+0.014*(i%3)+rng.uniform(-.006,.006),0.275+0.022*(i%4)+rng.uniform(-.01,.01),0.026+0.016*i
        boru2([(math.sin(TAU*k/22)*w*(1-0.42*max(0.,math.cos(TAU*k/22))**2)+rng.uniform(-.004,.004),0.030-h+math.cos(TAU*k/22)*h,z*(0.75+0.25*math.cos(TAU*k/22))+rng.uniform(-.003,.003)) for k in range(22)],0.0145,ip,6,kapali=True,yumusat=False)
    for i in range(6): y = -0.13-i*0.024; boru2([(math.cos(TAU*k/12)*(0.098-0.004*abs(i-2.5)),y+0.008*math.sin(TAU*k/12),0.060+math.sin(TAU*k/12)*0.066) for k in range(12)],0.0125,ip,5,kapali=True,yumusat=False)
def kirba():
    """asılı deri su kırbası: kök çivinin dibi"""
    d = deri2("5a3a22",ad="krb"); sp = mese2("8d6f46",gri=0.3,halka=0.7,ad="sap",balta=0.6); ip = ip2(ada=0.045,ad="krb")
    boru2([(0,0,-0.02),(0,0.008,0.06),(0,0.020,0.115)],lambda t: 0.015-0.003*t,sp,8,adim=1)
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=18,v_segments=14,radius=1.0)
    for v in bm.verts:
        q = v.co.copy(); t = (q.z+1)/2; r_ = math.sin(math.pi*min(1.,t*1.12+0.02))**0.62*(1.05-0.62*t) if t < 0.90 else 0.17; n_ = NS(q*1.7+Vector((3,1,0)))
        a = math.atan2(q.y,q.x); v.co = Vector((math.cos(a)*r_*0.165*(1+0.10*n_),-0.23+q.z*0.215,-math.sin(a)*r_*0.095*(1+0.14*n_)))
    ekle(bm,d,(0,-0.10,0.095),(0,0,8),ad="kirba")
    torna2([(0.030,0.),(0.034,0.012),(0.031,0.05),(0.036,0.062),(0.028,0.070),(0.,0.066)],(0.012,-0.125,0.095),sp,(0,0,-6),10,aci=40)
    for i in range(4): boru2([(0.012+math.cos(TAU*k/10)*0.036,-0.128+i*0.009,0.095+math.sin(TAU*k/10)*0.036) for k in range(10)],0.005,ip,4,kapali=True,yumusat=False)
    boru2([(0.115,-0.30,0.10),(0.095,-0.12,0.10),(0.018,0.022,0.078),(-0.018,0.022,0.078),(-0.095,-0.13,0.10),(-0.118,-0.31,0.10)],0.0085,d,5,adim=4)
def tomruk():
    """gülleyi ve kızağı üstünde yürüttükleri yuvarlak ağaç: 1,55 m, ezik ve cilalı"""
    m = mese2("7d6242",gri=0.42,halka=1.0,ad="tmr",balta=0.8); od = mese2("8a6c44",gri=0.45,halka=1.0,ad="ytk")
    boru2([(0.,0.094,-0.775),(0.006,0.096,-0.3),(-0.004,0.095,0.3),(0.,0.092,0.775)],lambda t: 0.098-0.006*t,m,14,adim=2,uc=False)
    for s in (-1,1): torna2([(0.098 if s < 0 else 0.092,0.),(0.088,0.010),(0.05,0.015),(0.,0.016)],(0.,0.094 if s < 0 else 0.092,s*0.775),od,(90*s,0,0),14,aci=50)
def kurek_yer():
    """yere bırakılmış ağaç kürek: ağzı demir çevrili"""
    sp = mese2("8d6f46",gri=0.25,halka=0.7,ad="sap",balta=0.6); D = demir2("35322e",pas=0.55,ad="krk")
    boru2([(0.,0.045,-0.95),(0.004,0.050,-0.4),(0.,0.052,0.1),(0.,0.040,0.36)],lambda t: 0.0165+0.002*t,sp,8,adim=2)
    levha2([(-0.030,0.),(0.030,0.),(0.050,0.05),(0.105,0.09),(0.112,0.26),(0.100,0.335),(-0.100,0.335),(-0.112,0.26),(-0.105,0.09),(-0.050,0.05)],0.022,(0.,0.046,0.28),sp,(97,0,0),pah=0.006)
    levha2([(-0.122,0.),(0.122,0.),(0.118,0.10),(0.092,0.128),(0.,0.138),(-0.092,0.128),(-0.118,0.10)],0.013,(0.,0.012,0.530),D,(97,0,0),pah=0.004)
ALET = {"Balyoz":_parca(balyoz),"HalatYer":_parca(halat_yer),"HalatKangal":_parca(halat_kangal),"Kirba":_parca(kirba),"Tomruk":_parca(tomruk),"KurekYer":_parca(kurek_yer)}
