# ordugah4.py — F1: mutfak tezgâhının üstü. Kök tezgâhın ortası, y 0 = tezgâh yüzü (0,900). Kadri arkada (-z), oyuncu önde (+z). 1453: domates, biber, patates, mısır YOK.
from ordugah3 import *
from ordugah3 import _orgu_bas
from batarya2 import _parca

def _loft_eksen(P, R_, mt, n=12, kap=True, yas=1.0, ad="g", dv=None):
    """merkez çizgisi P, yarıçap R_ olan gövde (patlıcan, havuç)"""
    bm = bmesh.new(); hal = []
    for i,(p,r_) in enumerate(zip(P,R_)):
        d = (Vector(P[min(i+1,len(P)-1)])-Vector(P[max(0,i-1)])).normalized(); u = d.cross(Vector((0,1,0))); u = u.normalized() if u.length > 1e-3 else Vector((1,0,0)); v = u.cross(d)
        hal.append([bm.verts.new((Vector(p)+(u*math.cos(TAU*k/n)+v*math.sin(TAU*k/n)*yas)*r_*(1+(dv(TAU*k/n,i) if dv else 0.)))[:]) for k in range(n)])
    for a,b in zip(hal,hal[1:]):
        for k in range(n): j = (k+1)%n; bm.faces.new((a[k],a[j],b[j],b[k]))
    if kap: bm.faces.new(hal[-1]); bm.faces.new(hal[0][::-1])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return keskin(ekle(bm,mt,ad=ad,eksen=0),70)
def patlican(p, a, L=0.21, eg=0.05, s=1.0):
    m = meyve("patl","170d1c","2c1428",0.20,7.,damar=0.25,kab=0.0008); y = meyve("patsap","39411f","5a6230",0.6,30.,damar=0.8); N = 13
    with ic(p,(0,a,0)):
        P = [(L*(i/(N-1)-0.5),0.036*s+0.004,eg*math.sin(math.pi*i/(N-1))) for i in range(N)]; R_ = [s*q for q in (0.004,0.018,0.026,0.031,0.034,0.036,0.037,0.036,0.033,0.028,0.022,0.017,0.013)]; R_[0] = 0.010*s
        _loft_eksen(P,R_,m,16)
        e = Vector(P[-1]); _loft_eksen([(e+Vector((-0.028,0,0.004)))[:],(e+Vector((-0.010,0,0.)))[:],(e+Vector((0.004,0,0)))[:]],[0.024*s,0.020*s,0.009*s],y,10,dv=lambda t,i: 0.16*math.cos(5*t) if i == 0 else 0.); boru2([e[:],(e+Vector((0.020,0.004,-0.002)))[:],(e+Vector((0.038,0.012,0.003)))[:]],0.0050*s,y,6,adim=1)
def sogan(p, r_=0.036, a=0., yat=35, h="s"):
    m = meyve("sogan","8a4a22","c98a4a",0.32,9.,damar=0.9)
    with ic((p[0],p[1]+r_*0.90,p[2]),(yat,a,0)): torna2([(0.,-0.90*r_),(0.16*r_,-0.94*r_),(0.45*r_,-0.80*r_),(0.84*r_,-0.46*r_),(1.0*r_,-0.02*r_),(0.90*r_,0.42*r_),(0.52*r_,0.76*r_),(0.20*r_,1.00*r_),(0.13*r_,1.28*r_),(0.17*r_,1.52*r_)],(0,0,0),m,n=18,aci=70,dv=lambda t,y,q: q*(1+0.02*math.sin(5*t)))
