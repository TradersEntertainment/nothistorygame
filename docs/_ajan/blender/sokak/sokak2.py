# yol, kaldırım, garaj cephesi, lamba, ağaç, araba, kedi, terlik
from sokak import *
import sokak as S
CEL = z.metal('8f959c',0.34); PIR = z.metal('c69a48',0.24,0.5)
YOLY = -0.13
def ob_boole(o, kesici, islem='DIFFERENCE'):
    bpy.context.view_layer.objects.active = o; md = o.modifiers.new("b",'BOOLEAN'); md.operation = islem; md.object = kesici; md.solver = 'EXACT'
    dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); o.modifiers.clear(); o.data = me
def yol():
    """16 m'lik yol modülü (x -8..8): asfalt, bordürler, rögar, ızgara; kaldırımlar"""
    grup("yol"); rn = random.Random(5)
    bm = bmesh.new(); nx, nz = 32, 24; vs = [[None]*(nx+1) for _ in range(nz+1)]
    for j in range(nz+1):
        zz = 4.93+(14.97-4.93)*j/nz
        for i in range(nx+1): vs[j][i] = bm.verts.new((-8+16*i/nx, YOLY+0.05*math.sin(math.pi*j/nz)-0.05, zz))
    for j in range(nz):
        for i in range(nx): bm.faces.new((vs[j+1][i],vs[j+1][i+1],vs[j][i+1],vs[j][i]))
    ekle(bm,z.asfalt(),eksen=0)
    for x,zz in ((-6.2,9.4),(3.1,12.4)):
        with ic((x,YOLY+0.0,zz)): torna([(0,0.004),(0.29,0.004),(0.295,0.0),(0.305,0.0),(0.31,0.006),(0.36,0.006),(0.37,-0.01)],(0,0,0),DEM,n=36); [torna([(q,0.004),(q+0.008,0.009),(q+0.016,0.009),(q+0.024,0.004)],(0,0,0),DEM,n=30) for q in (0.05,0.12,0.19)]; [k1((0.02,0.008,0.27),(0,0.004,0),DEM,(0,a,0),pah=0) for a in range(0,180,30)]
    grup("kaldirim"); ks = z.karo_tas(); kb = z.karo_tas("8d8a82")
    for (z0,z1,bz) in ((3.2,4.75,4.85),(15.15,17.5,15.05)):
        nzz = round((z1-z0)/0.40); dz = (z1-z0)/nzz
        for i in range(40):
            for j in range(nzz):
                o_ = 0.0; kutu((0.392,0.06,dz-0.008),(-7.8+i*0.4,-0.030+rn.uniform(-0.004,0.003),z0+dz*(j+0.5)),ks,(rn.gauss(0,0.35),0,rn.gauss(0,0.35)),0.006,1,eksen=0)
        for i in range(16):
            kutu((0.985,0.26,0.19),(-7.5+i,-0.125+rn.uniform(-0.004,0.004),bz),kb,(rn.gauss(0,.3),rn.gauss(0,.3),rn.gauss(0,.25)),0.016,2,eksen=0)
    k1((16,0.05,16.0),(0,-0.32,10.0),z.duz("0a0a0a",0.9),pah=0)
    with ic((5.4,YOLY-0.05,5.10)): k1((0.62,0.03,0.30),(0,0.015,0),DEM); [k1((0.02,0.02,0.26),(-0.27+i*0.045,0.035,0),DEM,pah=0) for i in range(13)]
