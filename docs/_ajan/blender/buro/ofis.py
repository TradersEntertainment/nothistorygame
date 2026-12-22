# ofis.py — Zaman Bürosu, Denetçi Nihat'ın odası (Bureau yerel koordinatları: x -3..3, z 0..6, kapı z 0, pencere doğuda).
import sys; sys.path[1:1] = ["/root/is/blender/yatak","/root/is/blender/sokak","/root/is/blender/garaj"]
import oda as Y, sokak as S
from sokak import *
from kit import *
from oda import boya, kumas, kumas_ag, kitap
W, D, H = 6.0, 6.0, 3.0; B_ = "/root/is/blender/buro/"
CEV = z.ahsap("4a2a18",0.34,0.55,0.25); CEVK = z.ahsap("331c10",0.36,0.5,0.25); MESE = z.ahsap("7a5030",0.34,0.6,0.25); PIR = z.metal("b48a3c",0.24,0.5,0.7); PIRE = z.metal("8a6a30",0.42,0.5,0.9)
YES = z.boyali("5f6f5e",0.40,0.75,0.6); YESK = z.boyali("4c5b4c",0.42,0.8,0.6); CELK = z.metal("8d9298",0.3); BAKE = z.duz("111112",0.18,gur=0.04,kir=0.4); KREM = boya("d8c69c",0.8); PETROL = z.duz("2f5a53",0.34,gur=0.08,kir=0.9,kab=0.0003); HARD = None
def resim(ad, dosya, olc, puruz=0.8, kab=0., tuy=0.):
    """görüntü dokusu: loc.xy/olc + 0.5 (eksen=0 ile, rastgele ofset kapalı nesnede)"""
    def f(m):
        i = m.n("ShaderNodeTexImage"); i.image = bpy.data.images.load(B_+dosya, check_existing=True); i.extension = 'EXTEND'; v = m.attr("resuv").outputs["Vector"]; m.bag(v, i.inputs[0]); a = i.outputs[0]
        if tuy:
            t = m.gur(m.dunya, 420., 3, 0.7); g = m.gur(m.dunya, 3., 4); a = m.kar(m.ara(t, 0.35, 0.75, 0., tuy), a, (0.012,0.008,0.006)); a = m.kar(m.ara(g, 0.45, 0.8, 0., 0.18), a, z.hx("8a7a62")); return m.son(a, puruz, 0., t, kab, bevel=0.)
        return m.son(a, puruz, 0., m.gur(m.dunya, 60., 3), 0.0002, bevel=0.)
    return z._bir("resim"+ad, f)
def resuv(o, f):
    """köşe başına görüntü koordinatı (f: Godot yerel köşe -> u,v)"""
    me = o.data; a = me.attributes.new("resuv",'FLOAT_VECTOR','POINT'); a.data.foreach_set("vector",[c for v in me.vertices for c in (*f(v.co),0.)]); return o
def deri(h, puruz=0.42):
    def f(m):
        c = z.hx(h); v = m.vor(m.loc, 260.,'DISTANCE_TO_EDGE'); g = m.gur(m.loc, 5., 5, 0.6); a = m.kar(m.ara(g,0.3,0.72), tuple(x*0.62 for x in c), tuple(min(1,x*1.25) for x in c)); a = m.kar(m.mat('MULTIPLY',m.kenar(0.012),0.5), a, tuple(min(1,x*2.4+0.02) for x in c)); a = m.kar(m.mat('MULTIPLY',m.kir(0.05),0.7), a, tuple(x*0.2 for x in c)); return m.son(a, m.karf(g,puruz-0.08,puruz+0.18), 0., m.ara(v,0.,0.12), 0.0006, bevel=0.004)
    return z._bir("deri"+h, f)
def kadife(h):
    def f(m):
        c = z.hx(h); g = m.gur(m.loc, 4., 5, 0.6); t = m.gur(m.loc, 180., 3, 0.7); a = m.kar(m.ara(g,0.3,0.72), tuple(x*0.62 for x in c), tuple(min(1,x*1.3) for x in c)); a = m.kar(m.ara(t,0.4,0.75,0.,0.12), a, tuple(min(1,x*2.+0.01) for x in c)); return m.son(a, 0.95, 0., t, 0.0004, bevel=0.)
    return z._bir("kadife"+h, f)
def pervaz(yol, u, p, r, mat):
    """profil (y,z) boyunca uzatılmış çıta; x ekseninde uzanır"""
    with ic(p,r): return levha(yol,u,(0,0,0),mat,(0,-90,0),pah=0.0)
KORN = [(0,0),(0.115,0),(0.115,-0.016),(0.098,-0.022),(0.092,-0.040),(0.070,-0.060),(0.046,-0.086),(0.026,-0.112),(0.026,-0.128),(0.014,-0.134),(0.014,-0.150),(0,-0.150)]
SUP = [(0,0),(0.026,0),(0.026,0.120),(0.020,0.134),(0.012,0.142),(0.010,0.156),(0,0.156)]
UST = [(0,0),(0.012,0.004),(0.022,0.018),(0.040,0.026),(0.044,0.038),(0.044,0.052),(0.036,0.060),(0,0.062)]
def lambri(p, r, u):
    """x boyunca u uzunluk, yüz +z'ye: süpürgelik, oturtma aynalar, kuşak, pirinç şerit"""
    with ic(p,r):
        kutu((u,1.0,0.012),(0,0.5,0.004),PETROL,pah=0,eksen=0); pervaz(SUP,u,(0,0,0.008),(0,0,0),CEVK); kutu((u,0.075,0.020),(0,0.957,0.016),PETROL,pah=0.002,eksen=0); kutu((u,0.075,0.020),(0,0.196,0.016),PETROL,pah=0.002,eksen=0)
        pervaz(UST,u,(0,0.995,0.0),(0,0,0),CEV); kutu((u,0.010,0.004),(0,0.984,0.027),PIR,pah=0.001,eksen=0)
        n = max(1,round(u/0.62)); g = u/n
        for i in range(n+1): kutu((0.075 if 0 < i < n else 0.045,0.70,0.020),(max(-u/2+0.0225,min(u/2-0.0225,-u/2+i*g)),0.577,0.016),PETROL,pah=0.002)
        for i in range(n):
            w = g-0.075-(0.0 if 0 < i < n-1 else 0.0); xx = -u/2+(i+0.5)*g
            for a,b in (((w,0.016,0.012),(0,0.336)),((w,0.016,0.012),(0,-0.336)),((0.016,0.688,0.012),(-w/2+0.008,0)),((0.016,0.688,0.012),(w/2-0.008,0))): kutu(a,(xx+b[0],0.577+b[1],0.015),PETROL,pah=0.005,seg=3)
            kutu((w-0.09,0.58,0.022),(xx,0.577,0.010),PETROL,pah=0.010,seg=2)
def _var(o):
    try: return len(o.data.polygons) > 0
    except ReferenceError: return False