def yaprak(P, w, mt, kv=0.02):
    """kıvrık yaprak: orta çizgi P, en w (m)"""
    bm = bmesh.new(); g = []; n = len(P)
    for i,p in enumerate(P):
        t = i/(n-1); d = (Vector(P[min(i+1,n-1)])-Vector(P[max(0,i-1)])).normalized(); u = d.cross(Vector((0,1,0))); u = u.normalized() if u.length > 1e-3 else Vector((1,0,0)); e = w*math.sin(math.pi*min(1.,0.08+t*0.92))**0.7; g.append([bm.verts.new((Vector(p)+u*e*k+Vector((0,kv*abs(k)*(1 if abs(k) < 0.9 else 0.4)+0.004*math.sin(i*2.3+k*4),0)))[:]) for k in (-1,-0.5,0,0.5,1)])
    for a,b in zip(g,g[1:]):
        for k in range(4): bm.faces.new((a[k],a[k+1],b[k+1],b[k]))
    bmesh.ops.solidify(bm,geom=bm.faces[:],thickness=0.0015); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,mt,ad="yaprak",eksen=1),80)
def havuc_demet(p, a, rng, n=5):
    """mor ve sarı havuç demeti (turuncu havuç bu çağda yok), yapraklı, sicimle bağlı"""
    mo = meyve("havmor","3f1a30","6b2f45",0.50,10.,damar=0.6); sa = meyve("havsar","a8782a","d6a850",0.50,10.,damar=0.6); ye = meyve("havyap","2f3d18","5d7030",0.7,30.,damar=0.6); ip = ip2(ada=0.04,ad="hv")
    with ic(p,(0,a,0)):
        for i in range(n):
            k = i-(n-1)/2; L = rng.uniform(0.15,0.19); r_ = rng.uniform(0.013,0.018); y0 = r_+0.002+(0.022 if i%2 else 0.); N = 9; P = [(0.02-L*q/(N-1),y0-0.010*(q/(N-1))*(i%2),k*0.024*(1+0.6*q/(N-1))+0.006*math.sin(q*0.9+i)) for q in range(N)]
            _loft_eksen(P,[r_*0.75,r_]+[r_*(1-0.88*(q/(N-1))**1.15) for q in range(2,N)],mo if i%3 else sa,10,dv=lambda t,j: 0.05*math.sin(j*2.7+t))
            for q in range(4): z = k*0.024; dz = rng.uniform(-0.05,0.05); Lp = rng.uniform(0.10,0.19); boru2([(0.018,y0+0.004,z),(0.018+Lp*0.5,y0+0.030+rng.uniform(0,0.03),z*0.7+dz*0.5),(0.018+Lp,y0+rng.uniform(0.0,0.03),z*0.6+dz)],lambda t: 0.0030-0.0014*t,ye,5,adim=3); [yaprak([(0.018+Lp*(0.55+0.13*s),y0+0.026-0.006*s,z*0.65+dz*(0.6+0.15*s)),(0.018+Lp*(0.62+0.13*s),y0+0.024-0.007*s,z*0.65+dz*(0.6+0.15*s)+0.018*(-1)**s),(0.018+Lp*(0.70+0.13*s),y0+0.012-0.004*s,z*0.65+dz*(0.6+0.15*s)+0.034*(-1)**s)],0.0085,ye,0.003) for s in range(4)]
        boru2([(0.035,0.022+0.030*math.cos(TAU*i/12),0.045*math.sin(TAU*i/12)) for i in range(12)],0.0032,ip,4,kapali=True,yumusat=False)
