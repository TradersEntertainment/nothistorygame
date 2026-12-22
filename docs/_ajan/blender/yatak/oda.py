# oda.py — Tolga'nın yatak odası (gece 03.00). Bedroom yerel koordinatları: x sağ, y yukarı, pencere duvarı z -1,8.
import sys; sys.path.insert(0,'/root/is/blender/sokak')
import sokak as S, sokak2
from sokak import *
from kit import *
W, D, H = 4.0, 3.6, 2.6
BYZ = z.duz("dcd8ce",0.42,gur=0.05,kir=0.45,kab=0.0002); ALT = z.metal("b08a3e",0.3); KROM = z.metal("9aa0a6",0.25)
CEV = z.ahsap("5b3a22",0.42,0.70); MES = z.ahsap("8a6238",0.5,0.72); KOY = z.ahsap("3a2516",0.4); SYH = z.duz("17181b",0.45,gur=0.05); SYM = z.duz("23252a",0.75)
def boya(h, ton=1.):
    def f(m):
        w = m.dunya; g = m.gur(w,1.2,6,0.62); g2 = m.gur(w,6.,6,0.6); pt = m.gur(w,230.,3,0.6); c = z.hx(h); a = m.kar(m.ara(g,0.32,0.72),tuple(x*0.86 for x in c),tuple(min(1,x*1.06) for x in c)); a = m.kar(m.ara(g2,0.58,0.8,0.,0.22*ton),a,tuple(x*0.55 for x in c)); a = m.kar(m.mat('MULTIPLY',m.kir(0.22),0.4),a,tuple(x*0.35 for x in c))
        ct = m.mat('MULTIPLY',m.ara(m.vor(m.kar(0.14,w,m.n_renk(w)),0.5,'DISTANCE_TO_EDGE'),0.,0.004,1.,0.),m.ara(m.gur(w,0.7,3),0.56,0.64)); a = m.kar(m.mat('MULTIPLY',ct,0.7*ton),a,tuple(x*0.3 for x in c))
        return m.son(a,m.karf(g2,0.72,0.88),0.,m.mat('SUBTRACT',m.mat('MULTIPLY',pt,0.5),ct),0.0012,bevel=0.002)
    return z._bir("oboya"+h,f)
def kumas(h, h2=None, per=0.02, tip=0, dok=620., tuyk=0.30, kab=0.0007):
    """dokuma kumaş; tip 1: ince çizgi, 2: ekose, 3: çapraz çizgi (kravat)"""
    def f(m):
        c = z.hx(h); d = m.ayir(m.loc); ip = m.mat('ADD',m.mat('PINGPONG',m.mat('MULTIPLY',d[0],dok),0.5),m.mat('PINGPONG',m.mat('MULTIPLY',d[2],dok),0.5)); g = m.gur(m.loc,3.,5,0.6); tuy = m.gur(m.loc,260.,3,0.7); a = m.kar(m.ara(g,0.3,0.72),tuple(x*0.8 for x in c),tuple(min(1,x*1.12) for x in c)); a = m.kar(m.ara(tuy,0.4,0.75,0.,tuyk),a,tuple(min(1,x*1.7+0.01) for x in c))
        if h2:
            e = {1:d[0],2:d[0],3:m.mat('ADD',d[0],d[1])}[tip]; k = m.ara(m.mat('PINGPONG',e,per),per*0.72,per*0.80)
            if tip == 2: k = m.mat('MULTIPLY',m.mat('ADD',k,m.ara(m.mat('PINGPONG',d[2],per),per*0.72,per*0.80)),0.55)
            a = m.kar(k,a,z.hx(h2))
        a = m.kar(m.mat('MULTIPLY',m.kir(0.05),0.5),a,tuple(x*0.25 for x in c)); return m.son(a,0.92,0.,m.mat('ADD',m.mat('MULTIPLY',ip,0.35 if dok > 400 else 1.0),m.mat('MULTIPLY',tuy,1.0 if dok > 400 else 0.35)),kab,bevel=0.)
    return z._bir(f"kumas{h}{h2}{per}{tip}{dok}{tuyk}",f)
def kilim():
    def f(m):
        d = m.ayir(m.dunya); tz = m.mat('MULTIPLY',m.gur(m.dunya,300.,2),0.006); x = m.mat('ADD',d[0],0.2+0.0); y = m.mat('ADD',d[1],0.2); q = lambda v,a: m.mat('MULTIPLY',m.mat('FLOOR',m.mat('DIVIDE',v,a)),a)
        x = q(m.mat('ADD',x,tz),0.012); y = q(m.mat('ADD',y,tz),0.012); r = m.mat('ADD',m.mat('PINGPONG',x,0.175),m.mat('PINGPONG',y,0.175)); a = m.kar(m.ara(r,0.150,0.152),z.hx("6e2420"),z.hx("c9b48a")); a = m.kar(m.ara(r,0.176,0.178),a,z.hx("27354f")); a = m.kar(m.ara(r,0.236,0.238),a,z.hx("b7772e")); a = m.kar(m.ara(r,0.262,0.264),a,z.hx("5a1c1c")); a = m.kar(m.ara(r,0.312,0.314),a,z.hx("d8c8a0"))
        kx = m.ara(m.mat('ABSOLUTE',x),0.585,0.587); ky = m.ara(m.mat('ABSOLUTE',y),0.415,0.417); b = m.mat('MAXIMUM',kx,ky); s = m.ara(m.mat('PINGPONG',m.mat('ADD',x,y),0.036),0.017,0.019); a = m.kar(b,a,m.kar(s,z.hx("2a1a18"),z.hx("a8502c"))); lf = m.gur(m.dunya,190.,3,0.7); a = m.kar(m.ara(lf,0.4,0.75,0.,0.35),a,z.hx("1c1412")); g = m.gur(m.dunya,2.2,4); a = m.kar(m.ara(g,0.45,0.75,0.,0.25),a,z.hx("8a7a62"))
        return m.son(a,0.96,0.,lf,0.0022,bevel=0.)
    return z._bir("kilim",f)