def kabuk_():
    grup("oda"); rn = random.Random(7); PK = z.ahsap("8a5a34",0.30,0.6,0.2)
    # balıksırtı parke
    b, e = 0.462, 0.077; s2 = math.sqrt(0.5); bm = bmesh.new()
    def icte(x,zz): return -W/2-0.35 < x < W/2+0.35 and -0.35 < zz < D+0.35
    for i in range(-60,61):
        for j in range(-14,15):
            for yn in (0,1):
                # 45° döndürülmüş klasik balıksırtı ızgarası
                u = i*e+j*b*2+(0 if yn == 0 else 0); 
                cx, cz = ((i*e+j*2*b)+b/2, i*e+e/2) if yn == 0 else ((i*e+j*2*b)+b+e/2, i*e+e-b/2)
                X = (cx*s2-cz*s2); Z = (cx*s2+cz*s2)+D/2
                if icte(X,Z): kutu((b-0.0012,0.02,e-0.0012),(X,-0.01,Z),PK,(0,(-45 if yn == 0 else 45),0),pah=0.0,seg=1)
    # eşiğin ortasında düz kesim: koridorun zeminine taşan testere dişi olmasın
    bpy.context.view_layer.update()
    for o in GRUP["oda"]:
        ys = [(o.matrix_world @ v.co).y for v in o.data.vertices]
        if max(ys) > 0.10:
            q = bmesh.new(); q.from_mesh(o.data); M = o.matrix_world.inverted(); n_ = (M.to_3x3() @ Vector((0,1,0))).normalized()
            bmesh.ops.bisect_plane(q, geom=q.verts[:]+q.edges[:]+q.faces[:], plane_co=M @ Vector((0,0.10,0)), plane_no=n_, clear_outer=True); q.to_mesh(o.data); q.free()
    [bpy.data.objects.remove(o) for o in [o for o in GRUP["oda"] if len(o.data.polygons) == 0]]; GRUP["oda"][:] = [o for o in GRUP["oda"] if _var(o)]
    bm.free(); kutu((W+1.0,0.02,D+1.0),(0,-0.032,D/2),z.duz("0a0908",0.9),pah=0)
    # duvarlar (krem badana), pencere ve kapı boşlukları
    with ic((0,0,D),(0,180,0)): cephe(W,0,H,[],KREM)
    with ic((-W/2,0,D/2),(0,90,0)): cephe(D,0,H,[],KREM)
    with ic((0,0,0)): cephe(W,0,H,[(-0.7,0.7,0.,2.3)],KREM,kal=0.2)
    with ic((W/2,0,D/2),(0,-90,0)): cephe(D,0,H,[(-1.3,1.3,0.95,2.55)],KREM,kal=0.42)
    # lambri
    lambri((0,0,D),(0,180,0),W); lambri((-W/2,0,D/2),(0,90,0),D); [lambri((s*1.89,0,0),(0,0,0),2.22) for s in (-1,1)]; [lambri((W/2,0,q),(0,-90,0),1.7) for q in (0.85,5.15)]
    [pervaz(KORN,u,p,r,z.duz("d9cfb4",0.6,gur=0.05,kir=0.6)) for p,r,u in (((0,H-0.0,D),(0,180,0),W),((0,H,0),(0,0,0),W),((-W/2,H,D/2),(0,90,0),D),((W/2,H,D/2),(0,-90,0),D))]
    [pervaz([(0,0),(0.010,0.0),(0.020,0.012),(0.020,0.024),(0.010,0.036),(0,0.036)],u,p,r,CEV) for p,r,u in (((0,2.42,D),(0,180,0),W),((-W/2,2.42,D/2),(0,90,0),D),((0,2.42,0),(0,0,0),W),((W/2,2.72,D/2),(0,-90,0),D))]
    # kasetli tavan
    duzlem(W,D,(0,H,D/2),boya("cfc3a2",0.5),(90,0,0)); 
    def kiris(u,p,r):
        with ic(p,r):
            kutu((u,0.12,0.17),(0,-0.06,0),CEV,pah=0.004,seg=2,eksen=0); [pervaz([(0,0),(0.030,0),(0.030,-0.010),(0.014,-0.030),(0,-0.036)],u,(0,-0.004,s*0.085),(0,0 if s > 0 else 180,0),CEV) for s in (-1,1)]; kutu((u,0.014,0.10),(0,-0.124,0),CEVK,pah=0.004,eksen=0)
    [kiris(W-0.10,(0,H,q),(0,0,0)) for q in (1.5,4.5)]; [kiris(D-0.10,(q,H,D/2),(0,90,0)) for q in (-1.5,1.5)]; [kutu((0.24,0.150,0.24),(a,H-0.075,q),CEVK,pah=0.010,seg=3) for a in (-1.5,1.5) for q in (1.5,4.5)]
    # tavan göbeği + sarkıt (yeşil emaye)
    torna([(0,H),(0.26,H),(0.265,H-0.012),(0.22,H-0.022),(0.20,H-0.040),(0.12,H-0.046),(0.09,H-0.062),(0.035,H-0.070),(0,H-0.072)],(0,0,3.0),z.duz("d9cfb4",0.6,gur=0.05),n=48)
    boru([(0,H-0.06,3.0),(0,H-0.21,3.0)],0.007,PIR,10,False); torna([(0,2.835),(0.020,2.835),(0.034,2.820),(0.038,2.795),(0.030,2.785),(0,2.785)],(0,0,3.0),PIR,n=30)
    ab = z.boyali("1f4a3c",0.22,0.4,0.3); torna([(0.036,2.800),(0.060,2.794),(0.150,2.765),(0.250,2.700),(0.300,2.640),(0.308,2.622),(0.302,2.620),(0.292,2.636),(0.244,2.692),(0.146,2.757),(0.058,2.786),(0.036,2.790)],(0,0,3.0),ab,n=64,kapali=True); torna([(0.060,2.780),(0.146,2.754),(0.243,2.689),(0.290,2.634)],(0,0,3.0),z.duz("f0e8d4",0.3,gur=0.02),n=64); kure(0.046,(0,2.665,3.0),z.isikli("ffd9a0",14.0,"fff0d0"),s=(1,1.25,1)); torna([(0,2.785),(0.018,2.785),(0.018,2.715),(0,2.715)],(0,0,3.0),PIR,n=20)
    # kapı kasası: iki yüzde profilli pervaz, ceviz sövesi
    PV = [(0,0),(0.030,0),(0.032,0.012),(0.024,0.022),(0.026,0.060),(0.018,0.075),(0.020,0.100),(0.010,0.112),(0,0.112)]
    for s in (-1,1): kutu((0.030,2.30,0.24),(s*0.700,1.15,-0.10),CEV,pah=0.003); kutu((0.028,2.30,0.05),(s*0.684,1.15,-0.13),CEVK,pah=0.003)
    kutu((1.43,0.030,0.24),(0,2.300,-0.10),CEV,pah=0.003)
    for zz,ry in ((0.006,0),(-0.206,180)):
        with ic((0,0,zz),(0,ry,0)):
            for s in (-1,1): kutu((0.115,2.30,0.026),(s*0.760,1.15,0.010),CEV,pah=0.006,seg=3); kutu((0.018,2.30,0.012),(s*0.795,1.15,0.026),CEV,pah=0.005,seg=2); kutu((0.018,2.30,0.012),(s*0.725,1.15,0.026),CEV,pah=0.005,seg=2); kutu((0.130,0.20,0.036),(s*0.760,0.10,0.012),CEV,pah=0.006)
            kutu((1.66,0.125,0.028),(0,2.365,0.012),CEV,pah=0.006,seg=3); kutu((1.74,0.032,0.052),(0,2.442,0.020),CEV,pah=0.010,seg=3); kutu((1.62,0.018,0.012),(0,2.315,0.028),CEV,pah=0.005)
    kutu((1.40,0.012,0.24),(0,0.004,-0.10),PIRE,pah=0.003)
    # kapı kanadı içeri açık, batı duvarına dayalı değil: duvara yaslanmış (z 0,02): kanat yoktur (koridordan hep açık geçilir)
    # elektrik: pirinç şalter, priz
    with ic((0.98,1.28,0.0)): kutu((0.085,0.125,0.008),(0,0,0.004),PIR,pah=0.003,seg=3); [boru([(q,0,0.006),(q,0.012,0.024)],0.005,PIR,10,False) for q in (-0.018,0.018)]; [vida((0,q,0.008),PIRE,0.004,(90,0,0)) for q in (-0.05,0.05)]
    # halı
    o = kutu((3.4,0.014,2.4),(0,0.007,2.8),resim("hali","hali.png",None,0.96,0.0024,0.30),pah=0.004,seg=2,eksen=0); resuv(o,lambda c: (c[0]/3.4+0.5,-c[2]/2.4+0.5)); rs = random.Random(3); PS = kumas("cfc0a0")
    bm = bmesh.new()
    for s in (-1,1):
        for i in range(210):
            zz = 2.8-1.19+2.38*i/209; x0 = s*1.70; dx = s*rs.uniform(0.045,0.07); dz = rs.uniform(-.012,.012); q = [(x0,0.009,zz-0.0032),(x0,0.009,zz+0.0032),(x0+dx,0.002,zz+dz+0.0026),(x0+dx,0.002,zz+dz-0.0026)]; bm.faces.new([bm.verts.new(v) for v in (q if s < 0 else q[::-1])])
    ekle(bm,PS,duz=True,eksen=0,ad="sacak")
def pencere_():
    grup("oda")
    # söve (0,40 derin), kasa, haçlı kayıtlar, denizlik
    for s in (-1,1): kutu((0.42,1.60,0.040),(3.205,1.75,3.0+s*1.288),CEV,pah=0.004); kutu((0.034,1.72,0.125),(2.988,1.76,3.0+s*1.355),CEV,pah=0.008,seg=3); kutu((0.016,1.72,0.020),(2.968,1.76,3.0+s*1.395),CEV,pah=0.006)
    kutu((0.42,0.040,2.60),(3.205,2.532,3.0),CEV,pah=0.004); kutu((0.034,0.130,2.84),(2.988,2.610,3.0),CEV,pah=0.008,seg=3); kutu((0.062,0.034,2.96),(2.975,2.690,3.0),CEV,pah=0.010,seg=3); kutu((0.46,0.040,2.86),(3.17,0.965,3.0),MESE,pah=0.010,seg=3); kutu((0.030,0.070,2.76),(2.975,0.910,3.0),MESE,pah=0.006)
    for s in (-1,1): kutu((0.050,1.50,0.060),(3.33,1.75,3.0+s*1.235),CEV,pah=0.006)
    kutu((0.050,0.060,2.50),(3.33,2.480,3.0),CEV,pah=0.006); kutu((0.050,0.070,2.50),(3.33,1.022,3.0),CEV,pah=0.006); kutu((0.062,1.45,0.075),(3.325,1.75,3.0),CEV,pah=0.008,seg=3); kutu((0.046,0.040,2.44),(3.33,2.05,3.0),CEV,pah=0.006); [kutu((0.030,1.45,0.022),(3.335,1.75,3.0+q),CEV,pah=0.005) for q in (-0.62,0.62)]
    with ic((3.285,1.62,3.0),(0,-90,0)): kutu((0.030,0.11,0.010),(0.055,0,0.0),PIR,pah=0.003); boru([(0.055,0,0.004),(0.055,0,0.030),(0.055,-0.075,0.034)],0.006,PIR,10)
    grup("mob")
    # pencere oturağı: aynalı sandık + düğmeli hardal minder + iki yastık
    with ic((2.7,0,3.0),(0,-90,0)):
        kutu((2.20,0.36,0.47),(0,0.225,-0.01),MESE,pah=0.004); kutu((2.18,0.05,0.44),(0,0.025,-0.03),CEVK,pah=0.003); kutu((2.24,0.032,0.52),(0,0.414,0),MESE,pah=0.010,seg=3)
        for i in range(4):
            xx = -0.81+i*0.54
            for a,b in (((0.46,0.018,0.014),(0,0.125)),((0.46,0.018,0.014),(0,-0.125)),((0.018,0.25,0.014),(-0.225,0)),((0.018,0.25,0.014),(0.225,0))): kutu(a,(xx+b[0],0.225+b[1],0.226),MESE,pah=0.006,seg=3)
            kutu((0.37,0.18,0.016),(xx,0.225,0.222),MESE,pah=0.008)
        minder((2.12,0.10,0.48),(0,0.478,0.0),kadife("b5801e"),(8,2)); 
        for x_,h_,r_ in ((-0.86,"6d2430",(68,14,4)),(0.84,"2f5a53",(66,-18,-3))): yastik(0.42,0.16,0.42,(x_,0.70,-0.10),kadife(h_),r_)
    # perdeler, korniş
    boru([(2.86,2.86,1.02),(2.86,2.86,4.98)],0.016,PIR,16,False)
    for q in (1.00,5.00): torna([(0,-0.03),(0.016,-0.03),(0.026,-0.018),(0.018,-0.004),(0.034,0.020),(0.030,0.042),(0.012,0.058),(0,0.062)],(2.86,2.86,q),PIR,(90 if q > 3 else -90,0,0),n=24)
    for q in (1.14,3.0,4.86): kutu((0.14,0.020,0.024),(2.93,2.88,q),PIR,pah=0.005); simit(0.021,0.005,(2.86,2.86,q),PIR,(90,0,0),n=24,m=8)
    PD = kadife("6e1c22")
    for s in (-1,1):
        zc = 3.0+s*1.53; nx, ny, kv = 120, 44, 7; vs = []
        for j in range(ny+1):
            t = j/ny; y = 2.835-t*2.80; bag = math.exp(-((y-1.18)/0.34)**2); gen = 0.66*(1-0.50*bag)-0.05*t; kay = s*0.10*bag; sat = []
            for i in range(nx+1):
                u = i/nx; f = 0.052*(1-0.35*bag)*math.sin(TAU*kv*u+0.7*math.sin(t*3.1+s))+0.010*math.sin(TAU*kv*2.3*u+t*5.)
                sat.append((2.865-0.010*bag+f*(0.55+0.45*min(1,t*4)), y+0.012*math.sin(u*9.+s)*(1 if j == ny else 0), zc+kay+(u-0.5)*gen+0.012*math.sin(TAU*kv*u*2)*0.6))
            vs.append(sat)
        kumas_ag(vs if s > 0 else vs, PD, 0.004, "perde")
        for i in range(kv+1): simit(0.024,0.0032,(2.86,2.852,zc-0.31+0.62*i/kv),PIR,(90,0,0),n=20,m=7)
        zb = zc+s*0.10
        # perde bağı: örgü kordon + püskül + duvar kancası
        kord = kumas("b08a3a"); boru([(2.83,1.20,zb+math.cos(q)*0.185) if False else (2.865+math.sin(q)*0.075,1.19-0.05*math.cos(q)*s,zb+math.cos(q)*0.19) for q in [TAU*i/14 for i in range(14)]],0.012,kord,10,True,6,True); boru([(2.80,1.17,zb),(2.795,1.10,zb),(2.795,1.05,zb)],0.007,kord,8); torna([(0,0.06),(0.016,0.055),(0.022,0.035),(0.014,0.018),(0.024,0.0),(0.030,-0.11),(0,-0.115)],(2.795,1.0,zb),kord,n=18)
        with ic((2.985,1.25,zc+s*0.42),(0,-90,0)): torna([(0,0),(0.030,0),(0.030,0.006),(0.012,0.012),(0.010,0.05),(0.020,0.062),(0.020,0.070),(0,0.072)],(0,0,0),PIR,(90,0,0),n=22)
    # jaluzi başlığı ve ipi (çıtalar ayrı grup)
    kutu((0.062,0.070,2.42),(3.02,2.470,3.0),CEVK,pah=0.008,seg=3); boru([(3.0,2.44,4.12),(2.998,1.9,4.12),(3.0,1.37,4.12)],0.0035,kumas("d8c89c"),6); torna([(0,0.045),(0.006,0.04),(0.012,0.022),(0.017,-0.012),(0.012,-0.022),(0,-0.024)],(3.0,1.335,4.12),MESE,n=18)
    grup("cita"); 
    for q in (-1,1): pass
    kutu((0.012,0.075,2.38),(0,0,0),z.ahsap("c9a56a",0.4,0.75,0.15),(0,0,14),pah=0.003,seg=2); [kutu((0.016,0.090,0.022),(0,0,q),kumas("b99c62"),(0,0,14),pah=0.001) for q in (-0.86,0,0.86)]