def lahana(p, r_=0.095):
    """dış yaprakları açılmış baş lahana"""
    m = meyve("lah","6d8048","a3b272",0.50,7.,damar=0.3,kab=0.003); d = meyve("lahd","465a2c","76894a",0.55,9.,damar=0.5,kab=0.004)
    with ic(p):
        torna2([(0.,0.),(0.45*r_,0.03*r_),(0.85*r_,0.40*r_),(1.0*r_,0.95*r_),(0.86*r_,1.45*r_),(0.50*r_,1.75*r_),(0.,1.84*r_)],(0,0,0),m,n=20,aci=80,dv=lambda t,y,q: q*(1+0.035*math.sin(3*t+y*20)+0.02*math.sin(7*t)))
        for i in range(8):
            a0 = i*2.4; bm = bmesh.new(); g = []; ac = 0.035+0.045*(i%3)
            for u in range(7):
                st = []
                for v in range(7):
                    f = u/6; w = (v/6-0.5)*2; th = a0+w*0.85*(0.55+0.6*math.sin(math.pi*min(1.,f*0.9+0.05))); ph = f*2.0; rr = r_*(1.03+0.025*i/8)+ac*max(0.,f-0.35)*1.3+0.010*abs(w)**3*math.sin(u*2.+v*3.+i); st.append(bm.verts.new((math.cos(th)*rr*math.sin(min(ph,1.75)+0.05),r_*0.93-math.cos(ph)*r_*0.93+0.006*math.sin(w*9+i)*f,math.sin(th)*rr*math.sin(min(ph,1.75)+0.05))))
                g.append(st)
            for u in range(6):
                for v in range(6): bm.faces.new((g[u][v],g[u][v+1],g[u+1][v+1],g[u+1][v]))
            bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=0.0008); bmesh.ops.solidify(bm,geom=bm.faces[:],thickness=0.0022); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,d if i%2 else m,ad="lyap",eksen=1),80)
def somun(p, a, r_=0.105, h=0.058, cizik=True):
    """yuvarlak somun: kabarık, üstünde dört çizik"""
    m = ekmek2(); N = 30
    with ic(p,(0,a,0)):
        def dv(t,y,q): return q*(1+0.03*math.sin(2*t+a)+0.035*NS(Vector((math.cos(t)*1.6+a,y*20,math.sin(t)*1.6))))
        torna2([(0.,0.),(0.80*r_,0.),(0.96*r_,0.10*h),(1.0*r_,0.30*h),(0.955*r_,0.58*h),(0.82*r_,0.80*h),(0.60*r_,0.93*h),(0.30*r_,0.985*h),(0.,1.0*h)],(0,0,0),m,n=N,aci=80,dv=dv)
        if cizik:
            ie = bir("ekic",lambda m: m.son(m.kar(m.gur(m.yer,60.,5,0.7),hx("a87a42"),hx("dcb983")),0.92,0.,m.car(m.gur(m.yer,90.,4,0.7),0.004),1.0,bevel=0.))
            for i in range(3):
                z = (i-1)*r_*0.42; L = r_*(0.62 if i != 1 else 0.80); yb = lambda x,z: h*(1-0.10*(math.hypot(x,z)/r_/0.6)**2-0.24*max(0.,math.hypot(x,z)/r_-0.6)/0.4); _loft_eksen([(L*(q/6-0.5)*1.5,yb(L*(q/6-0.5)*1.5,z)-0.0045,z) for q in range(7)],[0.0015,0.0060,0.0088,0.0095,0.0088,0.0060,0.0015],ie,7,ad="ciz")
def kase(p, r_, h, mt, ic_mt, dol=0.72, kub=0.0, n=26):
    """ağzı açık kap; ic_mt: içindeki, dol: doluluk, kub: tümsek"""
    with ic(p):
        torna2([(0.,0.),(0.50*r_,0.),(0.55*r_,0.06*h),(0.72*r_,0.28*h),(0.90*r_,0.64*h),(0.97*r_,0.94*h),(1.02*r_,1.0*h),(0.985*r_,1.015*h),(0.93*r_,0.95*h),(0.85*r_,0.64*h),(0.70*r_,0.34*h)],(0,0,0),mt,n=n,aci=60); q = (0.70+0.23*min(1.,dol))*r_; pr = [(q,h*dol)]+[(q*(1-i/5),h*dol+kub*(1-(1-i/5)**2)) for i in range(1,5)]+[(0.,h*dol+kub)]; torna2(pr,(0,0,0),ic_mt,n=n,aci=80,dv=lambda t,y,q_: q_*(1+0.04*NS(Vector((math.cos(t)*2,y*40,math.sin(t)*2)))) if kub else q_)
