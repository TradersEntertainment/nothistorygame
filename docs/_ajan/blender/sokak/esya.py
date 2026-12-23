# esya.py: sokağın eşyası (lamba, ağaç, çöp, rögar, ızgara, eşik, kedi, moped, bisiklet) ve zemin ağı
from sokak import *
import sokak as S, sokak2, kit, isaret, bina
from isaret import yak, gec, yog
from bina import lamba_koy, yogun, afis_, hx
z = S.z; LRK = "20302b"
def lamba():
    """sokak lambası: döküm kaide, kıvrımlı kol, emaye başlık, cam fanus"""
    grup("lamba"); kl = z.boyali(LRK,0.38,1.1)
    torna([(0,0),(0.19,0),(0.19,0.05),(0.165,0.08),(0.15,0.35),(0.165,0.42),(0.165,0.46),(0.12,0.50),(0.10,0.62),(0.115,0.66),(0.10,0.70),(0.075,0.85),(0.055,2.6),(0.07,2.63),(0.07,2.68),(0.052,2.72),(0.043,5.0),(0.06,5.03),(0.06,5.08),(0.035,5.14),(0,5.2)],(0,0,0),kl,n=20)
    [torna([(0.012,0.10),(0.020,0.14),(0.020,0.30),(0.012,0.34)],(math.cos(TAU*a/8)*0.150,0,math.sin(TAU*a/8)*0.150),kl,n=6) for a in range(8)]
    boru([(0,4.75,0),(0,5.15,-0.12),(0,5.42,-0.5),(0,5.40,-0.95),(0,5.28,-1.10)],0.026,kl,10); boru([(0,4.9,0),(0,5.0,-0.25),(0,5.18,-0.30),(0,5.22,-0.16),(0,5.12,-0.12)],0.012,kl,7)
    with ic((0,5.18,-1.10)):
        torna([(0.03,0.12),(0.05,0.10),(0.06,0.06),(0.16,0.02),(0.25,-0.03),(0.255,-0.05),(0.24,-0.05),(0.15,0.0),(0.03,0.03)],(0,0,0),kl,n=26); o = torna([(0.10,-0.01),(0.13,-0.05),(0.12,-0.12),(0.07,-0.17),(0,-0.185)],(0,0,0),z.duz("f4e6cc",0.3),n=20); yak(o,955,hx("ffb865"),13.)
    k1((0.10,0.22,0.09),(0,1.15,0.075),GRI); 
    with ic((0,1.62,0.058)): afis_(random.Random(8),0.20,0.28)
