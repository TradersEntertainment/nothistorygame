# ek.py — büronun ikinci turu, 1: mimari (kirişler, tavan lambası, zemin, halı), pencere sediri, yastıklar, perdeler ve bağları
from ofis import *
import numpy as np
import bmalz as q2
from bmalz import ahs, met, emaye, dz, kum, dri, gor, isil, ton
KIR_ = ahs("63391f",0.56,0.8,0.004); KIRK = ahs("4a2a18",0.56,0.7,0.004); IP = kum("b48a3a"); IPK = kum("8a6426")
def izgara(vs, mat, ad="iz", uv=False, kap=False, ters=False, eksen=0, kal=0., don=None):
    """nokta ızgarası -> ağ (kap: u yönünde kapalı). uv: ızgara oranı resuv olur"""
    bm = bmesh.new(); V = [[bm.verts.new(p) for p in s] for s in vs]; n = len(vs[0])
    for a,b in zip(V,V[1:]):
        for i in range(n if kap else n-1): j = (i+1)%n; f = (a[i],a[j],b[j],b[i]); bm.faces.new(f[::-1] if ters else f)
    m = len(vs)-1; o = ekle(bm,mat,eksen=eksen,ad=ad)
    if uv: a = o.data.attributes.new("resuv",'FLOAT_VECTOR','POINT'); a.data.foreach_set("vector",[c for j in range(m+1) for i in range(n) for c in (don(i/(n-1),j/m) if don else (i/(n-1),j/m))+(0.,)])
    if kal: md = o.modifiers.new("s",'SOLIDIFY'); md.thickness = kal; md.offset = 0.
    return o