def garaj_cephe():
    """garajın bulunduğu apartmanın sokağa bakan yüzü (z=0 → oyunda 3,2)"""
    grup("cephe"); rn = random.Random(9); w = 8.4; H0 = 3.3; HK = 2.9; kat = 3; h = H0+kat*HK+0.7; gv = z.siva("7e8a86"); bt = z.siva("b9b09a"); ts = z.tas("8a8275")
    d0 = [(-2.25,2.25,0.,2.5),(-3.85,-2.75,0.,2.45),(2.95,3.7,1.15,2.35)]; cephe(w,0,H0-0.05,d0,ts,kal=0.2); k1((w+0.05,0.30,0.05),(-9,0,0),ts)   # gövde
    # kapı söveleri: çelik köşebent, tampon şeridi, su basman
    for s in (-1,1):
        k1((0.09,2.5,0.03),(s*2.295,1.25,0.015),DEM); k1((0.012,2.5,0.10),(s*2.244,1.25,-0.05),DEM); kutu((0.13,0.95,0.09),(s*2.42,0.475,0.045),z.serit(),pah=0.012); 
    k1((4.68,0.11,0.035),(0,2.555,0.017),DEM); k1((4.5,0.02,0.20),(0,0.006,-0.10),z.izgara(),pah=0)
    # tabela + kuğu boyunlu lamba
    k1((3.3,0.52,0.05),(0,2.98,0.06),z.boyali("1f4a4e",0.38,1.3),pah=0.01); k1((3.36,0.03,0.07),(0,3.25,0.06),DEM); yazi("TAMİRHANE",(0,2.965,0.095),0.36,z.duz("ead9a8",0.45),0.012)
    for x in (-1.1,1.1):
        with ic((x,3.42,0.0)): torna([(0.05,0),(0.05,0.012),(0.02,0.02),(0,0.02)],(0,0,0),DEM,(90,0,0),16); boru([(0,0,0.01),(0,0.16,0.10),(0,0.22,0.30),(0,0.14,0.44)],0.012,DEM,8); o = torna([(0.02,0.05),(0.035,0.03),(0.10,-0.02),(0.135,-0.075),(0.13,-0.075),(0.095,-0.02),(0.03,0.02)],(0,0.12,0.46),YES,(18,0,0),24); kure(0.032,(0,0.075,0.475),z.isik_cam("ffcf8a",7.,0.,"amp"),n=12)
    # apartman kapısı (solda), zil, no, posta
    with ic((-3.3,0,-0.13)):
        duzlem(1.1,2.45,(0,1.225,-0.03),MERD); kd = z.boyali("2c3a33",0.4,1.); [k1((0.07,2.45,0.06),(s*0.515,1.225,0),kd) for s in (-1,1)]; [k1((0.96,0.07,0.06),(0,y,0),kd) for y in (0.04,0.75,2.0,2.41)]; k1((0.96,0.70,0.03),(0,0.41,-0.005),kd); [boru([(-0.36+i*0.18,0.78,0.01),(-0.36+i*0.18+0.05*(-1)**i,1.35,0.012),(-0.36+i*0.18,1.97,0.01)],0.009,DEM,5) for i in range(5)]; [simit(0.06,0.007,(-0.27+i*0.18,1.36,0.015),DEM,(90,0,0),14,5) for i in range(4)]; k1((0.03,0.22,0.05),(0.42,1.05,0.05),z.metal("c69a48",0.25),pah=0.01)
    k1((1.35,0.10,0.42),(-3.3,0.05,0.16),MERM,pah=0.01); k1((0.15,0.24,0.03),(-2.58,1.45,0.012),ALU); [silindir(0.011,0.012,(-2.60+0.04*(i%2),1.38+0.045*(i//2),0.03),KRM,(90,0,0),8,0) for i in range(8)]; k1((0.20,0.15,0.012),(-2.58,1.80,0.008),z.boyali("1d3f86",0.3,.6)); yazi("17",(-2.58,1.80,0.018),0.10,z.duz("f0ece0",0.4),0.004,font="ui_bold.ttf")
    # sağ küçük pencere, demir parmaklık; gaz kutusu, borular
    pencere(3.325,1.75,0.75,1.2,None,AHC,1); [k1((0.018,1.2,0.018),(3.05+i*0.11,1.75,0.02),DEM,pah=0) for i in range(6)]; k1((0.7,0.022,0.02),(3.325,1.75,0.022),DEM,pah=0)
    with ic((2.78,0.95,0)): k1((0.42,0.52,0.20),(0.07,-0.1,0.10),z.boyali("c9c2ae",0.45,1.2),pah=0.012); k1((0.30,0.02,0.01),(0.07,-0.02,0.205),KARA); boru([(0.0,0.16,0.10),(0.0,0.9,0.07),(0.0,2.0,0.06)],0.016,z.boyali("c79a22",0.4,1.),8)
    inis(4.05,0,h-0.3,SAC); kablo((-4.1,H0-0.08,0.06),(4.1,H0-0.05,0.06),0.06); kablo((-4.1,H0-0.14,0.07),(2.9,H0-0.16,0.07),0.09,0.006)
    # kedi evi: karton, mama kabı
    with ic((3.35,0,0.32),(0,-8,0)):
        kr = z.karton("a87f4c"); k1((0.5,0.36,0.02),(0,0.18,-0.19),kr); [k1((0.02,0.36,0.38),(s*0.24,0.18,0),kr) for s in (-1,1)]; k1((0.54,0.02,0.46),(0,0.37,0.02),kr,(4,0,0)); k1((0.5,0.13,0.02),(0,0.065,0.19),kr); k1((0.44,0.05,0.34),(0,0.03,0),z.bez("6a3a4a"),pah=0.02); torna([(0,0),(0.07,0),(0.085,0.045),(0.078,0.045),(0.062,0.012),(0,0.012)],(0.42,0,0.12),z.duz("3f7fa8",0.3),n=20)
    k1((w+0.02,0.17,0.30),(0,H0-0.02,0.12),bt,pah=0.02)
    dl = []; xs = (-2.9,0.0,2.9)
    for k in range(kat):
        for x in xs: y = H0+k*HK; dl.append((x-0.7,x+0.7,y+0.95,y+2.35) if x else (x-1.0,x+1.0,y+0.12,y+2.35))
    cephe(w,H0,h,dl,gv); isikli = {(0,2):SICAK,(1,0):TV,(2,1):SICAK2}
    for k in range(kat):
        y = H0+k*HK
        for i,x in enumerate(xs):
            cm = isikli.get((k,i))
            if x: pencere(x,y+1.65,1.4,1.4,cm,AHC if k%2 else PVC,2); [k1((0.12,1.6,0.05),(x+s*0.77,y+1.65,0.02),bt,pah=0.01) for s in (-1,1)]; k1((1.8,0.14,0.10),(x,y+2.46,0.04),bt,pah=0.02)
            else: pencere(x,y+1.235,2.0,2.23,cm,PVC,2,denizlik=False,ust=True); balkon(x,y+0.12,2.7,1.0,DEM,tip=1)
        k1((w+0.05,0.12,0.07),(0,y+HK-0.02,0.03),bt,pah=0.01)
    klima(1.72,H0+0.62,-0.5); [saksi(-1.05+j*0.4,H0+0.155,0.80,0.95) for j in range(3)]; saksi(-3.2,H0+0.97,0.10,0.7); saksi(-2.8,H0+0.97,0.10,0.75); canak(1.05,H0+HK+1.15,1.0,30)
    # çamaşır ipi yerine toplanmış kurutmalık ve bisiklet yok; saçak
    sacak(w,h-0.05,bt,0.45); govde(w,h,8,z.siva("8d877a")); cati_ustu(w,h-0.35,6,rn)
def lamba():
    grup("lamba")
    with ic((0,0,0)):
        torna([(0,0),(0.19,0),(0.19,0.05),(0.165,0.08),(0.15,0.35),(0.165,0.42),(0.165,0.46),(0.12,0.50),(0.10,0.62),(0.115,0.66),(0.10,0.70),(0.075,0.85),(0.055,2.6),(0.07,2.63),(0.07,2.68),(0.052,2.72),(0.043,5.0),(0.06,5.03),(0.06,5.08),(0.035,5.14),(0,5.2)],(0,0,0),z.boyali("20302b",0.38,1.1),n=24)
        for a in range(8): k1((0.03,0.24,0.012),(math.cos(TAU*a/8)*0.158,0.21,math.sin(TAU*a/8)*0.158),z.boyali("20302b",0.38,1.1),(0,-a*45+90,0))
        kl = z.boyali("20302b",0.38,1.1); boru([(0,4.75,0),(0,5.15,-0.12),(0,5.42,-0.5),(0,5.40,-0.95),(0,5.28,-1.10)],0.026,kl,10); boru([(0,4.9,0),(0,5.0,-0.25),(0,5.18,-0.30),(0,5.22,-0.16),(0,5.12,-0.12)],0.012,kl,7)
        with ic((0,5.18,-1.10)): torna([(0.03,0.12),(0.05,0.10),(0.06,0.06),(0.16,0.02),(0.25,-0.03),(0.255,-0.05),(0.24,-0.05),(0.15,0.0),(0.03,0.03)],(0,0,0),kl,n=28); torna([(0.10,-0.01),(0.13,-0.05),(0.12,-0.12),(0.07,-0.17),(0,-0.185)],(0,0,0),z.isik_cam("ffb25a",9.,0.,"lam"),n=20)
        k1((0.10,0.22,0.09),(0,1.15,0.075),GRI); 
def agac(ad="agac",tohum=4):
    grup(ad); rn = random.Random(tohum); kb = z.kabuk(); yp = z.yaprak("37501f")
    boru([(0,-0.1,0),(0.02,0.4,0),(0.05,1.2,0.03),(-0.02,2.2,0.0),(0.05,3.0,0.05)],0.13,kb,12); torna([(0.26,-0.05),(0.19,0.06),(0.15,0.2),(0.12,0.45)],(0,0,0),kb,n=14)
    uc = []
    for i in range(7):
        a = TAU*i/7+rn.uniform(-.3,.3); y0 = 2.3+rn.uniform(0,.9); L = rn.uniform(1.2,2.1); e = rn.uniform(0.5,1.1); p = [(0.02,y0,0.02)]
        for k in range(1,4): t = k/3; p.append((math.cos(a)*L*t+rn.uniform(-.1,.1),y0+L*e*t+0.25*t*t,math.sin(a)*L*t+rn.uniform(-.1,.1)))
        boru(p,0.045,kb,7); uc += [p[2],p[3]]
        for _ in range(2): b = p[2]; q = (b[0]+rn.uniform(-.7,.7),b[1]+rn.uniform(.3,.9),b[2]+rn.uniform(-.7,.7)); boru([b,q],0.018,kb,5,False); uc.append(q)
    uc.append((0,4.9,0)); uc.append((0.1,4.2,0.1))
    for q in uc: yapraklar(150,q,(0.85,0.62,0.85),0.085,yp,rn)
    k1((1.1,0.10,0.10),(0,0.02,0.55),z.karo_tas("8d8a82")); k1((1.1,0.10,0.10),(0,0.02,-0.55),z.karo_tas("8d8a82")); [k1((0.10,0.10,1.0),(s*0.5,0.02,0),z.karo_tas("8d8a82")) for s in (-1,1)]; k1((0.95,0.03,1.0),(0,0.01,0),z.duz("241c14",0.95,ol=30.,kab=0.01),pah=0)
def _kesit(P, n):   # köşe yuvarlatmalı kapalı kesit: Catmull-Rom yerine süperelips benzeri doğrusal alt bölme
    return P
def araba(ad="araba",renk="7a2420",brandali=True,plaka="34 MN 1453"):
    """80'ler sedanı (Şahin benzeri): uzunluk z boyunca, ön +z, tekerlek altı y=0"""
    grup(ad); by = z.araba_boya(renk); cm = z.duz("0a0d10",0.05,gur=0.05,kir=0.2,kab=0.); ck = KRM; sy = z.duz("0c0c0d",0.5)
    # gövde: z boyunca kesitler (yarı en, etek, bel, kaput/bagaj üstü)
    ist = [(-2.12,0.70,0.36,0.60,0.80),(-2.06,0.79,0.30,0.66,0.88),(-1.9,0.815,0.27,0.70,0.925),(-1.2,0.83,0.24,0.74,0.945),(-0.4,0.835,0.23,0.75,0.95),(0.5,0.835,0.23,0.75,0.945),(1.1,0.825,0.24,0.74,0.925),(1.75,0.81,0.26,0.71,0.875),(2.0,0.79,0.30,0.67,0.835),(2.08,0.72,0.36,0.62,0.79)]
    bm = bmesh.new(); hal = []
    for zz,e,et,bl,us in ist:
        p = [(e*0.80,et),(e*0.955,et+0.05),(e*0.99,et+0.20),(e,bl-0.10),(e*0.992,bl),(e*0.965,bl+(us-bl)*0.55),(e*0.90,us-0.012),(e*0.70,us+0.012),(e*0.35,us+0.022),(0,us+0.025)]
        tam = [(x,y) for x,y in p]+[(-x,y) for x,y in p[-2::-1]]; hal.append([bm.verts.new((x,y,zz)) for x,y in tam])
    n = len(hal[0])
    for a,b in zip(hal,hal[1:]):
        for i in range(n): bm.faces.new((a[i],b[i],b[(i+1)%n],a[(i+1)%n]))
    bm.faces.new(hal[0]); bm.faces.new(hal[-1][::-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); gv = ekle(bm,by,eksen=2,ad="gv")
    md = gv.modifiers.new("s",'SUBSURF'); md.levels = md.render_levels = 1; dg = bpy.context.evaluated_depsgraph_get(); gv.data = bpy.data.meshes.new_from_object(gv.evaluated_get(dg)); gv.modifiers.clear()
    def kes(o_): ob_boole(gv,o_); GRUP[ad].remove(o_); bpy.data.objects.remove(o_)
    for zz in (-1.24,1.24):
        for s in (-1,1): kes(silindir(0.355,0.5,(s*0.80,0.30,zz),sy,(0,0,90),36,0))
    kes(k1((1.30,0.16,0.10),(0,0.655,2.09),sy,pah=0))
    cz = [((0.012,0.62,0.010),(s*0.832,0.62,q)) for s in (-1,1) for q in (0.78,-0.22,-1.0)]
    for s_,p_ in cz: kes(k1((0.05,0.70,0.010),(p_[0],0.60,p_[2]),sy,pah=0))
    kes(k1((1.36,0.05,0.010),(0,0.935,0.80),sy,pah=0)); [kes(k1((0.010,0.05,1.18),(s*0.68,0.90,1.40),sy,pah=0)) for s in (-1,1)]
    keskin(gv,28)
    # cam kafes
    kf = [(-1.42,0.60,0.93),(-1.02,0.565,1.335),(-0.80,0.555,1.375),(-0.15,0.555,1.395),(0.18,0.56,1.375),(0.90,0.63,0.93)]
    def kafes(mat,ek,alt,ust_yarim,ad_):
        bm = bmesh.new(); L = []
        for zz,e,y in kf:
            yb = 0.90; e0 = 0.735; L.append([bm.verts.new(q) for q in ((e0+ek,yb,zz if y > 1. else zz),(e+ek+(0.02 if y > 1. else 0.09),max(yb+0.01,y-0.05),zz),(e*0.86,y+ek*0.4,zz),(0,y+0.02+ek*0.4,zz),(-e*0.86,y+ek*0.4,zz),(-e-ek-(0.02 if y > 1. else 0.09),max(yb+0.01,y-0.05),zz),(-e0-ek,yb,zz))])
        for a,b in zip(L,L[1:]):
            for i in range(6): bm.faces.new((a[i],b[i],b[i+1],a[i+1]))
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return ekle(bm,mat,eksen=2,ad=ad_)
    g = kafes(cm,0.,0,0,"cam"); keskin(g,25)
    # tavan sacı ve direkler
    bm = bmesh.new(); TL = []
    for zz,e,y in kf[1:5]: TL.append([bm.verts.new(q) for q in ((e+0.045,y-0.055,zz),(e*1.0,y-0.005,zz),(e*0.80,y+0.018,zz),(0,y+0.036,zz),(-e*0.80,y+0.018,zz),(-e*1.0,y-0.005,zz),(-e-0.045,y-0.055,zz))])
    for a,b in zip(TL,TL[1:]):
        for i in range(6): bm.faces.new((a[i],b[i],b[i+1],a[i+1]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); tv = ekle(bm,by,eksen=2); md = tv.modifiers.new("s",'SUBSURF'); md.levels = md.render_levels = 1; md2 = tv.modifiers.new("k",'SOLIDIFY'); md2.thickness = 0.02
    for s in (-1,1):
        boru([(s*0.60,1.325,0.19),(s*0.70,0.93,0.86)],0.030,by,8,False); boru([(s*0.60,1.325,-1.0),(s*0.71,0.93,-1.40)],0.042,by,8,False); boru([(s*0.605,1.335,-0.36),(s*0.745,0.93,-0.30)],0.030,sy,8,False); boru([(s*0.612,1.335,0.17),(s*0.615,1.345,-0.4),(s*0.612,1.33,-1.0)],0.012,ck,6)
        boru([(s*0.752,0.925,0.86),(s*0.762,0.935,-0.3),(s*0.752,0.93,-1.38)],0.010,ck,6); boru([(s*0.838,0.50,0.85),(s*0.843,0.50,-0.3),(s*0.838,0.50,-0.92)],0.014,sy,6)
        [k1((0.02,0.028,0.13),(s*0.845,0.80,q),ck,pah=0.006) for q in (0.02,-0.88)]
        with ic((s*0.80,0.98,0.66)): k1((0.17,0.10,0.07),(s*0.07,0.02,0),sy,(0,s*10,0),pah=0.02); k1((0.14,0.08,0.004),(s*0.075,0.02,-0.037),z.duz("3c4850",0.05),(0,s*10,0))
    # ön yüz: ızgara, çift yuvarlak far, sinyal, tampon, plaka
    k1((1.28,0.15,0.02),(0,0.655,2.045),sy,pah=0); [k1((0.80,0.008,0.02),(0,0.60+i*0.022,2.062),ck,pah=0) for i in range(6)]; k1((0.10,0.05,0.02),(0,0.665,2.075),z.boyali("8a1f1c",0.3,0.2))
    fr = z.isik_cam("fff0d0",3.0,0.,"far") if not brandali else z.duz("b8b4a4",0.08)
    for s in (-1,1):
        for q in (0.47,0.60): torna([(0.066,0),(0.066,0.02),(0.058,0.026)],(s*q,0.655,2.05),ck,(90,0,0),22); torna([(0.058,0.018),(0.04,0.026),(0,0.032)],(s*q,0.655,2.05),fr,(90,0,0),22)
        k1((0.16,0.06,0.03),(s*0.62,0.50,2.09),z.duz("c86a18",0.15),pah=0.01); k1((0.24,0.16,0.03),(s*0.58,0.70,-2.115),z.isik_cam("ff1a10",1.6,0.,"stop") if not brandali else z.duz("6a1210",0.12),pah=0.012)
    for zz,s in ((2.14,1),(-2.17,-1)):
        kutu((1.62,0.10,0.09),(0,0.42,zz),ck,pah=0.022,seg=2); [kutu((0.09,0.10,0.24),(q*0.80,0.42,zz-s*0.10),ck,(0,q*s*12,0),0.02) for q in (-1,1)]; kutu((1.5,0.03,0.02),(0,0.42,zz+s*0.05),sy,pah=0.004); k1((0.52,0.115,0.012),(0,0.52 if s > 0 else 0.60,zz+s*(0.02 if s > 0 else 0.0)),z.duz("e6e4da",0.35)); yazi(plaka,(0,0.52 if s > 0 else 0.60,zz+s*(0.029 if s > 0 else 0.009)),0.082,sy,0.003,(0,0 if s > 0 else 180,0),"ui_bold.ttf")
    # tekerlekler
    for zz in (-1.24,1.24):
        for s in (-1,1):
            with ic((s*0.735,0.30,zz),(0,0,-90*s)): torna([(0.19,-0.085),(0.265,-0.085),(0.295,-0.065),(0.30,0),(0.295,0.065),(0.265,0.085),(0.19,0.08)],(0,0,0),KAUCUK,n=34); torna([(0.19,0.07),(0.175,0.05),(0.15,0.03),(0.10,0.045),(0.07,0.075),(0.055,0.08),(0,0.082)],(0,0,0),ALU,n=26); [torna([(0,0),(0.018,0),(0.014,0.012)],(math.cos(a*TAU/8)*0.125,0.037,math.sin(a*TAU/8)*0.125),sy,n=8) for a in range(8)]; silindir(0.17,0.02,(0,-0.02,0),sy,n=18,pah=0)
    k1((1.45,0.10,3.9),(0,0.24,0),sy,pah=0); 
    for s in (-1,1): boru([(s*0.18,0.945,0.93),(s*0.18+0.30,0.975,0.80)],0.007,sy,5,False)
    if brandali: _branda(ad)
def _branda(ad):
    """arka yarıyı örten branda: Blender kumaş benzetimi"""
    sc = bpy.context.scene; car = [o for o in GRUP[ad]]
    # çarpışma için sade kapalı kabuk (sac ve cam kabukları iç içe olduğundan kumaş aralarına giriyordu)
    pr = [(-2.22,0.62,0.72),(-2.16,0.90,0.70),(-1.50,0.965,0.74),(-1.40,1.00,0.70),(-1.02,1.365,0.60),(-0.80,1.415,0.59),(-0.15,1.435,0.59),(0.20,1.415,0.60),(0.90,0.97,0.68),(1.2,0.95,0.7)]
    bm = bmesh.new(); hal = [[bm.verts.new((x,y,zz)) for x,y in ((-0.60,0.12),(-0.87,0.25),(-0.875,0.80),(-0.84,0.93 if ty > 0.94 else ty-0.04),(-ex,ty-0.05),(-ex*0.85,ty),(0,ty+0.015),(ex*0.85,ty),(ex,ty-0.05),(0.84,0.93 if ty > 0.94 else ty-0.04),(0.875,0.80),(0.87,0.25),(0.60,0.12))] for zz,ty,ex in pr]
    for a_,b_ in zip(hal,hal[1:]):
        for i in range(13): bm.faces.new((a_[i],b_[i],b_[(i+1)%13],a_[(i+1)%13]))
    bm.faces.new(hal[0]); bm.faces.new(hal[-1][::-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); cr = ekle(bm,z.duz("888888"),eksen=2,ad="kabuk"); GRUP[ad].remove(cr)
    cr.modifiers.new("c",'COLLISION'); cr.collision.thickness_outer = 0.015; cr.collision.cloth_friction = 20.
    nx, nz = 74, 78; bm = bmesh.new(); W_, L_ = 2.75, 2.95; vs = [[bm.verts.new((-W_/2+W_*i/nx, 1.50+0.012*math.sin(i*.5)*math.sin(j*.4), -2.62+L_*j/nz+0.10*math.sin(i*0.35+1.))) for i in range(nx+1)] for j in range(nz+1)]
    for j in range(nz):
        for i in range(nx): bm.faces.new((vs[j+1][i],vs[j+1][i+1],vs[j][i+1],vs[j][i]))
    b = ekle(bm,z.bez("39465a"),eksen=0,ad="branda"); k = b.modifiers.new("k",'CLOTH'); st = k.settings; st.quality = 8; st.mass = 0.35; st.tension_stiffness = 25; st.compression_stiffness = 25; st.shear_stiffness = 8; st.bending_stiffness = 1.6; st.air_damping = 2.; k.collision_settings.distance_min = 0.012; k.collision_settings.use_self_collision = False; k.collision_settings.collision_quality = 6; k.point_cache.frame_start = 1; k.point_cache.frame_end = 70
    zemin = bpy.data.meshes.new("z"); bz = bmesh.new(); bmesh.ops.create_grid(bz,x_segments=1,y_segments=1,size=6); bz.to_mesh(zemin); zo = bpy.data.objects.new("z",zemin); sc.collection.objects.link(zo); zo.modifiers.new("c",'COLLISION'); zo.location = (car[0].matrix_world.translation.x,car[0].matrix_world.translation.y,EBEVEYN[-1].translation.y)
    sc.frame_start = 1; sc.frame_end = 70
    for f in range(1,71): sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(b.evaluated_get(dg)); b.modifiers.clear(); b.data = me; md = b.modifiers.new("s",'SOLIDIFY'); md.thickness = 0.006
    for f in me.polygons: f.use_smooth = True
    bpy.data.objects.remove(cr); bpy.data.objects.remove(zo); sc.frame_set(1)
def duvar_on_acik():
    """garajın ön duvarı, kapı açıklığıyla (iç yüz; Garage koordinatları)"""
    grup("duvar_on_acik"); du = z.duvar(); W, D, H = 8.0, 6.0, 3.2
    with ic((0,0,D/2),(0,180,0)):
        cephe(W,0,H,[(-2.25,2.25,0.,2.5)],du,kal=0.2)
        for s in (-1,1):   # raylar
            kutu((0.075,2.66,0.012),(s*2.285,1.33,0.006),DEM,pah=0.002); kutu((0.012,2.66,0.09),(s*2.325,1.33,0.045),DEM,pah=0.002); kutu((0.05,2.66,0.008),(s*2.30,1.33,0.088),DEM,pah=0.002)
            [vida((s*2.285,0.25+i*0.45,0.013),CEL,0.012,(90,0,0)) for i in range(6)]; kutu((0.14,0.42,0.34),(s*2.39,2.72,0.17),GRI,pah=0.01)
        torna([(0,-2.30),(0.155,-2.30),(0.155,2.30),(0,2.30)],(0,2.72,0.175),z.boyali("7b8791",0.45,1.1),(0,0,90),36); [torna([(0.157,q-0.004),(0.161,q),(0.157,q+0.004)],(0,2.72,0.175),DEM,(0,0,90),36) for q in (-1.5,-0.75,0,0.75,1.5)]
        kutu((4.44,0.09,0.06),(0,1.655,0.045),DEM,pah=0.01); kutu((4.40,0.03,0.035),(0,1.598,0.045),KAUCUK,pah=0.006); [boru([(q-0.09,1.665,0.075),(q-0.09,1.665,0.115),(q+0.09,1.665,0.115),(q+0.09,1.665,0.075)],0.009,KRM,8,False) for q in (-1.1,1.1)]
        # zincirli makara (sağda)
        with ic((-2.62,2.72,0.17),(0,0,90)): torna([(0.03,-0.02),(0.13,-0.02),(0.15,-0.012),(0.135,0),(0.15,0.012),(0.13,0.02),(0.03,0.02)],(0,0,0),DEM,n=30,kapali=True); silindir(0.025,0.22,(0,-0.06,0),CEL)
        for sg in (-1,1):
            for i in range(44):
                y = 2.70-i*0.040
                if sg > 0 or i < 42: simit(0.013,0.0036,(-2.62,y,0.17+sg*0.140),CEL,(90 if i%2 else 0,0 if i%2 else 0,90 if not i%2 else 0),10,5)
        kutu((0.11,0.16,0.045),(-2.95,1.25,0.022),z.boyali("d39a1c",0.4),pah=0.01); [torna([(0.017,0),(0.017,0.014),(0.012,0.02),(0,0.02)],(-2.95,q,0.045),mt,(90,0,0),16) for q,mt in ((1.285,z.duz("1f7a3c",0.3)),(1.215,z.duz("b01e1a",0.3)))]; boru([(-2.95,1.33,0.02),(-2.95,2.2,0.02),(-2.88,2.72,0.05),(-2.7,2.86,0.1)],0.010,KAUCUK,7)
        kutu((1.6,0.11,0.03),(3.17,0.055,0.015),z.duz("3a3f45",0.6),pah=0.006); kutu((1.6,0.11,0.03),(-3.17,0.055,0.015),z.duz("3a3f45",0.6),pah=0.006)
    # boy aynası çerçevesi: oymalı ceviz (cam kodda: x 3,87, y 1,15, z 1,9, 0,66x1,70)
    with ic((3.985,1.15,1.9),(0,-90,0)):
        ch = z.ahsap("5a3520",0.45); kutu((0.80,1.86,0.03),(0,0,0.02),ch,pah=0.004)
        for s in (-1,1): kutu((0.075,1.86,0.05),(s*0.366,0,0.10),ch,pah=0.016,seg=3); kutu((0.018,1.70,0.02),(s*0.325,0,0.122),PIR,pah=0.004); kutu((0.80,0.085,0.05),(0,s*0.892,0.10),ch,pah=0.016,seg=3); kutu((0.66,0.018,0.02),(0,s*0.845,0.122),PIR,pah=0.004); kutu((0.03,1.86,0.09),(s*0.385,0,0.055),ch,pah=0.004)
        levha([(-0.30,0),(0.30,0),(0.24,0.06),(0.12,0.09),(0.05,0.16),(0,0.18),(-0.05,0.16),(-0.12,0.09),(-0.24,0.06)],0.04,(0,0.93,0.10),ch,pah=0.008)
def cop():
    """yeşil belediye konteyneri + torbalar"""
    grup("cop"); ys = z.boyali("2c5a3a",0.45,1.2)
    with ic((0,0.12,0)):
        kutu((1.25,0.95,0.80),(0,0.52,0),ys,pah=0.03,cekik=(1.08,1.12)); [k1((0.05,0.85,0.03),(-0.48+i*0.24,0.50,0.425),ys,(7,0,0)) for i in range(5)]; kutu((1.42,0.07,0.98),(0,1.02,0),ys,pah=0.02)
        for s in (-1,1): kutu((0.68,0.06,0.94),(s*0.35,1.085,0.0 if s < 0 else 0.02),ys,(-4 if s < 0 else -16,0,0),pah=0.02); silindir(0.022,0.16,(s*0.78,0.86,0),DEM,(0,0,90),10); [silindir(0.075,0.045,(s*0.48,-0.045,q),KAUCUK,(0,0,90),16) for q in (-0.28,0.28)]; [k1((0.05,0.10,0.09),(s*0.48,0.03,q),DEM) for q in (-0.28,0.28)]
    tr = z.duz("101114",0.18,kab=0.002,ol=25.); rn = random.Random(3)
    for (x,zz,r_) in ((0.98,0.12,0.27),(1.30,-0.14,0.22),(-0.95,0.2,0.24)):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=4,radius=r_)
        for v in bm.verts: n_ = noise.noise(v.co*9+Vector((x*9,0,0)))*0.10+abs(noise.noise(v.co*18))*0.07; v.co = v.co*(1+n_*(1.2 if v.co.y > -0.1 else 0.4)); v.co.y = max(v.co.y*0.85,-r_*0.62)+ (0.5*r_*math.exp(-(v.co.x**2+v.co.z**2)/(0.25*r_)**2) if v.co.y > 0 else 0)
        ekle(bm,tr,(x,r_*0.62,zz))
def kablolar():
    """iki yaka arasında gerili teller + lamba asmaları (dünya konumlu)"""
    grup("kablolar"); rn = random.Random(8)
    for x0,x1,y0,y1,s in ((-7.5,-9.5,7.4,8.2,0.55),(2.6,5.2,9.6,8.4,0.7),(13.0,11.0,7.0,7.8,0.6),(4.4,1.5,6.6,9.2,0.6),(-14.,-13.,9.,7.,0.6)):
        kablo((x0,y0,3.35),(x1,y1,17.4),s,0.011,16); kablo((x0+0.1,y0-0.1,3.35),(x1+0.2,y1-0.15,17.4),s*1.2,0.007,16)
    rk = random.Random(23); KX = [-15.]      # cephe kablosu: düzensiz aralıklı kroşeler, her açıklıkta başka sarkma
    while KX[-1] < 14.: KX.append(min(15.,KX[-1]+rk.uniform(1.5,3.1)))
    KY = [3.62+rk.uniform(-0.05,0.06) for _ in KX]
    for i in range(len(KX)-1): L_ = KX[i+1]-KX[i]; kablo((KX[i],KY[i],3.30),(KX[i+1],KY[i+1],3.30),0.028*L_+rk.uniform(0.0,0.05),0.012,8); kablo((KX[i],KY[i]-0.03,3.285),(KX[i+1],KY[i+1]-0.03,3.285),0.045*L_+rk.uniform(0.0,0.07),0.007,8)
    [k1((0.030,0.10,0.10),(x,y-0.01,3.25),DEM,pah=0.004) for x,y in zip(KX,KY)]
def ekose(h="2f4f86",h2="b9c4d4",h3="8a2a2a"):
    def f(m):
        d = m.ayir(m.loc); pp = lambda e,per,k: m.ara(m.mat('PINGPONG',e,per),per*k,per*k+0.0006); a1 = pp(d[0],0.011,0.55); a2 = pp(d[1],0.011,0.55); a = m.kar(m.mat('MULTIPLY',m.mat('ADD',a1,a2),0.5), z.hx(h), z.hx(h2)); a = m.kar(m.mat('MAXIMUM',pp(d[0],0.022,0.93),pp(d[1],0.022,0.93)), a, z.hx(h3)); lf = m.gur(m.loc,420.,3,0.7); a = m.kar(m.ara(lf,0.4,0.7,0.,0.35), a, z.hx("16181c")); return m.son(a,0.95,0.,lf,0.0012,bevel=0.)
    return z._bir("ekose"+h,f)
def terlik():
    """ekose ev terliği: burun -z değil +z; taban altı y=0, boy 0,28"""
    grup("terlik"); n = 40; bm = bmesh.new()
    def dis(t,pay=0.):   # taban çevresi: ayak izi
        a = TAU*t; x = math.sin(a); q = math.cos(a); en = 0.050+0.006*q-0.006*math.sin(q*3.0) if q > 0 else 0.041+0.004*abs(q); return ((en+pay)*(abs(x)**0.86)*(1 if x > 0 else -1)+0.004*q, (0.138+pay)*(abs(q)**0.92)*(1 if q > 0 else -1))
    def taban(y0,y1,pay,mat):
        bm = bmesh.new(); A = [bm.verts.new((dis(i/n,pay)[0],y0,dis(i/n,pay)[1])) for i in range(n)]; B = [bm.verts.new((dis(i/n,pay)[0],y1,dis(i/n,pay)[1])) for i in range(n)]; bm.faces.new(A); bm.faces.new(B[::-1]); [bm.faces.new((A[i],B[i],B[(i+1)%n],A[(i+1)%n])) for i in range(n)]; bmesh.ops.recalc_face_normals(bm,faces=bm.faces); S.kit._pah(bm,0.002,2); return ekle(bm,mat,eksen=2)
    taban(0.,0.014,0.002,z.duz("2a1d14",0.8)); taban(0.014,0.024,-0.001,z.duz("b89a72",0.9)); taban(0.024,0.028,-0.004,z.bez("cbb894"))
    bm = bmesh.new(); L = []; ns, nk = 14, 20    # yüz: burundan ortaya kemer
    for j in range(ns+1):
        t = j/ns; zz = 0.1385-0.1345*t; e = 0.0
        for q in range(200):
            x_,z_ = dis(q/400);
            if abs(z_-zz) < 0.0016: e = max(e,abs(x_))
        yk = 0.004+0.070*(math.sin(min(1.,t*1.15)*math.pi/2)**0.62); L.append([bm.verts.new((math.cos(math.pi*i/nk)*(max(e,0.026)+0.002)+0.004*(1-t), 0.018+(yk)*(math.sin(math.pi*i/nk)**0.75), zz-0.012*math.sin(math.pi*i/nk)*t)) for i in range(nk+1)])
    for a_,b_ in zip(L,L[1:]):
        for i in range(nk): bm.faces.new((a_[i],b_[i],b_[i+1],a_[i+1]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); o = ekle(bm,ekose(),eksen=2); md = o.modifiers.new("k",'SOLIDIFY'); md.thickness = 0.005; md.offset = 1.
    kv = [((math.cos(math.pi*i/nk)*0.054), 0.018+0.074*(math.sin(math.pi*i/nk)**0.75), 0.003-0.012*math.sin(math.pi*i/nk)) for i in range(nk+1)]; boru(kv,0.0065,z.duz("e6dcc6",0.95,ol=500.,kab=0.004),9)
def kepenk_kapali():
    """tamirhanenin kepengi inik (yatak odasından görünen hâli): altından ışık sızar"""
    grup("kepenk"); S.kepenk(0,4.50,2.50,"7b8791"); kutu((4.44,0.09,0.06),(0,0.045,-0.045),DEM,pah=0.01,seg=1); kutu((4.3,0.014,0.02),(0,0.007,-0.02),z.isikli("ffe2b0",5.),pah=0)
BINA.update({"kepenk":kepenk_kapali,"terlik":terlik,"cop":cop,"kablolar":kablolar,"araba2":lambda: araba("araba2","d8d4c8",False,"34 TR 1977"),"duvar_on_acik":duvar_on_acik,"yol":yol,"cephe":garaj_cephe,"lamba":lamba,"agac":agac,"araba":araba})
