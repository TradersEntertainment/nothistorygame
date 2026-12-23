# batarya4.py — top döşemesi (yerinde, tek parça pişer) ve uzak düzey: dev mevzinin uzağı + komşu bataryalar
from batarya import *
import batarya2 as B2
import esya as ES
from batarya2 import _parca, _sepet_m, _toprak
DZ0, DZ1, DYA = -5.35, 6.55, 2.32           # döşemenin ucu, sonu, yarı eni
GER = 0.77                                  # kızağın geri kayması
def _dos_ek():
    def ek(m, a, p, me, H):
        d = m.ayir(m.yer); w = m.yer; lif = m.ayir(m.lif); lf = m.gur(m.vek(m.car(lif[0],4.),m.car(lif[1],70.),m.car(lif[2],70.)),1.,4,0.7); g = m.gur(w,1.7,6,0.62); g2 = m.gur(w,9.,5,0.65); ax = m.mat('ABSOLUTE',d[0]); ust = m.ara(m.attr("ucg").outputs["Fac"],0.5,0.7,1.,0.)
        # kızak izi: x ±1,3 bandında, kızağın arka ucundan geriye; içinde sürtünme çizgisi ve gres
        bx = m.mat('ABSOLUTE',m.cik(ax,1.3)); ic_ = m.ara(m.top_(bx,m.car(m.cik(g2,0.5),0.10)),0.27,0.36,1.,0.); boy = m.car(m.ara(m.top_(d[2],m.car(m.cik(g,0.5),0.7)),5.35,5.85,1.,0.),m.ara(d[2],-4.8,-4.5)); iz = m.car(ic_,boy); cz = m.gur(m.vek(m.car(d[0],95.),m.car(d[2],1.1),0.),1.,4,0.7)
        a = m.kar(m.car(iz,0.72),a,m.kar(m.ara(cz,0.36,0.64),hx("15100b"),hx("4a3824"))); a = m.kar(m.car(iz,m.ara(cz,0.62,0.74),0.55),a,hx("8a6e4a")); p = m.karf(m.car(iz,m.ara(g2,0.62,0.38)),p,0.34); H = m.top_(H,m.car(iz,-0.0022),m.car(iz,m.cik(cz,0.5),0.0020))
        gr = m.car(m.ara(m.top_(m.mat('ABSOLUTE',m.cik(ax,m.karf(m.mat('GREATER_THAN',g2,0.5),1.63,0.97))),m.car(m.cik(g2,0.5),0.18)),0.02,0.09,1.,0.),boy,m.ara(g,0.40,0.56)); a = m.kar(m.car(gr,0.80),a,hx("0d0a07")); p = m.karf(gr,p,0.22)
        # is ve barut yanığı: önde (ağız altı), falya hizasında iki yanda serpinti
        iss = m.ara(m.top_(d[2],m.car(m.cik(g,0.5),1.6),m.car(m.cik(g2,0.5),0.5)),-5.1,-3.3,1.,0.); f_ = m.ara(m.top_(m.mat('SQRT',m.top_(m.mat('POWER',m.cik(ax,1.95),2.),m.mat('POWER',m.cik(d[2],3.3),2.))),m.car(m.cik(g2,0.5),0.8)),0.10,0.62,1.,0.); iss = m.enb(m.car(iss,0.72),m.car(f_,0.62)); a = m.kar(iss,a,m.kar(g2,hx("0f0d0c"),hx("2b241e")))
        # toprak: kalas uçlarını yer yer örter, aralara dolar; ayak yollarında ezilmiş çamur
        kn = m.top_(m.cik(DYA,ax),m.car(m.cik(g,0.5),1.10),m.car(m.cik(g2,0.5),0.42)); tz = m.ara(kn,0.02,0.24,1.,0.); ar = m.ara(m.top_(d[2],m.car(m.cik(g,0.5),1.3),m.car(m.cik(g2,0.5),0.4)),6.05,6.45); on = m.ara(m.top_(d[2],m.car(m.cik(g,0.5),1.3)),-5.0,-5.3); tz = m.enb(m.enb(tz,ar),on); ser = m.car(m.ara(m.gur(w,3.1,6,0.68),0.50,0.70),0.62); tz = m.enb(tz,m.car(ser,m.ters(m.car(iz,0.8)))); tz = m.car(tz,m.ara(m.top_(m.car(lf,0.55),m.car(m.gur(w,14.,5,0.7),0.6)),0.42,0.66,0.34,1.)); tr = m.kar(m.gur(w,26.,4,0.7),hx("463a2c"),hx("74634d")); a = m.kar(m.car(tz,0.80),a,tr); p = m.karf(tz,p,0.97); H = m.top_(H,m.car(tz,m.karf(m.gur(w,40.,4,0.7),0.001,0.008))); me = m.car(me,m.ters(tz)); return a,p,me,H
    return ek