def halat(nok, rr, mat, kol=3, bur=34., n=6, adim=8, kapali=False):
    """bükülü kordon: eksen eğrisi çevresinde sarmal kollar"""
    P = [Vector(p) for p in nok]; yol = []; L = len(P)
    for i in range(L if kapali else L-1):
        g = (lambda k: P[k%L]) if kapali else (lambda k: P[max(0,min(L-1,k))]); a,b,c,d = g(i-1),g(i),g(i+1),g(i+2)
        for t in range(adim): u = t/adim; yol.append(0.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
    yol.append(yol[0].copy() if kapali else P[-1]); s = [0.]
    for a,b in zip(yol,yol[1:]): s.append(s[-1]+(b-a).length)
    top = s[-1]; ds = 0.0085 if kol > 1 and bur > 30 else 0.012; N = max(6,int(top/ds)); ek = []; j = 0
    for i in range(N+1):
        x = top*i/N
        while j < len(s)-2 and s[j+1] < x: j += 1
        ek.append(yol[j].lerp(yol[j+1],(x-s[j])/max(1e-9,s[j+1]-s[j])))
    on = None; cer = []
    for i,p in enumerate(ek):
        t = (ek[min(i+1,N)]-ek[max(i-1,0)]).normalized(); on = (t.cross(Vector((0.13,0.97,0.2))) if on is None else on); on = (on-t*on.dot(t)).normalized(); cer.append((on.copy(),t.cross(on)))
    tur = round(top*bur) if kapali else top*bur
    for k in range(kol): boru([tuple(p+(cer[i][0]*math.cos(TAU*(k/kol+tur*i/N))+cer[i][1]*math.sin(TAU*(k/kol+tur*i/N)))*rr*0.52) for i,p in enumerate(ek)],rr*0.60,mat,n,False)
def puskul(p, boy=0.11, rr=0.021, mat=None, koy=None, egik=(0,0,0)):
    """düğüm + bağ + yivli etek"""
    mat = mat or IP; koy = koy or IPK
    with ic(p,egik):
        kure(rr*0.62,(0,-rr*0.5,0),mat,s=(1,1.05,1),n=18); simit(rr*0.50,rr*0.17,(0,-rr*1.12,0),koy,n=20,m=6); n = 44; vs = []
        for j in range(9): t = j/8; r0 = rr*(0.46+0.62*math.sin(min(1,t*1.5)*1.45)-0.10*t*t); vs.append([(math.cos(TAU*i/n)*r0*(1+0.10*math.sin(11*TAU*i/n+t*0.7)*min(1,t*3)),-rr*1.15-boy*t-0.004*math.sin(3*TAU*i/n)*t,math.sin(TAU*i/n)*r0*(1+0.10*math.sin(11*TAU*i/n+t*0.7)*min(1,t*3))) for i in range(n)])
        vs.append([(x*0.25,y+0.003,z_*0.25) for x,y,z_ in vs[-1]]); izgara(vs,mat,"puskul",kap=True,eksen=1); simit(rr*0.80,rr*0.10,(0,-rr*1.12-boy*0.16,0),koy,n=24,m=6)
def konsol(p, ry, der=0.185, yuk=0.235, en=0.135):
    """kirişin oturduğu ahşap konsol: abak + S kıvrımlı gövde"""
    with ic(p,(0,ry,0)):
        kutu((en+0.055,0.026,der+0.026),(0,-0.013,(der+0.026)/2-0.012),KIR_,pah=0.006,seg=3); k = der/0.185; pr = [(-0.012,-0.024),(der,-0.024),(der,-0.040)]
        for i in range(1,17): t = i/16; pr.append((der*(1-0.80*(t**1.35))+0.026*k*math.sin(t*TAU*0.98),-0.040-(yuk-0.075)*t))
        pr += [(0.030*k+0.006,-yuk+0.020),(0.020*k+0.006,-yuk),(-0.012,-yuk)]; levha([(-a,b) for a,b in pr][::-1],en,(0,0,0),KIRK,(0,90,0),pah=0.006,eksen=1); [levha([(-a*0.80-0.006,b*0.88-0.012) for a,b in pr][::-1],0.010,(s*en/2,0,0),KIR_,(0,90,0),pah=0.004,eksen=1) for s in (-1,1)] if der > 0.12 else None
def kirisler():
    grup("oda"); pr = [(-0.112,0.004),(-0.112,-0.012),(-0.101,-0.017),(-0.088,-0.036),(-0.085,-0.040),(-0.085,-0.100),(-0.080,-0.108),(-0.066,-0.112),(-0.063,-0.128),(-0.056,-0.131)]; pr = pr+[(-a,b) for a,b in pr[::-1]]
    def kir(u,p,r):
        with ic(p,r): levha(pr,u,(0,0,0),KIR_,(0,90,0),pah=0.0025,eksen=2)
    [kir(W+0.05,(0,H,q),(0,0,0)) for q in (1.5,4.5)]; [kir(D+0.05,(q,H-0.0006,D/2),(0,90,0)) for q in (-1.5,1.5)]; yb = H-0.129
    for a in (-1.5,1.5):
        for q in (1.5,4.5): kutu((0.215,0.030,0.215),(a,H-0.136,q),KIRK,pah=0.009,seg=3); torna([(0,-0.050),(0.018,-0.049),(0.030,-0.042),(0.034,-0.032),(0.052,-0.030),(0.066,-0.022),(0.072,-0.010),(0.084,-0.008),(0.088,0.0),(0,0.0)],(a,H-0.150,q),KIR_,n=40)
    [konsol((-W/2,yb,q),90) for q in (1.5,4.5)]; [konsol((W/2,yb,q),-90,0.070,0.150) for q in (1.5,4.5)]; [konsol((q,yb,0),0) for q in (-1.5,1.5)]; [konsol((q,yb,D),180) for q in (-1.5,1.5)]
def gobek():
    """tavan göbeği: kademeli alçı, on altı yaprak ve inci dizisi"""
    AL_ = dz("d9cfb4",0.72,0.05,0.5); torna([(0,H),(0.330,H),(0.334,H-0.010),(0.322,H-0.022),(0.306,H-0.026),(0.300,H-0.018),(0.286,H-0.018),(0.276,H-0.032),(0.262,H-0.036),(0.250,H-0.026),(0.150,H-0.022),(0.138,H-0.034),(0.122,H-0.046),(0.112,H-0.047),(0,H-0.047)],(0,0,3.0),AL_,n=72); torna([(0.112,H-0.044),(0.113,H-0.052),(0.106,H-0.058),(0.092,H-0.064),(0.070,H-0.084),(0.040,H-0.100),(0.018,H-0.106),(0,H-0.106)],(0,0,3.0),met('8f6e34',0.40),n=56)
    for i in range(16): a = TAU*i/16; kure(0.050,(math.cos(a)*0.200,H-0.024,3.0+math.sin(a)*0.200),AL_,(0,-math.degrees(a),0),s=(0.94,0.34,0.36),n=16)
    for i in range(44): a = TAU*i/44; kure(0.0105,(math.cos(a)*0.293,H-0.021,3.0+math.sin(a)*0.293),AL_,n=10)
def abaj_ic(m):
    """abajurun içi: 24 dilimli buzlu cam. Dilim açıdan hesaplanır (UV'den hesaplanınca yüz sınırında basamak yapıyordu); ampulün çevresi sıcak, etek kehribara söner"""
    q = m.ayir(m.attr("resuv").outputs["Vector"]); v = q[1]; g = m.gur(m.dunya,9.,3,0.5); t = m.kar(m.mat('POWER',m.ara(v,0.02,0.98),1.7),(0.036,0.0160,0.0044),(0.185,0.102,0.038))
    p = m.ayir(m.dunya); ac = m.mat('ARCTAN2',m.mat('ADD',p[1],3.0),p[0]); d = m.mat('MULTIPLY',m.mat('ABSOLUTE',m.mat('SUBTRACT',m.mat('FRACT',m.mat('MULTIPLY',ac,24.0/TAU)),0.5)),2.0)      # 0 dilimin ortası, 1 dikiş
    t = m.kar(m.mat('MULTIPLY',m.mat('POWER',d,2.2),0.62),t,(0.020,0.0078,0.0020)); t = m.kar(m.ara(d,0.93,0.985,0.,0.62),t,(0.0100,0.0036,0.0010))
    h = m.ara(m.mat('ABSOLUTE',m.mat('SUBTRACT',v,0.16)),0.010,0.030,1.,0.); t = m.kar(m.mat('MULTIPLY',h,0.45),t,(0.018,0.0076,0.0022)); return m.kar(m.ara(g,0.30,0.72,0.,0.22),t,(0.030,0.0140,0.0042))
def sarkit():
    """emaye abajur: dışı koyu yeşil, içi krem; kenarında boncuk; ayrıca ampul ve duy"""
    pir = met("b48a3c",0.30); gobek(); boru([(0,H-0.06,3.0),(0,H-0.21,3.0)],0.0075,pir,12,False); torna([(0,2.835),(0.020,2.835),(0.034,2.820),(0.038,2.795),(0.030,2.785),(0,2.785)],(0,0,3.0),pir,n=36)
    dis = [(0.036,2.801),(0.060,2.795),(0.105,2.783),(0.150,2.766),(0.205,2.737),(0.250,2.702),(0.282,2.668),(0.301,2.638),(0.3075,2.622)]; ic_ = [(0.3055,2.620),(0.2985,2.632),(0.278,2.663),(0.246,2.697),(0.202,2.731),(0.147,2.760),(0.103,2.777),(0.060,2.788),(0.034,2.792)]
    n = 88
    def yuz(pr,mat,ic__): izgara([[(math.cos(TAU*i/n)*r,y,math.sin(TAU*i/n)*r) for i in range(n)] for r,y in pr],mat,"abajur",kap=True,ters=ic__,eksen=1)
    with ic((0,0,3.0)): yuz(dis,emaye("1f4f3e",0.34,0.2),False); izgara([[(math.cos(TAU*i/n)*r,y,math.sin(TAU*i/n)*r) for i in range(n)] for r,y in ic_],q2._bir("abajuric",lambda m: m.son((0.0060,0.0046,0.0030),0.95,1.,isik=abaj_ic(m))),"abajur",uv=True,kap=True,ters=False,eksen=1); simit(0.3068,0.0048,(0,2.6205,0),dz("0c0b09",0.85,0.02),n=88,m=10); kure(0.044,(0,2.662,0),isil("ffb45c",0.27,"ffd48c"),s=(1,1.22,1),n=30); torna([(0,2.790),(0.024,2.790),(0.024,2.745),(0.019,2.738),(0.019,2.708),(0,2.708)],(0,0,0),pir,n=26)
def zemin():
    """tek kuşbakışı ada: balıksırtı parke (düz) + halı; halının altı boş (UV örtüşmesin)"""
    grup("zemin"); (x0, z0, B) = ZEMIN; hx0, hx1, hz0, hz1 = -1.70, 1.70, 1.60, 4.00; f = lambda c: ((c[0]-x0)/B, 1-(c[2]-z0)/B); xs = [-3.02,-2.4,hx0,-0.7,0.,0.7,hx1,2.4,3.02]; zs = [0.,0.8,hz0,2.4,3.2,hz1,5.,6.02]; bm = bmesh.new(); V = {}
    def v(a,b): return V.setdefault((a,b),bm.verts.new((a,0,b))) if (a,b) not in V else V[(a,b)]
    for a,b in zip(xs,xs[1:]):
        for c,d in zip(zs,zs[1:]):
            if hx0 <= a and b <= hx1 and hz0 <= c and d <= hz1: continue
            bm.faces.new((v(a,d),v(b,d),v(b,c),v(a,c)))
    for a,b in ((-0.7,0.),(0.,0.7)): bm.faces.new((v(a,0.),v(b,0.),v(b,-0.10),v(a,-0.10)))
    o = ekle(bm,q2.zemin_(),duz=True,eksen=0,ad="parke"); resuv(o,f)
    def hm(m):
        i = m.n("ShaderNodeTexImage"); i.image = bpy.data.images.load(B_+"hali.png",check_existing=True); i.extension = 'EXTEND'; m.bag(m.attr("resuv").outputs["Vector"],i.inputs[0]); t = m.gur(m.dunya,95.,2,0.5); g = m.gur(m.dunya,2.4,3); a = m.kar(0.16,i.outputs[0],(0.040,0.032,0.030)); a = m.kar(m.ara(t,0.35,0.70,0.,0.34),a,(0.014,0.009,0.007)); a = m.kar(m.ara(g,0.48,0.8,0.,0.12),a,q2.hx("8a7a62")); hv = m.gur(m.olc(m.dunya,(1.4,1.,5.5)),1.,3,0.55); a = m.kar(m.ara(hv,0.36,0.66,0.,0.22),a,(0.010,0.009,0.010)); return m.son(a,0.95,0.,t,0.0034,bevel=0.)      # havın yatışı: enine açık-koyu şeritler
    bm = bmesh.new(); nx, nz = 68, 48; hy = []
    def Y(x,zz):
        e = min(x-hx0,hx1-x,zz-hz0,hz1-zz); kv = lambda s,w,g_: g_*math.exp(-(s/w)**2)      # iki alçak kıvrım: halı serili, basılmış
        return 0.0005+0.0185*math.sqrt(max(0.,1-(1-min(1,e/0.016))**2))+0.0012*noise.noise(Vector((x*2.3,zz*2.3,4.)))*min(1,e/0.1)+min(1,max(0,e-0.02)/0.22)*(kv(x+0.95-0.35*(zz-2.4)+0.05*math.sin(zz*5),0.075,0.013)+kv(x-1.10+0.22*(zz-2.7)+0.04*math.sin(zz*4+1),0.065,0.011))
    dl = lambda a,b,n: [a,a+0.005,a+0.016]+[a+0.016+(b-a-0.032)*i/n for i in range(1,n)]+[b-0.016,b-0.005,b]; X = dl(hx0,hx1,nx); Z = dl(hz0,hz1,nz); G = [[bm.verts.new((x,Y(x,zz),zz)) for x in X] for zz in Z]
    for a,b in zip(G,G[1:]):
        for i in range(len(X)-1): bm.faces.new((b[i],b[i+1],a[i+1],a[i]))
    o = ekle(bm,q2._bir("hali2",hm),eksen=0,ad="hali"); resuv(o,lambda c: ((c[0]-hx0)/(hx1-hx0),1-(c[2]-hz0)/(hz1-hz0)))
    # saçak: sık, kalın, bükümlü yün demetleri; kökte düğüm, ucu açılır (ince beyaz çizgi değil)
    grup("mob"); rs = random.Random(3); PS = kum("8f7a54"); PS2 = kum("7d6846"); nd = 118
    for s in (-1,1):
        for P_,par in ((PS,0),(PS2,1)):
            bm = bmesh.new()
            for i in range(par,nd,2):
                zz = hz0+0.012+(hz1-hz0-0.024)*i/(nd-1); xa = s*1.699
                if rs.random() < 0.03: continue
                L_ = rs.uniform(0.050,0.066); kay = rs.gauss(0,0.006); w0,w1,w2 = 0.0072,0.0088,0.0112*rs.uniform(0.8,1.15); ys = [0.0098,0.0092,0.0070,0.0046]; xs_ = [0.,0.30,0.68,1.0]; ws = [w0,w1,w1*1.05,w2]; sat = []
                for x_,y_,w_ in zip(xs_,ys,ws): zc = zz+kay*x_*x_+0.0020*math.sin(i*1.7+x_*4.); X_ = xa+s*L_*x_; sat.append([bm.verts.new(p) for p in ((X_,0.0006,zc-w_),(X_,y_,zc-w_*0.45),(X_,y_,zc+w_*0.45),(X_,0.0006,zc+w_))])
                for a,b in zip(sat,sat[1:]):
                    for k in range(3): q = (a[k],a[k+1],b[k+1],b[k]); bm.faces.new(q if s > 0 else q[::-1])
                q = sat[-1]; bm.faces.new(q[::-1] if s < 0 else q)
            bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]); ekle(bm,P_,eksen=0,ad="sacak")
        boru([(s*1.698,0.0085,hz0+0.012),(s*1.698,0.0085,hz1-0.012)],0.0062,kum("3b2a22"),8,False)