def minder(s, p, mat, dug):
    """düğmeli (kapitone) minder"""
    nx, nz = 96, 26; bm = bmesh.new(); hal = []; dx, dz = s[0]/dug[0], s[2]/dug[1]
    dg = [(-s[0]/2+(i+0.5)*dx, -s[2]/2+(j+0.5)*dz) for i in range(dug[0]) for j in range(dug[1])]
    def ust(x,zz):
        ke = min((s[0]/2-abs(x))/0.05,(s[2]/2-abs(zz))/0.05,1.); y = s[1]/2*math.sqrt(max(0.,1-(1-max(0.,ke))**2))
        for a,b in dg: q = math.hypot(x-a,zz-b); y -= 0.030*math.exp(-(q/0.030)**2)+0.010*math.exp(-(q/0.10)**2)
        return y+0.0035*noise.noise(Vector((x*9.,zz*9.,1.)))
    for k in (1,-1): hal.append([[bm.verts.new((-s[0]/2+s[0]*i/nx, (ust(-s[0]/2+s[0]*i/nx,-s[2]/2+s[2]*j/nz) if k > 0 else -s[1]/2*min(1,min(i,nx-i,j*1.,nz-j)*0.7)), -s[2]/2+s[2]*j/nz)) for i in range(nx+1)] for j in range(nz+1)])
    for k,g in enumerate(hal):
        for j in range(nz):
            for i in range(nx): q = (g[j][i],g[j+1][i],g[j+1][i+1],g[j][i+1]); bm.faces.new(q if k == 0 else q[::-1])
    bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=0.0006); ekle(bm,mat,p,eksen=0,ad="minder")
    with ic(p): [kure(0.011,(a,ust(a,b)+0.003,b),mat,s=(1,0.5,1),n=14) for a,b in dg]; boru([(-s[0]/2+0.012,0.0,-s[2]/2+0.012),(s[0]/2-0.012,0,-s[2]/2+0.012),(s[0]/2-0.012,0,s[2]/2-0.012),(-s[0]/2+0.012,0,s[2]/2-0.012)],0.006,mat,8,False,8,True)
def yastik(sx,sy,sz,p,mat,r):
    bm = bmesh.new(); bmesh.ops.create_cube(bm,size=2); bmesh.ops.subdivide_edges(bm,edges=bm.edges[:],cuts=18,use_grid_fill=True)
    for v in bm.verts:
        c = v.co; L = (abs(c.x)**3.4+abs(c.y)**3.4+abs(c.z)**3.4)**(1/3.4); q = c/L; k = (abs(q.x)*abs(q.z))**2; nn = noise.noise(Vector((q.x*3+p[0],q.y*2,q.z*3))); v.co = Vector((q.x*sx/2*(1-0.10*(1-abs(q.z)**2)*abs(q.x)),q.y*sy/2*(1-0.75*k)*(1-0.55*max(abs(q.x),abs(q.z))**4),q.z*sz/2*(1-0.10*(1-abs(q.x)**2)*abs(q.z))))+q*0.012*nn
    ekle(bm,mat,p,r,eksen=0,ad="yastik")
def cekmece_(w,h,p,mat,kulp=True,r=(0,0,0)):
    with ic(p,r):
        kutu((w,h,0.020),(0,0,0),mat,pah=0.004,seg=2)
        for a,b in (((w-0.05,0.010,0.008),(0,h/2-0.026)),((w-0.05,0.010,0.008),(0,-h/2+0.026)),((0.010,h-0.05,0.008),(-w/2+0.026,0)),((0.010,h-0.05,0.008),(w/2-0.026,0))): kutu(a,(b[0],b[1],0.012),mat,pah=0.004)
        if kulp: [torna([(0,0),(0.012,0),(0.012,0.003),(0.006,0.008),(0,0.010)],(s*0.048,0,0.010),PIR,(90,0,0),n=16) for s in (-1,1)]; boru([(-0.048,0,0.016),(-0.050,-0.022,0.026),(-0.030,-0.034,0.030),(0.030,-0.034,0.030),(0.050,-0.022,0.026),(0.048,0,0.016)],0.0042,PIR,10)
def masa_():
    grup("mob"); mz = 4.3
    # yönetici masası: tabla, deri sumen, iki kaide, ön perde
    kutu((2.20,0.034,1.00),(0,0.803,mz),CEV,pah=0.012,seg=4); kutu((2.14,0.022,0.94),(0,0.776,mz),CEVK,pah=0.006,seg=2)
    kutu((1.30,0.0016,0.62),(0,0.8206,mz+0.02),deri("1f3d30",0.45),pah=0.0004,seg=1); 
    for a,b in (((1.27,0.0006,0.004),(0,0.295)),((1.27,0.0006,0.004),(0,-0.295)),((0.004,0.0006,0.594),(-0.633,0)),((0.004,0.0006,0.594),(0.633,0))): kutu(a,(b[0],0.8216,mz+0.02+b[1]),PIR,pah=0)
    for s in (-1,1):
        with ic((s*0.80,0,mz)):
            kutu((0.52,0.66,0.86),(0,0.430,0),CEV,pah=0.004); kutu((0.56,0.10,0.90),(0,0.050,0),CEVK,pah=0.010,seg=3); [cekmece_(0.45,hh,(0,yy,0.436),CEV) for yy,hh in ((0.655,0.17),(0.475,0.17),(0.245,0.27))]
            for ry,zz,w_ in ((180,-0.432,0.40),):
                with ic((0,0.43,zz),(0,ry,0)): kutu((0.40,0.54,0.012),(0,0,0.004),CEV,pah=0.006); [kutu(a,(b[0],b[1],0.014),CEV,pah=0.006,seg=3) for a,b in (((0.42,0.020,0.016),(0,0.27)),((0.42,0.020,0.016),(0,-0.27)),((0.020,0.56,0.016),(-0.20,0)),((0.020,0.56,0.016),(0.20,0)))]; kutu((0.27,0.40,0.012),(0,0,0.012),CEV,pah=0.008)
            with ic((s*0.262,0.43,0),(0,s*90,0)):
                for q in (-0.205,0.205): kutu((0.34,0.52,0.010),(q,0,0.004),CEV,pah=0.006); [kutu(a,(q+b[0],b[1],0.012),CEV,pah=0.006,seg=3) for a,b in (((0.36,0.018,0.014),(0,0.26)),((0.36,0.018,0.014),(0,-0.26)),((0.018,0.54,0.014),(-0.17,0)),((0.018,0.54,0.014),(0.17,0)))]
    kutu((1.10,0.50,0.022),(0,0.50,mz-0.36),CEV,pah=0.004); [kutu((0.30,0.38,0.010),(q,0.50,mz-0.373),CEV,pah=0.006) for q in (-0.36,0,0.36)]; [kutu(a,(q+b[0],0.50+b[1],mz-0.376),CEV,pah=0.005,seg=2) for q in (-0.36,0,0.36) for a,b in (((0.33,0.016,0.012),(0,0.195)),((0.33,0.016,0.012),(0,-0.195)),((0.016,0.40,0.012),(-0.157,0)),((0.016,0.40,0.012),(0.157,0)))]
    cekmece_(0.96,0.085,(0,0.718,mz+0.470),CEV)
    # döner ahşap koltuk
    with ic((0,0,5.18)):
        for i in range(4):
            a = math.tau*i/4+0.785; boru([(0,0.17,0),(math.cos(a)*0.12,0.155,math.sin(a)*0.12),(math.cos(a)*0.27,0.075,math.sin(a)*0.27)],0.024,CEV,12); torna([(0,0),(0.010,0),(0.022,0.012),(0.022,0.034),(0.010,0.046),(0,0.046)],(math.cos(a)*0.275,0.003,math.sin(a)*0.275),PIRE,n=18)
        silindir(0.034,0.09,(0,0.185,0),CEVK,n=24); silindir(0.018,0.20,(0,0.31,0),CELK,n=20); kutu((0.24,0.028,0.24),(0,0.415,0),YESK,pah=0.006)
        o = kutu((0.50,0.045,0.48),(0,0.452,0),CEV,pah=0.018,seg=4); minder((0.46,0.075,0.44),(0,0.492,0),deri("5a2a1c"),(3,3))
        for s in (-1,1): boru([(s*0.225,0.46,-0.18),(s*0.262,0.60,-0.17),(s*0.262,0.715,-0.10)],0.017,CEV,12); boru([(s*0.262,0.722,-0.17),(s*0.272,0.730,-0.02),(s*0.262,0.735,0.16),(s*0.235,0.76,0.225)],0.024,CEV,12); boru([(s*0.215,0.46,0.20),(s*0.225,0.75,0.235),(s*0.215,1.02,0.285)],0.019,CEV,12); boru([(s*0.225,0.47,0.02),(s*0.262,0.71,0.03)],0.012,CEV,10,False)
        boru([(-0.225,1.02,0.283),(-0.12,1.055,0.315),(0,1.065,0.322),(0.12,1.055,0.315),(0.225,1.02,0.283)],0.034,CEV,14); [boru([(q,0.47,0.215),(q*1.02,0.75,0.262),(q*0.98,1.04,0.305)],0.0095,CEV,10) for q in (-0.15,-0.09,-0.03,0.03,0.09,0.15)]