def baharat(ad, h, h2):
    return bir("bah"+ad,lambda m: m.son(m.kar(m.gur(m.yer,120.,5,0.75),hx(h),hx(h2)),0.95,0.,m.top_(m.car(m.gur(m.yer,160.,4,0.75),0.003),m.car(m.gur(m.yer,22.,3),0.008)),1.0,bevel=0.))
def bicak(p, a, D, sp):
    with ic(p,(0,a,0)):
        levha2([(0.0,-0.018),(0.16,-0.020),(0.215,0.004),(0.205,0.014),(0.0,0.014)],0.0026,(0,0.0035,0),D,(90,0,0),pah=0.0007); boru2([(-0.115,0.013,0.),(-0.06,0.014,-0.001),(0.0,0.010,0.)],lambda t: 0.0115-0.002*math.sin(t*math.pi),sp,8,adim=2)
def bez_serili(L, W, p, a, h="8a8064", cz="6d2a24"):
    """tezgâha serilmiş kırışık keten bez; iki ucunda kızıl çizgi"""
    def f(m):
        c = hx(h); d = m.ayir(m.cev); w = m.vek(d[0],d[1],0.); g = m.gur(w,8.,5,0.6); g2 = m.gur(w,60.,4,0.7); s1 = m.car(m.mat('SINE',m.car(d[0],1500.)),m.mat('SINE',m.car(d[1],1500.))); a_ = m.kar(m.ara(g,0.3,0.7),k_(c,0.75),k_(c,1.15)); a_ = m.kar(m.ara(g2,0.42,0.68,0.3,0.),a_,k_(c,0.5)); q = m.mat('ABSOLUTE',m.cik(m.mat('ABSOLUTE',d[0]),L*0.5-0.035)); a_ = m.kar(m.car(m.enb(m.ara(q,0.0045,0.0060,1.,0.),m.car(m.ara(m.mat('ABSOLUTE',m.cik(q,0.011)),0.0014,0.0022,1.,0.),1.)),0.8),a_,hx(cz)); a_ = m.kar(m.car(m.ara(m.gur(w,5.,5),0.58,0.70),0.5),a_,hx("5b4326"))
        return m.son(a_,0.94,0.,m.top_(m.car(s1,0.00025),m.car(m.cik(g2,0.5),0.0010)),1.0,bevel=0.)
    mt = bir("bzs"+h+cz,f); Nx,Nz = 26,16; bm = bmesh.new(); g = []; T_ = {}
    yk = lambda x,z: 0.0035+0.0095*max(0.,NS(Vector((x*9.+z*3.,z*7.,1.))))+0.008*max(0.,math.sin(x*21+z*13+2*NS(Vector((x*5,z*5,3.)))))**2
    for i in range(Nx+1):
        st = []
        for j in range(Nz+1): x,z = L*(i/Nx-0.5),W*(j/Nz-0.5); v = bm.verts.new((x*(1+0.03*NS(Vector((z*8,1.,1.)))),yk(x,z),z*(1+0.05*NS(Vector((x*8,2.,1.)))))); T_[v] = (x,z,1.); st.append(v)
        g.append(st)
    for i in range(Nx):
        for j in range(Nz): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
    bm.normal_update(); [bmesh.ops.reverse_faces(bm,faces=bm.faces) for _ in (0,) if sum(f.normal.y for f in bm.faces) < 0]
    with ic(p,(0,a,0)): ekle(bm,mt,eksen=0,ad="bez",cev=lambda f_,l: T_[l.vert])
