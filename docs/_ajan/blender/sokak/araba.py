# araba.py: 1970-90 yerli sedan / steyşın / kamyonet (markasız). Ön +z, tekerlek altı y=0. Kasa = plan çevresi x düşey kesit; çamurluk ağzı,
# kapı aralığı, ızgara ve cam boşlukları ağın kendisinde (boole yok). Cam ayrı grup: <ad>_cam (dokusuz, oyunda yansıtan saydam yüz).
from sokak import *
import sokak as S, numpy as np
def V(*a): return Vector(a)
def ara_(a,b,t): return a+(b-a)*t
def yumu(a,b,x): t = max(0.,min(1.,(x-a)/(b-a))); return t*t*(3-2*t)
def boya2(h):
    """vernikli boya; metal kanalı 0,5 = 'boya' işareti (oyunda renk çarpanı ve vernik yalnız buna uygulanır)"""
    def f(m):
        c = hx_(h); w = m.dunya; g = m.gur(w,2.2,4); d = m.ayir(w); a = m.kar(m.ara(g,0.35,0.7), tuple(x*0.90 for x in c), c)
        cam = m.mat('MULTIPLY', m.ara(m.mat('ADD',d[2],m.mat('MULTIPLY',m.gur(w,7.,5,0.65),0.22)),0.24,0.52,1.,0.), m.ara(m.gur(w,26.,5,0.7),0.30,0.62)); a = m.kar(m.mat('MULTIPLY',cam,0.75), a, hx_("3a3024"))
        a = m.kar(m.mat('MULTIPLY',m.kir(0.02),0.85), a, hx_("060606")); return m.son(a, m.karf(cam, m.karf(g,0.10,0.20), 0.55), 0.5, bevel=0.003)
    return S.z._bir("boya2"+h, f)
def hx_(h): return S.z.hx(h)
KR = S.z.metal("d4d8dc",0.16,0.15,kir=0.35); SY = S.z.duz("0b0b0c",0.55,kir=0.3); KCK = S.z.duz("121213",0.72,ol=140.,kab=0.0006); ICD = S.z.duz("050505",0.95,kir=0.2); DOS = S.z.bez("4a3a2c"); DOS2 = S.z.bez("2c3138"); GOS = S.z.duz("191a1c",0.6); JNT = S.z.metal("a9adb2",0.30,0.4,kir=0.5); DSK = S.z.metal("55585c",0.5,ok=0.3)
class Ag:
    def __init__(s): s.v = []; s.f = []
    def yama(s, P, atla=None, ters=False):
        """P[i][j] nokta ızgarası"""
        k = len(s.v); n, m = len(P), len(P[0]); [s.v.append(q) for r in P for q in r]
        for i in range(n-1):
            for j in range(m-1):
                if atla and atla(i,j): continue
                f = (k+i*m+j, k+(i+1)*m+j, k+(i+1)*m+j+1, k+i*m+j+1); s.f.append(f[::-1] if ters else f)
    def bitir(s, mat, ayna=True, aci=30, ad="p", kaynak=2e-4, dis=None):
        bm = bmesh.new(); vs = [bm.verts.new(q) for q in s.v]
        for f in s.f:
            try: bm.faces.new([vs[i] for i in f])
            except ValueError: pass
        if ayna: g = bmesh.ops.duplicate(bm, geom=bm.verts[:]+bm.edges[:]+bm.faces[:]); [setattr(v,'co',Vector((-v.co.x,v.co.y,v.co.z))) for v in g["geom"] if isinstance(v,bmesh.types.BMVert)]; bmesh.ops.reverse_faces(bm, faces=[f for f in g["geom"] if isinstance(f,bmesh.types.BMFace)])
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=kaynak); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=1e-5)
        if dis is not None:      # dışa dönük: verilen noktadan uzağa bakan alan çoğunlukta olsun
            t = sum(f.calc_area()*f.normal.dot((f.calc_center_median()-Vector(dis)).normalized()) for f in bm.faces if (f.normal_update() or True)); 
            if t < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        return keskin(ekle(bm, mat, eksen=2, ad=ad), aci)
def coons(alt, ust, sol, sag, kabar):
    """alt/ust: u boyunca (v=0/1), sol/sag: v boyunca (u=0/1); kabar(u,v) yükseklik eki. Döner P[v][u]"""
    nu, nv = len(alt), len(sol); P = []
    def pr(L): d = [0.]; [d.append(d[-1]+(L[i+1]-L[i]).length) for i in range(len(L)-1)]; return [x/max(d[-1],1e-9) for x in d]
    ua, uu, vs_, vg = pr(alt), pr(ust), pr(sol), pr(sag)
    for j in range(nv):
        r = []
        for i in range(nu):
            v0 = (vs_[j]+vg[j])/2; u0 = ara_(ua[i],uu[i],v0); v = ara_(vs_[j],vg[j],u0)
            q = alt[i]*(1-v)+ust[i]*v+sol[j]*(1-u0)+sag[j]*u0-(alt[0]*(1-u0)*(1-v)+alt[-1]*u0*(1-v)+ust[0]*(1-u0)*v+ust[-1]*u0*v); r.append(q+V(0,kabar(u0,v),0))
        P.append(r)
    return P
def supur(yol, kesit, mat, ad="tampon", kapat=True, aci=35):
    """kesit [(dışa, yukarı)] yol [(nokta, dış yön)] boyunca süpürülür"""
    bm = bmesh.new(); H = [[bm.verts.new(p+n*a+V(0,b,0)) for a,b in kesit] for p,n in yol]; m = len(kesit)
    for A,B in zip(H,H[1:]):
        for i in range(m): bm.faces.new((A[i],B[i],B[(i+1)%m],A[(i+1)%m]))
    if kapat: bm.faces.new(H[0]); bm.faces.new(H[-1][::-1])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return keskin(ekle(bm,mat,eksen=0,ad=ad),aci)