def dolaplar_():
    # çelik dosya dolapları (sol ortadaki çekmece ayrı grup)
    for x in (-2.5,2.5):
        grup("mob")
        with ic((x,0,5.55),(0,180,0)):
            [kutu((0.012,1.36,0.60),(s*0.294,0.71,0),YES,pah=0.003) for s in (-1,1)]; kutu((0.60,0.016,0.62),(0,1.392,0.0),YES,pah=0.005,seg=3); kutu((0.60,1.36,0.010),(0,0.71,-0.294),YES,pah=0.002); kutu((0.56,0.05,0.54),(0,0.028,-0.01),YESK,pah=0.003); kutu((0.58,0.05,0.58),(0,0.062,0),YES,pah=0.003)
            for yy in (0.142,0.560,0.980): kutu((0.576,0.014,0.02),(0,yy,0.29),YES,pah=0.002)
            for i in range(3):
                yy = 0.35+i*0.42
                if x < 0 and i == 1: kutu((0.57,0.40,0.012),(0,yy,-0.20),z.duz("0c0d0c",0.9),pah=0); [kutu((0.012,0.03,0.50),(s*0.27,yy-0.13,0.02),CELK,pah=0.002) for s in (-1,1)]; continue
                with ic((0,yy,0.300)): on_yuz()
    grup("cekmece")      # yerel: ön yüz -z'ye bakar, (0,0) çekmecenin ortası
    with ic((0,0,0.010),(0,180,0)):
        with ic((0,0,0.020)): on_yuz()
        kutu((0.50,0.010,0.50),(0,-0.165,-0.24),YESK,pah=0.002); [kutu((0.008,0.24,0.50),(s*0.25,-0.05,-0.24),YESK,pah=0.002) for s in (-1,1)]; kutu((0.50,0.24,0.008),(0,-0.05,-0.49),YESK,pah=0.002); rn = random.Random(4)
        for i in range(15): h_ = rn.choice(("c9a45a","c09a50","b98f48","d0ae68","9fae8a","b8785a")); kutu((0.44,0.245+rn.uniform(-.012,.012),0.010),(rn.uniform(-.008,.008),-0.035,-0.045-i*0.0285),z.karton(h_),(rn.uniform(-7,3),0,0),pah=0.001,seg=1); kutu((0.085,0.022,0.0012),(-0.15+(i%4)*0.10,0.096,-0.045-i*0.0285),z.kagit("ece4d0"),(rn.uniform(-7,3),0,0),pah=0)
def on_yuz():
    kutu((0.556,0.392,0.020),(0,0,-0.010),YES,pah=0.005,seg=3); kutu((0.505,0.342,0.004),(0,0,0.001),YES,pah=0.002)
    with ic((0,0.075,0.003)): kutu((0.110,0.052,0.004),(0,0,0),PIRE,pah=0.0015); kutu((0.090,0.034,0.001),(0,0,0.0028),z.kagit("e6dcc0"),pah=0)
    with ic((0,-0.02,0.003)): [silindir(0.010,0.010,(s*0.065,0,0.004),PIR,(90,0,0),18) for s in (-1,1)]; boru([(-0.065,0,0.006),(-0.065,-0.006,0.030),(-0.045,-0.008,0.036),(0.045,-0.008,0.036),(0.065,-0.006,0.030),(0.065,0,0.006)],0.0065,PIR,12)