def dograma():
    """Kadri'nin kesme tahtası: 0,55 x 0,03 x 0,28, kökü tahtanın yeri (0; 0; -0,28); yarım soğan, dilimler, doğranmış öbek, et"""
    rng = random.Random(61); th = yagli2("9a744a"); so = meyve("soganic","d8cfa8","f1ebd2",0.35,40.,damar=0.7,kab=0.001); sg = meyve("sogan","8a4a22","c98a4a",0.32,9.,damar=0.9); Z = -0.28
    kalas((0.56,0.030,0.285),(0,-0.010,Z),th,(0,4,0),pah=0.007,ham=0.002,n=6,tohum=120); y = 0.005
    # yarım soğan (düz yüzü yukarı bakan ve yan)
    for (x,z,a,yt) in ((-0.20,Z+0.045,20,0),(-0.165,Z-0.060,130,62)):
        with ic((x,y+0.002,z),(yt,a,0)):
            r_ = 0.037; torna2([(0.,0.),(0.30*r_,0.02*r_),(0.75*r_,0.28*r_),(0.98*r_,0.72*r_),(1.0*r_,0.93*r_)],(0,0,0),sg,n=18,aci=80); torna2([(1.0*r_,0.93*r_),(0.97*r_,0.97*r_),(0.,0.97*r_)],(0,0,0),so,n=18,aci=40)
            for q in (0.80,0.60,0.40,0.20): torna2([((q+0.03)*r_,0.970*r_),(q*r_,0.995*r_),((q-0.05)*r_,0.970*r_)],(0,0,0),so,n=16,aci=80)
    for k in range(6):      # halka dilimler: yaslanmış
        with ic((0.045+k*0.017,y+0.024,Z+0.012+(k%2)*0.012),(8,-88+k*3,72-k*4)): r_ = 0.034-0.0015*k; [torna2([((q)*r_,-0.0016),((q+0.075)*r_,-0.0014),((q+0.075)*r_,0.0014),(q*r_,0.0016)],(0,0,0),so,n=16,kapali=True,aci=40) for q in (0.90,0.66,0.42,0.18)]
    for k in range(70): a = rng.uniform(0,TAU); q = 0.048*math.sqrt(rng.random()); h = 0.018*max(0.,1-q/0.05); kutu((rng.uniform(0.007,0.013),rng.uniform(0.0025,0.005),rng.uniform(0.006,0.011)),(0.195+math.cos(a)*q*1.1,y+0.004+h*rng.random(),Z-0.045+math.sin(a)*q),so,(rng.uniform(-30,30),rng.uniform(0,360),rng.uniform(-30,30)),pah=0.001,seg=1)
    for k in range(9): kutu((0.010,0.002,0.008),(rng.uniform(-0.09,0.24),y+0.003,Z+rng.uniform(-0.10,0.11)),so,(rng.uniform(-10,10),rng.uniform(0,360),0),pah=0.0006,seg=1)
def sofra_sol():
    """tezgâhın solu: bez üstünde üç somun, bakır lenger dolusu kuşbaşı et, yayvan sepette soğan"""
    rng = random.Random(62); bk = bakir2("9a6040"); et = meyve("cigetf1","5c1712","93362a",0.32,34.,damar=0.8,kab=0.002); yg = meyve("cigyag","c9a58c","e6d2ba",0.4,20.); sp = orgu(20,0.17,0.019,ad="ssp"); D = demir2("5a5853",pas=0.25,ad="bic"); s_ = mese2("6d4a2a",gri=0.1,halka=0.6,ad="bsap")
    bez_serili(0.50,0.36,(-0.82,0.,0.17),-7)
    somun((-0.93,0.006,0.17),20,0.108,0.060); somun((-0.715,0.006,0.215),-35,0.100,0.056); somun((-0.815,0.060,0.155),75,0.102,0.058)
    kase((-0.43,0.,0.06),0.128,0.070,bk,et,0.55,0.012)
    for i in range(46):
        a = rng.uniform(0,TAU); q = 0.092*math.sqrt(rng.random()); h = 0.050+0.035*max(0.,1-(q/0.10)**2)*rng.uniform(0.5,1.); s = rng.uniform(0.022,0.034); kutu((s,s*0.8,s*rng.uniform(0.9,1.3)),(-0.43+math.cos(a)*q,h,0.06+math.sin(a)*q),et if rng.random() < 0.84 else yg,(rng.uniform(-40,40),rng.uniform(0,360),rng.uniform(-40,40)),pah=0.006,seg=2)
    # yayvan söğüt sepet: soğan dolu
    with ic((-0.98,0.,-0.235)):
        torna2([(0.,0.004),(0.130,0.002),(0.160,0.030),(0.182,0.082),(0.190,0.090),(0.184,0.100),(0.172,0.092),(0.150,0.034),(0.125,0.012),(0.,0.012)],(0,0,0),sp,n=28,aci=70); boru2([(math.cos(TAU*i/26)*0.183,0.092+0.003*math.sin(i*2.6),math.sin(TAU*i/26)*0.183) for i in range(26)],0.0085,kabuk2("6a5233",soy=0.4,ad="spk",yum=0.5),6,kapali=True,yumusat=False)
        for i in range(22): a = i*2.4; q = 0.030*math.sqrt(i); h = 0.020+0.052*max(0.,1-(q/0.15)**2)+(0.018 if i < 7 else 0.); sogan((math.cos(a)*q,h-0.010,math.sin(a)*q),rng.uniform(0.031,0.038),rng.uniform(0,360),rng.uniform(15,75))
    sogan((-0.60,0.,-0.27),0.037,40,48); sogan((-0.68,0.,-0.33),0.034,200,60)
    sr = meyve("sarim","cfc4ae","efe8d8",0.6,14.,damar=0.5)
    for x,z,a in ((-0.50,-0.24,20),(-0.455,-0.275,120)):
        with ic((x,0.024,z),(30,a,0)): torna2([(0.,-0.022),(0.014,-0.022),(0.026,-0.010),(0.028,0.002),(0.018,0.018),(0.007,0.030),(0.005,0.055)],(0,0,0),sr,n=16,aci=70,dv=lambda t,y,q: q*(1+0.07*abs(math.cos(4*t))))
    bicak((-0.40,0.,0.285),12,D,s_)