def minder2(sx, sz, T, p, mat, bmat, dug=(3,2), tohum=1, cok=0.0):
    """düğmeli kutu minder: çöküntüden köşeye giden kıvrımlar, biyeli iki kenar, hafif karınlı yan"""
    nx, nz = (46, 32) if sx > 0.6 else (36, 34); hx_, hz_ = sx/2, sz/2; dg = [((i-(dug[0]-1)/2)*sx/dug[0], (j-(dug[1]-1)/2)*sz/dug[1]) for i in range(dug[0]) for j in range(dug[1])]; gx, gz = sx/dug[0], sz/dug[1]
    def cizgi(x,zz,a,b):      # düğmeler arası dikiş çöküntüsü
        ax,az = a; bx,bz = b; dx,dz_ = bx-ax,bz-az; L = dx*dx+dz_*dz_; t = max(0.,min(1.,((x-ax)*dx+(zz-az)*dz_)/L)); return math.hypot(x-ax-dx*t,zz-az-dz_*t), t
    kom = [(a,b) for a in dg for b in dg if a < b and math.hypot(a[0]-b[0],a[1]-b[1]) < 1.05*max(gx,gz)]; dis = [(a,(math.copysign(hx_*1.02,a[0]) if abs(a[0]) > hx_-gx*0.6 else a[0], math.copysign(hz_*1.02,a[1]) if abs(a[1]) > hz_-gz*0.6 else a[1])) for a in dg]; dis = [(a,b) for a,b in dis if a != b]
    def ust(x,zz):
        u,v = x/hx_,zz/hz_; y = T/2+0.020*max(0.,(1-u*u)*(1-v*v))**0.45
        for a,b in kom: d,t = cizgi(x,zz,a,b); y -= 0.0065*math.exp(-(d/0.013)**2)*(1-0.55*math.sin(math.pi*t))
        for a,b in dis: d,t = cizgi(x,zz,a,b); y -= 0.0070*math.exp(-(d/0.012)**2)*(1-t)**1.2
        for a,b in dg: q = math.hypot(x-a,zz-b); y -= 0.024*math.exp(-(q/0.020)**1.6)+0.012*math.exp(-(q/0.060)**1.6)
        y -= cok*math.exp(-((x-0.03)/0.16)**2-((zz-0.04)/0.13)**2); return y+0.0035*noise.noise(Vector((x*8+tohum,zz*8,tohum)))*(1-abs(u)**6)*(1-abs(v)**6)
    kr = 0.035
    def cev(x,zz):      # köşeyi yuvarla
        ex, ez = abs(x)-(hx_-kr), abs(zz)-(hz_-kr)
        if ex > 0 and ez > 0: r = max(ex,ez); L = math.hypot(ex,ez); k = r/L if L > 0 else 1; return math.copysign(hx_-kr+ex*k,x), math.copysign(hz_-kr+ez*k,zz)
        return x, zz
    su = lambda i,n,h: h*math.sin((i/n-0.5)*math.pi)*0.35+h*(2*i/n-1)*0.65
    with ic(p):
        vs = []
        for j in range(nz+1):
            sr = []
            for i in range(nx+1): x,zz = cev(su(i,nx,hx_),su(j,nz,hz_)); sr.append((x,ust(x,zz),zz))
            vs.append(sr)
        izgara(vs,mat,"minder",ters=True); C = [vs[0][i] for i in range(nx)]+[vs[j][nx] for j in range(nz)]+[vs[nz][i] for i in range(nx,0,-1)]+[vs[j][0] for j in range(nz,0,-1)]; yan = []
        for k in range(9):
            t = k/8; sr = []
            for q,(x,y,zz) in enumerate(C): L = math.hypot(x/hx_,zz/hz_); kb = 0.010*math.sin(math.pi*t)+0.0022*math.sin(q*0.55+tohum)*math.sin(math.pi*t); a = math.atan2(zz*hx_/hz_,x); sr.append((x+math.copysign(kb,x)*min(1,abs(x)/hx_)**8,(y-0.002)*(1-t)+(-T/2)*t,zz+math.copysign(kb,zz)*min(1,abs(zz)/hz_)**8))
            yan.append(sr)
        izgara(yan,mat,"minder",kap=True)
        for h_ in (0,-1): boru([(yan[h_][q][0]*1.004,yan[h_][q][1]+(0.001 if h_ == 0 else 0.004),yan[h_][q][2]*1.004) for q in range(0,len(C),2)],0.0046,bmat,7,False,1,True)
        [torna([(0,0.0045),(0.006,0.0042),(0.0105,0.002),(0.0115,-0.001),(0.009,-0.004)],(a,ust(a,b)+0.0025,b),bmat,n=20) for a,b in dg]