def lastik_teker(x, zz, s, yr=0.30, en=0.165, tip=0, don=0.):
    """lastik (yanaklı, dişli, yere basan yeri hafif yassı) + dolu jant + disk; s: dış yüz yönü"""
    with ic((x,yr,zz),(0,0 if s > 0 else 180,-90)), ic((0,0,0),(0,don,0)):
        e = en/2; J = yr*0.625
        pr = [(J-0.012,-e*0.55),(J,-e*0.80),(J+0.012,-e*0.92),(yr*0.80,-e*1.05),(yr*0.90,-e*1.04),(yr*0.955,-e*0.94),(yr*0.985,-e*0.78),(yr*0.997,-e*0.55)]; pr = pr+[(a,-b) for a,b in pr[::-1]]
        o = torna(pr,(0,0,0),KCK,n=48); 
        M = (EBEVEYN[-1]); Mi = M.inverted()
        for v in o.data.vertices:      # yere değen yer: 9 mm yassı, yanak şişkin
            w = M@v.co
            if w.y < 0.012: k = 0.012-w.y; w.y = 0.012-k*0.15; w.x += (1 if w.x > (M@V(0,0,0)).x else -1)*k*0.5; v.co = Mi@w
        for q in (-0.42,0.,0.42): simit(yr*0.9985,0.0028,(0,e*q,0),ICD,n=48,m=4)
        # jant: çukur sac + kapak
        torna([(J+0.004,e*0.90),(J-0.004,e*0.97),(J-0.014,e*0.90),(J-0.022,e*0.62),(J*0.86,e*0.50),(J*0.80,e*0.52),(J*0.62,e*0.78),(J*0.42,e*0.86),(J*0.36,e*0.80),(0,e*0.80)],(0,0,0),JNT,n=44)
        if tip == 0: torna([(J*0.40,e*0.80),(J*0.39,e*0.98),(J*0.33,e*1.10),(J*0.20,e*1.16),(0,e*1.18)],(0,0,0),KR,n=32)
        else: torna([(J*0.22,e*0.80),(J*0.21,e*1.0),(J*0.14,e*1.08),(0,e*1.10)],(0,0,0),KR,n=24); [torna([(0,0),(0.011,0),(0.011,0.012),(0.007,0.016),(0,0.016)],(math.cos(a*TAU/4)*J*0.31,e*0.80,math.sin(a*TAU/4)*J*0.31),KR,n=6) for a in range(4)]
        n = 12 if tip == 0 else 16
        for a in range(n):
            t = a*TAU/n; r_ = J*0.715
            with ic((math.cos(t)*r_,e*0.655,math.sin(t)*r_),(0,-math.degrees(t),0)): kutu((0.020 if tip == 0 else 0.016,0.010,0.034 if tip == 0 else 0.022),(0,0,0),ICD,(0,0,-18),pah=0.004,seg=2)
        torna([(J*0.95,-e*0.2),(J*0.95,-e*0.35),(0,-e*0.35)],(0,0,0),DSK,n=28); torna([(0,-e*0.30),(J*0.99,-e*0.30),(J*0.99,-e*0.50),(0,-e*0.50)],(0,0,0),ICD,n=28); silindir(0.006,0.03,(J*0.86,e*0.62,0),SY,n=8,pah=0)