def esya_():
    grup("esya"); rn = random.Random(11); K = lambda *a, **k: kutu(*a, **k)
    daktilo((0.45,0.821,4.25))
    # pnömatik tüp: pirinç boru, bilezikler, camlı gözetleme, masa kabı
    with ic((-1.0,0,4.6)):
        torna([(0.062,1.02),(0.062,H-0.02),(0.056,H-0.02),(0.056,1.02)],(0,0,0),PIR,n=36,kapali=True)
        for yy in (1.02,1.52,1.98,2.44,2.90): torna([(0.060,yy-0.022),(0.074,yy-0.018),(0.078,yy),(0.074,yy+0.018),(0.060,yy+0.022)],(0,0,0),PIR,n=36)
        torna([(0,0.820),(0.128,0.820),(0.130,0.834),(0.112,0.846),(0.104,0.880),(0.102,0.990),(0.086,1.020),(0.062,1.030)],(0,0,0),PIR,n=44); torna([(0.036,0.832),(0.052,0.832),(0.052,0.842),(0.036,0.842)],(0,0.075,0.103),PIR,(90,0,0),n=1 and 24,kapali=True)
        with ic((0,0.93,-0.100),(0,180,0)): K((0.115,0.095,0.010),(0,0,0),PIR,pah=0.006,seg=3); K((0.080,0.060,0.004),(0,0,0.005),z.duz("14100a",0.12,gur=0.02),pah=0.001); [K((0.018,0.020,0.012),(-0.058,q,0.002),PIRE,pah=0.003) for q in (-0.028,0.028)]; kure(0.010,(0.045,0,0.013),PIR,n=16)
        torna([(0,H),(0.150,H),(0.152,H-0.012),(0.110,H-0.024),(0.066,H-0.030),(0,H-0.030)],(0,0,0),PIR,n=40)
        with ic((0,2.2,0)): boru([(0,0,0.062),(0,0,1.36)],0.010,PIRE,10,False); torna([(0,0),(0.034,0),(0.034,0.006),(0.016,0.014),(0,0.014)],(0,0,1.375),PIRE,(-90,0,0),n=24); simit(0.066,0.007,(0,0,0),PIRE,n=36,m=8)
    # kolun yuvası
    with ic((-0.78,0.820,4.6)): K((0.105,0.030,0.078),(0,0.015,0),CEVK,pah=0.005,seg=3); K((0.030,0.004,0.056),(0,0.031,0),PIR,pah=0.001); [vida((s*0.040,0.030,q),PIRE,0.0045) for s in (-1,1) for q in (-0.026,0.026)]
    # bankacı lambası
    with ic((-0.35,0.820,4.62)):
        torna([(0,0),(0.072,0),(0.076,0.006),(0.072,0.014),(0.046,0.020),(0.022,0.030),(0.012,0.046),(0,0.048)],(0,0,0),PIR,n=44); torna([(0.007,0.04),(0.007,0.13),(0.012,0.14),(0.007,0.15),(0.0065,0.262),(0.012,0.270),(0,0.276)],(0,0,0),PIR,n=20); [boru([(0,0.262,0),(s*0.055,0.285,0),(s*0.085,0.275,0)],0.0045,PIR,10) for s in (-1,1)]
        cm = z._bir("bankaci",lambda m: m.son(m.kar(m.gur(m.dunya,14.,3),z.hx("12603c"),z.hx("1c7c50")),0.06,0.,isik=z.hx("6f9a4a"),isikg=0.20))
        bm = bmesh.new(); hal = []; nb = 20
        for i in range(25):
            x_ = -0.135+0.27*i/24; k = (1-(abs(x_)/0.135)**6)**0.5 if abs(x_) < 0.135 else 0.06; k = max(k,0.10); hal.append([bm.verts.new((x_,0.262+0.058*math.sin(math.pi*j/nb)*k+0.004,0.066*math.cos(math.pi*j/nb)*(0.45+0.55*k))) for j in range(nb+1)])
        for a,b in zip(hal,hal[1:]):
            for j in range(nb): bm.faces.new((a[j],a[j+1],b[j+1],b[j]))
        o = ekle(bm,cm,eksen=0,ad="abajur"); md = o.modifiers.new("k",'SOLIDIFY'); md.thickness = 0.004; md.offset = 0
        silindir(0.013,0.16,(0,0.278,0),z.isikli("ffd9a0",10.0,"fff0d0"),(0,0,90),16); boru([(0.03,0.262,0.045),(0.031,0.20,0.047),(0.03,0.165,0.046)],0.0012,PIR,5); kure(0.005,(0.03,0.160,0.046),PIR,n=12); K((0.276,0.005,0.010),(0,0.264,0.066),PIR,pah=0.002); K((0.276,0.005,0.010),(0,0.264,-0.066),PIR,pah=0.002)
    # damga pedi, form destesi, iki açık form
    with ic((0.82,0.820,3.95)): K((0.145,0.010,0.100),(0,0.005,0),BAKE,pah=0.003); K((0.122,0.005,0.078),(0,0.0105,0),z.duz("8a1218",0.55,gur=0.2,ol=300.),pah=0.001); K((0.145,0.006,0.100),(0,0.045,0.064),BAKE,(-68,0,0),pah=0.003)
    kg = z.kagit("ece2c8"); [K((0.215,0.0007,0.300),(0.93+dx,0.8208+0.0008*i,4.42+dz),kg,(0,-6+r_,0),pah=0) for i,(dx,dz,r_) in enumerate(((0,0,0),(0.006,0.004,3),(0.02,-0.02,14)))]
    # daktilo kâğıdı destesi, evrak sepeti (iki katlı tel)
    with ic((-0.86,0.820,3.985),(0,6,0)):
        for yy in (0.012,0.085):
            for a,b,c in (((0.250,0.005,0.005),(0,yy,0.165),0),((0.250,0.005,0.005),(0,yy,-0.165),0),((0.005,0.005,0.330),(-0.125,yy,0),0),((0.005,0.005,0.330),(0.125,yy,0),0),((0.250,0.004,0.004),(0,yy+0.035,-0.165),0),((0.004,0.004,0.330),(-0.125,yy+0.035,0),0),((0.004,0.004,0.330),(0.125,yy+0.035,0),0)): K(a,b,PIRE,pah=0.0012,seg=1)
            [K((0.0028,0.0028,0.330),(-0.105+i*0.021,yy-0.002,0),PIRE,pah=0,seg=1) for i in range(11)]
            for i in range(9 if yy < 0.05 else 5): K((0.205,0.0011,0.292),(rn.uniform(-.008,.008),yy+0.004+i*0.0016,rn.uniform(-.008,.008)),z.kagit(rn.choice(("ece2c8","e4d8ba","efe8d4","d9c9a0"))),(0,rn.uniform(-4,4),0),pah=0)
        [boru([(a,0.0,b),(a,0.123,b)],0.0032,PIRE,6,False) for a in (-0.125,0.125) for b in (-0.165,0.165)]
    # mürekkep hokkası + divit; kahve fincanı; büyüteç
    with ic((-0.06,0.822,4.60)): K((0.17,0.012,0.085),(0,0.006,0),CEVK,pah=0.004,seg=3); K((0.045,0.040,0.045),(-0.045,0.032,0),z.cam("20303c"),pah=0.006,seg=3); torna([(0,0.052),(0.015,0.052),(0.016,0.060),(0.010,0.068),(0,0.070)],(-0.045,0,0),PIR,n=20); boru([(-0.005,0.016,0.026),(0.07,0.018,0.026)],0.0045,BAKE,10,False); boru([(0.03,0.016,-0.012),(0.045,0.05,-0.03),(0.075,0.095,-0.045)],0.0035,z.duz("7a1c1c",0.3),8)
    with ic((0.10,0.822,3.93)): torna([(0,0.0),(0.050,0.0),(0.066,0.009),(0.068,0.011),(0.050,0.005),(0.026,0.004),(0,0.004)],(0,0,0),z.duz("e6dfd0",0.12,gur=0.02),n=40); torna([(0,0.005),(0.022,0.005),(0.026,0.012),(0.036,0.040),(0.038,0.058),(0.0355,0.058),(0.033,0.040),(0.024,0.014),(0,0.012)],(0,0,0),z.duz("e6dfd0",0.12,gur=0.02),n=40); torna([(0,0.047),(0.0338,0.047)],(0,0,0),z.duz("1c0e07",0.08,gur=0.05),n=30); simit(0.014,0.0028,(0.046,0.034,0),z.duz("e6dfd0",0.12,gur=0.02),(90,0,0),n=24,m=8); simit(0.0372,0.0012,(0,0.0575,0),PIR,n=40,m=6)
    with ic((-0.20,0.8225,3.95),(0,35,0)): simit(0.042,0.0045,(0,0.0045,0),PIR,n=40,m=10); torna([(0,0.002),(0.030,0.0025),(0.040,0.004),(0.030,0.0065),(0,0.007)],(0,0,0),z.cam("a8c0c4"),n=36); boru([(0.046,0.0045,0),(0.150,0.006,0)],0.0075,CEVK,14,False); torna([(0,0),(0.0085,0),(0.0085,0.008),(0,0.009)],(0.146,0.006,0),PIR,(0,0,-90),n=16)
    # telefon yok: hat ayrı sahnede; radyo (sol dolap)
    with ic((-2.5,1.400,5.55),(0,180,0)):
        R_ = z.ahsap("6a3a1e",0.2,0.55,0.15); bm = bmesh.new(); nn = 22; pr = [(-0.19,0.012),(0.19,0.012),(0.19,0.19)]+[(0.19-0.05*(1-math.cos(q)),0.19+0.05*math.sin(q)) for q in [math.pi/2*i/6 for i in range(1,7)]]+[(-0.19+0.05*(1-math.cos(q)),0.19+0.05*math.sin(q)) for q in [math.pi/2*i/6 for i in range(6,0,-1)]]+[(-0.19,0.19)]
        bm.free(); levha(pr,0.19,(0,0,0),R_,pah=0.004,eksen=0); [K((0.05,0.012,0.17),(s*0.14,0.006,0),CEVK,pah=0.003) for s in (-1,1)]
        K((0.195,0.150,0.006),(-0.072,0.120,0.096),kumas("a88a54",None,dok=250.,tuyk=0.05),pah=0.002); [K((0.195,0.006,0.010),(-0.072,0.062+i*0.029,0.099),R_,pah=0.002) for i in range(5)]; K((0.205,0.010,0.012),(-0.072,0.040,0.098),PIR,pah=0.002)
        kd = z._bir("kadran",lambda m: m.son(z.hx("e8b860"),0.2,0.,isik=z.hx("ffb040"),isikg=1.6)); K((0.105,0.060,0.004),(0.105,0.170,0.096),PIR,pah=0.002); K((0.092,0.047,0.002),(0.105,0.170,0.0985),kd,pah=0); [K((0.0012,0.012 if i%5 else 0.020,0.0006),(0.066+i*0.0052,0.170,0.0998),BAKE,pah=0) for i in range(16)]; K((0.0016,0.040,0.0008),(0.118,0.170,0.1001),z.duz("a01818",0.4),pah=0)
        for xx,yy,rr in ((0.075,0.090,0.019),(0.138,0.090,0.019)): torna([(0,0),(rr,0),(rr,0.004),(rr*0.86,0.010),(rr*0.82,0.022),(rr*0.5,0.025),(0,0.025)],(xx,yy,0.095),z.duz("2a1810",0.25),(90,0,0),n=30); simit(rr*1.12,0.0018,(xx,yy,0.096),PIR,(90,0,0),n=30,m=6)
        boru([(0.12,0.22,-0.07),(0.19,0.42,-0.075)],0.0022,CELK,8,False); boru([(0.19,0.42,-0.075),(0.224,0.52,-0.077)],0.0013,CELK,6,False); kure(0.004,(0.224,0.523,-0.077),CELK,n=10)
    with ic((-2.72,1.400,5.44),(0,170,0)): [kitap((0,0.014+i*0.030,0),(0.16-i*0.006,0.027,0.22),h_,(0,r_,0)) for i,(h_,r_) in enumerate((("3a2a4a",0),("7a2e26",7),("2f4a3a",-5)))] if False else None
    # sağ dolap: paşa kılıcı saksısı
    with ic((2.5,1.400,5.55)):
        torna([(0,0),(0.105,0),(0.115,0.010),(0.150,0.215),(0.166,0.225),(0.168,0.250),(0.150,0.254),(0.138,0.225),(0,0.215)],(0,0,0),z.duz("8a4a2e",0.7,gur=0.2),n=44); torna([(0,0.002),(0.150,0.002),(0.165,0.018),(0.160,0.020),(0.146,0.008),(0,0.008)],(0,0,0),z.duz("7a4028",0.7),n=44); torna([(0,0.222),(0.139,0.218)],(0,0,0),z.duz("20140c",0.95,gur=0.4,kab=0.004,ol=70.),n=30)
        yp = z._bir("kilic",lambda m: m.son(m.kar(m.ara(m.gur(m.olc(m.loc,(26.,1.4,1.4)),1.,4,0.7),0.42,0.58),z.hx("2c4a22"),z.hx("6f8a4a")),0.42,0.,m.gur(m.loc,40.,3),0.0006,bevel=0.))
        for i in range(13):
            a = i*2.399; r0 = 0.018+0.075*math.sqrt(i/13); L_ = rn.uniform(0.30,0.52); eg = rn.uniform(0.04,0.13); bm = bmesh.new(); hal = []; nk = 12; bu = rn.uniform(-.7,.7)
            for k in range(nk+1):
                t = k/nk; w_ = 0.026*(0.75+0.7*math.sin(math.pi*min(1,t*0.85+0.12)))*(1-t**5)+0.001; q = a+bu*t; yn = Vector((math.cos(q+1.57),0,math.sin(q+1.57))); c = Vector((math.cos(a)*(r0+eg*t*t),0.21+L_*t,math.sin(a)*(r0+eg*t*t))); ic_ = Vector((math.cos(q),0,math.sin(q)))*0.35*w_; hal.append([bm.verts.new(v) for v in (c-yn*w_,c-yn*w_*0.5-ic_,c-ic_*1.2,c+yn*w_*0.5-ic_,c+yn*w_)])
            for a_,b_ in zip(hal,hal[1:]):
                for j in range(4): bm.faces.new((a_[j],a_[j+1],b_[j+1],b_[j]))
            o = ekle(bm,yp,eksen=1,ad="yaprak"); md = o.modifiers.new("k",'SOLIDIFY'); md.thickness = 0.0025
    # küre ayağı: tornalı üç ayak + pirinç meridyen
    with ic((2.3,0,1.5)):
        torna([(0,0.10),(0.040,0.10),(0.046,0.13),(0.030,0.16),(0.022,0.20),(0.034,0.26),(0.040,0.34),(0.026,0.44),(0.018,0.50),(0.030,0.53),(0.030,0.56),(0.017,0.60),(0.016,0.76),(0.026,0.78),(0.026,0.80),(0,0.80)],(0,0,0),CEV,n=32)
        for i in range(3): a = math.tau*i/3+0.5; boru([(math.cos(a)*0.03,0.15,math.sin(a)*0.03),(math.cos(a)*0.12,0.125,math.sin(a)*0.12),(math.cos(a)*0.20,0.040,math.sin(a)*0.20),(math.cos(a)*0.24,0.020,math.sin(a)*0.24)],0.017,CEV,12); kure(0.020,(math.cos(a)*0.245,0.020,math.sin(a)*0.245),PIR,n=18)
        with ic((0,1.1,0),(0,20,0)):
            simit(0.276,0.0075,(0,0,0),PIR,(90,0,0),n=72,m=10); boru([(0,-0.300,0),(0,-0.268,0)],0.010,PIR,14,False); boru([(0,0.254,0),(0,0.292,0)],0.007,PIR,14,False); kure(0.012,(0,0.298,0),PIR,n=18)
        torna([(0.318,1.092),(0.352,1.092),(0.352,1.106),(0.318,1.106)],(0,0,0),CEV,n=64,kapali=True); torna([(0.322,1.1062),(0.348,1.1062)],(0,0,0),z.kagit("d9c79a"),n=64)
        for i in range(4): a = math.tau*i/4+0.4; boru([(math.cos(a)*0.024,0.79,math.sin(a)*0.024),(math.cos(a)*0.20,0.84,math.sin(a)*0.20),(math.cos(a)*0.335,1.00,math.sin(a)*0.335),(math.cos(a)*0.335,1.092,math.sin(a)*0.335)],0.009,CEV,10)
    # duvar saati gövdesi (halka ayrı)
    with ic((-W/2,2.2,3.0),(0,90,0)):
        torna([(0,0),(0.315,0),(0.330,0.014),(0.332,0.040),(0.318,0.060),(0.300,0.066),(0.288,0.056),(0.284,0.030),(0,0.030)],(0,0,0),CEV,(90,0,0),n=80); torna([(0.283,0.031),(0.292,0.058),(0.286,0.062),(0.276,0.050),(0.276,0.031)],(0,0,0),PIR,(90,0,0),n=80,kapali=True); torna([(0,0.0315),(0.277,0.0315)],(0,0,0),z.duz("ece4cc",0.4,gur=0.05,kir=0.5),(90,0,0),n=64); torna([(0,0.032),(0.020,0.032),(0.018,0.042),(0.008,0.048),(0,0.049)],(0,0,0),PIR,(90,0,0),n=30); simit(0.120,0.0014,(0,0,0.032),BAKE,(90,0,0),n=60,m=6)
        for i in range(60): a = math.tau*i/60; K((0.0022 if i%5 else 0.0045,0.012,0.0006),(math.sin(a)*0.264,math.cos(a)*0.264,0.0322),BAKE,(0,0,-math.degrees(a)),pah=0)
        with ic((0,-0.48,0)): torna([(0,0),(0.045,0),(0.047,0.006),(0.030,0.012),(0.014,0.018),(0.014,0.040),(0.030,0.044),(0.036,0.052),(0.036,0.070),(0.028,0.078),(0,0.080)],(0,0,0),PIR,(90,0,0),n=40); [K((0.004,0.010,0.018),(math.cos(q)*0.036,math.sin(q)*0.036,0.061),PIR,(0,0,math.degrees(q)-90),pah=0.001) for q in [math.tau*i/20 for i in range(20)]]
    # duvar haritası (kapının batısı): pirinç köşeli çerçeve, renkli iğneler ve kırmızı ip
    with ic((-1.87,1.74,0.0)):
        cerceve(1.62,1.03,CEV,0.045); o = duzlem(1.56,0.988,(0,0,0.012),resim("harita","duvar_haritasi.png",None,0.75)); resuv(o,lambda c: (c[0]/1.56+0.5,c[1]/0.988+0.5)); hx_ = lambda lo,la: ((140+2720*(lo+180)/360)/3000*1.56-0.78, 0.494-(230+1360*(90-la)/180)/1900*0.988); ig = [hx_(*q) for q in ((29,41),(31,30),(23,38),(12.5,42),(-1.5,51),(2.3,48.8),(-75,24),(37,55),(-80,28))]
        for i,(a,b) in enumerate(ig): kure(0.0085,(a,b,0.026),z.duz(("c02020","1f5fae","d9a01c","2a8a4a")[i%4],0.2,gur=0.02),n=14); boru([(a,b,0.012),(a,b,0.024)],0.0012,CELK,5,False)
        for (a,b),(c,d_) in zip(ig,ig[1:]): kablo((a,b,0.019),(c,d_,0.019),0.010,0.0011,6) if False else boru([(a,b,0.020),((a+c)/2,(b+d_)/2-0.010,0.018),(c,d_,0.020)],0.0011,kumas("b01c1c"),5)
    # çerçeveler: Form Z-1, Ayın Memuru
    with ic((0,1.95,D-0.004),(0,180,0)): cerceve(0.82,1.02,PIR,0.050,True); K((0.72,0.92,0.004),(0,0,0.006),z.duz("d8cba6",0.85),pah=0); K((0.64,0.84,0.002),(0,0,0.0095),z.duz("ede4ca",0.85,gur=0.06),pah=0); [K((0.50-0.10*(i == 5),0.0035,0.0004),(-0.05*(i == 5),0.08-i*0.055,0.0108),z.duz("6d675c",0.9),pah=0) for i in range(6)]; torna([(0,0),(0.052,0),(0.060,0.004),(0.056,0.009),(0.040,0.007),(0.038,0.010),(0,0.010)],(0.2,-0.33,0.0105),z.duz("8c1418",0.25,gur=0.1),(90,0,0),n=26); [K((0.026,0.12,0.0008),(0.2+s*0.018,-0.385,0.0112),z.duz("7a1216",0.4),(0,0,s*9),pah=0) for s in (-1,1)]
    with ic((-2.35,1.95,D-0.004),(0,180,0)): cerceve(0.52,0.64,CEV,0.040); K((0.45,0.57,0.003),(0,0,0.006),z.duz("d8cba6",0.85),pah=0); portre(); K((0.20,0.038,0.006),(0,-0.36,0.010),PIR,pah=0.002)
    with ic((1.55,1.95,D-0.004),(0,180,0)): cerceve(0.60,0.44,CEV,0.034); K((0.54,0.38,0.003),(0,0,0.006),z.duz("d8cba6",0.85),pah=0); duzlem(0.44,0.28,(0,0,0.0085),z._bir("gravur",lambda m: m.son(m.kar(m.ara(m.gur(m.olc(m.loc,(6.,14.,1.)),1.,6,0.6),0.42,0.56),z.hx("5a4a34"),z.hx("c9b88e")),0.85,0.)))