def yastik2(boy, kal, p, r, mat, bmat, tohum=1, uv=False, cukur=0.012):
    """kırlent: içeri kavisli kenar, köşe kulakları, dikişten büzgü, altta karın"""
    n = 40; h = boy/2
    def nok(u,v,s):
        x = h*u*(1-0.085*(1-v*v)**1.5*abs(u)**3); y = h*v*(1-0.085*(1-u*u)**1.5*abs(v)**3); k = max(0.,(1-abs(u)**2.6)*(1-abs(v)**2.6))**0.62; t = kal/2*k*(1-0.20*v); e = min(1-abs(u),1-abs(v)); w = 0.
        for cx in (-1,1):
            for cy in (-1,1): dx, dy = u-cx, v-cy; q = math.hypot(dx,dy); a = math.atan2(dy*cy*-1,dx*cx*-1); w += 0.0085*math.exp(-((q-0.34)/0.26)**2)*math.sin(a*11+tohum*1.7+cx+2*cy)*math.sin(min(1,max(0,a/1.571))*math.pi)
        ken = u if abs(v) > abs(u) else v; w += 0.0042*math.exp(-((e-0.10)/0.10)**2)*math.sin(ken*23+tohum*2+noise.noise(Vector((ken*4,tohum,s)))*3); w += 0.010*noise.noise(Vector((u*1.6+tohum,v*1.6,s*3.)))*k; t += w*min(1,k*2.2)
        if s > 0: t -= cukur*math.exp(-((u-0.12)/0.42)**2-((v-0.25)/0.34)**2)
        yy = y-0.020*max(0,v)**2*(1-u*u)*boy/0.42; return (x,yy,s*t)
    su = lambda i: (lambda t: t*0.55+0.45*math.sin(t*math.pi/2))(2*i/n-1)
    with ic(p,r):
        for s in (1,-1): izgara([[nok(su(i),su(j),s) for i in range(n+1)] for j in range(n+1)],mat,"yastik",uv=uv,ters=s < 0,don=(lambda a,b: ((su(a*n)+1)/2,(su(b*n)+1)/2)) if uv else None)
        U = [su(i) for i in range(0,n,2)]; kn = [nok(u,-1,1) for u in U]+[nok(1,u,1) for u in U]+[nok(-u,1,1) for u in U]+[nok(-1,-u,1) for u in U]; halat(kn,0.0062,bmat,kol=2,bur=42.,n=5,adim=3,kapali=True)