def araba2(ad, renk="d8d4c8", tur="sedan", plaka="34 TR 1977", hero=False, far_yanik=False, ic_renk=None, tarak=True):
    grup(ad); by = boya2(renk); CAMG = ad+"_cam"; dos = DOS if ic_renk is None else S.z.bez(ic_renk)
    zf, zr, W0 = 2.06, (-2.06 if tur != "steyşın" else -2.12), 0.815; zw = (1.235,-1.235); esik = 0.205; rk = 0.075; cw, dk = 0.86, (-1.44 if tur == "sedan" else (-2.02 if tur == "steyşın" else -0.42)); ks = 20 if hero else 14
    def W(z): return W0-0.045*max(0.,(z-0.7)/1.36)**2-0.035*max(0.,(-z-0.9)/1.16)**2
    def T(z): return (0.935-0.115*max(0.,(z-0.75)/1.31)**1.35 if z > 0.75 else 0.935+0.012*yumu(0.,-1.2,z)-(0.030*max(0.,(-z-1.5)/0.56)**2 if tur == "sedan" else 0.))
    def dip(z):          # etek / çamurluk ağzı
        for q,h in zip(zw,(0.500,0.478)):
            u = abs(z-q)/0.350
            if u < 1.: return esik+(h-esik)*(1-u**2.6)**(1/2.1)
        return esik
    # ---- plan çevresi sütunları: (x, z, nx, nz, bölge)
    sut = []; Wf = W(zf); Wr = W(zr)
    bow = lambda x,s: 0.035*(x/0.77)**2
    onx = [0.,0.13,0.26,0.36,0.375,0.50,0.60,0.655,0.67]; 
    for x in onx: sut.append((x,zf-bow(x,1),0.,1.,"on"))
    for i in range(1,ks//2): t = (i/(ks//2))*math.pi/2; sut.append((Wf-rk+math.sin(t)*rk-0.0,zf-bow(Wf-rk,1)-rk+math.cos(t)*rk,math.sin(t),math.cos(t),"kf"))
    z0, z1 = zf-bow(Wf-rk,1)-rk, zr+bow(Wr-rk,1)+rk; zs = {round(z0,4),round(z1,4)}
    for q in zw: zs |= {round(q+0.350*math.copysign(abs(math.cos(math.pi*i/ks))**0.75,math.cos(math.pi*i/ks)),4) for i in range(ks+1)}
    zs |= {round(q,4) for q in (cw,dk,0.55,0.35,0.1,-0.1,-0.5,-0.7,1.7,1.8,1.9,-1.7,-1.8,-1.9) if z1 < q < z0}
    ar = {"sedan":(0.74,-0.24,-0.985),"steyşın":(0.74,-0.24,-0.985),"kamyonet":(0.74,-0.36)}[tur]      # kapı aralıkları
    for q in ar: zs = {z for z in zs if abs(z-q) > 0.016}|{round(q+k,4) for k in (-0.0055,-0.0035,0.0035,0.0055)}
    for z in sorted(zs,reverse=True): sut.append((W(z),z,1.,0.,"yan"))
    for i in range(1,ks//2): t = (i/(ks//2))*math.pi/2; sut.append((Wr-rk+math.cos(t)*rk,zr+bow(Wr-rk,1)+rk-math.sin(t)*rk,math.cos(t),-math.sin(t),"kr"))
    arx = [0.,0.13,0.255,0.27,0.40,0.41,0.55,0.66,0.67]
    for x in arx[::-1]: sut.append((x,zr+bow(x,1),0.,-1.,"arka"))
    ONL = [0.225,0.250,0.34,0.43,0.50,0.545,0.572,0.578,0.735,0.741,0.756]; ARL = [0.225,0.250,0.35,0.45,0.52,0.580,0.592,0.598,0.800,0.806,0.830]; r = 0.022
    def kesit(c):
        x,z,nx,nz,b = c; tp = T(z) if b in ("yan",) else (T(zf-0.12) if b in ("on","kf") else T(zr+0.10)); d = dip(z) if b == "yan" else esik
        YL = [d+(0.690-d)*q for q in (0.,0.05,0.18,0.34,0.52,0.70,0.86,0.97)]+[0.690,0.700,0.800]; t = 0. if b == "yan" else (abs(nz) if b[0] == "k" else 1.); O = ONL if nz > 0 else ARL
        if tur == "kamyonet" and nz <= 0 and b != "yan": O = [0.225,0.250,0.35,0.45,0.52,0.575,0.592,0.598,0.700,0.706,0.830]
        Y = [ara_(a,o,t) for a,o in zip(YL,O)]+[ara_(0.87,(0.768 if nz > 0 else 0.86),t) if b != "yan" else ara_(0.80,tp-r,0.6)]; ust = tp-r
        Y[-1] = min(Y[-1],ust-0.004); R_ = []
        for y in Y:
            a = 0.050*max(0.,(0.40-y)/0.20)**1.7 if y < 0.40 else 0.; a += 0.007*yumu(0.690,0.702,y)+0.030*max(0.,(y-0.70)/0.235)**1.4; 
            if b != "yan": a = a*(1-t)+t*(0.030*max(0.,(0.50-y)/0.2)**1.5)
            R_.append(V(x-nx*a,y,z-nz*a))
        uu = 0.007+0.030*max(0.,(ust-0.70)/0.235)**1.4; uu = uu*(1-t) if b != "yan" else uu
        for q in range(0,5): th = q/4*math.pi/2; R_.append(V(x-nx*(uu+r*(1-math.cos(th))),ust+r*math.sin(th),z-nz*(uu+r*(1-math.cos(th)))))
        if b == "yan":
            for q in ar:
                if abs(z-q) < 0.0045: R_ = [V(p.x-0.013*yumu(0.225,0.24,p.y),p.y,p.z) if p.y < tp+0.001 else p for p in R_]
        return R_
    K = [kesit(c) for c in sut]; g = Ag(); nr = len(K[0])
    izg = lambda i,j: sut[i][4] == "on" and sut[i+1][4] == "on" and 7 <= j < 8 and sut[i+1][0] <= 0.671
    stp = (lambda i,j: sut[i][4] == "arka" and sut[i+1][4] == "arka" and 7 <= j < 8 and sut[i][0] <= 0.671 and sut[i+1][0] > (0.40 if tur != "kamyonet" else 0.54)); 
    g.yama(K, lambda i,j: izg(i,j) or stp(i,j))
    # etek dönüşü (sac kalınlığı) ve çamurluk dudağı
    g.yama([[k[0],k[0]+V(-c[2]*0.022,0.0,-c[3]*0.022),k[0]+V(-c[2]*0.024,0.03,-c[3]*0.024)] for k,c in zip(K,sut)], ters=True)
    ii = [i for i,c in enumerate(sut) if c[4] == "on"]; kf = [i for i,c in enumerate(sut) if c[4] == "kf"]; orta_f = kf[len(kf)//2]; ic_ = min(range(len(sut)),key=lambda i: abs(sut[i][1]-cw) if sut[i][4] == "yan" else 9); id_ = min(range(len(sut)),key=lambda i: abs(sut[i][1]-dk) if sut[i][4] == "yan" else 9); kr = [i for i,c in enumerate(sut) if c[4] == "kr"]; orta_r = kr[len(kr)//2]; n = len(sut)
    U = [k[-1] for k in K]
    # kaput: cw hattı → ön
    on_ = U[:orta_f+1]; yan_ = U[orta_f:ic_+1]; mrk = [V(0,ara_(U[0].y,T(cw)+0.022,1-(1-i/(len(yan_)-1))**1.0),ara_(U[0].z,cw,i/(len(yan_)-1))) for i in range(len(yan_))]
    def dagit(a,b,m,ek): return [a.lerp(b,q)+V(0,ek*(1-q*q),0) for q in m]
    uo = [0.]; [uo.append(uo[-1]+(on_[i+1]-on_[i]).length) for i in range(len(on_)-1)]; uo = [q/uo[-1] for q in uo]
    # kaput aralığı: çamurluktan 7 cm içeride iki çizgi; kaputun kendisi iki boyuna kırıkla
    def kap(u,v): x = u*0.76; return 0.016*math.sin(math.pi*min(1,v*1.0))*(1-u*u)+0.007*(yumu(0.50,0.46,x)*yumu(0.02,0.2,v))
    mu = [0.,0.15,0.30,0.45,0.60,0.62,0.645,0.70,0.80,0.900,0.908,0.916,0.924,0.96,1.]
    def yeniden(L,m):
        d = [0.]; [d.append(d[-1]+(L[i+1]-L[i]).length) for i in range(len(L)-1)]; o = []
        for q in m:
            s_ = q*d[-1]; i = max(0,min(len(L)-2,next((k for k in range(len(L)-1) if d[k+1] >= s_-1e-9),len(L)-2))); o.append(L[i].lerp(L[i+1],(s_-d[i])/max(d[i+1]-d[i],1e-9)))
        return o
    def deste(on,yan,mrk,cizgi,kab,ark,ters):
        P = coons(yeniden(on,mu),[mrk[-1].lerp(yan[-1],q)+V(0,ark*(1-q*q)*0,0) for q in mu],mrk,yan,kab)
        for r_ in P:
            for j,q in enumerate(mu):
                if q in (0.908,0.916): r_[j] = r_[j]+V(0,-0.011,0)
        g.yama(P,ters=ters)
    deste(on_,yan_,mrk,None,kap,0.02,True)
    if tur == "sedan":
        ar_ = U[orta_r:][::-1]; yan_r = U[id_:orta_r+1][::-1]; mrk = [V(0,ara_(U[-1].y,T(dk)+0.012,i/(len(yan_r)-1)),ara_(U[-1].z,dk,i/(len(yan_r)-1))) for i in range(len(yan_r))]; deste(ar_,yan_r,mrk,None,lambda u,v: 0.012*math.sin(math.pi*v)*(1-u*u),0.02,False)
    # ---- kabin: taban ve tavan çevreleri, direkler arası boşluk
    ZB, ZT = {"sedan":(-1.40,-0.98),"steyşın":(-2.00,-1.80),"kamyonet":(-0.50,-0.40)}[tur]; HT = 1.385 if tur != "kamyonet" else 1.455
    Bp = [(0.,0.905),(0.30,0.895),(0.55,0.862),(0.640,0.838),(0.690,0.800),(0.722,0.745)]; Tp = [(0.,0.285),(0.28,0.275),(0.48,0.250),(0.535,0.235),(0.565,0.205),(0.583,0.165)]
    if tur == "kamyonet": by_ = [(0.60,-0.30,"dA"),(-0.24,-0.12,"dA"),(-0.34,-0.24,"B")]
    yanz = {"sedan":[(0.66,0.10,"w"),(0.50,0.02,"w"),(0.2,-0.06,"w"),(-0.205,-0.255,"B0"),(-0.275,-0.325,"B1"),(-0.6,-0.52,"w"),(-0.93,-0.76,"C0"),(-0.985,-0.80,"C1"),(-1.18,-0.90,"d")],
            "steyşın":[(0.66,0.10,"w"),(0.50,0.02,"w"),(0.2,-0.06,"w"),(-0.205,-0.255,"B0"),(-0.275,-0.325,"B1"),(-0.6,-0.60,"w"),(-0.955,-0.955,"C0"),(-1.02,-1.02,"C1"),(-1.4,-1.36,"w"),(-1.82,-1.70,"D0")],
            "kamyonet":[(0.66,0.10,"w"),(0.50,0.02,"w"),(0.2,-0.06,"w"),(-0.27,-0.27,"B0"),(-0.33,-0.31,"d")]}[tur]
    xb = lambda z: 0.742-0.03*max(0.,(-z-0.6)/1.0)**2; xt = lambda z: 0.600-0.022*max(0.,(-z-0.2)/0.8)**2
    C = [(V(a,0.,b),V(c,0.,d),"on") for (a,b),(c,d) in zip(Bp,Tp)]+[(V(xb(a),0.,a),V(xt(b),0.,b),e) for a,b,e in yanz]
    Br = [(0.708,ZB+0.10),(0.690,ZB+0.045),(0.640,ZB+0.012),(0.55,ZB-0.008),(0.30,ZB-0.03),(0.,ZB-0.035)]; Tr = [(0.578,ZT+0.055),(0.560,ZT+0.020),(0.525,ZT-0.002),(0.47,ZT-0.015),(0.28,ZT-0.028),(0.,ZT-0.034)]; C += [(V(a,0.,b),V(c,0.,d),"arka") for (a,b),(c,d) in zip(Br,Tr)]
    vr = [0.,0.045,0.055,0.30,0.55,0.80,0.925,0.935,1.] if tur != "kamyonet" else [0.,0.045,0.055,0.27,0.48,0.68,0.815,0.830,1.]; nk = len(C)      # kamyonette camın üstünde kalın tavan bandı
    def yt(p): return HT+0.0-0.016*(p.x/0.6)**2-0.018*abs((p.z+0.35)/0.9)**2
    def yb(p): return T(p.z)+0.004+0.016*(1-min(1,(p.x/0.74))**2)
    G = []
    for b,t,e in C:
        a_, u_ = V(b.x,yb(b),b.z), V(t.x,yt(t),t.z); d_ = V(b.x*0.9,0.,(b.z+0.3)*0.55); d_ = d_.normalized() if d_.length > 0 else d_; G.append([a_.lerp(u_,q)+d_*0.020*math.sin(math.pi*q) for q in vr])
    ii_ = {e:i for i,(_,_,e) in enumerate(C) if e in ("B0","B1","C0","C1","D0")}; nb, na = len(Bp), len(Br)
    # cam boşlukları (sütun aralıkları)
    bos = [(0,3)]
    if tur == "sedan": bos += [(nb,ii_["B0"]),(ii_["B1"],ii_["C0"]),(nk-4,nk-1)]
    elif tur == "steyşın": bos += [(nb,ii_["B0"]),(ii_["B1"],ii_["C0"]),(ii_["C1"],ii_["D0"]),(nk-4,nk-1)]
    else: bos += [(nb,ii_["B0"]),(nk-3,nk-1)]
    delik = lambda i,j: any(a <= i < b for a,b in bos) and 2 <= j < 6
    g.yama(G, delik)
    # omuz: kasa üstü → kabin tabanı
    yk = U[ic_:id_+1]; tb = [q[0] for q in G]
    def esle(L,p):  # tabandaki noktaya en yakın yol noktası
        return min(range(len(L)),key=lambda i: (L[i]-p).length)
    # omuz şeridi: kasa üst kenarı ile kabin tabanı arasını aynı z'lerde eşle
    if tur != "kamyonet": yks = yk
    else: ib = min(range(len(sut)),key=lambda i: abs(sut[i][1]-(ZB-0.03)) if sut[i][4] == "yan" else 9); yks = U[ic_:ib+1]
    yt_ = [q[0] for q in G]
    def tabanda(z):
        for a,b in zip(yt_[nb-3:nk-na+3],yt_[nb-2:nk-na+4]):
            if b.z <= z <= a.z: return a.lerp(b,(a.z-z)/max(a.z-b.z,1e-9))
        return yt_[nb-3] if z > yt_[nb-3].z else yt_[nk-na+2]
    g.yama([[p,p.lerp(tabanda(p.z),0.5)+V(0,0.002,0),tabanda(p.z)] for p in yks], ters=False)
    # ön cam altı (torpido önü) ve arka cam altı: kaput arka kenarı ile kabin tabanı
    def bagla(L1,L2,ters): m2 = [0.,.2,.4,.6,.8,1.]; A_, B_ = yeniden(L1,m2), yeniden(L2,m2); g.yama([A_,[a.lerp(b,.5)-V(0,0.004,0) for a,b in zip(A_,B_)],B_],ters=ters)
    bagla([V(0,T(cw)+0.022,cw),U[ic_]],[q for q in yt_[:nb-2]],True)
    if tur == "sedan": bagla([V(0,T(dk)+0.012,dk),U[id_]],yt_[nk-na+2:][::-1],False)
    elif tur == "steyşın":
        ar_ = U[id_:][::-1]; A_ = yeniden(ar_,mu); B_ = yeniden(yt_[nk-na:][::-1],mu); g.yama([A_,B_])
    # tavan: halkalar
    ust_ = [q[-1] for q in G]; H_ = []; zc0, zc1 = Tp[0][1]-0.22, ZT+0.22
    for k in (0.,0.05,0.12,0.30,0.55,0.8,1.):
        r_ = []
        for p in ust_: hz = max(min(p.z,zc0),zc1); q = V(p.x*(1-k),0,ara_(p.z,hz,k)); q.y = yt(p)*(1-yumu(0,0.12,k)*1.)+yumu(0,0.12,k)*(HT+0.0)+0.030*(1-(1-k)**2.2)-0.012*max(0.,(abs(q.z+0.35)-0.2)/0.7)**2*yumu(0,0.12,k); r_.append(q)
        H_.append(r_)
    g.yama(H_)
    kasa = g.bitir(by, True, 26, "kasa", dis=(0,0.6,0))
    # ---- cam ve fitiller
    for a,b in bos:
        P = [[(G[i][j]-(V(G[i][j].x,0,G[i][j].z+0.3).normalized()*0.012)) for j in range(2,7)] for i in range(a,b+1)]
        for s in ((1,) if a == 0 or b == nk-1 else (1,)):
            _g = Ag(); _g.yama(P); grup(CAMG); _g.bitir(CAMK,True,80,"cam",dis=(0,1.1,-0.3 if tur != "kamyonet" else 0.1)); grup(ad)
        # çevre: siyah fitil + krom çıta, iç dönüş
        cv = [G[i][2] for i in range(a,b+1)]+[G[b][j] for j in range(3,7)]+[G[i][6] for i in range(b-1,a-1,-1)]+[G[a][j] for j in range(5,2,-1)]
        if a == 0 or b == nk-1:      # orta düzlemde aynalı tek cam: çevre iki yanlı kapanır
            yr_ = ([G[i][2] for i in range(a,b+1)]+[G[b][j] for j in range(3,7)]+[G[i][6] for i in range(b-1,a-1,-1)]) if a == 0 else ([G[i][2] for i in range(b,a-1,-1)]+[G[a][j] for j in range(3,7)]+[G[i][6] for i in range(a+1,b+1)])
            tam = yr_+[V(-p.x,p.y,p.z) for p in yr_[::-1][1:-1]]
            tum = [tam]
        else: tum = [cv,[V(-p.x,p.y,p.z) for p in cv]]
        for L in tum:
            boru([tuple(p) for p in L],0.0085,SY,6,False,kapali=True); mr = sum(L,V(0,0,0))/len(L); boru([tuple(p+(p-mr).normalized()*0.013+V(p.x,0,(p.z+0.3)*0.6).normalized()*0.004) for p in L],0.0045,KR,5,False,kapali=True)
            d2 = Ag(); d2.yama([[p for p in L]+[L[0]],[p-V(p.x,0,p.z+0.3).normalized()*0.035 for p in L]+[L[0]-V(L[0].x,0,L[0].z+0.3).normalized()*0.035]]); d2.bitir(SY,False,60)
    # yağmur oluğu, kapı kolları, yan çıta, kilit, ayna, silecek, anten
    kp = [q for q in range(nb-1,nk-na+1)]
    for s in (-1,1):
        m_ = lambda p: (p.x*s,p.y,p.z)
        boru([m_(G[i][-1]+V(0.010,0.004,0)) for i in range(nb-1,nk-na+1)],0.0065,KR,6)
        boru([(s*(W(q)+0.004),0.545,q) for q in (0.85,0.6,0.2,-0.2,-0.6,-0.84)] if tur != "kamyonet" else [(s*(W(q)+0.004),0.545,q) for q in (0.85,0.5,0.,-0.5,-0.84)],0.011,SY,6); boru([(s*(W(q)+0.010),0.545,q) for q in (0.84,0.6,0.2,-0.2,-0.6,-0.83)],0.005,KR,5)
        for q in [a+0.115 for a in ar[1:]]:
            with ic((s*(W(q)-0.018),0.800,q)): kutu((0.010,0.036,0.150),(s*0.004,0,0),KR,pah=0.004); boru([(s*0.006,0.004,0.058),(s*0.030,0.006,0.045),(s*0.032,0.006,-0.03),(s*0.006,0.004,-0.05)],0.0075,KR,7); silindir(0.008,0.006,(s*0.008,-0.035,0.05),KR,(0,0,90),10)
        with ic((s*(W(0.62)-0.02),0.965,0.60),(0,-s*12,0)): boru([(0,0,0),(s*0.05,0.022,0.0),(s*0.085,0.045,0)],0.010,KR,7); kutu((0.150,0.085,0.055),(s*0.135,0.060,0.012),SY,pah=0.022,seg=3); kutu((0.128,0.066,0.004),(s*0.135,0.060,-0.018),KR,pah=0.001)
        boru([(s*0.10+0.05,yb(V(0.1,0,0.9))+0.012,0.905),(s*0.10+0.05,yb(V(0.1,0,0.9))+0.030,0.885)],0.008,SY,6,False)
        A0, A1 = (V(0.05+s*0.10,0,0),None); t0, t1 = 0.06, 0.62; e0, e1 = (0.10,0.30) if s > 0 else (-0.30,-0.10); 
    gx = lambda x,q: (lambda i,f: G[i][0].lerp(G[i][-1],q).lerp(G[i+1][0].lerp(G[i+1][-1],q),f))(*( (0,abs(x)/0.30) if abs(x) < 0.30 else (1,(abs(x)-0.30)/0.25)))
    for x0,x1 in ((0.16,0.52),(-0.42,-0.06)):
        p0, p1 = gx(x0,0.03), gx(x1,0.10); p0 = V(x0,p0.y+0.006,p0.z+0.018); p1 = V(x1,p1.y+0.006,p1.z+0.020); boru([tuple(p0),tuple(p0.lerp(p1,0.5)+V(0,0.010,0.012)),tuple(p1)],0.0055,SY,6); q0, q1 = gx(x1-0.20,0.055), gx(x1+0.16 if x1 > 0 else x1+0.22,0.135); boru([(x1-0.20,q0.y+0.004,q0.z+0.012),(x1+(0.16 if x1 > 0 else 0.22),q1.y+0.004,q1.z+0.012)],0.0055,SY,5,False)
    if hero or tur == "steyşın": boru([(-0.715,T(1.0)+0.0,1.0),(-0.72,T(1.0)+0.45,0.93),(-0.725,T(1.0)+0.95,0.84)],0.0028,KR,5); torna([(0,0),(0.016,0),(0.012,0.012),(0.006,0.02),(0,0.02)],(-0.715,T(1.0)-0.004,1.0),SY,n=12)
    # ---- ön yüz: çukur ızgara, dört yuvarlak far
    zi = zf-0.010; k1((1.36,0.175,0.010),(0,0.656,zf-0.085),ICD,pah=0); 
    for y in (0.576,0.737): kutu((1.345,0.012,0.070),(0,y,zf-0.045),KR,pah=0.004,seg=1)
    [kutu((0.012,0.165,0.055),(s*0.668,0.656,zf-0.060),KR,pah=0.003,seg=1) for s in (-1,1)]
    for i in range(9): kutu((0.72,0.0055,0.022),(0,0.594+i*0.0155,zf-0.030-0.0),KR if i%2 == 0 else SY,(18,0,0),pah=0,seg=1)
    [kutu((0.008,0.150,0.018),(x,0.656,zf-0.045),SY,pah=0,seg=1) for x in (-0.24,-0.12,0.12,0.24)]; kutu((0.085,0.040,0.012),(0,0.656,zf-0.014),KR,pah=0.006); kutu((0.070,0.026,0.006),(0,0.656,zf-0.007),S.z.duz("5a1512",0.25),pah=0.004)
    fr = S.z.isik_cam("fff0d0",3.0,0.,"far") if far_yanik else S.z.duz("c9c8bd",0.06,gur=0.04,kir=0.1,kab=0.)
    for s in (-1,1):
        for q,rr in ((0.448,0.070),(0.590,0.070)):
            with ic((s*q,0.656,zf-0.050),(0,0,0)):
                torna([(rr+0.008,-0.02),(rr+0.008,0.022),(rr+0.004,0.028),(rr-0.003,0.024),(rr-0.004,0.0)],(0,0,0),KR,(90,0,0),32); torna([(rr-0.003,0.008),(rr*0.75,0.022),(rr*0.4,0.029),(0,0.031)],(0,0,0),fr,(90,0,0),32); [kutu((0.0025,rr*1.5*math.sqrt(max(0.05,1-(i/3.5)**2)),0.004),(i*rr/3.6,0,0.026-0.012*(i/3.5)**2),KR,pah=0,seg=1) for i in range(-3,4)]
        kutu((0.150,0.052,0.030),(s*0.545,0.515,zf-bow(0.545,1)+0.004),S.z.duz("c96a1a",0.12,kir=0.2),pah=0.010,seg=2); kutu((0.166,0.066,0.018),(s*0.545,0.515,zf-bow(0.545,1)-0.002),KR,pah=0.006,seg=1)
        with ic((s*(W(1.72)+0.001),0.615,1.72)): kutu((0.018,0.030,0.060),(0,0,0),S.z.duz("c96a1a",0.12,kir=0.2),pah=0.006)
    # ---- arka yüz: stoplar
    KZ = S.z.isik_cam("ff1a10",1.6,0.,"stop") if far_yanik else S.z.duz("7a0f0c",0.10,gur=0.05,kir=0.15,kab=0.); TR = S.z.duz("c96a1a",0.12,kir=0.2); BY = S.z.duz("cfcdc4",0.12,kir=0.2)
    y0, y1 = (0.600,0.798) if tur != "kamyonet" else (0.600,0.698); 
    for s in (-1,1):
        x0, x1 = (0.412,0.668) if tur != "kamyonet" else (0.552,0.668); zz = zr+bow(0.54,1); w_ = x1-x0; xm = s*(x0+x1)/2
        k1((w_,y1-y0,0.01),(xm,(y0+y1)/2,zz+0.035),ICD,pah=0); [kutu((w_+0.008,0.010,0.050),(xm,y,zz+0.012),KR,pah=0.003,seg=1) for y in (y0+0.002,y1-0.002)]; [kutu((0.010,y1-y0,0.050),(x,(y0+y1)/2,zz+0.012),KR,pah=0.003,seg=1) for x in (s*x0,s*x1)]
        h_ = y1-y0-0.014
        if tur != "kamyonet": [kutu((w_*a-0.004,h_*b-0.004,0.03),(s*(x0+w_*c),y0+0.007+h_*d,zz+0.012-0.006*c),m_,pah=0.006,seg=2) for a,b,c,d,m_ in ((0.62,1.,0.32,0.5,KZ),(0.36,0.62,0.81,0.69,TR),(0.36,0.36,0.81,0.19,BY))]
        else: [kutu((w_-0.004,h_*0.5-0.003,0.03),(xm,y0+0.007+h_*d,zz+0.010),m_,pah=0.006,seg=2) for d,m_ in ((0.75,KZ),(0.25,TR))]
    # ---- tamponlar: çevreyi izleyen krom, siyah lastik şerit, köşe takozu; ayaklarla kasaya bağlı
    def tamp(on):
        Z_ = zf if on else zr; W_ = Wf if on else Wr; sg = 1 if on else -1; yl = []; rk2 = 0.105
        for x in np.linspace(0,W_-rk2+0.03,7): yl.append((V(x,0.425,Z_-sg*bow(x,1)+sg*0.018),V(0,0,sg)))
        c_ = (W_-rk2+0.03,Z_-sg*bow(W_-rk2,1)-sg*rk2+sg*0.018)
        for i in range(1,8): t = i/7*math.pi/2; yl.append((V(c_[0]+math.sin(t)*rk2,0.425,c_[1]+sg*math.cos(t)*rk2),V(math.sin(t),0,sg*math.cos(t))))
        for q in (0.10,0.20): yl.append((V(c_[0]+rk2-0.006*q*5,0.425,c_[1]-sg*q),V(1,0,0)))
        tam = [(V(-p.x,p.y,p.z),V(-n_.x,n_.y,n_.z)) for p,n_ in yl[::-1][:-1]]+yl
        h = 0.058; supur(tam,[(0.,-h),(0.022,-h),(0.036,-h*0.80),(0.046,-h*0.35),(0.047,0.),(0.046,h*0.35),(0.036,h*0.80),(0.022,h),(0.,h),(-0.004,h*0.6),(-0.004,-h*0.6)],KR); supur(tam[3:-3],[(0.040,-0.017),(0.054,-0.014),(0.056,0.),(0.054,0.014),(0.040,0.017)],SY)
        [kutu((0.050,0.150,0.040),(s*0.42,0.425,Z_-sg*bow(0.42,1)+sg*0.066),SY,pah=0.014,seg=3) for s in (-1,1)]; [kutu((0.06,0.07,0.16),(s*0.50,0.43,Z_-sg*0.07),SY,pah=0.004,seg=1) for s in (-1,1)]
        yp, zp = (0.432,Z_+sg*0.072) if on else (0.690 if tur != "kamyonet" else 0.50,Z_-sg*0.0+sg*0.010)
        if on: yp = 0.350; zp = Z_+sg*0.050
        with ic((0,yp,zp),((0 if on else 0),0 if on else 180,0)):
            kutu((0.535,0.125,0.010),(0,0,0.0),KR,pah=0.003,seg=1); kutu((0.518,0.108,0.008),(0,0,0.004),S.z.duz("e2e0d6",0.32,gur=0.04,kir=0.5),pah=0.002,seg=1); kutu((0.036,0.106,0.002),(-0.240,0,0.0085),S.z.duz("1a3a86",0.3),pah=0,seg=1); yazi(plaka,(0.018,0,0.0095),0.084,SY,0.002,font="ui_bold.ttf"); [vida((x,0,0.008),KR,0.007,(90,0,0)) for x in (-0.215,0.25)]
        if on: [kutu((0.03,0.06,0.10),(s*0.16,0.40,Z_+sg*0.0),SY,pah=0.003,seg=1) for s in (-1,1)]
        else: [torna([(0,0),(0.018,0),(0.018,0.02),(0,0.026)],(s*0.20,yp+0.085,zp),KR,(-90,0,0),12) for s in (-1,1)]
    tamp(True); tamp(False)
    # ---- alt: karter, davlumbaz, egzoz, paçalık
    k1((1.44,0.05,1.66),(0,0.225,0),ICD,pah=0); k1((1.02,0.05,4.0),(0,0.235,0),ICD,pah=0); [k1((1.30,0.24,0.04),(0,0.36,q),ICD,pah=0) for q in (zf-0.11,zr+0.11)]
    for q in zw:
        for s in (-1,1):
            b_ = Ag(); L = []
            for i in range(17):
                t = math.pi*i/16; zq, yq = q+0.362*math.cos(t), 0.185+0.36*math.sin(t)**0.8; L.append([V(0.782,yq,zq),V(0.70,yq+0.02,zq),V(0.44,yq+0.02,zq)])
            b_.yama(L,ters=True); o = b_.bitir(ICD,False,60); [setattr(v,'co',V(v.co.x*s,v.co.y,v.co.z)) for v in o.data.vertices] if s < 0 else None
            if s < 0: o.data.flip_normals()
            k1((0.02,0.42,0.74),(s*0.45,0.36,q),ICD,pah=0); k1((0.34,0.02,0.74),(s*0.61,0.575,q),ICD,pah=0)
    for q in zw:
        for s in (-1,1): lastik_teker(s*0.700,q,s,tip=0 if tur != "kamyonet" else 1,don=17*q+5*s)
    [kutu((0.17,0.20,0.008),(s*0.70,0.235,-1.235-0.375),SY,(6,0,0),pah=0.002,seg=1) for s in (-1,1)]
    boru([(0.42,0.24,-1.5),(0.43,0.235,-1.9),(0.43,0.225,zr-0.035)],0.022,DSK,12); torna([(0.019,0),(0.019,0.012),(0.0,0.012)],(0.43,0.225,zr-0.030),ICD,(90,0,0),12)
    # ---- içerisi: taban, torpido, direksiyon, koltuklar, döşeme
    ark = {"sedan":-1.36,"steyşın":-1.98,"kamyonet":-0.44}[tur]; k1((1.38,0.02,0.86-ark),(0,0.36,(0.86+ark)/2),GOS,pah=0); [k1((0.02,0.54,0.80-ark),(s*0.735,0.65,(0.80+ark)/2),dos,pah=0) for s in (-1,1)]; k1((1.40,0.56,0.02),(0,0.64,0.84),ICD,pah=0); k1((1.40,0.58,0.02),(0,0.64,ark-0.01),ICD,pah=0)
    kutu((1.40,0.17,0.30),(0,0.865,0.66),GOS,pah=0.045,seg=3); kutu((0.42,0.09,0.20),(0.36,0.955,0.60),GOS,(-10,0,0),pah=0.03,seg=3)
    with ic((0.36,0.93,0.40),(-62,0,0)): simit(0.185,0.0125,(0,0,0),SY,(0,0,0),40,10); torna([(0,0.012),(0.045,0.008),(0.055,-0.01),(0.03,-0.05),(0.028,-0.24),(0,-0.24)],(0,0,0),SY,n=20); [kutu((0.17,0.008,0.024),(math.cos(a)*0.10,-0.004,math.sin(a)*0.10),SY,(0,-math.degrees(a),0),pah=0.003) for a in (0.15,math.pi-0.15,math.pi/2)]
    def koltuk(x,z_,w_,bas=True):
        with ic((x,0,z_)):
            kutu((w_,0.17,0.50),(0,0.50,0.05),dos,(-6,0,0),pah=0.06,seg=4); kutu((w_,0.60,0.15),(0,0.80,-0.22),dos,(-14,0,0),pah=0.06,seg=4)
            if bas: kutu((min(w_,0.30),0.16,0.10),(0,1.165,-0.315),dos,(-10,0,0),pah=0.04,seg=4); [boru([(q,1.02,-0.28),(q,1.12,-0.30)],0.007,KR,6,False) for q in (-0.07,0.07)]
    koltuk(0.36,-0.02,0.50); koltuk(-0.36,-0.02,0.50)
    if tur != "kamyonet": koltuk(0,-0.86,1.30,False)
    if tur == "sedan": kutu((1.24,0.03,0.42),(0,0.950,-1.16),dos,pah=0.01); [kutu((0.10,0.09,0.09),(s*0.32,1.00,-1.10),S.z.bez("7a3a2a" if s > 0 else "c8b890"),(0,s*20,0),pah=0.03,seg=3) for s in (-1,1)] if hero else None
    if tur == "steyşın": k1((1.30,0.02,0.86),(0,0.62,-1.55),GOS,pah=0); kutu((0.5,0.30,0.36),(-0.25,0.78,-1.5),S.z.karton(),(0,12,0),pah=0.004); kutu((0.36,0.22,0.30),(0.35,0.74,-1.62),S.z.karton("a87f4c"),(0,-20,0),pah=0.004)
    # dikiz aynası
    kutu((0.20,0.055,0.02),(0,1.275,0.245),SY,(8,0,0),pah=0.008)
    if tur == "steyşın":      # tavan bagajı
        for s in (-1,1): boru([(s*0.50,HT+0.095,-0.10),(s*0.50,HT+0.10,-0.9),(s*0.50,HT+0.090,-1.6)],0.012,KR,8); [boru([(s*0.50,HT+0.095,q),(s*0.52,HT+0.005,q)],0.010,KR,6,False) for q in (-0.15,-0.85,-1.55)]
        [boru([(-0.50,HT+0.095,q),(0.50,HT+0.095,q)],0.009,KR,6,False) for q in (-0.15,-0.5,-0.85,-1.2,-1.55)]
    if tur == "kamyonet":     # açık kasa: iç yüzler, taban, yük
        zk0, zk1 = -0.56, zr+0.075; ustk = [U[i] for i in range(ib,n)]; a_ = Ag()
        icy = [V(min(p.x,0.700) if p.z > zk1+0.02 else min(p.x,0.700),p.y,min(max(p.z,zk1),zk0)) for p in ustk]; a_.yama([[p,p.lerp(q,0.5)+V(0,0.003,0),q] for p,q in zip(ustk,icy)]); a_.yama([[q,q-V(0,0.43,0)] for q in icy]); a_.bitir(by,True,26,"kasaic")
        k1((1.42,0.02,zk0-zk1),(0,0.525,(zk0+zk1)/2),S.z.ahsap("5a4632",0.7),pah=0); k1((1.46,0.47,0.02),(0,0.73,zk0+0.03),by,pah=0.004); None
        # yük: iple bağlı branda (altında sandıkların köşeleri belli olur)
        z0b, z1b = zk1+0.05, zk0-0.07; bl = Ag(); NX, NZ = 40, 44; SN = ((-0.32,-0.92,0.30,0.24,0.36),(0.34,-0.98,0.27,0.28,0.24),(-0.05,-1.52,0.46,0.22,0.17))
        def yb_(x,z):
            h = 0.0
            for cx,cz,ax,az,hh in SN:
                a_ = math.atan2((z-cz)/az,(x-cx)/ax); e_ = 0.030*math.sin(a_*7+cx*9)+0.018*math.sin(a_*13); r_ = (abs((x-cx)/(ax+0.10+e_))**3.2+abs((z-cz)/(az+0.10+e_))**3.2)**(1/3.2); q_ = hh*(1-0.05*r_*r_)*yumu(1.32,0.62,r_); h = (h**4+q_**4)**0.25
            kn = min(1.,(0.690-abs(x))/0.10)*min(1.,min(z-z0b,z1b-z)/0.09+0.0) if abs(x) < 0.690 else 0.
            kr = 0.014*math.sin(x*21+z*9)*math.sin(z*17-x*6)+0.009*math.sin(x*37-z*29)+0.012*math.sin(x*11+4*math.sin(z*5))
            ip_ = sum(0.050*math.exp(-((z-q)/0.050)**2) for q in IPZ)
            return 0.885+max(0.,kn)*(0.055+h+kr-ip_*min(1.,0.3+h*3))
        IPZ = (-0.78,-1.12,-1.50)
        bl.yama([[V(-0.690+1.380*i/NX,yb_(-0.690+1.380*i/NX,z0b+(z1b-z0b)*j/NZ),z0b+(z1b-z0b)*j/NZ) for j in range(NZ+1)] for i in range(NX+1)]); bl.bitir(S.z.bez("4f5a3c"),False,60,"branda",dis=(0,0.2,-1.1))
        for q in IPZ: boru([(x_,yb_(x_,q)+0.006,q) for x_ in [-0.690+1.380*i/24 for i in range(25)]],0.0065,S.z.bez("b9a57c"),6,False)
    return kasa
def _tur(ad,renk,tur,plaka,hero=False,**k): return lambda: araba2(ad,renk,tur,plaka,hero,**k)
S.BINA.update({"araba":_tur("araba","8a1d17","sedan","34 MN 1453",True,ic_renk="5a4630"),"araba2":_tur("araba2","f0eee6","sedan","34 TR 1977",ic_renk="4a3a2c"),"araba3":_tur("araba3","f0eee6","steyşın","34 HK 519",ic_renk="33383f"),"araba4":_tur("araba4","f0eee6","kamyonet","34 ZT 803",ic_renk="3a332c")})
if __name__ == "__main__":
    pass