def portre():
    """siluet büst: vesikalık havasında, sepya"""
    duzlem(0.36,0.47,(0,0,0.0085),z._bir("fon",lambda m: m.son(m.kar(m.ara(m.gur(m.loc,4.,4),0.3,0.7),z.hx("6e5a3c"),z.hx("a58d62")),0.5,0.))); sl = z.duz("1c140c",0.55,gur=0.2); om = [(-0.150,-0.235),(0.150,-0.235),(0.146,-0.150),(0.120,-0.105),(0.060,-0.075),(0.036,-0.055),(0.034,-0.030)]+[(0.062*math.cos(q)*1.0,0.045+0.080*math.sin(q)) for q in [-0.9+(math.pi+1.8)*i/22 for i in range(23)]]+[(-0.034,-0.030),(-0.036,-0.055),(-0.060,-0.075),(-0.120,-0.105),(-0.146,-0.150)]; levha(om,0.003,(0,0,0.0105),sl,pah=0,eksen=0); levha([(-0.095,0.098),(0.095,0.092),(0.090,0.104),(0.055,0.112),(0.048,0.158),(0.0,0.166),(-0.048,0.160),(-0.055,0.114),(-0.090,0.110)],0.004,(0,0,0.0115),sl,pah=0,eksen=0); levha([(-0.020,-0.075),(0.020,-0.075),(0.006,-0.100),(0.012,-0.180),(0,-0.200),(-0.012,-0.180),(-0.006,-0.100)],0.003,(0,0,0.0125),z.duz("6a1a1a",0.6),pah=0,eksen=0)
def cerceve(w,h,mat,k,suslu=False):
    pr = [(0,0),(0.026,0),(0.030,0.010),(0.022,0.018),(0.024,0.030),(0.012,k),(0,k)]
    for u,p,r in ((w,(0,-h/2,0),(0,0,0)),(w,(0,h/2,0),(0,0,180)),(h,(-w/2,0,0),(0,0,-90)),(h,(w/2,0,0),(0,0,90))): pervaz(pr,u,p,r,mat)
    kutu((w,h,0.004),(0,0,0.002),CEVK,pah=0)
    if suslu: [torna([(0,0),(0.030,0),(0.034,0.006),(0.020,0.014),(0.010,0.012),(0,0.018)],(a*(w/2-0.022),b*(h/2-0.022),0.024),mat,(90,0,0),n=24) for a in (-1,1) for b in (-1,1)]
def daktilo(p):
    """1930'lar masa daktilosu: tuşlar +z'ye (koltuğa)"""
    G_ = z.boyali("16211e",0.22,0.45,0.2)
    with ic(p):
        pr = [(-0.17,0.012),(0.165,0.012),(0.180,0.030),(0.178,0.045),(0.060,0.082),(0.050,0.120),(-0.075,0.128),(-0.150,0.120),(-0.170,0.060)]; levha([(-a,b) for a,b in pr][::-1],0.36,(0,0,0),G_,(0,90,0),pah=0.012,eksen=0); [torna([(0,0),(0.016,0),(0.018,0.008),(0.010,0.014),(0,0.014)],(a*0.155,0,b),z.lastik(),n=18) for a in (-1,1) for b in (-0.14,0.14)]
        # tuşlar: dört sıra, saplı, pirinç halkalı
        tz = z.duz("ebe2c8",0.25,gur=0.03)
        for r_ in range(4):
            for c in range(11):
                x_ = -0.150+c*0.0285+r_*0.007; zz = 0.070+r_*0.0285; yy = 0.094-r_*0.0115; boru([(x_,yy-0.022,zz-0.012),(x_,yy-0.003,zz)],0.0018,CELK,6,False); torna([(0,-0.002),(0.0098,-0.002),(0.0105,0.001),(0.0092,0.0032),(0,0.0032)],(x_,yy,zz),CELK,(12,0,0),n=16); torna([(0,0.0034),(0.0082,0.0034)],(x_,yy,zz),tz if (c+r_)%7 else BAKE,(12,0,0),n=14)
        kutu((0.17,0.007,0.013),(0.0,0.047,0.176),CEVK,(8,0,0),pah=0.003,seg=2)
        # yazı kolları yelpazesi, şerit makaraları, kapak
        torna([(0.030,0.0),(0.062,0.010),(0.066,0.016),(0.030,0.008)],(0,0.108,0.005),CELK,n=40,kapali=True); [boru([(math.cos(q)*0.030,0.112,0.005+math.sin(q)*0.030),(math.cos(q)*0.061,0.124,0.005+math.sin(q)*0.050)],0.0012,CELK,5,False) for q in [math.pi*(0.08+0.84*i/26) for i in range(27)]]
        for s in (-1,1): torna([(0,0),(0.036,0),(0.037,0.006),(0.034,0.009),(0.012,0.010),(0.010,0.016),(0,0.016)],(s*0.105,0.126,-0.035),G_,n=36); simit(0.026,0.0016,(s*0.105,0.1355,-0.035),PIR,n=30,m=6)
        boru([(-0.075,0.136,-0.040),(-0.02,0.146,-0.090),(0.02,0.146,-0.090),(0.075,0.136,-0.040)],0.0022,BAKE,6)
        # şaryo: silindir, topuzlar, kol, kâğıt baskısı
        silindir(0.0215,0.40,(0,0.160,-0.135),z.lastik(),(0,0,90),32); [silindir(0.0245,0.006,(s*0.203,0.160,-0.135),CELK,(0,0,90),30) for s in (-1,1)]; [torna([(0,0),(0.022,0),(0.024,0.004),(0.024,0.018),(0.020,0.024),(0,0.026)],(s*0.212,0.160,-0.135),BAKE,(0,0,-90*s),n=30) for s in (-1,1)]; kutu((0.42,0.014,0.030),(0,0.134,-0.150),G_,pah=0.004); [kutu((0.010,0.060,0.075),(s*0.196,0.150,-0.145),G_,pah=0.004,seg=2) for s in (-1,1)]
        boru([(-0.205,0.176,-0.115),(-0.235,0.196,-0.075),(-0.250,0.203,-0.020)],0.0042,CELK,10); boru([(-0.16,0.186,-0.122),(0.16,0.186,-0.122)],0.0028,CELK,8,False); [silindir(0.006,0.014,(q,0.186,-0.121),z.lastik(),(0,0,90),14) for q in (-0.09,0.0,0.09)]; [boru([(s*0.16,0.186,-0.122),(s*0.188,0.166,-0.140)],0.0024,CELK,6,False) for s in (-1,1)]
        # takılı kâğıt: silindirden geriye kıvrılır
        vs = [];
        for j in range(15):
            t = j/14; y_ = 0.170+0.215*t; zz = -0.158-0.018*t-0.020*t*t; vs.append([(-0.105+0.21*i/6,y_,zz+0.004*math.sin(i*0.9)*t) for i in range(7)])
        kumas_ag(vs,z.kagit("efe7cf"),0.0008,"kagit"); boru([(-0.07,0.175,-0.172),(-0.075,0.33,-0.215),(0.075,0.33,-0.215),(0.07,0.175,-0.172)],0.0020,CELK,6)
        kutu((0.10,0.016,0.0015),(0,0.070,0.0565),PIR,(-72,0,0),pah=0.0006)