def sedir():
    grup("mob"); MZ = ahs("8a5c36",0.44); MK = ahs("5a361f",0.5)
    with ic((2.7,0,3.0),(0,-90,0)):
        kutu((2.20,0.36,0.47),(0,0.225,-0.01),MZ,pah=0.004); kutu((2.18,0.05,0.44),(0,0.025,-0.03),MK,pah=0.003); kutu((2.24,0.032,0.52),(0,0.414,0),MZ,pah=0.010,seg=3)
        for i in range(4):
            xx = -0.81+i*0.54
            for a,b in (((0.46,0.018,0.014),(0,0.125)),((0.46,0.018,0.014),(0,-0.125)),((0.018,0.25,0.014),(-0.225,0)),((0.018,0.25,0.014),(0.225,0))): kutu(a,(xx+b[0],0.225+b[1],0.226),MZ,pah=0.006,seg=3)
            kutu((0.37,0.18,0.016),(xx,0.225,0.222),MZ,pah=0.008); torna([(0,0),(0.013,0),(0.014,0.004),(0.008,0.010),(0.011,0.018),(0.007,0.024),(0,0.025)],(xx,0.290,0.229),met("b48a3c"),(90,0,0),n=22)
        HR = kum("5c6046",None,par=0.45,puruz=0.92); BY = kum("c09a54")      # adaçayı kadife, pirinç rengi biye: çizgili hardal kumaş uzaktan tahta okunuyordu
        for i,(t,c) in enumerate(((2,0.004),(5,0.014),(9,0.007))): minder2(0.712,0.470,0.092,((i-1)*0.722,0.478,0.004),HR,BY,(3,2),t,c)
        yastik2(0.43,0.170,(-0.80,0.748,-0.150),(-19,10,5),kum("7a2430"),IP,1,cukur=0.020); yastik2(0.41,0.160,(0.80,0.742,-0.150),(-21,-13,-4),gor("kilim","kilim",0.93),kum("16302a"),4,True,0.016)
    # sedirin arkası: pencere altı ahşap sırtlık (çıplak sıva kalmasın)
    grup("oda"); PT = PETROL
    with ic((W/2,0,3.0),(0,-90,0)):
        kutu((2.62,0.90,0.014),(0,0.45,0.003),PT,pah=0,eksen=0); kutu((2.62,0.060,0.024),(0,0.872,0.014),PT,pah=0.003,eksen=0)
        for i in range(5): kutu((0.07,0.42,0.024),(-1.26+i*0.63,0.635,0.014),PT,pah=0.003)
        for i in range(4): kutu((0.47,0.30,0.022),(-0.945+i*0.63,0.655,0.010),PT,pah=0.010,seg=2)