def _dilim(o, x0, x1, z0, z1, orta):
    """kalası kes: orta (kızağın altı, hiç yakından görülmez) ya da kenar parçaları"""
    pass
def doseme(orta):
    """34 enine kalas; aynı tohumla iki kez kurulur: orta=1 yalnız |x|<1,2 ve |z|<4,35 (az doku), orta=0 kalanı"""
    def f():
        rng = random.Random(611); m1 = giydir(lambda: mese2("6a5338",gri=0.48,agar=0.72,halka=1.5,camur=0.,ad="dos1",pah=0.007,eski=0.95,ton=1.6,yarik=0.02,balta=0.55),_dos_ek()); D = demir2("37332f",ol=1.0,pas=0.7,ad="dciv"); z = DZ0; i = 0; k0 = RND.getstate()
        with kok():
            while z < DZ1-0.12:
                b = rng.uniform(0.29,0.40); b = DZ1-z if DZ1-z-b < 0.2 else b; L = 2*DYA+rng.uniform(-0.22,0.16); xm = rng.uniform(-0.10,0.10); y = -0.030+rng.uniform(-0.005,0.005); RND.seed(9000+i); zm = z+b/2; ton = rng.random(); ry,rz = rng.uniform(-0.5,0.5),rng.uniform(-0.08,0.08); gb = rng.uniform(0.012,0.030)
                o = kalas((L,0.07,b-gb),(xm,y+0.015,zm),m1,(0,ry,rz),pah=0.014,ham=0.005,n=2,tohum=700+i,yuv=0.6); ton_ver(o,ton); ortada = abs(zm) < 4.35
                M_ = o.matrix_world.copy(); bm = bmesh.new(); bm.from_mesh(o.data); Mi = M_.inverted()
                if orta and not ortada: bpy.data.objects.remove(o); GRUP[kit._aktif[0]].remove(o); bm.free()
                else:
                    if ortada:
                        for s in (-1,1):
                            pc = Mi @ (C4 @ (KOK[-1] @ Vector((s*1.18,0,zm)))); pn = (Mi.to_3x3() @ (C4.to_3x3() @ Vector((s,0,0)))).normalized(); r = bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=pc,plane_no=pn,dist=1e-6)
                        W = C4.inverted() @ M_; sil = [f_ for f_ in bm.faces if (abs((KOK[-1].inverted() @ (W @ f_.calc_center_median())).x) < 1.18) != bool(orta)]; bmesh.ops.delete(bm,geom=sil,context='FACES')
                    N3 = M_.to_3x3(); bmesh.ops.delete(bm,geom=[f_ for f_ in bm.faces if (N3 @ f_.normal).z < -0.5],context='FACES'); bm.to_mesh(o.data); bm.free()
                if not orta:
                    for s in (-1,1):
                        for dz in (-0.07,0.08): 
                            if rng.random() < 0.55: civi((xm+s*(L/2-0.20+rng.uniform(-0.03,0.03)),y+0.0505,zm+dz),(0,rng.uniform(0,90),0),D,0.019,0.008)
                z += b; i += 1
            if not orta:
                for s in (-1,1): RND.seed(9900+s); ton_ver(kalas((0.17,0.15,3.1),(s*(DYA+0.02),0.0,-3.62),m1,(0,s*0.6,0),pah=0.026,ham=0.013,n=4,tohum=760+s,yuv=0.6),0.62)      # kenar bağı (önde): kalas uçlarını tutan kiriş
        RND.setstate(k0)
    return f