def askilik_():
    grup("mob"); rn = random.Random(5)
    with ic((2.45,0,0.45),(0,-50,0)):
        torna([(0,0),(0.030,0),(0.034,0.30),(0.024,0.34),(0.024,0.90),(0.034,0.94),(0.034,0.97),(0.024,1.00),(0.022,1.62),(0.036,1.66),(0.036,1.69),(0.020,1.72),(0.030,1.76),(0.034,1.80),(0.020,1.835),(0,1.840)],(0,0.02,0),CEV,n=30)
        for i in range(4): a = math.tau*i/4+0.785; boru([(math.cos(a)*0.028,0.32,math.sin(a)*0.028),(math.cos(a)*0.10,0.26,math.sin(a)*0.10),(math.cos(a)*0.20,0.10,math.sin(a)*0.20),(math.cos(a)*0.27,0.018,math.sin(a)*0.27)],0.016,CEV,12); kure(0.018,(math.cos(a)*0.272,0.018,math.sin(a)*0.272),CEV,n=16)
        simit(0.165,0.011,(0,0.40,0),CEV,n=52,m=10); [boru([(math.cos(a)*0.024,0.40,math.sin(a)*0.024),(math.cos(a)*0.165,0.40,math.sin(a)*0.165)],0.008,CEV,8,False) for a in (0,1.571,3.142,4.712)]
        uc = {}
        for d_ in ((0,1),(1,0),(-1,0),(0,-1)):
            c = Vector((d_[0],0,d_[1])); q = [Vector((0,1.62,0))+c*0.024,Vector((0,1.60,0))+c*0.085,Vector((0,1.66,0))+c*0.150,Vector((0,1.785,0))+c*0.178,Vector((0,1.815,0))+c*0.200]; boru([tuple(v) for v in q],0.0105,CEV,12); kure(0.0165,tuple(q[-1]),CEV,n=16); al = [Vector((0,1.50,0))+c*0.026,Vector((0,1.44,0))+c*0.080,Vector((0,1.475,0))+c*0.125]; boru([tuple(v) for v in al],0.009,CEV,10); kure(0.013,tuple(al[-1]),CEV,n=14); uc[d_] = q[-1]
        palto_(Vector((0,1.66,0.150)))
        # fötr (+x kancası)
        with ic((0.185,1.775,0.0),(6,20,-22)): fotr_(z._bir("kece",lambda m: m.son(m.kar(m.gur(m.loc,30.,4),z.hx("2a2623"),z.hx("3b3530")),0.95,0.,m.gur(m.loc,220.,3),0.0005,bevel=0.)))
        # atkı (-x)
        ak = kumas("7c2226","c79a3a",0.035,1); vs = []
        for j in range(41):
            t = j/40; s_ = (t-0.5)*1.30; ust_ = 1.700; yy = ust_-max(0,abs(s_)-0.045); zz = max(-0.052,min(0.052,s_*1.15))+0.010*math.sin(t*9); vs.append([(-0.150+0.012*math.sin(u*7+t*6)-0.035*(1-abs(2*u-1))*0.4+(u-0.5)*0.10*(0.7+0.5*min(1,abs(s_)*3)),yy+0.006*math.sin(u*9),zz+0.006*math.sin(u*11+t*8)) for u in [i/12 for i in range(13)]])
        kumas_ag(vs,ak,0.006,"atki"); [boru([(-0.15+(u-0.5)*0.12,1.700-0.605,s*0.055),(-0.15+(u-0.5)*0.12+rn.uniform(-.004,.004),1.700-0.665,s*0.055)],0.0022,ak,5,False) for s in (-1,1) for u in [i/12 for i in range(13)]]
        # şemsiye: halkadan geçip yere basar
        with ic((0.13,0.022,-0.085),(-3.5,0,-5)):
            boru([(0,0,0),(0,0.10,0)],0.005,CELK,8,False); bm = bmesh.new(); hal = []; nn = 48
            for j in range(19):
                t = j/18; yy = 0.09+0.56*t; rr = 0.010+0.034*math.sin(math.pi*min(1,0.10+t*0.75))+0.004*t; hal.append([bm.verts.new((math.cos(TAU*k/nn)*rr*(1+0.16*math.sin(8*TAU*k/nn+t*5)),yy,math.sin(TAU*k/nn)*rr*(1+0.16*math.sin(8*TAU*k/nn+t*5)))) for k in range(nn)])
            for a,b in zip(hal,hal[1:]):
                for k in range(nn): bm.faces.new((a[k],b[k],b[(k+1)%nn],a[(k+1)%nn]))
            ekle(bm,kumas("1b2230"),eksen=1,ad="semsiye"); torna([(0,0.645),(0.030,0.645),(0.012,0.675),(0.006,0.68),(0,0.68)],(0,0,0),kumas("1b2230"),n=30); simit(0.0395,0.004,(0,0.44,0),kumas("1b2230"),n=30,m=8); boru([(0,0.67,0),(0,0.77,0)],0.0055,CELK,10,False); boru([(0,0.765,0),(0,0.87,0),(0.012,0.915,0),(0.042,0.930,0),(0.070,0.910,0),(0.074,0.870,0)],0.0115,MESE,14); torna([(0.012,0),(0.014,0.004),(0.012,0.010)],(0,0.765,0),PIR,n=20)