def kabuk_():
    grup("oda"); rn = random.Random(5); DV = boya("9fa9a4")
    # parke: tek tek tahtalar
    y = 0
    for i in range(33):
        x = -W/2+(i+0.5)*W/33; zz = -D/2-rn.uniform(0.,0.8)
        while zz < D/2:
            b = rn.uniform(0.7,1.05); a, c = max(zz,-D/2), min(zz+b,D/2); zz += b
            if c-a > 0.02: kutu((c-a-0.0012,0.02,W/33-0.0012),((x),-0.01,(a+c)/2),z.ahsap("7a5232",0.34,0.6,0.25),(0,90,0),pah=0.0012,seg=1)
    kutu((W+0.3,0.02,D+0.3),(0,-0.032,0),z.duz("0a0908",0.9),pah=0)      # tahta aralarından ışık sızmasın
    with ic((0,0,-D/2)): cephe(W,0,H,[(-0.2,0.8,1.0,2.0)],DV,kal=0.2)
    with ic((0,0,D/2),(0,180,0)): cephe(W,0,H,[(-1.72,-0.78,0.,2.07)],DV,kal=0.10)
    for s in (-1,1):
        with ic((s*W/2,0,0),(0,-s*90,0)): cephe(D,0,H,[],DV)
    duzlem(W,D,(0,H,0),boya("c9c8c0",0.7),(90,0,0))
    # kartonpiyer ve süpürgelik
    pr = [(0,0),(0.075,0),(0.075,-0.012),(0.058,-0.018),(0.040,-0.034),(0.022,-0.052),(0.012,-0.072),(0.012,-0.085),(0,-0.085)]; al = boya("d4d2c8",0.3); sp = [(0,0),(0.016,0),(0.016,0.062),(0.012,0.072),(0.006,0.078),(0,0.078)]
    for p,r_,u in (((0,H,-D/2),0,W),((0,H,D/2),180,W),((-W/2,H,0),90,D),((W/2,H,0),-90,D)):
        with ic(p,(0,r_,0)): levha([(b,a) for a,b in pr][::-1],u,(0,0,0),al,(0,90,0),pah=0) if False else levha(pr,u,(0,0,0),al,(0,-90,0),pah=0.0)
    for p,r_,u in (((0,0,-D/2),0,W),((-W/2,0,0),90,D),((W/2,0,0),-90,D),((-0.61,0,D/2),180,2.78),((1.86,0,D/2),180,0.28)):
        with ic(p,(0,r_,0)): levha(sp,u,(0,0,0),BYZ,(0,-90,0),pah=0.0)
    # kapı: kasa, kanat, kol
    with ic((1.25,0,D/2),(0,180,0)):
        for s in (-1,1): kutu((0.075,2.13,0.03),(s*0.5075,1.065,0.008),BYZ,pah=0.006); kutu((0.03,2.07,0.10),(s*0.455,1.035,-0.05),BYZ,pah=0.003)
        kutu((1.13,0.085,0.034),(0,2.1125,0.010),BYZ,pah=0.006); kutu((0.94,0.03,0.10),(0,2.055,-0.05),BYZ,pah=0.003); kutu((0.875,2.03,0.04),(0,1.02,-0.045),BYZ,pah=0.003)
        for yy,hh in ((0.52,0.66),(1.42,0.86)):
            for s,p in (((0.58,0.022,0.012),(0,hh/2,0)),((0.58,0.022,0.012),(0,-hh/2,0)),((0.022,hh,0.012),(-0.29,0,0)),((0.022,hh,0.012),(0.29,0,0))): kutu(s,(p[0],yy+p[1],-0.022),BYZ,pah=0.004)
            kutu((0.48,hh-0.10,0.012),(0,yy,-0.024),BYZ,pah=0.005)
        kutu((0.04,0.21,0.010),(0.375,1.02,-0.020),KROM,pah=0.004); boru([(0.375,1.06,-0.018),(0.375,1.06,0.030),(0.36,1.06,0.040),(0.262,1.06,0.040)],0.008,KROM,12); silindir(0.007,0.004,(0.375,0.97,-0.014),z.duz("08080a",0.6),(90,0,0),14)
        [silindir(0.008,0.09,(-0.44,yy,-0.022),KROM,n=12) for yy in (0.25,1.05,1.85)]
    with ic((0.55,1.12,D/2),(0,180,0)): kutu((0.085,0.085,0.010),(0,0,0.005),BYZ,pah=0.004,seg=3); kutu((0.035,0.05,0.008),(0,0,0.012),BYZ,(8,0,0),pah=0.002)
    with ic((-0.12,0.30,-D/2)): kutu((0.08,0.08,0.010),(0,0,0.005),BYZ,pah=0.004,seg=3); kutu((0.04,0.04,0.035),(0,0,0.026),SYH,pah=0.006); boru([(0,-0.01,0.045),(0.0,-0.10,0.07),(-0.10,-0.25,0.06),(-0.16,-0.05,0.07),(-0.20,0.19,0.10),(-0.24,0.222,0.20)],0.0028,SYH,6)
    # tavan lambası (kapalı)
    with ic((-0.2,0,-0.4)):
        torna([(0,H),(0.055,H),(0.055,H-0.012),(0.03,H-0.030),(0,H-0.032)],(0,0,0),BYZ,n=30); boru([(0,H-0.03,0),(0.002,H-0.18,0),(0,H-0.36,0)],0.003,SYH,6); sd = kumas("c7b48c"); torna([(0.075,H-0.36),(0.19,H-0.56),(0.192,H-0.56),(0.077,H-0.36)],(0,0,0),sd,n=48,kapali=True); [simit(a,0.004,(0,b,0),SYH,n=40,m=6) for a,b in ((0.076,H-0.36),(0.191,H-0.56))]; [boru([(0,H-0.365,0),(math.cos(q)*0.076,H-0.36,math.sin(q)*0.076)],0.002,KROM,5,False) for q in (0,2.09,4.19)]; torna([(0,H-0.36),(0.018,H-0.36),(0.018,H-0.42),(0,H-0.42)],(0,0,0),SYH,n=18); kure(0.032,(0,H-0.455,0),z.duz("d8d8d0",0.15,gur=0.02))
def pencere_():
    grup("oda"); P = z.duz("d9d8d2",0.30,gur=0.04,kir=0.5)
    with ic((0.3,1.5,-D/2-0.10)):
        for s,p in (((1.0,0.055,0.07),(0,-0.4725,0)),((1.0,0.055,0.07),(0,0.4725,0)),((0.055,1.0,0.07),(-0.4725,0,0)),((0.055,1.0,0.07),(0.4725,0,0)),((0.055,0.9,0.06),(0,0,0))): kutu(s,p,P,pah=0.007,seg=3)
        for s,p in (((0.42,0.04,0.05),(-0.2355,-0.427,0.012)),((0.42,0.04,0.05),(-0.2355,0.427,0.012)),((0.04,0.89,0.05),(-0.427,0,0.012)),((0.04,0.89,0.05),(-0.0445,0,0.012))): kutu(s,p,P,pah=0.006,seg=3)
        with ic((0.445,0,0.02),(0,-68,0)):     # aralık kanat: sağdan menteşeli, içeri açık
            for s,p in (((0.42,0.04,0.05),(-0.21,-0.427,0)),((0.42,0.04,0.05),(-0.21,0.427,0)),((0.04,0.89,0.05),(-0.40,0,0)),((0.04,0.89,0.05),(-0.02,0,0))): kutu(s,p,P,pah=0.006,seg=3)
            kutu((0.026,0.07,0.010),(-0.40,-0.02,0.028),P,pah=0.003); kutu((0.016,0.11,0.014),(-0.40,-0.06,0.040),P,pah=0.004)
    kutu((1.14,0.028,0.17),(0.3,0.985,-D/2+0.045),z.tas("cfcac0"),pah=0.005,seg=3)
    # korniş ve perdeler
    silindir(0.011,2.06,(0.19,2.20,-1.70),KROM,(0,0,90),16); [kure(0.022,(x,2.20,-1.70),KROM) for x in (-0.85,1.225)]; [(kutu((0.02,0.03,0.11),(x,2.205,-1.745),KROM,pah=0.004)) for x in (-0.62,0.90)]
    pk = kumas("5d3436","7b4a48",0.05,1)
    for xa,xb,kv,fz in ((-0.76,-0.44,6,0.),(0.80,0.945,3,1.3)):
        bm = bmesh.new(); nx, ny = kv*14, 26; G_ = []
        for j in range(ny+1):
            t = j/ny; yy = 2.185-t*(2.185-0.34); s_ = 1.0-0.16*math.sin(math.pi*min(1,t*1.1)); G_.append([bm.verts.new(((xa+xb)/2+((i/nx)-0.5)*(xb-xa)*s_, yy+0.004*math.sin(i*0.9+j), -1.70+0.036*math.sin(TAU*kv*i/nx+fz+0.6*math.sin(t*3.))*(0.55+0.45*t)+0.008*math.sin(i*0.37+t*7.))) for i in range(nx+1)])
        for a,b in zip(G_,G_[1:]):
            for i in range(nx): bm.faces.new((b[i],b[i+1],a[i+1],a[i]))
        o = ekle(bm,pk,eksen=0,ad="perde"); md = o.modifiers.new("k",'SOLIDIFY'); md.thickness = 0.003; [simit(0.017,0.0022,((xa+(i+0.25)*(xb-xa)/kv),2.19,-1.70),KROM,(0,0,90),n=18,m=6) for i in range(kv)]
    # petek
    with ic((0.3,0.47,-D/2+0.075)):
        kutu((0.90,0.56,0.022),(0,0,0.030),BYZ,pah=0.006); [kutu((0.018,0.50,0.010),(-0.418+i*0.0364,0,0.043),BYZ,pah=0.004,seg=2) for i in range(24)]; kutu((0.90,0.56,0.018),(0,0,-0.030),BYZ,pah=0.005); [kutu((0.006,0.012,0.062),(-0.44+i*0.0125,0.274,0),BYZ,pah=0.0) for i in range(71)]; [kutu((0.008,0.56,0.075),(s*0.452,0,0),BYZ,pah=0.003) for s in (-1,1)]
        boru([(0.40,-0.28,0),(0.40,-0.36,0.0),(0.40,-0.47,0)],0.009,BYZ,10); boru([(-0.40,-0.28,0),(-0.40,-0.47,0)],0.009,BYZ,10); silindir(0.02,0.05,(0.475,-0.235,0.0),BYZ,(0,0,90),18); torna([(0,0),(0.021,0),(0.023,0.004),(0.021,0.04),(0.016,0.046),(0,0.046)],(0.50,-0.235,0),BYZ,(0,0,-90),20)
    saksi(-0.10,1.0,-1.765,0.55)