def sofra_sag():
    """tezgâhın sağı: patlıcanlar, mor havuç demeti, lahana, üç baharat çanağı, nohut torbası, bakır maşrapa"""
    rng = random.Random(63); km = kil2("8a5a3c",ad="kase"); bk = bakir2("9a6040"); nh = meyve("nohut","b98f45","d9b56c",0.6)
    patlican((0.70,0.,0.245),14,0.225,0.040,1.05); patlican((0.74,0.,0.150),-9,0.205,-0.034,1.0); patlican((0.93,0.,0.225),62,0.200,0.030,0.95); patlican((0.79,0.062,0.200),20,0.195,0.03,0.92)
    havuc_demet((0.60,0.,-0.16),156,rng,6); lahana((0.99,0.,-0.215),0.098)
    for x,z,b_ in ((0.335,0.235,baharat("sum","4a0f12","7a2420")),(0.435,0.170,baharat("kim","5a4420","8c7038")),(0.325,0.120,baharat("krb","17130f","3a322a"))): kase((x,0.,z),0.050,0.034,km,b_,0.70,0.014,n=20)
    b = bez2("9a8258",is_=0.0,ad="nht",dokum=900.)
    with ic((0.42,0.,-0.27)):
        torna2([(0.,0.),(0.055,0.),(0.080,0.018),(0.088,0.050),(0.080,0.078),(0.085,0.090),(0.098,0.094),(0.100,0.104),(0.086,0.108),(0.072,0.098),(0.070,0.080)],(0,0,0),b,n=22,aci=80,dv=lambda t,y,q: q*(1+0.05*math.sin(3*t)+0.03*math.sin(7*t+y*40))); torna2([(0.072,0.082),(0.05,0.094),(0.,0.100)],(0,0,0),nh,n=16,aci=80)
        for i in range(60): a = i*2.4; q = 0.0088*math.sqrt(i); topak((math.cos(a)*q,0.101-1.9*q*q*3,math.sin(a)*q),0.0066,rng,nh,sub=1)
    for i in range(16): topak((rng.uniform(0.20,0.55),0.0055,rng.uniform(-0.20,0.10)),0.0062,rng,nh,sub=1)
    with ic((0.60,0.,0.03)):      # maşrapa
        torna2([(0.,0.),(0.040,0.),(0.052,0.012),(0.056,0.040),(0.046,0.070),(0.038,0.092),(0.044,0.112),(0.049,0.118),(0.044,0.119),(0.034,0.092),(0.042,0.068),(0.050,0.040),(0.,0.030)],(0,0,0),bk,n=24,aci=60); boru2([(0.043,0.104,0.),(0.076,0.100,0.),(0.084,0.066,0.),(0.055,0.034,0.)],0.0048,bk,7,adim=3)