def perdeler():
    grup("mob"); pir = met("b48a3c",0.30); yk = 2.800; PD = kum("78202a",None,par=0.55)
    boru([(2.86,yk,1.02),(2.86,yk,4.98)],0.015,pir,18,False)
    for q in (1.00,5.00): torna([(0,-0.03),(0.015,-0.03),(0.026,-0.018),(0.018,-0.004),(0.030,0.010),(0.036,0.026),(0.030,0.044),(0.014,0.056),(0.008,0.066),(0,0.068)],(2.86,yk,q),pir,(90 if q > 3 else -90,0,0),n=30)
    for q in (1.10,3.0,4.90): torna([(0,0),(0.030,0),(0.032,0.005),(0.014,0.012),(0.011,0.10),(0.016,0.118),(0,0.120)],(3.0,yk+0.004,q),pir,(0,0,90),n=24); simit(0.021,0.0055,(2.86,yk,q),pir,(90,0,0),n=28,m=8)
    for s in (-1,1):
        zc = 3.0+s*1.53; nx, ny, kv = 126, 32, 7; vs = []; yb = 1.20
        for j in range(ny+1):
            t = j/ny; y = yk-0.022-t*(yk-0.022-0.016); bag = math.exp(-abs((y-yb)/(0.40 if y > yb else 0.30))**1.7); gen = 0.66*(1-0.60*bag); kay = s*0.125*bag; sr = []; der = 0.052*(1-0.34*bag)
            for i in range(nx+1):
                u = i/nx; uw = u+0.034*math.sin(TAU*1.7*u+s*1.3)+0.017*math.sin(TAU*3.3*u+2.1*s); f_ = TAU*kv*uw+0.75*math.sin(t*2.6+s)*(1-bag)+0.5*math.sin(u*5+s)*(0.4+t); amp = 0.72+0.42*noise.noise(Vector((uw*kv*0.95,s*3.,t*0.8)))*2.; yig = math.exp(-((y-yb-0.13)/0.085)**2)*0.022+math.exp(-((y-yb+0.10)/0.07)**2)*0.014; dl = der*amp*(math.sin(f_)+0.30*math.sin(2*f_+0.8))*(0.62+0.38*min(1,t*3))+0.012*math.sin(f_*0.43+t*4.)*(1-0.6*bag)+yig*math.cos(TAU*(u-0.5)*0.9)*-1.+0.0065*bag*math.sin(3.*f_+y*46.); sr.append((2.858-0.012*bag+dl,y+(0.008*math.sin(u*9.+s) if j == ny else 0),zc+kay+(u-0.5)*gen))
            i0, i1 = sr[0], sr[-1]; sr = [(i0[0]+0.034,i0[1],i0[2]+0.040),(i0[0]+0.030,i0[1],i0[2]+0.010),(i0[0]+0.014,i0[1],i0[2]-0.001)]+sr+[(i1[0]+0.014,i1[1],i1[2]+0.001),(i1[0]+0.030,i1[1],i1[2]-0.010),(i1[0]+0.034,i1[1],i1[2]-0.040)]; vs.append(sr)      # iki kenar arkaya kıvrılır: yandan bakınca arka yüz görünmez
        o = izgara(vs,PD,"perde",ters=False); o.data.polygons.foreach_get("normal",(nq := np.empty(len(o.data.polygons)*3,np.float32))); o.data.flip_normals() if nq[0::3].mean() > 0 else None
        for i in range(kv+1): simit(0.0225,0.0030,(2.86,yk-0.004,zc-0.315+0.63*i/kv),pir,(90,0,0),n=22,m=6); boru([(2.86,yk-0.026,zc-0.315+0.63*i/kv),(2.860,yk-0.040,zc-0.315+0.63*i/kv)],0.003,pir,6,False)
        # bağ: duvar topuzundan çıkan kordon perdeyi dolanır, topuza döner; topuzda iki püskül
        zb = zc+s*0.125; zk = zc+s*0.435; yk2 = 1.31; g = 0.66*0.40/2
        with ic((3.0,yk2,zk),(0,-90,0)): torna([(0,0),(0.040,0),(0.042,0.005),(0.030,0.012),(0.013,0.018),(0.011,0.060),(0.016,0.068),(0.026,0.076),(0.029,0.088),(0.022,0.100),(0.009,0.106),(0,0.107)],(0,0,0),pir,(90,0,0),n=32)
        xk = 2.945; q = [(xk-0.012,yk2+0.002,zk),(2.875,1.268,zk-s*0.075),(2.800,1.222,zb+s*(g+0.022)),(2.776,1.196,zb+s*0.055),(2.776,1.182,zb-s*0.055),(2.808,1.172,zb-s*(g+0.018)),(2.876,1.172,zb-s*(g+0.040)),(2.938,1.180,zb-s*(g-0.02)),(2.960,1.200,zb+s*0.02),(2.962,1.240,zb+s*(g+0.02)),(xk+0.016,yk2-0.004,zk-s*0.02)]; halat(q,0.0105,IP,3,26.,5,6)
        simit(0.0165,0.0085,(xk,yk2,zk),IP,(0,0,90),n=26,m=8); [ (halat([(xk-0.004,yk2-0.014,zk+w_*0.6),(xk-0.016,yk2-0.05,zk+w_),(xk-0.018,yk2-L_,zk+w_*1.15)],0.0058,IP,2,40.,6,6), puskul((xk-0.018,yk2-L_+0.004,zk+w_*1.15),0.100,0.0215)) for w_,L_ in ((0.012,0.115),(-0.022,0.170))]