def fotr_(mt):
    """kasnak çukurlu, kenarı kıvrık fötr; (0,0,0) kenar düzlemi"""
    n = 64; bm = bmesh.new(); pr = [(0.150,0.0),(0.146,0.004),(0.100,0.002),(0.092,0.010),(0.090,0.040),(0.086,0.085),(0.078,0.108),(0.060,0.118),(0.030,0.112),(0.001,0.108)]; hal = []
    for k,(rr,y) in enumerate(pr):
        h_ = []
        for i in range(n):
            a = TAU*i/n; ca, sa = math.cos(a), math.sin(a); ey = 1.16; x_, z_ = ca*rr, sa*rr*ey; yy = y
            if k <= 2: yy += 0.020*abs(ca)**3*(rr-0.09)/0.06+(-0.016 if sa > 0.3 else 0.004)*max(0,abs(sa)-0.3)*(rr-0.09)/0.06*1.4
            if y > 0.07: cu = math.exp(-(x_/0.022)**2)*0.030*min(1,(y-0.07)/0.035); yy -= cu; x_ *= 1-0.16*max(0,sa)*(1 if y > 0.08 else 0); yy -= 0.012*max(0,-sa)
            h_.append(bm.verts.new((x_,yy,z_)))
        hal.append(h_)
    for a,b in zip(hal,hal[1:]):
        for i in range(n): bm.faces.new((a[i],b[i],b[(i+1)%n],a[(i+1)%n]))
    bm.faces.new(hal[-1][::-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); o = ekle(bm,mt,eksen=0,ad="fotr"); md = o.modifiers.new("k",'SOLIDIFY'); md.thickness = 0.003
    bm = bmesh.new(); hal = [[bm.verts.new((math.cos(TAU*i/n)*rr,y,math.sin(TAU*i/n)*rr*1.16)) for i in range(n)] for rr,y in ((0.0945,0.009),(0.0950,0.012),(0.0935,0.036),(0.0920,0.038))]
    for a,b in zip(hal,hal[1:]):
        for i in range(n): bm.faces.new((a[i],b[i],b[(i+1)%n],a[(i+1)%n]))
    ekle(bm,z.duz("3a1814",0.5,gur=0.06),eksen=0,ad="kurdele"); kutu((0.010,0.026,0.045),(-0.094,0.023,0.0),z.duz("3a1814",0.5),pah=0.003)
def palto_(k):
    """trençkot: askıya yakasından asılı; önü oda tarafına, kumaş kıvrımlı, kemeri sarkık"""
    KP = kumas("8d7a55"); KK = kumas("6f5f41"); 
    with ic((k.x,k.y,k.z)):
        nx, ny = 96, 46; vs = []
        for j in range(ny+1):
            t = j/ny; y = -0.02-1.02*t; om = 0.215*min(1,(t/0.085)**0.6) if t < 0.085 else 0.215+0.035*(t-0.085); s_ = []
            for i in range(nx+1):
                a = TAU*(i/nx)+math.pi/2+0.02; ca, sa = math.cos(a), math.sin(a); der = 0.050+0.055*min(1,t*1.6); kv = (0.011*math.sin(9*a+1.3*math.sin(t*3))+0.007*math.sin(17*a+t*4))*min(1,t*2.2); rx = om+kv; rz = der+kv*1.3
                s_.append((ca*rx+0.010*math.sin(t*4),y-0.035*abs(ca)**2*min(1,t*12)*(1-min(1,t*3))+0.006*math.sin(5*a)*(1 if j == ny else 0),0.035+sa*rz))
            vs.append(s_)
        kumas_ag([r[2:-1] for r in vs][::-1],KP,0.005,"palto")
        # kollar
        for s in (-1,1):
            hal = []; bm = bmesh.new(); nk, nn = 22, 26
            for j in range(nk+1):
                t = j/nk; c = Vector((s*(0.190+0.060*math.sin(min(1,t*1.4)*1.57)),-0.075-0.60*t,0.045+0.030*math.sin(t*2.6))); rr = 0.062-0.014*t+0.006*math.sin(t*26+s)*(0.4+0.6*math.sin(math.pi*t)); hal.append([bm.verts.new(c+Vector((math.cos(TAU*q/nn)*rr*0.86,0.012*math.cos(TAU*q/nn)*s,math.sin(TAU*q/nn)*rr*1.05))) for q in range(nn)])
            for a,b in zip(hal,hal[1:]):
                for q in range(nn): bm.faces.new((a[q],b[q],b[(q+1)%nn],a[(q+1)%nn]))
            bmesh.ops.recalc_face_normals(bm,faces=bm.faces); o = ekle(bm,KP,eksen=1,ad="kol"); md = o.modifiers.new("k",'SOLIDIFY'); md.thickness = 0.004
            kutu((0.092,0.030,0.112),(s*0.250,-0.590,0.060),KK,(0,0,s*2),pah=0.012,seg=3); kutu((0.022,0.036,0.026),(s*0.250,-0.590,0.118),z.duz("3a2616",0.35),pah=0.004)
        # yaka, devrik klapalar, düğmeler, kemer, cepler, omuz apoleti
        for s in (-1,1):
            levha([(s*0.004,0.0),(s*0.075,0.022),(s*0.118,-0.050),(s*0.080,-0.085),(s*0.030,-0.050)][::1 if s > 0 else -1],0.007,(0,-0.012,0.088),KP,(-14,s*10,0),pah=0.002,eksen=0); levha([(s*0.004,-0.045),(s*0.085,-0.085),(s*0.110,-0.150),(s*0.070,-0.235),(s*0.012,-0.330)][::1 if s > 0 else -1],0.006,(0,-0.010,0.104),KP,(-4,s*6,0),pah=0.002,eksen=0); kutu((0.115,0.010,0.038),(s*0.150,-0.052,0.050),KP,(0,0,-s*16),pah=0.003); silindir(0.007,0.004,(s*0.105,-0.036,0.050),z.duz("2a1a10",0.25),(0,0,-s*16),14); kutu((0.135,0.022,0.006),(s*0.115,-0.62,0.140),KP,(0,0,s*14),pah=0.003)
            [torna([(0,0),(0.0105,0),(0.0115,0.002),(0.010,0.004),(0.006,0.0032),(0,0.0032)],(s*0.048,yy,0.141+0.012*(-yy)),z.duz("2a1a10",0.25),(90,0,0),n=18) for yy in (-0.36,-0.50,-0.64)]
        boru([(0.10,-0.06,0.03),(0.0,0.012,0.0),(-0.10,-0.06,0.03)],0.018,KP,12); boru([(0,-0.005,-0.004),(0,0.020,-0.004)],0.004,KK,8,False)
        vs = [[(math.cos(a)*(0.226+0.006*math.sin(9*a)),-0.475+h_+0.010*math.sin(a*2),0.035+math.sin(a)*(0.109+0.006*math.sin(9*a))) for a in [TAU*i/60 for i in range(61)]] for h_ in (0,0.042)]; kumas_ag(vs,KK,0.005,"kemer"); [kumas_ag([[(0.03*q+0.012+0.006*math.sin(t*9),-0.46-0.30*t*(0.8+0.2*q),0.152+0.004*w_) for w_ in (0,1)] if False else [(0.028*q+w_,-0.455-0.30*t*(0.75+0.25*q),0.154+0.006*math.sin(t*7+q)) for w_ in (0,0.038)] for t in [i/10 for i in range(11)]],KK,0.004,"uc") for q in (-1,1)]; simit(0.026,0.0035,(0.0,-0.455,0.152),z.duz("3a2616",0.3),(90,0,0),n=30,m=8)
def hareketli_():
    # yerel merkezler oyundaki düğümlerin merkezleri
    grup("damga"); torna([(0,0),(0.036,0),(0.037,0.004),(0.036,0.018),(0.028,0.024),(0.012,0.030),(0.010,0.040),(0.013,0.060),(0.019,0.085),(0.022,0.108),(0.019,0.126),(0.010,0.136),(0,0.138)],(0,0,0),CEV,n=36); torna([(0.0362,0.006),(0.0385,0.010),(0.0362,0.014)],(0,0,0),PIR,n=36)
    grup("kol"); boru([(0,0,0),(0,0.19,0)],0.0075,CELK,14,False); torna([(0,0.178),(0.012,0.180),(0.017,0.192),(0.022,0.208),(0.020,0.226),(0.010,0.237),(0,0.238)],(0,0,0),z.duz("a01818",0.15,gur=0.03),n=30); silindir(0.013,0.020,(0,0,0),PIRE,(0,0,90),20)
    grup("saathalka")      # yerel: z öne, halka xy düzleminde
    rm = ["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"]; torna([(0.150,0.0),(0.250,0.0),(0.252,0.003),(0.250,0.005),(0.150,0.005),(0.148,0.003)],(0,0,-0.0015),z.duz("f0e8d0",0.35,gur=0.04),(90,0,0),n=80,kapali=True); [simit(q,0.0016,(0,0,0.0035),PIR,(90,0,0),n=80,m=6) for q in (0.152,0.248)]
    for i,t in enumerate(rm): a = math.tau*i/12; yazi(t,(math.sin(a)*0.200,math.cos(a)*0.200,0.0042),0.058,z.duz("8c1c1c" if i == 0 else "1a1612",0.4),0.0012,(0,0,-math.degrees(a)))
    grup("takvim")      # yerel: z öne
    kutu((0.30,0.44,0.014),(0,0,0),CEV,pah=0.006,seg=3); levha([(-0.15,0.22),(0.15,0.22),(0.12,0.255),(0.05,0.268),(0,0.290),(-0.05,0.268),(-0.12,0.255)][::-1],0.014,(0,0,0),CEV,pah=0.004,eksen=0); [kutu((0.262-0.0004*i,0.302,0.0022),(0,-0.030,0.008+i*0.0024),z.kagit("f0e8d2") if False else z.duz("f0e8d2",0.85,gur=0.04),(0.12*i,0,0),pah=0) for i in range(12)]; kutu((0.27,0.060,0.036),(0,0.152,0.022),z.duz("9a1a20",0.35),pah=0.006,seg=3); [torna([(0,0),(0.008,0),(0.009,0.003),(0,0.006)],(s*0.10,0.152,0.040),PIR,(90,0,0),n=16) for s in (-1,1)]
    grup("kurucu"); cerceve(0.66,0.84,PIR,0.055,True); kutu((0.56,0.74,0.004),(0,0,0.007),z.duz("5a1c22",0.95,gur=0.10),pah=0); kutu((0.40,0.56,0.0012),(0,0.01,0.0095),z.duz("7c3038",0.95,gur=0.10),pah=0); kutu((0.22,0.052,0.006),(0,-0.462,0.012),PIR,pah=0.002)
    grup("dosya"); kutu((0.36,0.003,0.26),(0,-0.013,0),z.karton("c29a50"),pah=0.0008); [kutu((0.335,0.0016,0.238),(0.004*math.sin(i*2.1),-0.010+i*0.0020,0.003*math.cos(i*1.7)),z.kagit("ece2c8"),(0,1.4*math.sin(i*3.),0),pah=0) for i in range(9)]; kutu((0.36,0.003,0.26),(0,0.0105,0),z.karton("c9a45a"),(0,0,0.6),pah=0.0008); kutu((0.20,0.0008,0.046),(0,0.0135,-0.05),z.duz("a01c20",0.6),pah=0); kutu((0.366,0.030,0.014),(0,0,0.075),z.duz("6d1a1c",0.7),pah=0.002)
    grup("kapsul"); torna([(0,-0.115),(0.040,-0.115),(0.052,-0.105),(0.053,-0.085),(0.046,-0.080),(0.046,0.080),(0.053,0.085),(0.052,0.105),(0.040,0.115),(0,0.115)],(0,0,0),PIR,n=40); torna([(0.0462,-0.066),(0.0475,-0.064),(0.0475,0.064),(0.0462,0.066)],(0,0,0),z.cam("6f98a4"),n=40); [torna([(0.050,q-0.010),(0.0565,q-0.008),(0.0565,q+0.008),(0.050,q+0.010)],(0,0,0),kumas("7a2226"),n=40) for q in (-0.094,0.094)]
    grup("kure"); o = kure(0.250,(0,0,0),resim("kure","kure.png",None,0.32),n=96); me = o.data; bm = bmesh.new(); 
    for i in range(65): pass
    bm.free()
def kure_uv(o):
    """küre: eşit aralıklı izdüşüm; dikişte iki kopya sütun gerektiğinden ağ yeniden kurulur"""
    me = o.data; bm = bmesh.new(); nu, nv = 96, 48; g = [[bm.verts.new((math.sin(math.pi*j/nv)*math.cos(TAU*i/nu)*0.25,-math.cos(math.pi*j/nv)*0.25,math.sin(math.pi*j/nv)*-math.sin(TAU*i/nu)*0.25)) for i in range(nu+1)] for j in range(nv+1)]; uv = [(i/nu,j/nv,0.) for j in range(nv+1) for i in range(nu+1)]
    for j in range(nv):
        for i in range(nu): bm.faces.new((g[j][i],g[j][i+1],g[j+1][i+1],g[j+1][i]))
    n = len(bm.verts); bm.to_mesh(me); bm.free()
    for a in ("loc","rnd","resuv"):
        if a in me.attributes: me.attributes.remove(me.attributes[a])
    a = me.attributes.new("resuv",'FLOAT_VECTOR','POINT'); a.data.foreach_set("vector",[c for v in uv for c in v]); a = me.attributes.new("loc",'FLOAT_VECTOR','POINT'); a.data.foreach_set("vector",[c for v in me.vertices for c in v.co]); a = me.attributes.new("rnd",'FLOAT','POINT')
    for f in me.polygons: f.use_smooth = True
YER = {"cita":(3.02,2.4,3.0,0),"cekmece":(-2.5,0.77,5.24,0),"damga":(0.98,0.82,3.95,0),"kol":(-0.78,0.852,4.6,0),"saathalka":(-2.97+0.03,2.2,3.0,90),"takvim":(-2.985,1.75,4.5,90),"kurucu":(-1.5,1.95,5.996,180),"dosya":(-0.45,0.8375,4.15,0),"kapsul":(-1.0,2.6,4.6,0),"kure":(2.3,1.1,1.5,0)}
def hepsi():
    for f in (kabuk_,pencere_,masa_,dolaplar_,esya_,askilik_,hareketli_): f()
    kure_uv(GRUP["kure"][0])