def kumas_ag(vs, mat, kal, ad, eksen=0, sub=0):
    bm = bmesh.new(); V = [[bm.verts.new(p) for p in s] for s in vs]
    for a,b in zip(V,V[1:]):
        for i in range(len(a)-1): bm.faces.new((b[i],b[i+1],a[i+1],a[i]))
    o = ekle(bm,mat,eksen=eksen,ad=ad); md = o.modifiers.new("s",'SOLIDIFY'); md.thickness = kal; md.offset = 1.; return o
def yatak_():
    grup("mob"); bx, bz = -1.32, -0.72; INC = dict(dok=250.,tuyk=0.07,kab=0.00035); NEV = kumas("ddd6c6",**INC); YOR = kumas("33527e","6d88ad",0.055,1,**INC)
    with ic((bx,0,bz)):
        for s in (-1,1): kutu((0.032,0.17,2.02),(s*0.535,0.255,0),MES,pah=0.008,seg=3); [kutu((0.07,0.34,0.07),(s*0.51,0.17,q),MES,pah=0.008) for q in (-0.98,0.98)]
        kutu((1.12,0.40,0.035),(0,0.30,1.025),MES,pah=0.012,seg=3); kutu((1.12,0.055,0.065),(0,0.51,1.025),MES,pah=0.014,seg=3)
        kutu((0.055,1.02,0.055),(-0.535,0.51,-1.03),MES,pah=0.01); kutu((0.055,1.02,0.055),(0.535,0.51,-1.03),MES,pah=0.01); kutu((1.12,0.06,0.07),(0,1.00,-1.03),MES,pah=0.016,seg=3); kutu((1.02,0.05,0.035),(0,0.60,-1.03),MES,pah=0.008); [kutu((0.045,0.36,0.018),(-0.44+i*0.11,0.79,-1.03),MES,pah=0.005) for i in range(9)]; kutu((1.05,0.03,2.0),(0,0.32,0),KOY,pah=0.004)
        # şilte: yumuşak kenarlı, çarşaf gergin ama kırışık
        def yastik(sx,sy,sz,p,mat,us=5.,kr=0.006,r=(0,0,0),n=44,sivri=0.0):
            bm = bmesh.new(); bmesh.ops.create_cube(bm,size=2); bmesh.ops.subdivide_edges(bm,edges=bm.edges[:],cuts=n//2,use_grid_fill=True)
            for v in bm.verts:
                c = v.co; L = (abs(c.x)**us+abs(c.y)**us+abs(c.z)**us)**(1/us); q = c/L; ke = (abs(q.x)*abs(q.z))**2; yk = q.y*(1-sivri*ke); w_ = Vector((q.x*sx/2,yk*sy/2,q.z*sz/2)); nn = noise.noise(Vector((w_.x*7+p[0]*9,w_.y*7,w_.z*7+p[2])))*0.6+noise.noise(Vector((w_.x*19,w_.y*8,w_.z*23)))*0.4; v.co = w_+q*kr*nn*2.
            o = ekle(bm,mat,p,r,eksen=0,ad="yastik"); return o
        grup("ortu")
        yastik(1.02,0.19,1.99,(0,0.425,-0.005),NEV,14.,0.0045)
        yastik(0.66,0.17,0.44,(-0.02,0.585,-0.76),kumas("d5cfc2","b3b9c4",0.03,1,**INC),3.2,0.010,(9,4,0),76,0.75)
        # yorgan: iki yana sarkan, buruşmuş, başucunda geri atılmış
        nx, nz = 84, 96; vs = []
        for j in range(nz+1):
            t = j/nz; zz = -0.30+1.30*t; s = []
            for i in range(nx+1):
                u = (i/nx-0.5)*1.62; k = 0.555; asi = max(0.,abs(u)-k); x = (min(abs(u),k)+0.018*(1-math.exp(-asi*22)))*(1 if u > 0 else -1); y = 0.545-max(0.,asi-0.012)*0.98
                bz_ = 0.030*noise.noise(Vector((u*3.1+4.,zz*2.6,1.)))+0.020*abs(noise.noise(Vector((u*6.+zz*4.,zz*5.-u*3.,3.))))+0.011*noise.noise(Vector((u*15.,zz*13.,5.)))
                kv = 0.030*math.exp(-((zz+0.24+0.10*u)/0.05)**2)+0.026*math.exp(-((zz-0.02-0.25*u)/0.045)**2)+0.020*math.exp(-((zz-0.33+0.3*u)/0.05)**2)
                if asi > 0.02: x += (0.022*math.sin(zz*17.+u*3.)+bz_*0.5)*(1 if u > 0 else -1)*min(1,asi*8); y += 0.02*math.sin(zz*9.)*min(1,asi*6); s.append((x,y,zz))
                else: s.append((x,y+bz_+kv,zz+0.03*math.sin(u*5.)*(1-t)))
            vs.append(s)
        o = kumas_ag(vs[::-1],YOR,0.026,"yorgan"); md = o.modifiers.new("b",'BEVEL'); md.width = 0.010; md.segments = 2; md.limit_method = 'ANGLE'
        # geri atılmış baş kısmı: astarı görünen kalın kıvrım
        vs = []
        for j in range(15):
            t = j/14; a = math.pi*(1.05*t); s = []
            for i in range(nx+1):
                u = (i/nx-0.5)*1.30; ab = max(0.,abs(u)-0.555); ek = 0.016*noise.noise(Vector((u*7.,t*3.,9.)))+0.010*noise.noise(Vector((u*17.+t*4.,t*9.,2.))); r_ = 0.034+0.014*noise.noise(Vector((u*4.,2.,1.))); s.append((u*(1.-0.02*t) if ab <= 0 else (0.57+0.02*t)*(1 if u > 0 else -1), 0.592+r_*0.55-math.cos(a)*r_-ab*0.95+ek, -0.27+0.09*u-math.sin(a)*r_*0.9+(max(0.,t-0.55)*0.30)))
            vs.append(s)
        o = kumas_ag(vs,kumas("c3ccd8",**INC),0.018,"kivrim"); md = o.modifiers.new("ss",'SUBSURF'); md.levels = 1; md.render_levels = 1
    grup("mob")
def komodin_():
    grup("mob")
    with ic((-0.45,0,-1.5)):
        kutu((0.45,0.022,0.40),(0,0.489,0),CEV,pah=0.006,seg=3); [kutu((0.018,0.40,0.37),(s*0.21,0.278,0),CEV,pah=0.003) for s in (-1,1)]; kutu((0.41,0.40,0.012),(0,0.278,-0.178),CEV,pah=0.002); kutu((0.41,0.015,0.36),(0,0.085,0),CEV,pah=0.002); kutu((0.40,0.165,0.018),(0,0.388,0.182),CEV,pah=0.005,seg=3); kutu((0.40,0.195,0.018),(0,0.200,0.182),CEV,pah=0.005,seg=3); [kure(0.014,(0,q,0.205),ALT) for q in (0.388,0.200)]
        for sx in (-1,1):
            for sz in (-1,1): torna([(0,0),(0.010,0),(0.018,0.075),(0,0.078)],(sx*0.18,0,sz*0.15),CEV,n=16)
        # sayısal saat (03:00), yastığa dönük
        with ic((-0.11,0.5,-0.10),(0,-63,0)):
            kutu((0.165,0.082,0.062),(0,0.043,0),SYH,pah=0.012,seg=3); kutu((0.146,0.056,0.004),(0,0.044,0.030),z.duz("0a0507",0.12,gur=0.02),pah=0.001); kz = z.isikli("ff2414",9.0,"401010"); SEG = {"a":((0,0.0165),0),"b":((0.0085,0.0085),1),"c":((0.0085,-0.0085),1),"d":((0,-0.0165),0),"e":((-0.0085,-0.0085),1),"f":((-0.0085,0.0085),1),"g":((0,0),0)}
            for x,c in ((-0.052,"abcdef"),(-0.020,"abgcd"),(0.020,"abcdef"),(0.052,"abcdef")): [kutu((0.0032,0.0138,0.0015) if SEG[q][1] else (0.0138,0.0032,0.0015),(x+SEG[q][0][0],0.044+SEG[q][0][1],0.0325),kz,pah=0.0) for q in c]
            [kutu((0.0036,0.0036,0.0015),(0,0.044+q,0.0325),kz,pah=0) for q in (-0.007,0.007)]
        # su bardağı, kitap, bozukluk, kulaklık
        torna([(0,0.500),(0.030,0.500),(0.034,0.600),(0.0325,0.600),(0.0285,0.506),(0,0.506)],(0.16,0,-0.11),z.cam("a9c4c4"),n=30); torna([(0,0.507),(0.0282,0.507),(0.0305,0.558),(0,0.558)],(0.16,0,-0.11),z.cam("8fb0b8"),n=30)
        kitap((0.145,0.519,0.045),(0.125,0.030,0.185),"7a2e26",(0,14,0)); [silindir(0.012,0.002,(a,0.5015+c,b),KROM if i%2 else ALT,(0,0,0),20,0.0004) for i,(a,b,c) in enumerate(((-0.02,-0.13,0),(0.012,-0.140,0),(-0.004,-0.128,0.002)))]
def kitap(p,s,h,r=(0,0,0)):
    """yatık kitap: kapak + sırt + sayfa"""
    with ic(p,r): c = z.duz(h,0.55,gur=0.10,kab=0.0004,ol=300.); kutu((s[0],0.003,s[2]),(0,s[1]/2-0.0015,0),c,pah=0.0008); kutu((s[0],0.003,s[2]),(0,-s[1]/2+0.0015,0),c,pah=0.0008); kutu((0.004,s[1],s[2]),(-s[0]/2+0.002,0,0),c,pah=0.0012); kutu((s[0]-0.010,s[1]-0.007,s[2]-0.010),(0.0015,0,0),z.karton("d9cfb6"),pah=0.0005,seg=1); kutu((0.0012,s[1]*0.35,s[2]*0.6),(-s[0]/2-0.0002,0,0),ALT,pah=0.)
def dolap_():
    grup("mob")
    with ic((1.45,0,-1.5)):
        kutu((1.0,2.02,0.53),(0,1.06,-0.01),MES,pah=0.004); kutu((0.96,0.07,0.49),(0,0.035,-0.01),KOY,pah=0.003); kutu((1.03,0.04,0.57),(0,2.085,0),MES,pah=0.010,seg=3)
        for s in (-1,1):
            kutu((0.49,1.95,0.020),(s*0.2485,1.075,0.268),MES,pah=0.004)
            for yy,hh in ((0.62,0.90),(1.60,0.78)):
                for a,b in (((0.40,0.018,0.014),(0,hh/2)),((0.40,0.018,0.014),(0,-hh/2)),((0.018,hh,0.014),(-0.19,0)),((0.018,hh,0.014),(0.19,0))): kutu(a,(s*0.2485+b[0],yy+b[1],0.281),MES,pah=0.005,seg=3)
            boru([(s*0.045,0.99,0.278),(s*0.045,0.99,0.308),(s*0.045,1.13,0.308),(s*0.045,1.13,0.278)],0.006,ALT,10)
        # üstünde valiz, kutu
        with ic((-0.16,2.105,0.0)):
            kutu((0.60,0.22,0.40),(0,0.115,0),z.duz("4a2f22",0.5,gur=0.15,kab=0.0008,ol=180.),pah=0.030,seg=4); [kutu((0.035,0.226,0.406),(q,0.115,0),z.duz("6d4a30",0.55),pah=0.006) for q in (-0.19,0.19)]; [kutu((0.05,0.035,0.010),(q,0.13,0.205),ALT,pah=0.003) for q in (-0.19,0.19)]; boru([(-0.07,0.12,0.200),(-0.07,0.13,0.225),(0.07,0.13,0.225),(0.07,0.12,0.200)],0.009,z.duz("3a2418",0.6),10)
        with ic((0.33,2.105,0.02),(0,8,0)): kutu((0.30,0.17,0.32),(0,0.086,0),z.karton(),pah=0.003); kutu((0.052,0.002,0.324),(0,0.172,0),z.duz("a07a45",0.3),pah=0)
def masa_():
    grup("esya"); rn = random.Random(9)
    with ic((1.68,0,0.35)):
        kutu((0.60,0.028,1.12),(0,0.736,0),CEV,pah=0.007,seg=3); [kutu((0.045,0.72,0.045),(sx*0.265,0.361,sz*0.52),CEV,pah=0.005) for sx in (-1,1) for sz in (-1,1)]; [kutu((0.018,0.09,0.99),(q,0.675,0),CEV,pah=0.003) for q in (-0.265,0.27)]; kutu((0.02,0.085,0.44),(-0.268,0.675,0.24),CEV,pah=0.004); kure(0.012,(-0.288,0.675,0.24),ALT)
        # dizüstü: kapağı yarı inik, uyku ışığı
        with ic((-0.06,0.750,-0.06),(0,-90,0)):
            kutu((0.335,0.013,0.232),(0,0.0085,0),z.metal("5a5e64",0.35),pah=0.005,seg=3); kutu((0.285,0.001,0.105),(0,0.0153,-0.035),SYH,pah=0); [kutu((0.0165,0.0018,0.0155),(-0.133+i*0.0190,0.0165,-0.078+j*0.0190),SYM,pah=0.0005,seg=1) for i in range(15) for j in range(5)]; kutu((0.095,0.0006,0.060),(0,0.0154,0.068),z.metal("4a4e54",0.3),pah=0)
            with ic((0,0.017,-0.112),(-22,0,0)): kutu((0.335,0.222,0.007),(0,0.111,0),z.metal("5a5e64",0.35),pah=0.003); kutu((0.312,0.196,0.0006),(0,0.114,0.0038),z.duz("060708",0.10,gur=0.02),pah=0)
            kutu((0.005,0.0015,0.0025),(-0.12,0.010,0.1165),z.isikli("bfe0ff",7.,"303840"),pah=0)
        # masa lambası (kapalı)
        with ic((0.16,0.750,-0.40)):
            torna([(0,0),(0.075,0),(0.078,0.006),(0.070,0.018),(0.02,0.026),(0,0.027)],(0,0,0),z.boyali("7a1f1c",0.35,0.5),n=36); q = [(0,0.026,0),(-0.03,0.23,0.03),(-0.13,0.42,0.16)]; [boru([a,b],0.0065,KROM,10,False) for a,b in zip(q,q[1:])]; kure(0.013,q[1],SYH); kure(0.013,q[2],SYH)
            with ic(q[2],(38,-35,0)): torna([(0.022,0.03),(0.030,0.0),(0.072,-0.085),(0.075,-0.085),(0.034,0.004),(0.024,0.034)],(0,-0.01,0),z.boyali("7a1f1c",0.35,0.5),n=36,kapali=True); kure(0.022,(0,-0.055,0),z.duz("d8d8d0",0.15))
        # kupa ve kalemler, dosyalar, kağıtlar, zekâ küpü
        with ic((0.19,0.750,0.20)):
            torna([(0,0),(0.036,0),(0.040,0.006),(0.040,0.092),(0.0365,0.092),(0.0365,0.010),(0,0.010)],(0,0,0),z.duz("d8d2c2",0.22,gur=0.04),n=36); boru([(0.038,0.078,0),(0.066,0.074,0),(0.070,0.045,0),(0.058,0.022,0),(0.039,0.020,0)],0.0055,z.duz("d8d2c2",0.22,gur=0.04),10); [silindir(0.0038,0.155,(math.cos(a)*0.018,0.088,math.sin(a)*0.018),z.duz(h,0.35),(math.sin(a)*12,0,-math.cos(a)*12),8,0.001) for a,h in ((0.4,"b7862a"),(2.2,"24508a"),(3.9,"8a2420"),(5.2,"1c1c1e"))]
        with ic((0.10,0.750,0.42),(0,-84,0)):
            for i,(h,a) in enumerate((("6d7a86",2),("3f5a48",-4),("a88a4a",3))): kutu((0.235,0.012,0.315),(0.003*i,0.006+i*0.0125,0),z.karton(h),(0,a,0),pah=0.001,seg=1)
            [kutu((0.21,0.0006,0.297),(rn.uniform(-0.01,0.01),0.0382+i*0.0007,rn.uniform(-0.01,0.01)),z.kagit(),(0,rn.uniform(-7,7),0),pah=0) for i in range(7)]
        with ic((-0.10,0.750,0.26),(0,28,0)): zeka_kupu((0,0.029,0))
        with ic((-0.17,0.752,0.44),(0,20,0)): simit(0.052,0.013,(0,0.012,0),z.duz("a86a2c",0.7,gur=0.2,kab=0.002,ol=90.),n=36,m=12)
        kutu((0.17,0.004,0.17),(-0.17,0.7505,0.44),z.duz("d2d0c8",0.2),(0,20,0),pah=0.0015)
        kutu((0.055,0.030,0.092),(-0.16,0.762,-0.30),SYH,(0,85,0),pah=0.012,seg=3)
        # bilgisayar kablosu
        boru([(0.10,0.757,-0.20),(0.20,0.756,-0.25),(0.29,0.74,-0.24),(0.297,0.55,-0.24),(0.28,0.10,-0.30),(0.20,0.006,-0.36)],0.003,SYH,6)
    # sandalye
    with ic((1.10,0,0.35),(0,90,0)):      # yerelde sırt -z'de (dünyada -x)
        for s in (-1,1): boru([(s*0.185,0.0,0.18),(s*0.180,0.44,0.17)],0.014,KOY,12,False); boru([(s*0.190,0.0,-0.225),(s*0.178,0.44,-0.185),(s*0.172,0.90,-0.255)],0.014,KOY,12)
        kutu((0.41,0.022,0.40),(0,0.445,0),KOY,pah=0.008,seg=3); kutu((0.39,0.045,0.38),(0,0.474,0.0),kumas("4c5a45"),pah=0.020,seg=4); [kutu((0.36,0.06,0.018),(0,q,-0.215-(q-0.6)*0.13),KOY,pah=0.006) for q in (0.62,0.75,0.88)]; [boru([(s*0.184,0.18,-0.205),(s*0.183,0.18,0.176)],0.009,KOY,8,False) for s in (-1,1)]; boru([(-0.183,0.24,0.176),(0.183,0.24,0.176)],0.009,KOY,8,False)
        ceket_()
def zeka_kupu(p):
    R6 = {(0,1):"c9a21c",(0,-1):"d8d8d4",(1,1):"b02a1c",(1,-1):"c8641c",(2,1):"1e4f9a",(2,-1):"1f7a3a"}; rn = random.Random(4); a = 0.019
    with ic(p,(0,0,0)):
        kutu((a*3,)*3,(0,0,0),SYH,pah=0.003); hh = list(R6.values())
        for ek in range(3):
            for s in (-1,1):
                for i in range(3):
                    for j in range(3):
                        q = [0,0,0]; q[ek] = s*(a*1.5+0.0003); q[(ek+1)%3] = (i-1)*a; q[(ek+2)%3] = (j-1)*a; b = [a*0.82]*3; b[ek] = 0.001; kutu(b,q,z.duz(rn.choice(hh) if rn.random() < 0.55 else R6[(ek,s)],0.3,gur=0.03),pah=0.0003,seg=1)
def ceket_():
    """sandalyenin arkalığına asılı takım ceketi (yerel: arkalık z -0,24) ve kravat"""
    K = kumas("22262f","2f3541",0.012,1); AST = kumas("4a2028"); n = 60; rows = []
    for j in range(36):
        t = j/35; y = 0.955-t*0.585; om = min(1.,(t/0.10))**0.5; w = 0.10+0.152*om+0.028*t+0.010*math.sin(t*9.); d = 0.022+0.036*om+0.012*t; zm = -0.245-0.012*math.sin(t*3.)+(0.955-y)*0.10; s = []
        for i in range(n+1):
            a = TAU*i/n; c, q = math.cos(a), math.sin(a); x = (abs(c)**0.62)*(1 if c > 0 else -1)*w; zz = (abs(q)**0.75)*(1 if q > 0 else -1)*d; kr = 0.012*noise.noise(Vector((x*9.,y*4.,zz*8.+2.)))+0.006*noise.noise(Vector((x*26.,y*9.,1.))); s.append((x+c*kr*0.6,y-0.045*(abs(x)/0.25)**2*(1-t)+0.006*math.sin(a*2+t*5),zm+zz+q*kr*1.6+0.008*math.sin(x*22.+t*4.)*t))
        rows.append(s)
    kumas_ag(rows,K,0.004,"ceket")
    for s in (-1,1):     # kollar: omuzdan aşağı sarkar, dirsekte hafif kırık
        hal = []; P = [(s*0.205,0.865,-0.245),(s*0.262,0.80,-0.240),(s*0.290,0.68,-0.225),(s*0.298,0.55,-0.205),(s*0.292,0.42,-0.170),(s*0.286,0.335,-0.150)]; yol = []
        for i in range(5):
            for k_ in range(6): yol.append(Vector(P[i]).lerp(Vector(P[i+1]),k_/6))
        yol.append(Vector(P[-1]))
        for j,q in enumerate(yol):
            t = j/(len(yol)-1); r_ = 0.066-0.022*t; hal.append([(q.x+math.cos(TAU*i/24)*r_*0.72+0.005*noise.noise(Vector((i*0.5,j*0.6,s*3.))),q.y+0.010*math.sin(TAU*i/24)*(1-t),q.z+math.sin(TAU*i/24)*r_*1.05+0.008*noise.noise(Vector((i*0.4+7,j*0.8,s*5.)))) for i in range(25)])
        kumas_ag(hal if s > 0 else hal,K,0.003,"kol"); [silindir(0.0065,0.003,(s*0.317,0.352+i*0.017,-0.150),SYH,(0,0,90),12,0.001) for i in range(3)]
    kumas_ag([[(0.092*math.cos(math.pi*(i/24)+math.pi)*(1+0.10*k_),0.950+0.030*(1-abs(1-k_))-0.012*k_-0.01*abs(math.cos(math.pi*i/24)),-0.245-0.030*math.sin(math.pi*i/24)-0.014*k_) for i in range(25)] for k_ in (0,0.5,1,1.5,2)],K,0.004,"yaka")
    kumas_ag([[(x_*0.17,0.90-0.02*x_*x_-j*0.03,-0.205+0.001*j) for x_ in (-1,-0.5,0,0.5,1)] for j in range(5)],AST,0.002,"astar")
    # kravat: omuzdan aşağı
    KR = kumas("6e1a22","b99a50",0.020,3); vs = []
    for j in range(40):
        t = j/39; e = (0.020+0.020*t) if t < 0.90 else 0.040*(1-(t-0.90)/0.10)+0.001; y = 0.962-t*0.50; vs.append([(-0.085+q*e+0.010*math.sin(t*5.), y, -0.318+0.055*max(0.,1-t*9.)-0.010*math.sin(t*4.)+0.004*math.cos(q*2.)+(0.962-y)*0.055) for q in (-1,-0.5,0,0.5,1)])
    kumas_ag(vs,KR,0.004,"kravat")
def duvar_():
    grup("esya"); Y = z.kagit("e9e0c6")
    with ic((W/2,1.55,0.35),(0,-90,0)):       # belge çerçevesi (yazısını oyun koyar)
        for s,p in (((0.60,0.036,0.022),(0,0.202,0.012)),((0.60,0.036,0.022),(0,-0.202,0.012)),((0.036,0.37,0.022),(-0.282,0,0.012)),((0.036,0.37,0.022),(0.282,0,0.012))): kutu(s,p,ALT,pah=0.008,seg=3)
        kutu((0.53,0.37,0.006),(0,0,0.006),z.duz("e6dcc0",0.8,gur=0.05),pah=0); LAC = z.duz("24406a",0.6)
        for q,k_ in ((0.0,0.003),(0.014,0.0012)): [kutu((0.49-2*q,k_,0.001),(0,s*(0.165-q),0.0095),LAC,pah=0) for s in (-1,1)]; [kutu((k_,0.33-2*q,0.001),(s*(0.245-q),0,0.0095),LAC,pah=0) for s in (-1,1)]
        [torna([(0,0),(0.020-0.004*(i%2),0),(0.020-0.004*(i%2),0.0015),(0,0.0015)],(0.185,-0.112,0.0092),z.duz("a82418",0.5),(90,i*15,0),24) for i in range(1)]; [levha([(-0.007,0),(0.007,0),(0.009,-0.045),(0,-0.038),(-0.009,-0.045)],0.001,(0.185+q,-0.120,0.0095),z.duz("8a1c14",0.6),(0,0,q*700),pah=0) for q in (-0.010,0.010)]
    with ic((W/2,1.50,1.22),(0,-90,0)):       # sigorta takvimi: gün kareleri
        kutu((0.30,0.42,0.004),(0,0,0.003),z.duz("d9d5c8",0.75,gur=0.05),pah=0); kutu((0.30,0.13,0.002),(0,0.145,0.006),z.duz("8a2620",0.6),pah=0); levha([(-0.05,0.0),(0,0.045),(0.05,0.0),(0.036,0.0),(0.036,-0.04),(-0.036,-0.04),(-0.036,0.0)],0.001,(0,0.150,0.0075),z.duz("e6dcc0",0.7),pah=0); silindir(0.004,0.30,(0,0.212,0.006),KROM,(0,0,90),10); [simit(0.007,0.0012,(-0.13+i*0.02,0.212,0.006),KROM,(0,90,0),n=12,m=5) for i in range(14)]
        for i in range(31): kutu((0.030,0.028,0.0008),(-0.113+(i%7)*0.0377,0.045-(i//7)*0.0400,0.0056),z.duz("b9b3a2" if i%7 < 5 else "c98a7a",0.8,gur=0.02),pah=0)
        simit(0.021,0.0016,(-0.113+4*0.0377,0.045-2*0.04,0.0066),z.duz("c01c14",0.6),(90,0,0),n=24,m=6); kure(0.004,(0,0.235,0.005),KROM)
    # raf: solda, yatağın ayakucu üstünde
    rn = random.Random(21)
    with ic((-W/2,1.42,0.15),(0,90,0)):
        kutu((0.95,0.022,0.21),(0,0,0.105),MES,pah=0.004); [boru([(s*0.36,-0.012,0.18),(s*0.36,-0.012,0.006),(s*0.36,-0.15,0.006)],0.006,SYH,8,False) for s in (-1,1)]; x = -0.45
        while x < 0.10:
            e = rn.uniform(0.018,0.042); h = rn.uniform(0.17,0.235); with_ = rn.choice(("5a2a22","2c4660","c0a050","3d5240","8a5a34","6a6660","23272e","7e3a48"))
            with ic((x+e/2,0.011+h/2,0.095),(0,0,0 if x < 0.02 else 0)):
                c = z.duz(with_,0.6,gur=0.12,kab=0.0004,ol=260.); kutu((e,h,0.15),(0,0,0),c,pah=0.003); kutu((e-0.005,h-0.006,0.148),(0,0.0015,-0.004),z.karton("d9cfb6"),pah=0); kutu((e*0.72,0.010,0.0008),(0,h*0.28,0.0755),ALT,pah=0); kutu((e*0.72,0.003,0.0008),(0,-h*0.32,0.0755),ALT,pah=0)
            x += e+0.0015
        with ic((0.26,0.011,0.10),(0,25,0)):   # yelkenli maketi
            kutu((0.10,0.012,0.05),(0,0.006,0),KOY,pah=0.003); levha([(-0.10,0.045),(0.115,0.052),(0.085,0.020),(-0.075,0.018)],0.040,(0,0,0),CEV,pah=0.010); silindir(0.0025,0.21,(0,0.148,0),MES,n=8); levha([(0.004,0.06),(0.095,0.068),(0.006,0.24)],0.0012,(0,0,0),z.bez("cbbd9c"),pah=0); levha([(-0.004,0.06),(-0.07,0.066),(-0.006,0.20)],0.0012,(0,0,0),z.bez("cbbd9c"),pah=0)
def afis_():
    """boş duvar: çerçeveli İstanbul afişi (üst üste kesilmiş kâğıt gibi), askılık, şemsiye, bez çanta"""
    grup("esya"); P = lambda h: z.duz(h,0.8,gur=0.06,kab=0.0003,ol=200.)
    with ic((-0.62,1.52,D/2),(0,180,0)):
        w, h = 0.62, 0.86
        for s,p in (((w+0.05,0.028,0.024),(0,h/2+0.011,0.012)),((w+0.05,0.028,0.024),(0,-h/2-0.011,0.012)),((0.028,h,0.024),(-w/2-0.011,0,0.012)),((0.028,h,0.024),(w/2+0.011,0,0.012))): kutu(s,p,KOY,pah=0.005,seg=3)
        kutu((w,h,0.004),(0,0,0.003),P("e3d6b8"),pah=0); kutu((0.52,0.70,0.0012),(0,0.045,0.0055),P("d98a4a"),pah=0); kutu((0.52,0.20,0.0012),(0,0.295,0.0062),P("c9663c"),pah=0); silindir(0.105,0.0012,(0.07,0.150,0.0068),P("f0d9a0"),(90,0,0),48,0)
        def kubbe(x,y,r,mat,zz): levha([(x-r,y)]+[(x-r*math.cos(math.pi*i/18),y+r*0.86*math.sin(math.pi*i/18)) for i in range(1,18)]+[(x+r,y)],0.0012,(0,0,zz),mat,pah=0)
        def minare(x,y,b,mat,zz): levha([(x-0.0065,y),(x+0.0065,y),(x+0.0060,y+b*0.62),(x+0.0100,y+b*0.635),(x+0.0100,y+b*0.655),(x+0.0050,y+b*0.665),(x+0.0045,y+b*0.83),(x,y+b),(x-0.0045,y+b*0.83),(x-0.0050,y+b*0.665),(x-0.0100,y+b*0.655),(x-0.0100,y+b*0.635),(x-0.0060,y+b*0.62)],0.0012,(0,0,zz),mat,pah=0)
        U = P("9a4a3a"); kutu((0.52,0.09,0.0012),(0,-0.045,0.0076),U,pah=0); [kubbe(x,-0.002,r,U,0.0076) for x,r in ((-0.17,0.055),(-0.09,0.03),(-0.24,0.028),(0.19,0.045),(0.25,0.02))]; [minare(x,-0.01,b,U,0.0076) for x,b in ((-0.105,0.19),(-0.232,0.19),(0.135,0.16),(0.243,0.16))]
        O_ = P("3a2c3c"); kutu((0.52,0.07,0.0012),(0,-0.115,0.0084),O_,pah=0); kutu((0.17,0.05,0.0012),(0.03,-0.062,0.0084),O_,pah=0); kubbe(0.03,-0.04,0.072,O_,0.0084); [kubbe(0.03+q*0.075,-0.045,0.036,O_,0.0084) for q in (-1,1)]; [minare(0.03+q,-0.09,0.26,O_,0.0084) for q in (-0.128,0.128)]; levha([(-0.215,-0.09),(-0.165,-0.09),(-0.165,0.035),(-0.158,0.035),(-0.158,0.045),(-0.166,0.045),(-0.190,0.105),(-0.214,0.045),(-0.222,0.045),(-0.222,0.035),(-0.215,0.035)],0.0012,(0,0,0.0090),O_,pah=0)
        kutu((0.52,0.165,0.0012),(0,-0.2225,0.0092),P("24485a"),pah=0); [levha([(-0.26,yy)]+[(-0.26+0.52*i/52,yy+0.005*math.sin(i*0.72+k_*1.7)+0.004) for i in range(53)]+[(0.26,yy)],0.0010,(0,0,0.0100+k_*0.0003),P(("2f5e70","24485a","1c3646")[k_%3]),pah=0) for k_,yy in enumerate((-0.165,-0.195,-0.228,-0.262))]
        VP = P("ece2cc"); levha([(-0.16,-0.205),(-0.03,-0.205),(-0.015,-0.180),(-0.172,-0.180)],0.0012,(0,0,0.0116),P("1c1c22"),pah=0); kutu((0.115,0.020,0.0012),(-0.095,-0.170,0.0116),VP,pah=0); kutu((0.07,0.013,0.0012),(-0.10,-0.154,0.0116),VP,pah=0); levha([(-0.095,-0.148),(-0.078,-0.148),(-0.080,-0.118),(-0.095,-0.118)],0.0012,(0,0,0.0118),P("c9963c"),pah=0); [boru([(0.10+q*0.05,-0.06+q*0.03,0.0105),(0.112+q*0.05,-0.052+q*0.03,0.0105),(0.12+q*0.05,-0.058+q*0.03,0.0105),(0.128+q*0.05,-0.052+q*0.03,0.0105),(0.14+q*0.05,-0.06+q*0.03,0.0105)],0.0014,VP,5) for q in (0,1,2)]
        yazi("İSTANBUL",(0,-0.365,0.0062),0.062,O_,0.0015)
    with ic((0.18,1.66,D/2),(0,180,0)):
        kutu((0.46,0.085,0.018),(0,0,0.010),MES,pah=0.006,seg=3)
        for q in (-0.16,0.0,0.16): boru([(q,0.012,0.018),(q,0.012,0.050),(q,0.030,0.070),(q,0.052,0.072)],0.006,ALT,10); kure(0.010,(q,0.056,0.072),ALT); boru([(q,-0.012,0.018),(q,-0.022,0.036),(q,-0.014,0.050)],0.005,ALT,8)
        SM = kumas("1e2a24")     # şemsiye
        boru([(-0.16,0.018,0.052),(-0.150,0.035,0.052),(-0.168,0.048,0.052),(-0.190,0.030,0.052),(-0.190,-0.06,0.052),(-0.190,-0.16,0.052)],0.0085,KOY,10); torna([(0.007,-0.16),(0.016,-0.17),(0.020,-0.20),(0.030,-0.36),(0.026,-0.62),(0.012,-0.74),(0.005,-0.76),(0.004,-0.83),(0,-0.83)],(-0.190,0,0.052),SM,n=16); [torna([(0.0305,-0.33),(0.0325,-0.335),(0.0325,-0.350),(0.0305,-0.355)],(-0.190,0,0.052),SYH,n=16)]
        CN = kumas("b9a884"); vs = []        # bez çanta
        for j in range(20):
            t = j/19; vs.append([(0.10+(i/24-0.5)*(0.28+0.05*t)+0.004*math.sin(j),-0.25-0.33*t+0.018*math.cos((i/24-0.5)*math.pi*2)*(1-t),0.045+0.030*math.sin(math.pi*i/24)*(0.4+0.6*t)+0.010*noise.noise(Vector((i*0.22,j*0.25,4.)))) for i in range(25)])
        kumas_ag(vs,CN,0.004,"canta"); [boru([(0.10-0.085,-0.27,0.066),(0.10-0.050,-0.10,0.066),(0.0+0.002,0.034,0.058+q),(0.0+0.02,0.034,0.058+q),(0.10+0.050,-0.10,0.066),(0.10+0.085,-0.27,0.066)],0.0055,CN,8) for q in (0.,)]
def yer_():
    grup("esya"); KL = kilim()
    with ic((-0.2,0,0.2)):
        bm = bmesh.new(); nx, nz = 60, 44; V = [[bm.verts.new((-0.65+1.30*i/nx, 0.007+0.004*max(0,noise.noise(Vector((i*0.16,j*0.2,2.))))+(0.012*math.exp(-((i-50)/3.)**2)*max(0,1-j/16)), -0.48+0.96*j/nz)) for i in range(nx+1)] for j in range(nz+1)]
        for a,b in zip(V,V[1:]):
            for i in range(nx): bm.faces.new((b[i],b[i+1],a[i+1],a[i]))
        ekle(bm,KL,eksen=0,ad="kilim"); rn = random.Random(3); SC = kumas("cbbd9c")
        for s in (-1,1): [boru([(s*0.648,0.006,-0.475+i*0.0136),(s*(0.675+rn.uniform(0,0.01)),0.005,-0.475+i*0.0136+rn.uniform(-0.004,0.004)),(s*(0.70+rn.uniform(0,0.015)),0.003,-0.475+i*0.0136+rn.uniform(-0.009,0.009))],0.0020,SC,4,False) for i in range(71)]
    # kitap yığını, pizza kutusu, spor ayakkabı kutusu, çamaşır sepeti
    for i,(h,a,s) in enumerate((("6a3a2a",0,(0.20,0.045,0.27)),("2a4a6a",14,(0.19,0.038,0.26)),("b48f38",31,(0.17,0.032,0.23)),("3e4a3a",22,(0.15,0.024,0.21)))): kitap((-0.02,(0.0225,0.064,0.099,0.127)[i],-1.42),s,h,(0,a,0))
    with ic((0.62,0,-0.98),(0,18,0)): kutu((0.33,0.035,0.33),(0,0.0185,0),z.karton("c9b48e"),pah=0.002); kutu((0.33,0.004,0.33),(0,0.041,-0.004),z.karton("b8483a"),(-2.4,0,0),pah=0.001)
    with ic((-1.72,0,1.42)):                    # hasır sepet, taşan gömlek
        SP = z.ahsap("a5814c",0.7); [simit(0.165+0.030*math.sin(i/22*1.4),0.0085,(0,0.012+i*0.0175,0),SP,n=40,m=6) for i in range(24)]; [boru([(math.cos(a)*(0.165+0.030*math.sin(t*1.4)),t*0.41,math.sin(a)*(0.165+0.030*math.sin(t*1.4))) for t in (0,0.25,0.5,0.75,1)],0.007,SP,6,True,3) for a in [TAU*i/20 for i in range(20)]]; torna([(0,0.01),(0.16,0.01),(0.19,0.40),(0,0.40)],(0,0,0),SYM,n=30)
        for k_,h in enumerate(("b9c0c8","5a6d8a","c8bfa8")): kumas_ag([[(math.cos(a+k_*2.)*r_*(0.95 if k_ else 1.05)+0.03*math.cos(k_*2.),0.40+0.085*(1-(r_/0.23)**2)+0.030*noise.noise(Vector((r_*18.*math.cos(a)+k_*5,r_*18.*math.sin(a),k_)))+k_*0.012-(max(0,r_-0.19)*1.3),math.sin(a+k_*2.)*r_*0.9+0.03*math.sin(k_*2.)) for a in [TAU*i/40 for i in range(41)]] for r_ in [0.23-0.0207*j-k_*0.012 for j in range(11 if k_ == 0 else 10)]],kumas(h),0.004,"camasir")
    with ic((-0.75,0,0.55),(0,20,0)): terlik_("7a2a2a")
def terlik_(h):
    eski = z.duz; sokak2.ekose_h = h; g = GRUP.get("esya"); _t = sokak2.grup; sokak2.grup = lambda ad: None; e_ = sokak2.ekose; sokak2.ekose = lambda *a: e_("6e2622","b98a78","2a1414")
    try: sokak2.terlik()
    finally: sokak2.grup = _t; sokak2.ekose = e_
def telefon():
    grup("telefon"); kutu((0.0745,0.0090,0.152),(0,0,0),z.metal("2a2c30",0.3),pah=0.0042,seg=4); kutu((0.0705,0.0008,0.148),(0,0.0044,0),z.duz("050506",0.08,gur=0.02),pah=0.0003); kutu((0.024,0.0016,0.026),(-0.018,-0.0050,-0.055),SYH,pah=0.0006); kutu((0.0012,0.003,0.022),(0.0374,0,-0.030),KROM,pah=0.0004)
def camlar():
    """yalnız cam yüzeyleri: oyunda yağmur damlalı saydam malzeme"""
    grup("camlar"); m = z.cam("ffffff")
    with ic((0.3,1.5,-D/2-0.10)):
        duzlem(0.36,0.83,(-0.2355,0,0.012),m)
        with ic((0.445,0,0.02),(0,-68,0)): duzlem(0.36,0.83,(-0.21,0,0),m)
def isikli():
    """ışıyan küçük parçalar (saat rakamları, uyku ışığı): dokusuz ayrı ağ, gövdenin 0,6 mm önünde"""
    grup("isikli"); SEG = {"a":((0,0.0165),0),"b":((0.0085,0.0085),1),"c":((0.0085,-0.0085),1),"d":((0,-0.0165),0),"e":((-0.0085,-0.0085),1),"f":((-0.0085,0.0085),1),"g":((0,0),0)}
    with ic((-0.45,0,-1.5)):
        with ic((-0.11,0.5,-0.10),(0,-63,0)):
            for x,c in ((-0.052,"abcdef"),(-0.020,"abgcd"),(0.020,"abcdef"),(0.052,"abcdef")): [kutu((0.0034,0.0140,0.0015) if SEG[q][1] else (0.0140,0.0034,0.0015),(x+SEG[q][0][0],0.044+SEG[q][0][1],0.0331),"KIRMIZI",pah=0.0) for q in c]
            [kutu((0.0038,0.0038,0.0015),(0,0.044+q,0.0331),"KIRMIZI",pah=0) for q in (-0.007,0.007)]
    with ic((1.68,0,0.35)):
        with ic((-0.06,0.750,-0.06),(0,-90,0)): kutu((0.0054,0.0018,0.0025),(-0.12,0.010,0.1168),"MAVI",pah=0)
def hepsi():
    for f in (kabuk_,pencere_,yatak_,komodin_,dolap_,masa_,duvar_,afis_,yer_): f()