# ------------------------------------------------------------------ uzak düzey
def _sep(x, z, r, h, tohum, s, D, t, n=9, ky=0.):
    rng = random.Random(tohum); q = (1.0,0.92,1.08)[tohum%3]; torna2([(r*0.94,0.),(r*(1.02 if tohum%2 else 1.10)*q,h*0.5),(r*q*0.98,h),(r*q*0.86,h),(r*q*0.55,h+rng.uniform(0.05,0.14)),(0.,h+rng.uniform(0.10,0.22))],(x,ky,z),s,(rng.uniform(-3,3),rng.uniform(0,360),rng.uniform(-3,3)),n=n,aci=50)
    for i in range(3): a = rng.uniform(0,TAU); boru2([(x+math.cos(a)*r*0.95,ky+h-0.1,z+math.sin(a)*r*0.95),(x+math.cos(a)*r,ky+h+rng.uniform(0.12,0.3),z+math.sin(a)*r)],0.022,D,3,uc=False,yumusat=False)
def _uz_m():
    return dict(s=_sepet_m(0),s2=_sepet_m(1),D=kabuk2("55442f",soy=0.5,ad="uzd"),o1=mese2("6a5236",gri=0.72,halka=2.0,ad="uz1",eski=0.6,ton=1.2),o2=mese2("4f3b26",gri=0.3,halka=1.5,ad="uz2",ton=1.4),t=toprak2("7d6546",ad="uzt"),ip=ip2("8f7a55",ad="uz"),D2=demir2("37332f",ol=1.2,pas=0.6,ad="uzdm"),g=gulle2("a59b8a",1.0,"uz"))
def _zemin_dilim(t, a, b, tohum, y=0.02):
    """komşu bataryanın çiğnenmiş toprağı: yırtık kenarlı yassı tümsek"""
    bm = bmesh.new(); c = bm.verts.new((0,y,0)); N = 26; h = []
    for i in range(N): u = TAU*i/N; q = 1+0.16*NS(Vector((math.cos(u)*1.7,math.sin(u)*1.7,tohum*3.1))); h.append((bm.verts.new((math.cos(u)*a*q*0.72,y,math.sin(u)*b*q*0.72+0.6)),bm.verts.new((math.cos(u)*a*q,-0.06,math.sin(u)*b*q+0.6))))
    for i in range(N): j = (i+1)%N; bm.faces.new((c,h[j][0],h[i][0])); bm.faces.new((h[i][0],h[j][0],h[j][1],h[i][1]))
    ekle(bm,t,eksen=0,ad="uzyer")
def _set(t, x0, x1, z, H, tohum):
    """gabionların önünde toprak set (sırt profili)"""
    bm = bmesh.new(); n = 7; hal = []
    for i in range(n+1):
        x = x0+(x1-x0)*i/n; k = 0.25+0.75*math.sin(math.pi*min(1.,max(0.,(i+0.35)/(n+0.7)))); hh = H*k*(0.85+0.3*NS(Vector((x*0.7,tohum,1)))); hal.append([bm.verts.new((x,y_*hh-0.05,z+dz)) for dz,y_ in ((1.0,0.),(0.62,0.92),(0.1,1.06),(-0.9,0.55),(-2.3,0.))])
    for a,b in zip(hal,hal[1:]):
        for k in range(4): bm.faces.new((a[k],b[k],b[k+1],a[k+1]))
    bm.normal_update(); [f.normal_flip() for f in bm.faces if f.normal.y < 0]; ekle(bm,t,eksen=0,ad="set")