def erzak_yer():
    """tezgâhın yanında yerde: iki yayvan küfe (pırasa/kuru soğan ve lahana), bakır güğüm. Kök küfelerin ortası, 1,3 x 0,6"""
    rng = random.Random(64); sp = orgu(18,0.27,0.030,ad="kfy"); kn = kabuk2("6a5233",soy=0.4,ad="spk",yum=0.5); bk = kazan2("8a5536",-1.0,ad="gug"); pr = meyve("pirasa","8d9a5e","dfe0c0",0.5,12.,damar=1.0); py = meyve("pirasay","2f4522","557038",0.55,20.,damar=1.0)
    for cx,cz,tur in ((-0.36,0.02,0),(0.24,-0.06,1)):
        with ic((cx,0,cz)):
            torna2([(0.,0.01),(0.205,0.005),(0.235,0.06),(0.265,0.18),(0.285,0.285),(0.292,0.300),(0.280,0.310),(0.262,0.285),(0.240,0.18),(0.21,0.06)],(0,0,0),sp,n=28,aci=70); boru2([(math.cos(TAU*i/28)*0.282,0.298+0.004*math.sin(i*2.6),math.sin(TAU*i/28)*0.282) for i in range(28)],0.012,kn,6,kapali=True,yumusat=False); torna2([(0.252,0.225),(0.,0.235)],(0,0,0),kara("171009"),n=18,bak="ust")
            for s in (-1,1): boru2([(s*0.275,0.29,-0.055),(s*0.315,0.345,-0.030),(s*0.315,0.345,0.030),(s*0.275,0.29,0.055)],0.011,kn,6,adim=3)
            if tur: lahana((-0.09,0.225,0.06),0.090); lahana((0.10,0.225,0.07),0.086); lahana((0.02,0.225,-0.11),0.094); lahana((0.0,0.345,0.01),0.080)
            else:
                for i in range(13):
                    x = -0.17+0.028*i+rng.uniform(-0.01,0.01); a = Vector((x*0.8,0.235+0.03*(i%3),-0.10)); u = Vector((x*1.5,0.44+rng.uniform(-0.03,0.06),0.30+rng.uniform(-0.05,0.05))); boru2([a[:],(a.lerp(u,0.5)+Vector((0,0.02,0)))[:],u[:]],lambda t: 0.016+0.002*t,pr,7,adim=2)
                    for s in range(3): v = u+Vector((rng.uniform(-0.10,0.10),rng.uniform(-0.10,0.05),rng.uniform(0.12,0.24))); yaprak([u[:],(u.lerp(v,0.5)+Vector((0,0.03,0)))[:],v[:]],0.016,py,0.006)
    with ic((0.70,0.,0.10)):
        torna2([(0.,0.),(0.115,0.),(0.150,0.030),(0.165,0.110),(0.150,0.210),(0.095,0.290),(0.062,0.340),(0.060,0.395),(0.085,0.430),(0.090,0.437),(0.080,0.440),(0.052,0.395)],(0,0,0),bk,n=26,aci=60); boru2([(0.060,0.375,0.),(0.125,0.390,0.),(0.175,0.320,0.),(0.160,0.200,0.),(0.150,0.180,0.)],0.0105,bk,7,adim=3); torna2([(0.054,0.42),(0.,0.415)],(0,0,0),kara(),n=14,bak="ust")
LISTE = {"Dograma":_parca(dograma),"SofraSol":_parca(sofra_sol),"SofraSag":_parca(sofra_sag),"ErzakYer":_parca(erzak_yer)}