def _dal(a,b,r0,r1,mat,rn,n=6,kiv=0.10):
    a, b = Vector(a), Vector(b); L = (b-a).length; k = 5; P = []; e = Vector((rn.uniform(-1,1),rn.uniform(-.3,.3),rn.uniform(-1,1)))*kiv*L
    for i in range(k+1): t = i/k; P.append(a.lerp(b,t)+e*math.sin(math.pi*t)+Vector((0,0.06*L*math.sin(math.pi*t),0)))
    bm = bmesh.new(); hal = []; y = Vector((0.3,0.1,1)).normalized()
    for i,p in enumerate(P):
        d = (P[min(k,i+1)]-P[max(0,i-1)]).normalized(); u = d.cross(y).normalized(); v = d.cross(u); r = r0+(r1-r0)*(i/k); hal.append([bm.verts.new(p+(u*math.cos(TAU*j/n)+v*math.sin(TAU*j/n))*r*(1+0.10*math.sin(3*TAU*j/n+i))) for j in range(n)])
    for A,B in zip(hal,hal[1:]):
        for j in range(n): bm.faces.new((A[j],A[(j+1)%n],B[(j+1)%n],B[j]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); ekle(bm,mat,eksen=1,ad="dal"); return P
# yaprak kümeleri: (merkez, yarıçap); -z yola, +z binaya bakar (bina yanı budanmış). Aralarında dal ve gök görünsün diye değmezler
KUME = {"agac":(((-1.10,3.22,-0.26),0.70),((1.06,3.50,-0.40),0.76),((-0.40,4.20,-0.36),0.74),((0.60,4.62,-0.16),0.54),((0.10,3.44,-0.62),0.56),((-1.72,3.92,-0.30),0.34),((1.62,4.24,-0.28),0.38),((-0.24,5.04,-0.22),0.32)),
        "agac_b":(((0.96,3.24,-0.30),0.72),((-0.96,3.44,-0.44),0.78),((0.34,4.20,-0.30),0.80),((-0.50,4.48,-0.12),0.58),((-0.04,3.46,-0.60),0.64),((1.48,3.86,-0.28),0.36),((-1.44,4.06,-0.30),0.38),((0.14,4.94,-0.20),0.34))}
YPT = ("66702c","8a8430","b08c30","a86a2c","8c4426")      # zeytin, sarı zeytin, hardal, pas, kızıl (sonbahar)
def agac(ad="agac",tohum=4):
    """çınar/akasya: çatallanan gövde, dört beş ayrı yaprak kümesi; her küme dal ucundaki küçük öbeklerden, yapraklar sapından sarkar"""
    grup(ad); rn = random.Random(tohum); kb = z.kabuk(); Y = [z.yaprak(h) for h in YPT]
    torna([(0.30,-0.04),(0.21,0.05),(0.165,0.16),(0.14,0.40)],(0,0,0),kb,n=16); tep = Vector((0.06,2.02,-0.10)); _dal((0,0.3,0),tep,0.142,0.108,kb,rn,14,0.035); bms = [bmesh.new() for _ in Y]; sira = 0; YID = [[] for _ in Y]
    kure(0.112,tuple(tep),kb,n=14,s=(1.05,0.9,1.05))
    for ki,(mk,R0) in enumerate(KUME[ad]):
        if ad == "agac_b": mk = (mk[0]*0.76,3.30+(mk[1]-3.30)*0.86,mk[2]); R0 *= 0.80      # dar taç: komşu tabelayı örtmesin
        mk = Vector(mk); alt = mk+Vector((0,-R0*0.28,0)); yon = (alt-tep); P = _dal(tep-yon.normalized()*0.05,alt,0.074 if ki < 3 else 0.052,0.030,kb,rn,9,0.07); ob = []; n = {0:10,1:11,2:10}.get(ki,7)
        for i in range(n):      # öbekler: basık elipsoidin yüzünde, altı seyrek
            f = (i+0.5)/n; y = 1-1.55*f; a = 2.39996*i+rn.uniform(-.3,.3)+ki; q_ = math.sqrt(max(0.,1-y*y)); k = rn.uniform(0.50,1.02); c = mk+Vector((math.cos(a)*q_*R0*k,y*R0*0.96*k,math.sin(a)*q_*R0*k*0.92)); c.z = min(c.z,0.50); ob.append((c,R0*rn.uniform(0.28,0.52)))
        for c,r in ob:
            s = P[rn.choice((2,3,4,4,5))]; ara = _dal(s,c,0.017,0.006,kb,rn,5,0.18); ton = rn.uniform(-0.75,0.75)      # öbek tonu: renk kümeye değil, tacın tamamına dağılır
            for _ in range(5): w = c+Vector((rn.gauss(0,1),rn.gauss(0.1,0.7),rn.gauss(0,1))).normalized()*r*rn.uniform(0.75,1.10); w.z = min(w.z,0.76); _dal(ara[rn.choice((3,4))],w,0.006,0.0025,kb,rn,3,0.10)
            L = []
            for _ in range(int((2350 if ki < 5 else 1700)*r*r*(0.34 if ad == "agac_b" else 1.))):      # agac_b yarı çıplak: yaprağının çoğunu dökmüş
                d = Vector((rn.gauss(0,1),rn.gauss(0.12,0.85),rn.gauss(0,1))).normalized(); dolu = r*(rn.random()**0.42)*(1.0 if rn.random() < 0.80 else rn.uniform(1.05,1.65)); p = c+Vector((d.x*dolu,d.y*dolu*0.80,d.z*dolu)); p.z > 0.80 or L.append((p,d))
            L.sort(key=lambda q: (int((q[1].x+1)*2.5),int((q[1].y+1)*2.5)*(1 if int((q[1].x+1)*2.5)%2 else -1),q[1].z))      # komşu yaprak dokuda da komşu: ışık haritasında taşma zararsız
            for p,d in L:
                dis = (d*0.6+(p-mk).normalized()*0.6+Vector((0,0.25,0))).normalized(); nrm = (dis+Vector((rn.uniform(-.75,.75),rn.uniform(-.35,.75),rn.uniform(-.75,.75)))).normalized(); tt = nrm.cross(Vector((rn.uniform(-1,1),rn.uniform(-.4,.4),rn.uniform(-1,1)))).normalized(); tt = (tt+Vector((0,-0.75,0))).normalized(); nrm = (nrm-tt*nrm.dot(tt)).normalized(); b = nrm.cross(tt); l = rn.uniform(0.034,0.056); mi = max(0,min(4,round(rn.gauss(1.75+0.42*(p.y-3.9)+ton,0.85)))); bm = bms[mi]
                q = [bm.verts.new(v) for v in (p-tt*l,p-b*l*0.60-tt*l*0.12+nrm*l*0.20,p+tt*l*1.08-nrm*l*0.10,p+b*l*0.60-tt*l*0.12+nrm*l*0.20)]; bm.faces.new((q[0],q[1],q[2])); bm.faces.new((q[0],q[2],q[3])); sira += 1; YID[mi] += [sira*4+q_ for q_ in range(4)]
    for bm,m,yi in zip(bms,Y,YID):
        o = ekle(bm,m,ad="yaprak"); gec(o,0.55); a_ = o.data.attributes.new("yid",'FLOAT','POINT'); a_.data.foreach_set("value",[float(q) for q in yi]); rs = random.Random(tohum*7+len(yi)); r_ = o.data.attributes.get("rnd")
        if r_ is not None and r_.domain == 'POINT': r_.data.foreach_set("value",[w for _ in range(len(yi)//4) for w in [rs.random()]*4])      # her yaprak kendi tonunda
    dk = z.metal("33363a",0.55,ok=0.6)      # dip: döküm ızgara, ıslak toprak, dökülmüş yaprak
    with ic((0,0.0,0)):
        o = duzlem(1.04,1.04,(0,-0.012,0),z.duz("1c150e",0.55,ol=30.,kab=0.01),(-90,0,0)); [k1((1.10,0.035,0.045),(0,0.002,s*0.53),dk) for s in (-1,1)]; [k1((0.045,0.035,1.02),(s*0.53,0.002,0),dk) for s in (-1,1)]
        for a in range(28):
            t = TAU*a/28; r1 = 0.50/max(abs(math.cos(t)),abs(math.sin(t))); x0, x1 = 0.27, r1; m = (x0+x1)/2; k1((x1-x0,0.016,0.020),(math.cos(t)*m,0.004,-math.sin(t)*m),dk,(0,math.degrees(t),0),pah=0.003)
        simit(0.27,0.014,(0,0.004,0),dk,n=24,m=6); simit(0.42,0.009,(0,0.005,0),dk,n=28,m=5)
    L = []
    for _ in range(46): a, r_ = rn.uniform(0,TAU), 0.25+1.7*rn.random()**1.4; L.append((math.cos(a)*r_,0.008,max(-0.9,min(0.9,math.sin(a)*r_))))
    yapraklar(rn,L)
def yere(bm,rn,p,boy=(0.034,0.056),golge=None,tip=None):
    """yere düşmüş ıslak yaprak. tip 0: çınar (beş dilim, her dilimi ayrı boyda, bir yanı katlanabilir) · 1: oval, orta damardan kırık, ucu kalkık · 2: kurumuş, kıvrılmış. golge: altına biraz büyüğü konan koyu ağ (temas gölgesi)"""
    tip = tip if tip is not None else rn.choice((0,0,0,0,0,1,2)); a = rn.uniform(0,TAU); l = rn.uniform(*boy)*(1.,0.74,0.56)[tip]; e = Matrix.Rotation(rn.uniform(-.10,.10),3,'X')@Matrix.Rotation(a,3,'Y'); c = Vector(p); V = []; al = []
    if tip == 0:
        K = rn.uniform(0.03,0.26); D = [rn.uniform(.62,1.18) for _ in range(5)]; kat = rn.choice((0,0,1,-1)); ky = rn.uniform(0.5,1.1); eg = rn.uniform(-.25,.25)
        P = [(-90,.06,0),(-52,.62,0),(-38,.42,0),(-8,.95,0),(18,.50,1),(52,.98,1),(70,.62,2),(90,1.12,2),(110,.62,2),(128,.98,3),(162,.50,3),(188,.95,4),(218,.42,4),(232,.62,4)]
        def yer(x,q,z_): h = K*(x*x+z_*z_)*l+max(0.,x*kat-0.25)*ky*l; return c+e@Vector(((x if x*kat < 0.25 else (0.25+(x*kat-0.25)*0.45)*kat)*l+eg*z_*z_*l,h,z_*l))
        for g,r,k in P: q = r*D[k]*rn.uniform(.88,1.10); t = math.radians(g); V.append(bm.verts.new(yer(math.cos(t)*q,q,math.sin(t)*q)))
        o = bm.verts.new(c+Vector((0,0.0012,0))); n = len(V); [bm.faces.new((o,V[(i+1)%n],V[i])) for i in range(n)]; s0 = bm.verts.new(c+e@Vector((0.0016,0.0012,-0.9*l))); s1 = bm.verts.new(c+e@Vector((-0.0016,0.0012,-0.9*l))); bm.faces.new((V[0],s0,s1)); al = [v.co.copy() for v in V]
    else:
        en = rn.uniform(.30,.44) if tip == 1 else rn.uniform(.34,.48); kr = rn.uniform(.10,.30) if tip == 1 else rn.uniform(.9,1.5); uc = rn.uniform(0.05,0.35) if tip == 1 else rn.uniform(.2,.5); ya = rn.uniform(-.22,.22); m = 6; S_ = []
        for i in range(m+1):
            t = i/m; w_ = en*math.sin(math.pi*min(1,t*0.94+0.05))**0.75*(1-0.25*t); z_ = (t-0.5)*2; y0 = uc*max(0,t-0.45)**2*l*2; yb = ya*z_*z_; S_.append([bm.verts.new(c+e@Vector(((yb+s_*w_*(1 if tip == 1 else math.cos(kr*0.6)))*l,y0+abs(s_)*w_*kr*l*(1 if tip == 1 else 0.75)+0.0010,z_*l))) for s_ in (-1,0,1)])
        for A,B in zip(S_,S_[1:]): [bm.faces.new((B[k],B[k+1],A[k+1],A[k])) for k in (0,1)]
        s0 = bm.verts.new(c+e@Vector((0.0013,0.0010,-1.35*l))); s1 = bm.verts.new(c+e@Vector((-0.0013,0.0010,-1.35*l))); bm.faces.new((S_[0][1],s0,s1)); al = [q[0].co.copy() for q in S_]+[q[2].co.copy() for q in S_[::-1]]
    if golge is not None and tip < 3:      # izdüşüm: biraz büyük, yere yapışık
        m_ = sum(al,Vector())/len(al); y_ = p[1]-0.0045; V = [golge.verts.new((m_.x+(q.x-m_.x)*1.07+0.002,y_,m_.z+(q.z-m_.z)*1.07+0.001)) for q in al]; o = golge.verts.new((m_.x,y_,m_.z)); n = len(V)
        for i in range(n):
            f = golge.faces.new((o,V[(i+1)%n],V[i])); f.normal_update()
            if f.normal.y < 0: f.normal_flip()
YPR = ("5e3414","4a2810","36200f","56340f","6c3c12","281a0e")
def yapraklar(rn,L,boy=(0.034,0.056),gol=True,R_=YPR):
    """L: yerler → her biri rastgele renk ve biçimde; ortak gölge ağı"""
    B = [bmesh.new() for _ in R_]; G = bmesh.new() if gol else None
    for p in L: yere(B[rn.randrange(len(B))],rn,p,(boy[0]*0.62,boy[1]*1.10),G)
    [ekle(b,z.yaprak(h),ad="dokuk") for b,h in zip(B,R_) if len(b.verts)]
    if gol and len(G.verts): ekle(G,z.duz("2e2c28",0.5,gur=0.1,kir=0.,kab=0.),eksen=0,ad="golge")
def cop():
    """yeşil konteyner: yuvarlak köşe, kaburga, pas; ağzı bağlı torbalar, karton, şişe"""
    grup("cop"); ys = z.boyali("35503e",0.55,2.6,1.4,kir=1.0); dk = DEM
    with ic((0,0.12,0)):
        kutu((1.25,0.95,0.80),(0,0.52,0),ys,pah=0.06,seg=3,cekik=(1.08,1.12)); [kutu((0.055,0.85,0.035),(-0.48+i*0.24,0.50,0.425),ys,(7,0,0),pah=0.012) for i in range(5)]; kutu((1.42,0.07,0.98),(0,1.02,0),ys,pah=0.025)
        for s in (-1,1):
            kutu((0.68,0.06,0.94),(s*0.35,1.085,0.0 if s < 0 else 0.02),ys,(-4 if s < 0 else -16,0,0),pah=0.025); silindir(0.022,0.16,(s*0.78,0.86,0),dk,(0,0,90),10); [torna([(0.02,-0.022),(0.07,-0.022),(0.076,-0.014),(0.076,0.014),(0.07,0.022),(0.02,0.022)],(s*0.48,-0.045,q),KAUCUK,(0,0,90),16) for q in (-0.28,0.28)]; [k1((0.05,0.10,0.09),(s*0.48,0.03,q),dk) for q in (-0.28,0.28)]
    rn = random.Random(3)
    for (x,zz,r_,c) in ((0.98,0.12,0.27,"101114"),(1.36,-0.10,0.23,"16222e"),(-0.95,0.2,0.25,"101114"),(1.12,0.50,0.20,"1a1c1c")): torba(x,zz,r_,c,rn)
    with ic((-1.05,0,-0.22),(0,14,0)): kr = z.karton("94703f"); kutu((0.42,0.30,0.32),(0,0.15,0),kr,pah=0.004,seg=1); k1((0.42,0.003,0.17),(0,0.335,0.18),kr,(-38,0,0),pah=0); k1((0.42,0.003,0.17),(0,0.335,-0.18),kr,(44,0,0),pah=0)
    [torna([(0,0),(0.036,0),(0.038,0.13),(0.014,0.20),(0.014,0.26),(0.017,0.26),(0.017,0.275),(0,0.275)],p,z.duz(c,0.08,kab=0.),r,12) for p,r,c in (((0.62,0.0,0.62),(0,0,0),"244a2c"),((0.40,0.038,0.70),(90,30,0),"5a3216"))]
def torba(x,zz,r_,c,rn):
    tr = z.duz(c,0.40,kab=0.0010,ol=30.); bm = bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=4,radius=r_); of = Vector((x*9,zz*5,r_*40)); lob = [rn.uniform(0.6,1.4) for _ in range(3)]
    for v in bm.verts:
        u = v.co.normalized(); a = math.atan2(u.z,u.x); boy = max(0,u.y); kiv = (abs(math.sin(a*7+3*noise.noise(u*2+of)))-0.5)*0.10*boy**0.7; n_ = noise.noise(u*2.1+of)*0.16+(0.5-abs(noise.noise(u*5.+of)))*0.10+kiv; q = u*r_*(1+n_); q.x *= 0.92+0.16*lob[0]*0.5; q.y = q.y*0.88
        if u.y > 0.72: t = (u.y-0.72)/0.28; q.y += r_*0.62*t*t; k = 1-0.80*t**0.6; q.x *= k; q.z *= k
        if u.y > 0.985: q.y -= r_*0.05
        q.y = max(q.y,-r_*0.60); q.x *= 1+0.20*max(0,-u.y); q.z *= 1+0.20*max(0,-u.y); v.co = q
    ekle(bm,tr,(x,r_*0.60,zz),(0,rn.uniform(0,360),rn.uniform(-6,6)),ad="torba"); y = r_*0.60+r_*0.93; simit(r_*0.17,0.010,(x,y+r_*0.18,zz),z.duz("b8b4a8",0.5),n=12,m=5)
    for i in range(6): a = TAU*i/6; k1((0.05,0.09,0.003),(x+math.cos(a)*r_*0.18,y+r_*0.42,zz+math.sin(a)*r_*0.18),tr,(rn.uniform(-30,30),-math.degrees(a)+90,rn.uniform(-25,25)),pah=0)
def rogar():
    """döküm rögar kapağı: çerçeve, iki halka, baklava kabartma, yazı, kaldırma delikleri"""
    grup("rogar"); d = z.duz("44474a",0.42,gur=0.10,kir=0.4); k = z.duz("585c60",0.34,gur=0.08,kir=0.3)      # ıslak döküm: metal sayılınca uzaktan delik gibi simsiyah kalıyordu
    torna([(0.425,-0.030),(0.425,0.006),(0.418,0.010),(0.352,0.010),(0.345,0.004),(0.345,-0.030)],(0,0,0),d,n=56); torna([(0.333,-0.030),(0.333,0.004),(0.326,0.009),(0.300,0.009),(0.296,0.002),(0.0,0.0)],(0,0,0),k,n=56); torna([(0.205,0.001),(0.202,0.009),(0.188,0.009),(0.185,0.001)],(0,0,0),k,n=48); torna([(0.345,-0.022),(0.333,-0.022)],(0,0,0),KARA,n=48)
    n = 11
    for i in range(-n,n+1):
        for j in range(-n,n+1):
            x, zz = (i+j)*0.0182, (i-j)*0.0182; r_ = math.hypot(x,zz)
            if r_ < 0.170 : kutu((0.018,0.010,0.018),(x,0.003,zz),k,(0,45,0),pah=0,seg=1)
    for i in range(36):
        a = TAU*i/36
        if (i % 18) in (0,1,2,3,14,15,16,17): continue
        with ic((math.cos(a)*0.250,0.003,math.sin(a)*0.250),(0,-math.degrees(a),0)): kutu((0.072,0.011,0.017),(0,0,0),k,pah=0,seg=1)
    for t,a0 in (("KANAL",90),("1977",270)):
        for i,h in enumerate(t):
            a = math.radians(a0+(i-(len(t)-1)/2)*-15); yazi(h,(math.cos(a)*0.247,0.004,math.sin(a)*0.247),0.074,k,0.012,(-90,90-math.degrees(a),0),font="ui_bold.ttf")
    for s in (-1,1): torna([(0.020,0.006),(0.022,0.003),(0.020,-0.02),(0,-0.02)],(s*0.247,0.002,0),KARA,n=12)
def izgara():
    grup("izgara"); d = z.metal("44474a",0.45,ok=0.55); k1((0.70,0.05,0.045),(0,-0.012,0.195),d,pah=0.0015); k1((0.70,0.05,0.045),(0,-0.012,-0.195),d,pah=0.0015); [k1((0.045,0.05,0.36),(s*0.3275,-0.012,0),d,pah=0.0015) for s in (-1,1)]; [k1((0.026,0.045,0.35),(-0.282+i*0.047,-0.012,0),d,(0,14,0) if False else (0,0,0),pah=0.0012) for i in range(13)]; o = duzlem(0.62,0.36,(0,-0.12,0),z.duz("050505",0.3),(-90,0,0)); k1((0.62,0.03,0.022),(0,-0.016,0),d)
    rn = random.Random(5); yapraklar(rn,[(rn.uniform(-.5,.5),0.018,rn.uniform(-.3,.35)) for _ in range(26)],gol=False)
def esik():
    """tamirhanenin eşiği: yağmur oluğu ızgarası, yaprak (dünya konumlu)"""
    grup("esik"); rn = random.Random(14); d = z.metal("585c60",0.38,ok=0.4); KT = [z.karo_tas(h) for h in ("5c5953","55575a")]
    sc_ = z.metal("6a6e72",0.36,ok=0.35); k1((4.46,0.016,0.225),(0,-0.004,3.105),sc_,pah=0.004)      # eşik sacı: baklava kabartmalı
    for i in range(110):
        for j in range(5): kutu((0.030,0.0036,0.008),(-2.2+0.0404*i,0.0045,3.025+0.040*j),sc_,(0,45 if (i+j)%2 else -45,0),pah=0,seg=1)
    [torna([(0.009,0),(0.008,0.003),(0,0.0035)],(q,0.004,3.105),CEL_,n=8) for q in (-2.18,-1.1,0,1.1,2.18)]
    for s in (3.245,3.415): k1((4.40,0.022,0.022),(0,0.000,s),d,pah=0.004)
    [k1((0.012,0.026,0.150),(-2.18+i*0.034,-0.004,3.33),d,pah=0) for i in range(129)]
    bt_ = z.duz("35322c",0.75,gur=0.35,kir=0.6,ol=9.); su_ = z.duz("0b0c0c",0.10,gur=0.2,kir=0.2,kab=0.0004)      # kanal: beton yanaklar, dipte su ve yaprak
    for zz,a in ((3.2505,0),(3.4095,180)): duzlem(4.40,0.115,(0,-0.0575,zz),bt_,(0,a,0))
    duzlem(4.40,0.159,(0,-0.108,3.33),su_,(-90,0,0)); [duzlem(0.159,0.115,(q,-0.0575,3.33),bt_,(0,90 if q < 0 else -90,0)) for q in (-2.2,2.2)]; yapraklar(rn,[(rn.uniform(-2.1,2.1),-0.100+0.01*rn.random(),rn.uniform(3.28,3.38)) for _ in range(26)],(0.03,0.05),False,YPR[1:3])
    ry_, cv_ = z.boyali("3f4d48",0.45,1.5,pas=2.2), z.metal("6e7274",0.36,ok=0.2)
    for s in (-1,1):      # C kesitli kepenk rayı: arka dil, taban, ön dil, içinde kanadın yürüdüğü kara yarık; dipte paslı ayak, cıvatalar
        k1((0.010,2.46,0.232),(s*2.1005,1.23,3.118),ry_,pah=0.0015); k1((0.052,2.46,0.012),(s*2.082,1.23,3.008),ry_,pah=0.0015); k1((0.190,2.52,0.012),(s*2.151,1.26,3.236),ry_,pah=0.0015); k1((0.012,2.46,0.040),(s*2.062,1.23,3.024),ry_,pah=0.0015); k1((0.012,2.52,0.040),(s*2.062,1.26,3.220),ry_,pah=0.0015)
        k1((0.004,2.44,0.060),(s*2.0945,1.22,3.105),KARA,pah=0); k1((0.075,0.012,0.262),(s*2.080,0.010,3.118),cv_,pah=0.002)
        for y in (0.16,0.62,1.08,1.54,2.0): [silindir(0.011,0.007,(s*2.093,y,q),cv_,(0,0,90),6,0) for q in (3.052,3.176)]; silindir(0.011,0.007,(s*2.150,y,3.2445),cv_,(90,0,0),6,0)
    L = [(rn.uniform(-4.1,4.1),0.0065,rn.choice((rn.uniform(3.45,4.75),rn.gauss(3.50,0.035),rn.gauss(3.50,0.035),rn.gauss(4.70,0.03),rn.gauss(4.70,0.03)))) for i in range(74)]; yapraklar(rn,[(a,b,max(3.47,min(4.74,c))) for a,b,c in L])
    for q in (-2.6,2.9,-0.4): yapraklar(rn,[(q+rn.gauss(0,0.16),0.0065+0.010*rn.random(),4.72-abs(rn.gauss(0,0.05))) for _ in range(9)])      # bordür dibinde küçük öbekler
    yapraklar(rn,[(rn.uniform(-9,14),-0.172,5.02+abs(rn.gauss(0,0.16))) for i in range(70)])
CEL_ = z.metal('8f959c',0.34)
def birikinti():
    """yağmurun bordür dibine sürüklediği çınar yaprakları, ince dallar, buruşuk fiş (kök: yol yüzeyi, bordür dibi)"""
    grup("birikinti"); rn = random.Random(23); L = []
    for i in range(58):
        t = rn.gauss(0,0.55); kat = rn.random()**2.8; L.append((max(-1.05,min(1.05,t)),0.0055+0.026*kat*math.exp(-(t/.45)**2),abs(rn.gauss(0,0.06+0.08*math.exp(-(t/.5)**2)))-0.02))
    yapraklar(rn,L,(0.034,0.070),R_=("5e3414","2c1a0e","6e5c20","8a6420","3a2412","4c4a1e","7a3a16"))
    for i in range(9):
        x, zz, a = rn.uniform(-.7,.7), abs(rn.gauss(0.03,0.05)), rn.uniform(-.7,.7); l = rn.uniform(.06,.15); boru([(x-l*math.cos(a),0.008,zz-l*math.sin(a)*.6),(x,0.014+rn.uniform(0,.01),zz+rn.uniform(-.01,.01)),(x+l*math.cos(a),0.007,zz+l*math.sin(a)*.6)],0.0028,z.ahsap("3a2a1a",0.8),5,False)
def yaprak2():
    """yolda savrulmuş yapraklar: düzensiz iki öbek, çevresine dağılmış tekler (kök: yol yüzeyi)"""
    grup("yaprak2"); rn = random.Random(61); L = []
    for (cx,cz,sx,sz,n) in ((-0.32,0.10,0.24,0.17,13),(0.46,-0.16,0.16,0.20,7),(0.05,0.05,0.85,0.55,13)):
        for i in range(n): L.append((max(-1.5,min(1.5,rn.gauss(cx,sx))),0.0050+0.010*rn.random()**3,max(-1.,min(1.,rn.gauss(cz,sz)))))
    yapraklar(rn,L,(0.040,0.078),R_=("5e3414","2c1a0e","6e5c20","8a6420","3a2412","4c4a1e","7a3a16"))
    for x,zz,a,l in ((-0.42,0.02,0.6,0.11),(0.30,0.22,-1.1,0.08),(0.62,-0.30,2.2,0.07)): boru([(x-l*math.cos(a),0.006,zz-l*math.sin(a)),(x,0.009,zz+0.006),(x+l*math.cos(a),0.006,zz+l*math.sin(a))],0.0026,z.ahsap("3a2a1a",0.8),5,False)
def tuy(h,h2,karin="d8cfc0",sik=26.,ak=(),akr="d9cfbd"):
    """tekir kürk: çizgi + ince tüy; ak: beyaz bölgeler [(merkez, yarıçap)] (kedinin kendi koordinatında)"""
    def f(m):
        w = m.dunya; g = m.gur(w,14.,4); s = m.gur(m.olc(w,(sik,sik*0.28,sik)),1.,3,0.55); a = m.kar(m.ara(s,0.46,0.54), hx(h), hx(h2)); t = m.gur(m.olc(w,(260.,90.,260.)),1.,3,0.7); a = m.kar(m.ara(t,0.3,0.7,0.,0.55 if sik > 20 else 0.22), a, tuple(min(1,x*1.7+0.02) for x in hx(h))); a = m.kar(m.ara(g,0.62,0.78,0.,0.35),a,hx(karin))
        d = m.ayir(w); M = 0.
        for (cx,cy,cz),(rx,ry,rz) in ak:
            k = [m.mat('DIVIDE',m.mat('SUBTRACT',d[q],c),r) for q,c,r in ((0,cx,rx),(1,-cz,rz),(2,cy,ry))]; u = m.mat('SQRT',m.mat('ADD',m.mat('ADD',m.mat('MULTIPLY',k[0],k[0]),m.mat('MULTIPLY',k[1],k[1])),m.mat('MULTIPLY',k[2],k[2]))); M = m.mat('MAXIMUM',M,m.ara(m.mat('ADD',u,m.mat('MULTIPLY',m.mat('SUBTRACT',m.gur(w,55.,3),0.5),0.5)),0.90,1.06,1.,0.))
        if ak: a = m.kar(M,a,m.kar(m.ara(t,0.3,0.7,0.,0.6),hx(akr),tuple(x*0.72 for x in hx(akr))))
        return m.son(a,0.62,0.,t,0.0014,bevel=0.)
    return z._bir("tuy"+h+h2+str(len(ak))+str(sik), f)
def _kapsul(bm,a,b,ra,rb,n=12):
    a, b = Vector(a), Vector(b); L = max(1e-4,(b-a).length); k = max(2,int(L/(min(ra,rb)*0.5)))
    for i in range(k+1): t = i/k; bmesh.ops.create_icosphere(bm,subdivisions=2,radius=ra+(rb-ra)*t,matrix=Matrix.Translation(a.lerp(b,t)))
def _elips(bm,p,r,a=(0,0,0)): bmesh.ops.create_icosphere(bm,subdivisions=3,radius=1.,matrix=T(p)@R(*a)@Matrix.Diagonal((*r,1)))
AK_KIV = [((0.062,0.102,0.182),(0.034,0.025,0.034)),((0.062,0.146,0.172),(0.0085,0.030,0.026)),((0.058,0.066,0.150),(0.040,0.036,0.040)),((0.030,0.014,0.160),(0.056,0.022,0.040)),((-0.06,0.012,0.135),(0.036,0.020,0.024)),((0.082,0.021,0.176),(0.052,0.030,0.028))]
AK_OTUR = [((0,0.215,0.112),(0.040,0.078,0.060)),((0,0.316,0.128),(0.027,0.021,0.030)),((0,0.352,0.124),(0.007,0.030,0.022)),((-0.034,0.012,0.10),(0.032,0.040,0.055)),((0.034,0.012,0.10),(0.032,0.055,0.055))]
def kedi(ad,poz,h,h2,karin="d8cfc0",ak=(),kil=0):
    """kod heykel: kapsül ve elipsoitlerin birleşimi voksel ağa çevrilir, yumuşatılır. Yüz +z."""
    grup(ad); bm = bmesh.new(); K = lambda a,b,ra,rb: _kapsul(bm,a,b,ra,rb); E = lambda p,r,a=(0,0,0): _elips(bm,p,r,a)
    if poz == "otur": BAS = Vector((0,0.338,0.072)); E((0,0.105,-0.055),(0.088,0.105,0.105)); K((0,0.13,-0.04),(0,0.240,0.030),0.084,0.062); K((0,0.24,0.03),(0,0.315,0.055),0.060,0.050); [E((s*0.066,0.068,-0.020),(0.040,0.068,0.082)) for s in (-1,1)]; [K((s*0.036,0.215,0.050),(s*0.034,0.020,0.082),0.028,0.0165) for s in (-1,1)]; [E((s*0.034,0.014,0.094),(0.020,0.014,0.027)) for s in (-1,1)]; [E((s*0.070,0.014,0.050),(0.020,0.014,0.036)) for s in (-1,1)]; KU = [(0.02,0.03,-0.14),(0.09,0.022,-0.15),(0.145,0.020,-0.09),(0.150,0.019,-0.01),(0.115,0.018,0.065),(0.070,0.018,0.115)]
    elif poz == "kivrik": BAS = Vector((0.062,0.122,0.128)); K((0.086,0.082,0.050),(0.066,0.108,0.104),0.050,0.043); H = [((-0.102,0.074,0.035),0.074),((-0.098,0.084,-0.035),0.084),((-0.045,0.088,-0.092),0.087),((0.030,0.088,-0.100),0.084),((0.092,0.080,-0.055),0.073),((0.104,0.072,0.010),0.060),((0.080,0.070,0.062),0.050)]; [K(p,q,r,r2) for (p,r),(q,r2) in zip(H,H[1:])]; E((0,0.050,-0.02),(0.095,0.050,0.085)); E((-0.112,0.058,0.055),(0.048,0.056,0.068),(0,20,0)); E((-0.060,0.018,0.118),(0.040,0.017,0.022),(0,-20,0)); [E((0.030+s*0.030,0.017,0.142-s*0.004),(0.019,0.015,0.034)) for s in (-1,1)]; KU = [(-0.150,0.030,0.020),(-0.158,0.024,0.085),(-0.118,0.022,0.142),(-0.050,0.021,0.172),(0.020,0.021,0.186),(0.082,0.021,0.172)]
    elif poz == "somun": BAS = Vector((0,0.196,0.165)); E((0,0.082,-0.03),(0.092,0.082,0.170)); E((0,0.092,-0.09),(0.095,0.085,0.10)); E((0,0.080,0.08),(0.076,0.078,0.075)); K((0,0.10,0.09),(0,0.170,0.140),0.062,0.046); [E((s*0.040,0.017,0.150),(0.024,0.017,0.042)) for s in (-1,1)]; [E((s*0.080,0.045,-0.075),(0.034,0.045,0.075)) for s in (-1,1)]; KU = [(0.04,0.03,-0.19),(0.105,0.022,-0.17),(0.135,0.020,-0.09),(0.130,0.019,0.01),(0.100,0.018,0.085)]
    else: BAS = Vector((0,0.318,0.255)); K((0,0.225,-0.13),(0,0.222,0.10),0.066,0.062); E((0,0.205,0.0),(0.060,0.064,0.13)); K((0,0.235,0.11),(0,0.295,0.205),0.052,0.040); [K((s*0.036,0.20,0.10),(s*0.034+0.0,0.020,0.10+s*0.075),0.030,0.014) for s in (-1,1)]; [K((s*0.038,0.20,-0.14),(s*0.036,0.105,-0.185-s*0.05),0.040,0.019) for s in (-1,1)]; [K((s*0.036,0.105,-0.185-s*0.05),(s*0.036,0.020,-0.150-s*0.06),0.018,0.013) for s in (-1,1)]; [E((s*0.034,0.012,0.112+s*0.075),(0.017,0.012,0.024)) for s in (-1,1)]; [E((s*0.036,0.012,-0.138-s*0.06),(0.017,0.012,0.024)) for s in (-1,1)]; KU = [(0,0.245,-0.18),(0,0.262,-0.25),(0.01,0.31,-0.32),(0.02,0.38,-0.35),(0.03,0.44,-0.33),(0.035,0.468,-0.295)]
    for a,b in zip(KU,KU[1:]): K(a,b,0.0185,0.0170)
    B = BAS; E(B,(0.058,0.048,0.052)); E(B+Vector((0,-0.012,0.016)),(0.053,0.035,0.041)); [E(B+Vector((s*0.014,-0.018,0.046)),(0.019,0.015,0.017)) for s in (-1,1)]; E(B+Vector((0,-0.033,0.040)),(0.015,0.011,0.016)); E(B+Vector((0,0.001,0.045)),(0.012,0.018,0.018))
    for s in (-1,1):       # kulak: içi oyuk üçgen koni
        for t in range(9): k = t/8; E(B+Vector((s*(0.032+0.010*k),0.028+(0.050 if kil else 0.040)*k,-0.004-0.005*k)),((0.034 if kil else 0.025)*(1-k*(0.80 if kil else 0.85)),0.010,0.010*(1-k*0.6)),(0,s*-18,s*-14))
    me = bpy.data.meshes.new("k"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("k",me); bpy.context.scene.collection.objects.link(o); md = o.modifiers.new("v",'REMESH'); md.mode = 'VOXEL'; md.voxel_size = 0.0052; md2 = o.modifiers.new("y",'SMOOTH'); md2.factor = 0.5; md2.iterations = 5; md3 = o.modifiers.new("d",'DECIMATE'); md3.ratio = 0.22 if kil or poz != "otur" else 1.0; dg = bpy.context.evaluated_depsgraph_get(); m2 = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o); bm = bmesh.new(); bm.from_mesh(m2); kil_ = kil and [(f.calc_center_median(),f.normal.copy(),f.calc_area()) for f in bm.faces if f.normal.y > -0.35 and f.calc_center_median().y < BAS.y+0.044 and (f.calc_center_median()-BAS-Vector((0,0,0.045))).length > 0.036]; ekle(bm,tuy(h,h2,karin,12. if kil else 26.,ak=ak),eksen=0,ad="kedi")
    if kil:      # ince tüy tutamları: siluet kürk gibi kırılsın (yid: doku.py ızgaraya dizer; gölgelendirici iki yüzünü de çizer)
        rn = random.Random(3); bm = bmesh.new(); yi = []; al = [q[2] for q in kil_]; yat = Vector((0.0,-0.45,0.0))
        for i,(c,n_,_) in enumerate(sorted(rn.choices(kil_,al,k=kil),key=lambda q: (int(math.atan2(q[0].x,q[0].z)*4),q[0].y))):
            kf = (c-BAS).length < 0.085; l = rn.uniform(0.005,0.008) if kf else rn.uniform(0.011,0.019); akis = (Vector((-c.z,0,c.x)).normalized()*-0.9+yat+Vector((rn.uniform(-.4,.4),rn.uniform(-.3,.3),rn.uniform(-.4,.4)))); akis = (akis-n_*akis.dot(n_)).normalized(); d = (akis*0.80+n_*rn.uniform(0.06,0.26)).normalized(); y_ = d.cross(n_).normalized()*l*0.13; q = [c-n_*0.003,c+d*l*0.35+y_,c+d*l-n_*l*0.12,c+d*l*0.35-y_]
            v = [bm.verts.new(w) for w in q]; bm.faces.new((v[0],v[1],v[2])); bm.faces.new((v[0],v[2],v[3])); yi += [(i+1)*4+k for k in range(4)]
        o = ekle(bm,tuy(h,h2,karin,12.,ak=ak),eksen=0,ad="kil"); gec(o,0.55); o.data.attributes.new("yid",'FLOAT','POINT').data.foreach_set("value",[float(q) for q in yi])
    if poz == "kivrik": [boru([tuple(B+Vector((s*0.0120,0.0065,0.0490))),tuple(B+Vector((s*0.0210,0.0020,0.0505))),tuple(B+Vector((s*0.0305,0.0075,0.0445)))],0.0014,SIY_,5) for s in (-1,1)]; kure(0.0052,B+Vector((0,-0.0075,0.0635)),z.duz("b8706a",0.35),n=8,s=(1.2,0.8,0.7))      # uyuyor: kapalı göz
    else: gz = z.duz("a8b040",0.06,gur=0.1,kir=0.,kab=0.); [(yak(kure(0.0105,B+Vector((s*0.0215,0.006,0.0435)),gz,n=12,s=(1,0.92,0.7)),955,hx("c8d860"),0.35), kure(0.0052,B+Vector((s*0.0225,0.006,0.0500)),SIY_,n=8,s=(0.55,1.5,0.4))) for s in (-1,1)]; kure(0.0052,B+Vector((0,-0.0075,0.0635)),z.duz("b8706a",0.35),n=8,s=(1.2,0.8,0.7))
    for s in (-1,1): [boru([tuple(B+Vector((s*0.020,-0.018+0.004*q,0.056))),tuple(B+Vector((s*0.050,-0.016+0.010*q,0.062))),tuple(B+Vector((s*0.082,-0.026+0.016*q,0.050)))],0.0004,z.duz("e8e4da",0.5),3) for q in (-1,0,1)]
SIY_ = z.duz("0a0a0a",0.12,kab=0.)
def _teker(p,rr,lst,jant,tel=28,rm=0.018):
    with ic(p):
        with ic((0,0,0),(0,0,90)): simit(rr,lst,(0,0,0),KAUCUK,n=36,m=10); torna([(rr-lst*0.9,-rm*0.55),(rr-lst*1.5,-rm*0.5),(rr-lst*1.6,0),(rr-lst*1.5,rm*0.5),(rr-lst*0.9,rm*0.55)],(0,0,0),jant,n=36); torna([(0,-0.045),(0.022,-0.045),(0.022,-0.03),(0.012,-0.025),(0.012,0.025),(0.022,0.03),(0.022,0.045),(0,0.045)],(0,0,0),jant,n=14)
        for i in range(tel): a = TAU*i/tel; b = a+(0.35 if i%2 else -0.35); s = 0.028 if i%4 < 2 else -0.028; boru([(s,math.sin(b)*0.020,math.cos(b)*0.020),(0,math.sin(a)*(rr-lst*1.5),math.cos(a)*(rr-lst*1.5))],0.0011,jant,3,False)
def bisiklet():
    """kontra pedal şehir bisikleti; +z'ye bakar, ayağında hafif yatık"""
    grup("bisiklet"); by = z.boyali("1f4a5a",0.3,1.0); dr = z.duz("5a3218",0.5,kab=0.0006)
    with ic((0,0,0),(0,0,-5)):
        A, O_ = (0,0.335,-0.52), (0,0.335,0.54); [_teker(p,0.318,0.0175,KRM) for p in (A,O_)]; bb = (0,0.285,-0.08); st = (0,0.76,-0.21); hb, ha = (0,0.80,0.36), (0,0.66,0.41)
        for a,b,r_ in ((bb,st,0.015),(bb,ha,0.016),((0,0.70,-0.19),hb,0.0145),(ha,(0,0.86,0.345),0.018),(st,(0,0.90,-0.255),0.0125)): boru([a,b],r_,by,10,False)
        for s in (-1,1): boru([(s*0.02,0.285,-0.10),(s*0.052,0.335,-0.52)],0.009,by,8,False); boru([(s*0.015,0.70,-0.195),(s*0.052,0.335,-0.52)],0.0075,by,8,False); boru([(s*0.045,0.62,0.425),(s*0.052,0.45,0.485),(s*0.052,0.335,0.54)],0.011,by,8)
        for p,a0,a1 in ((A,-0.3,2.6),(O_,0.7,2.9)): L = [(p[0],p[1]+math.sin(a0+(a1-a0)*i/12)*0.352,p[2]+math.cos(a0+(a1-a0)*i/12)*0.352) for i in range(13)]; [boru([(q[0]+dx,q[1]-abs(dx)*0.3,q[2]) for q in L],0.0055,by,5,False) for dx in (-0.018,-0.007,0.007,0.018)]
        boru([(0,0.86,0.345),(0,0.96,0.32)],0.012,KRM,8,False); boru([(-0.27,0.99,0.12),(-0.24,1.01,0.25),(-0.10,0.965,0.33),(0,0.96,0.335),(0.10,0.965,0.33),(0.24,1.01,0.25),(0.27,0.99,0.12)],0.0115,KRM,9); [boru([(s*0.27,0.99,0.12),(s*0.275,0.985,0.02)],0.0165,KAUCUK,9,False) for s in (-1,1)]
        with ic((0,0.93,-0.27)): kutu((0.20,0.055,0.15),(0,0,-0.05),dr,pah=0.026,seg=3); kutu((0.075,0.045,0.18),(0,0.004,0.06),dr,pah=0.02,seg=3); [simit(0.022,0.004,(s*0.05,-0.045,-0.08),KRM,n=12,m=5) for s in (-1,1)]
        with ic((0.055,0.285,-0.08),(0,0,90)): simit(0.088,0.005,(0,0,0),KRM,n=30,m=5); [k1((0.010,0.004,0.17),(0,0,0),KRM,(0,a,0),pah=0) for a in (0,60,120)]
        for s,a in ((1,35),(-1,215)): b = math.radians(a); q = (s*0.085,0.285-math.sin(b)*0.165,-0.08+math.cos(b)*0.165); boru([(s*0.07,0.285,-0.08),q],0.009,KRM,7,False); k1((0.085,0.022,0.055),(q[0]+s*0.045,q[1],q[2]),KAUCUK)
        kutu((0.012,0.075,0.46),(0.075,0.315,-0.30),by,pah=0.005); torna([(0,0.05),(0.035,0.03),(0.045,0.0),(0.040,-0.004),(0,-0.004)],(0,0.80,0.46),KRM,(-90,0,0),16); k1((0.05,0.05,0.02),(0,0.60,-0.545),z.duz("8a1a14",0.15),pah=0.01)
        with ic((0,0.66,-0.60)): [boru([(x,0,0.30),(x,0,-0.14)],0.006,KRM,6,False) for x in (-0.06,-0.02,0.02,0.06)]; [boru([(-0.065,0,q),(0.065,0,q)],0.006,KRM,6,False) for q in (0.24,0.08,-0.12)]; [boru([(s*0.06,0,-0.10),(s*0.052,-0.32,0.08)],0.005,KRM,6,False) for s in (-1,1)]
        boru([(-0.03,0.25,-0.14),(-0.15,0.02,-0.20)],0.008,KRM,7,False)
def skuter():
    """paylaşımlı elektrikli skuter (markasız): alçak güverte, kalın lastik, eğik direk, gidon, arka lamba; +z'ye bakar, ayağında yatık"""
    grup("skuter"); gv = z.boyali("1f8f86",0.32,0.25,pas=0.05); km = z.duz("1b1c1e",0.6,kab=0.0004); ms = z.metal("83888d",0.35,ok=0.1); ku = z.duz("c9f03a",0.4)
    with ic((0,0,0),(0,0,-9)):
        for zz in (-0.46,0.46):
            with ic((0,0.108,zz),(0,0,90)): simit(0.082,0.026,(0,0,0),KAUCUK,n=30,m=10); torna([(0,-0.030),(0.030,-0.030),(0.060,-0.016),(0.066,0),(0.060,0.016),(0.030,0.030),(0,0.030)],(0,0,0),ms,n=24)
        kutu((0.165,0.052,0.66),(0,0.128,-0.03),gv,pah=0.024,seg=3); kutu((0.140,0.006,0.56),(0,0.156,-0.04),km,pah=0.002); [k1((0.12,0.003,0.010),(0,0.160,-0.28+0.06*i),z.duz("2c2e31",0.7),pah=0) for i in range(9)]
        kutu((0.170,0.012,0.10),(0,0.120,-0.30),ku,pah=0.004); boru([(0,0.135,-0.36),(0,0.195,-0.44),(0,0.228,-0.50),(0,0.205,-0.57)],0.020,gv,9); kutu((0.052,0.022,0.012),(0,0.196,-0.592),z.duz("a01410",0.25),pah=0.004)
        for s_ in (-1,1): boru([(s_*0.046,0.108,0.46),(s_*0.048,0.20,0.445),(s_*0.030,0.245,0.425)],0.012,ms,8)
        boru([(0,0.135,0.29),(0,0.20,0.36),(0,0.27,0.415)],0.032,gv,12); boru([(0,0.235,0.428),(0,0.60,0.372),(0,1.085,0.298)],0.0235,gv,14); torna([(0.030,-0.02),(0.034,0),(0.034,0.05),(0.028,0.065)],(0,0.27,0.420),ms,n=16)
        boru([(-0.235,1.075,0.262),(-0.12,1.098,0.292),(0,1.100,0.296),(0.12,1.098,0.292),(0.235,1.075,0.262)],0.0135,km,10); [boru([(s_*0.150,1.093,0.285),(s_*0.240,1.074,0.260)],0.0185,KAUCUK,10) for s_ in (-1,1)]; [boru([(s_*0.120,1.092,0.300),(s_*0.150,1.082,0.340),(s_*0.215,1.066,0.325)],0.0055,ms,6) for s_ in (-1,1)]
        kutu((0.072,0.036,0.085),(0,1.122,0.292),km,(-14,0,0),pah=0.010,seg=2); kutu((0.050,0.040,0.035),(0,0.985,0.342),km,pah=0.010,seg=2); torna([(0,0),(0.017,0),(0.015,0.008),(0,0.010)],(0,0.985,0.360),z.duz("e8ecec",0.1),(90,0,0),14)
        boru([(0.012,1.07,0.322),(0.030,0.80,0.372),(0.020,0.42,0.420),(0.010,0.26,0.445)],0.0045,KAUCUK,6); kutu((0.036,0.10,0.052),(0,0.70,0.390),z.duz("eef0ea",0.5),(-8,0,0),pah=0.006)
        boru([(-0.075,0.112,-0.10),(-0.150,0.020,-0.13)],0.0075,ms,7)
def moped():
    """70'ler mopedi (markasız): preslenmiş gövde, kutu motor, tel jant; orta ayakta"""
    grup("moped"); by = z.boyali("cfc6ac",0.28,0.9,pas=0.7); kr = z.boyali("6a1f1c",0.3,0.6); dr = z.duz("4a2616",0.42,kab=0.0008); mt = z.metal("7c8085",0.42,0.6,ok=0.15)
    A, O_ = (0,0.31,-0.56), (0,0.29,0.60); [_teker(p,0.278,0.029,KRM,32,0.03) for p in (A,O_)]
    def profil(P,gen,mat,pah=0.02):      # yan görünüş çokgeni kalınlaştırılır
        bm = bmesh.new(); U = [bm.verts.new((gen/2,y,q)) for q,y in P]; D = [bm.verts.new((-gen/2,y,q)) for q,y in P]; bm.faces.new(U); bm.faces.new(D[::-1]); n = len(P); [bm.faces.new((U[i],D[i],D[(i+1)%n],U[(i+1)%n])) for i in range(n)]; bmesh.ops.recalc_face_normals(bm,faces=bm.faces); kit._pah(bm,pah,7); o = ekle(bm,mat,eksen=2,ad="profil"); keskin(o,40); return o
    profil([(0.40,0.80),(0.34,0.86),(0.20,0.62),(0.04,0.545),(-0.16,0.60),(-0.30,0.68),(-0.62,0.64),(-0.68,0.57),(-0.50,0.50),(-0.22,0.44),(0.02,0.40),(0.22,0.47),(0.36,0.64)],0.115,by,0.035); profil([(0.235,0.640),(0.10,0.560),(0.00,0.545),(-0.17,0.595),(-0.19,0.665),(-0.10,0.725),(0.06,0.745),(0.21,0.735)],0.165,kr,0.045)
    boru([(0,0.90,0.335),(0,0.62,0.455)],0.028,by,12,False); [boru([(s*0.062,0.66,0.44),(s*0.066,0.48,0.51),(s*0.066,0.29,0.60)],0.017,by,9) for s in (-1,1)]; [boru([(s*0.062,0.40,0.545),(s*0.062,0.60,0.465)],0.024,KRM,10,False) for s in (-1,1)]
    for p,a0,a1,m in ((A,0.1,2.9,by),(O_,0.35,2.75,by)):      # çamurluk: dolu yarım oluk
        bm = bmesh.new(); L = []
        for i in range(19):
            a = a0+(a1-a0)*i/18; r_ = 0.335; L.append([bm.verts.new((x,p[1]+math.sin(a)*(r_-d),p[2]+math.cos(a)*(r_-d))) for x,d in ((-0.056,0.040),(-0.052,0.012),(-0.028,0.0),(0,-0.003),(0.028,0.0),(0.052,0.012),(0.056,0.040))])
        for q,w in zip(L,L[1:]): [bm.faces.new((q[i],q[i+1],w[i+1],w[i])) for i in range(6)]
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); ekle(bm,m,eksen=2,ad="camurluk")
    with ic((0,0.30,0.02)): kutu((0.13,0.17,0.25),(0,0.02,0),mt,pah=0.035,seg=3); torna([(0,-0.012),(0.085,-0.012),(0.095,0),(0.09,0.03),(0.06,0.042),(0,0.045)],(0.07,0.0,-0.02),mt,(0,0,-90),22); [torna([(0.045,0),(0.070,0.003),(0.070,0.008),(0.045,0.011)],(0,0.03,0.13+0.017*i),mt,(90,0,0),16,True) for i in range(7)]; silindir(0.047,0.13,(0,0.03,0.18),mt,(90,0,0),16); boru([(0.02,-0.03,0.20),(0.06,-0.13,0.16),(0.09,-0.16,-0.05),(0.10,-0.12,-0.25)],0.014,KRM,9); boru([(0.10,-0.12,-0.25),(0.10,-0.04,-0.72)],0.029,KRM,12,False)
    for s,a in ((1,20),(-1,200)): b = math.radians(a); q = (s*0.13,0.29-math.sin(b)*0.13,-0.04+math.cos(b)*0.13); boru([(s*0.08,0.29,-0.04),(s*0.12,0.29,-0.04),q],0.0095,KRM,7); k1((0.09,0.025,0.065),(q[0]+s*0.05,q[1],q[2]),KAUCUK)
    kutu((0.23,0.075,0.21),(0,0.855,-0.27),dr,(4,0,0),pah=0.034,seg=4); kutu((0.13,0.065,0.17),(0,0.862,-0.13),dr,pah=0.03,seg=4); boru([(0,0.66,-0.26),(0,0.83,-0.27)],0.014,KRM,9,False)
    boru([(-0.32,1.03,0.17),(-0.26,1.05,0.24),(-0.09,0.955,0.325),(0.09,0.955,0.325),(0.26,1.05,0.24),(0.32,1.03,0.17)],0.012,KRM,9); [boru([(s*0.32,1.03,0.17),(s*0.345,1.02,0.07)],0.0175,KAUCUK,10,False) for s in (-1,1)]; [boru([(s*0.27,1.045,0.225),(s*0.31,1.03,0.23),(s*0.36,1.01,0.12)],0.0045,KRM,6) for s in (-1,1)]
    torna([(0,0.085),(0.05,0.075),(0.080,0.04),(0.086,0.0),(0.078,-0.004)],(0,0.875,0.40),by,(-90,0,0),22); torna([(0.084,0.0),(0.088,0.004),(0.084,0.010),(0.076,0.010)],(0,0.875,0.402),KRM,(90,0,0),22); torna([(0.076,0.004),(0.05,0.013),(0,0.018)],(0,0.875,0.402),z.duz("c4c8c4",0.06,kab=0.),(90,0,0),22); torna([(0,0.02),(0.028,0.02),(0.030,0.0)],(0,0.965,0.345),KRM,(25,0,0),14)
    with ic((0,0.70,-0.60)): [boru([(x,0,0.22),(x,0,-0.20)],0.006,KRM,6,False) for x in (-0.09,-0.03,0.03,0.09)]; [boru([(-0.095,0,q),(0.095,0,q)],0.0065,KRM,6,False) for q in (0.20,0.0,-0.20)]; [boru([(s*0.09,0,-0.12),(s*0.068,-0.36,0.03)],0.0065,KRM,6,False) for s in (-1,1)]; kutu((0.08,0.05,0.03),(0,-0.10,-0.265),z.duz("8a1a14",0.12),pah=0.012); boru([(0,0,-0.198),(0,-0.045,-0.245),(0,-0.10,-0.252)],0.0065,KRM,6); 
    [boru([(s*0.05,0.24,-0.08),(s*0.13,0.012,-0.14),(s*0.17,0.010,-0.14)],0.010,mt,8,False) for s in (-1,1)]; AY_ = z.duz("a4a8a6",0.30,gur=0.1); [(boru([(s*0.05,0.235,0.02),(s*0.205,0.014,0.085)],0.0135,AY_,9,False), k1((0.060,0.010,0.050),(s*0.215,0.006,0.088),AY_,pah=0.002)) for s in (-1,1)]; k1((0.10,0.055,0.40),(0.085,0.315,-0.28),kr,pah=0.012)
def zemin(X=57):
    """asfalt (hafif bombe), taş bordür, karo kaldırım: tek ağ, köşe renginin kırmızısı yüzey türü (0 asfalt, 0,5 karo, 1 granit). Doku dünyadan izdüşer."""
    grup("zemin"); rn = random.Random(5); G = {}
    def izi(o,m): isaret._ek(o,"tur",'FLOAT',m); return o
    def serit(z0,z1,nz,h,m,nx=int(X)):
        bm = bmesh.new(); V = [[bm.verts.new((-X+2*X*i/nx,h(z0+(z1-z0)*j/nz),z0+(z1-z0)*j/nz)) for i in range(nx+1)] for j in range(nz+1)]
        for j in range(nz):
            for i in range(nx): bm.faces.new((V[j+1][i],V[j+1][i+1],V[j][i+1],V[j][i]))
        izi(ekle(bm,GRI,eksen=0,ad="zemin"),m)
    YB = lambda zz: sokak2.YOLY-0.05+0.05*math.sin(math.pi*max(0,min(1,(zz-4.93)/10.04)))
    serit(4.93,14.97,14,YB,0.); serit(3.20,4.785,3,lambda q: 0.0,0.5); serit(15.115,17.5,3,lambda q: 0.0,0.5)      # karo bordürün altına girer: arada boşluk kalmaz
    # sokağın sonu: iki uçta yarıçapı 26 m olan kıvrım (uç +x: +z'ye, uç -x: -z'ye döner)
    for yn in (1,-1):
        cx, cz = 56., 35.95
        def halka(z0,z1,nz,h,m,na=26,a1=100.):
            bm = bmesh.new(); V = []
            for j in range(nz+1):
                r_ = cz-(z0+(z1-z0)*j/nz); y = h(z0+(z1-z0)*j/nz); L = []
                for i in range(na+1): a = math.radians(a1*i/na); X_, Z_ = cx+r_*math.sin(a), cz-r_*math.cos(a); L.append(bm.verts.new((X_,y,Z_) if yn > 0 else (-X_,y,20.7-Z_)))
                V.append(L)
            for j in range(nz):
                for i in range(na): bm.faces.new((V[j+1][i],V[j+1][i+1],V[j][i+1],V[j][i]))
            izi(ekle(bm,GRI,eksen=0,ad="zemin"),m)
        halka(4.93,14.97,8,YB,0.); halka(3.0,4.752,2,lambda q: 0.0,0.5); halka(15.148,17.7,2,lambda q: 0.0,0.5); halka(4.755,4.945,1,lambda q: 0.004,1.); halka(4.93,4.945,1,lambda q: 0.004 if q < 4.94 else -0.19,1.); halka(14.955,15.145,1,lambda q: 0.004,1.)
    for bz in (4.85,15.05):
        for i in range(-57,57): izi(kutu((0.988,0.26,0.19),(i+0.5,-0.125+rn.uniform(-0.004,0.004),bz),GRI,(rn.gauss(0,.3),rn.gauss(0,.3),rn.gauss(0,.25)),0.016,2,eksen=0),1.)
S.BINA.update({"lamba":lamba,"agac":agac,"agac_b":lambda: agac("agac_b",11),"cop":cop,"rogar":rogar,"izgara":izgara,"esik":esik,"birikinti":birikinti,"yaprak2":yaprak2,"kedi_a":lambda: kedi("kedi_a","otur","c08646","7c4a22","e8dcc8",AK_OTUR),"kedi_b":lambda: kedi("kedi_b","kivrik","b59a78","4e3a28","d8c8ac",AK_KIV,3600),"kedi_c":lambda: kedi("kedi_c","otur","26241f","161412","3a362e"),"bisiklet":bisiklet,"moped":moped,"skuter":skuter,"zemin":zemin})
def kepenk_kapali():
    """tamirhanenin kepengi inik (yatak odasından görünen hâli): altından ışık sızar"""
    grup("kepenk"); bina.kepenk(0,4.50,2.50,"7b8791",mal=bina.oluklu3("7b8791")); o = kutu((4.3,0.014,0.02),(0,0.007,-0.02),bina.AMP,pah=0,seg=1); yak(o,955,hx("ffe2b0"),5.)
S.BINA["kepenk"] = kepenk_kapali