def _bombard(m, big, tohum):
    """komşu batarya topu: tunç bombard + kütük kızak (kök: namlu ekseni z, ağız -z)"""
    r,L = (0.75,5.6) if big else (0.55,4.4); y = 0.6+r; T1 = tunc2("uzb"); z0,z1 = -0.3-L/2,-0.3+L/2; zz = lambda u: z0+(z1-z0)*u; P = [(r*0.62,zz(0.10)),(r*0.66,z0),(r*1.16,z0+0.02),(r*1.19,z0+0.24),(r*1.0,z0+0.36),(r*0.95,zz(0.30)),(r*1.04,zz(0.32)),(r*1.04,zz(0.345)),(r*0.95,zz(0.365)),(r*0.97,zz(0.60)),(r*1.06,zz(0.62)),(r*1.06,zz(0.655)),(r*0.80,zz(0.675)),(r*0.80,zz(0.96)),(r*0.88,zz(0.965)),(r*0.88,zz(0.995)),(r*0.55,z1+0.10),(r*0.24,z1+0.16),(r*0.25,z1+0.34),(0.,z1+0.42)]
    bm = bmesh.new(); N = 14; hal = [[bm.verts.new((q*math.cos(TAU*i/N),y+q*math.sin(TAU*i/N),z)) for i in range(N)] if q > 0 else [bm.verts.new((0,y,z))] for q,z in P]
    for a,b in zip(hal,hal[1:]):
        for i in range(N): j = (i+1)%N; bm.faces.new((a[i],a[j],b[j],b[i]) if len(b) > 1 else (a[i],a[j],b[0]))
    ag = bm.verts.new((0,y,zz(0.10))); [bm.faces.new((hal[0][(i+1)%N],hal[0][i],ag)) for i in range(N)]; bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,T1,eksen=2,ad="uzn"),40)
    rng = random.Random(tohum)
    for s in (-1,1): kalas((0.46,0.62,L+1.2),(s*r*0.98,0.30,0.15),m["o1"],(0,0,0),pah=0.05,ham=0.03,n=4,tohum=900+tohum+s)
    for k in range(3): kalas((2.9,0.26,0.36),(0,0.12,-L*0.4+k*L*0.4),m["o2"],(0,rng.uniform(-3,3),0),pah=0.04,ham=0.02,n=2,tohum=910+k)
    for k in range(3): kalas((r*2.0,0.34,0.40),(0,0.62,-L*0.32+k*L*0.32),m["o1"],(0,0,0),pah=0.04,ham=0.02,n=1,tohum=914+k)
    return r,L
def komsu(v):
    def f():
        big = v == 1; m = _uz_m(); rng = random.Random(1200+v); _zemin_dilim(m["t"],(5.3,5.9,5.0)[v],(6.6,7.2,6.2)[v],v); r,L = _bombard(m,big,v); zg = -L/2-1.6
        for z in np.arange(-L/2-0.6,L/2+1.6,0.62): kalas((3.7+rng.uniform(-0.3,0.3),0.08,0.56),(rng.uniform(-0.1,0.1),0.028,float(z)),m["o2"] if rng.random() < 0.5 else m["o1"],(0,rng.uniform(-1.5,1.5),0),pah=0.02,ham=0.01,n=1,uc=False,tohum=int(rng.random()*1e6))
        # sepetler: her bataryada başka diziliş; birinde devrilmiş, birinde iki sıra
        D_ = {0:[(-4.45,0,1),(-3.12,0.1,2),(-1.86,0,3),(1.80,0.05,4),(3.05,0,5),(4.38,0.12,6)],1:[(-4.9,0.1,1),(-3.6,0,5),(-2.3,0.05,3),(2.35,0,2),(3.6,0.1,4),(4.95,0,6)],2:[(-4.2,0,4),(-1.75,0.05,2),(1.75,0,1),(2.98,0.1,3),(4.25,0,5)]}[v]
        for x,dz,q in D_: _sep(x,zg+dz,0.62,1.5+0.14*(q%3),q+v*7,m["s"] if q%2 else m["s2"],m["D"],m["t"])
        if v == 1: [_sep(x,zg-0.1,0.58,1.30,q,m["s2"],m["D"],m["t"],ky=1.55) for x,q in ((-4.25,11),(4.3,12))]
        if v == 2:
            with ic((-3.05,0.60,zg+0.25),(0,24,84)): _sep(0,0,0.60,1.45,21,m["s"],m["D"],m["t"],ky=-0.7)
        _set(m["t"],-5.6,-1.35,zg-0.75,1.15,v+1.); _set(m["t"],1.35,5.5,zg-0.75,1.05,v+4.)
        # siperlik: iki direk, kiriş, kaldırılmış kapak ve onu tutan iki halat
        zs = zg+0.95; ya = (3.35,3.9,3.2)[v]; ac = (-62,-70,-22)[v]
        for s in (-1,1): kalas((0.22,ya+0.25,0.22),(s*1.62,(ya+0.25)/2-0.1,zs),m["o1"],(0,0,s*rng.uniform(-1,1.5)),pah=0.03,ham=0.02,n=2,tohum=930+v*3+s); boru2([(s*1.62,ya-0.4,zs+0.1),(s*1.75,0.,zs+1.35)],0.07,m["D"],6,uc=False,adim=1)
        kalas((3.8,0.2,0.2),(0,ya+0.14,zs),m["o1"],(0,0,rng.uniform(-1,1)),pah=0.03,ham=0.02,n=3,tohum=940+v)
        with ic((0,ya-0.10,zs),(-ac,0,0)):
            for i in range(8): kalas((0.365,2.15+rng.uniform(-0.10,0.08),0.10),(-1.30+i*0.372,-1.10,0),m["o1"] if i%3 else m["o2"],(0,0,0),pah=0.015,ham=0.01,n=1,uc=False,tohum=950+i+v*10)
            for y in (-0.35,-1.80): kalas((2.95,0.15,0.09),(0,y,0.09),m["o2"],(0,0,0),pah=0.015,ham=0.01,n=1,uc=False,tohum=970)
        a = math.radians(-ac); uc_ = (ya-0.10-2.05*math.cos(a),zs-2.05*math.sin(a))
        for s in (-1,1): boru2([(s*1.15,ya+0.24,zs),(s*1.15,uc_[0],uc_[1])],0.022,m["ip"],3,uc=False,adim=1,yumusat=False); boru2([(s*1.15,ya+0.24,zs),(s*1.45,0.05,zs+1.9)],0.022,m["ip"],3,uc=False,adim=1,yumusat=False)
        # gülle yığını, fıçılar (biri örtü altında), sundurma ya da kazık çiti
        for k in range(10): lay = 0 if k < 6 else (1 if k < 9 else 2); q = k if lay == 0 else (k-6 if lay == 1 else 0); xx,zz = ((q%3)*0.6+0.3*lay,(q//3)*0.6+0.3*lay) if lay != 1 else ((q)*0.6+0.0,0.3); küre = torna2([(0.,0.),(0.20,0.05),(0.30,0.28),(0.22,0.51),(0.,0.6)],((3.0,3.3,-4.2)[v]+xx,0.02+lay*0.45,1.4+zz),m["g"],(0,40*k,0),n=7,aci=80)
        for k in range((3,4,2)[v]): torna2([(0.27,0.),(0.33,0.40),(0.27,0.80),(0.24,0.80),(0.24,0.74),(0.,0.74)],((-3.4,-3.7,3.2)[v]+(k%3)*0.70,0,2.4+(k//3)*0.7+0.1*(k%2)),mese2("5a4530",gri=0.4,cubuk=(12,0.3),ad="uzf"),(0,30*k,0),n=9,aci=40)
        if v != 2:
            x0,x1,zt = ((-4.3,-1.1,2.4),(-4.6,-1.2,2.7))[v]; hh = 1.75; bz = bez2("a08a62",ad="uzbz"); bm = bmesh.new(); V_ = [[bm.verts.new((x0-0.2+(x1-x0+0.4)*i/4,hh+0.25-0.5*j/3-0.13*math.sin(math.pi*i/4)*math.sin(math.pi*(j+0.5)/4),zt-1.1+2.2*j/3)) for j in range(4)] for i in range(5)]
            [bm.faces.new((V_[i][j],V_[i][j+1],V_[i+1][j+1],V_[i+1][j])) for i in range(4) for j in range(3)]; bm.normal_update(); g = bmesh.ops.duplicate(bm,geom=bm.faces[:])["geom"]; bmesh.ops.reverse_faces(bm,faces=[q for q in g if isinstance(q,bmesh.types.BMFace)]); ekle(bm,bz,eksen=0,ad="ort")
            for x,z,h in ((x0,zt-1.05,hh+0.32),(x1,zt-1.05,hh+0.32),(x0,zt+1.05,hh-0.18),(x1,zt+1.05,hh-0.18)): boru2([(x,-0.1,z),(x+rng.uniform(-0.05,0.05),h,z)],0.05,m["D"],5,uc=True,adim=1)
        else:
            for i in range(6): boru2([(-4.6+i*0.55,-0.1,4.4+0.1*math.sin(i)),(-4.6+i*0.55+rng.uniform(-0.1,0.1),1.0+rng.uniform(-0.1,0.2),4.4)],0.05,m["D"],5,adim=1)
            boru2([(-4.7,0.75,4.36),(-3.2,0.66,4.36),(-1.8,0.74,4.36)],0.028,m["ip"],3,uc=False,adim=1)
        boru2([((1.8,2.0,-2.2)[v],0.07,1.9),((2.1,2.4,-2.5)[v],0.06,5.0)],0.045,m["D"],5,adim=1); torna2([(0.,0.),(0.15,0.),(0.16,0.32),(0.,0.33)],((2.1,2.4,-2.5)[v],0.16,5.0),m["o2"],(90,6,0),n=8,aci=40)
    return f
def uzak_mevzi():
    """dev mevzinin uzağı (≥ 60 m): iskele, sepet sıraları, depo, çit; kendi atlasında, tek çizim"""
    m = _uz_m(); rng = random.Random(1300)
    for s in (-1,1): kalas((0.40,5.6,0.40),(s*DX,2.8,DZ),m["o1"],(0,0,0),pah=0.04,ham=0.02,n=2,uc=False,tohum=980+s); boru2([(s*DX,3.4,DZ-0.1),(s*DX,0.,DZ-1.7)],0.13,m["o1"],5,uc=False,adim=1); boru2([(s*DX,5.8,DZ+0.4),(s*DX,1.2,-6.03)],0.03,m["ip"],3,uc=False,adim=1,yumusat=False); kalas((0.26,0.24,2.3),(s*DX,KOL_Y,DZ-0.25),m["o1"],(0,0,0),pah=0.03,n=1,uc=True,tohum=984+s)
    kalas((9.7,0.32,0.32),(0,KIR_Y,DZ),m["o1"],(0,0,0),pah=0.03,ham=0.02,n=2,uc=False,tohum=990)
    import batarya_yer as YR
    for i,(ku,p,x,y,z,ry,rx,rz,o) in enumerate(YR.L):
        if p.startswith("Sepet"): _u_sep(x,y,z,{"SepetA":(0.61,1.70),"SepetB":(0.63,1.62),"SepetC":(0.70,1.05),"SepetD":(0.62,1.30)}.get(p,(0.62,1.5)),i,m)
    kalas((1.0,0.7,2.3),(-3.46,0.42,2.9),m["t"],(0,0,0),pah=0.3,ham=0.08,n=2,tohum=995)
    for x,z in ((4.4,-1.1),(5.1,-1.1),(4.4,-0.4),(5.1,-0.4),(4.76,-0.8)): torna2([(0.,0.),(0.24,0.08),(0.34,0.34),(0.,0.68)],(x,0.0 if x != 4.76 else 0.45,z),m["g"],n=6,aci=80)
def _u_sep(x, y, z, rh, i, m):
    r,h = rh; q = (1.02,1.10,0.98)[i%3]; torna2([(r*0.96,0.),(r*q*1.04,h*0.5),(r*0.98,h),(0.,h+0.14)],(x,y,z),m["s"] if i%2 else m["s2"],(0,47*i,0),n=7,aci=55)
def uzak_siperlik():
    m = _uz_m()
    for i in range(6): kalas((1.215,4.0-0.07*(i%3),0.13),(-3.08+i*1.232,-2.10,0),m["o1"] if i%2 else m["o2"],(0,0,0),pah=0.02,ham=0.01,n=1,uc=False,tohum=1010+i)
    for y in KUSAK[:2]+(KUSAK[2],): kalas((7.3,0.12,0.05),(0,y,-0.085),m["D2"],(0,0,0),pah=0.01,n=1,uc=False,tohum=1020)
LISTE = {"DosemeKenar":_parca(doseme(0)),"DosemeOrta":_parca(doseme(1)),"KomsuA":_parca(komsu(0)),"KomsuB":_parca(komsu(1)),"KomsuC":_parca(komsu(2)),"UzakMevzi":_parca(uzak_mevzi),"UzakSiperlik":_parca(uzak_siperlik)}
