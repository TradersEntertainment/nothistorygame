# ofis.py — Zaman Bürosu, Denetçi Nihat'ın odası (Bureau yerel koordinatları: x -3..3, z 0..6, kapı z 0, pencere doğuda).
import sys; sys.path[1:1] = ["/root/is/blender/yatak","/root/is/blender/sokak","/root/is/blender/garaj"]
import oda as Y, sokak as S
from sokak import *
import kit as _kit, math as _m, numpy as np
if not hasattr(_kit,"_eski"):      # üçgen tutumu: dilim sayısı yarıçaptan (kiriş hatası ≤ 0,2 mm), boru yolunda doğrusal noktalar atılır
    _kit._eski = (_kit.torna, _kit.simit, _kit.kure, _kit.boru); HATA = 0.0002
    def _dil(rr, n, az=8): return min(n, max(az, int(_m.ceil(_m.pi/_m.acos(max(-1.,1-HATA/max(rr,HATA)))))))
    def _torna(prof, p, mat, r=(0,0,0), n=40, kapali=False, eksen=1): return _kit._eski[0](prof, p, mat, r, n if n <= 8 else _dil(max(a for a,_ in prof), n, 10), kapali, eksen)
    def _simit(RR, rr, p, mat, r=(0,0,0), n=48, m=14, bas=None, son=None): return _kit._eski[1](RR, rr, p, mat, r, n, _dil(rr, m, 6), bas, son)
    def _kure(rr, p, mat, r=(0,0,0), s=(1,1,1), n=24):
        k = max(6, min(14, _dil(rr, 28, 12)//2)); pr = [(_m.sin(_m.pi*i/k)*rr if 0 < i < k else 0., -_m.cos(_m.pi*i/k)*rr) for i in range(k+1)]; o = _kit._eski[0](pr, p, mat, r, _dil(rr, n, 10))
        for v in o.data.vertices: v.co = _kit.Vector((v.co.x*s[0], v.co.y*s[1], v.co.z*s[2]))
        return o
    def _boru(nok, rr, mat, n=10, yumusat=True, adim=8, kapali=False):
        P = [_kit.Vector(q) for q in nok]; n = _dil(rr, n, 6)
        if yumusat and len(P) > 2:
            yol = []
            for i in range(len(P) if kapali else len(P)-1):
                g = lambda k: P[k % len(P)] if kapali else P[max(0, min(len(P)-1, k))]
                a, b, c, d = g(i-1), g(i), g(i+1), g(i+2); yol += [0.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3) for u in [t/adim for t in range(adim)]]
            yol += [] if kapali else [P[-1]]; tut = [yol[0]]
            for i in range(1, len(yol)-1):
                e, f = (yol[i]-tut[-1]), (yol[i+1]-yol[i])
                if e.length > 1e-6 and f.length > 1e-6 and (e.angle(f) > _m.radians(5.5) or (yol[i+1]-tut[-1]).length > 0.10 and e.angle(f) > _m.radians(1.0)): tut.append(yol[i])
            P = tut+[yol[-1]]
        return _kit._eski[3](P, rr, mat, n, False, 1, kapali)
    _kit.torna, _kit.simit, _kit.kure, _kit.boru = _torna, _simit, _kure, _boru
from kit import *
from oda import boya, kumas, kumas_ag, kitap
W, D, H = 6.0, 6.0, 3.0; B_ = "/root/is/blender/buro/"
import bmalz as q2
CEV = q2.ahs("5c3520",0.44); CEVK = q2.ahs("452718",0.48); MESE = q2.ahs("8a5c36",0.44); PIR = q2.met("b48a3c",0.30); PIRE = q2.met("8f6e34",0.40)
YES = q2.emaye("5a7866",0.36,0.85); YESK = q2.emaye("4f5f4f",0.44,0.3); CELK = q2.met("9a9fa4",0.32); BAKE = q2.dz("1b1a1b",0.28,0.05); KREM = q2.boya2("d8c69c"); DUVK = q2.duvark(); AYN = q2.aynalik(); KLT = q2.ahs("4a2b1a",0.50,ken=0.05); PETROL = q2.lak("30595b"); SAC = q2.sac("6b786f"); LEV = q2.dz("d2ad5e",0.40,0.06); HARD = None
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
KORN = [(0,0),(0.115,0),(0.115,-0.016),(0.098,-0.022),(0.092,-0.040),(0.070,-0.060),(0.046,-0.086),(0.026,-0.112),(0.026,-0.130),(0,-0.146)]      # alttaki 16 mm'lik ince şerit bir ışık tekselinden dardı: komşu adanın ışığı kesik parlak çizgi yapıyordu
SUP = [(0,0),(0.026,0),(0.026,0.120),(0.020,0.134),(0.012,0.142),(0.010,0.156),(0,0.156)]
UST = [(0,0),(0.012,0.004),(0.022,0.018),(0.040,0.026),(0.044,0.038),(0.044,0.052),(0.036,0.060),(0,0.062)]
def lambri(p, r, u):
    """x boyunca u uzunluk, yüz +z'ye: süpürgelik, oturtma aynalar, kuşak, pirinç şerit"""
    with ic(p,r):
        kutu((u,1.0,0.012),(0,0.5,0.004),PETROL,pah=0,eksen=0); pervaz(SUP,u,(0,0,0.008),(0,0,0),CEVK); kutu((u,0.075,0.020),(0,0.957,0.016),PETROL,pah=0.002,eksen=0); kutu((u,0.075,0.020),(0,0.196,0.016),PETROL,pah=0.002,eksen=0)
        pervaz(UST,u,(0,0.995,0.0),(0,0,0),CEV); kutu((u,0.010,0.004),(0,0.984,0.027),CEVK,pah=0.001,eksen=0)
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
    grup("oda"); rn = random.Random(7)
    # duvarlar (krem badana), pencere ve kapı boşlukları
    with ic((0,0,D),(0,180,0)): cephe(W,0,H,[],DUVK)
    with ic((-W/2,0,D/2),(0,90,0)): cephe(D,0,H,[],DUVK)
    with ic((0,0,0)): cephe(W,0,H,[(-0.7,0.7,0.,2.3)],DUVK,kal=0.2)
    with ic((W/2,0,D/2),(0,-90,0)): cephe(D,0,H,[(-1.3,1.3,0.95,2.55)],DUVK,kal=0.42)
    # lambri
    lambri((0,0,D),(0,180,0),W); lambri((-W/2,0,D/2),(0,90,0),D); [lambri((s*1.89,0,0),(0,0,0),2.22) for s in (-1,1)]; [lambri((W/2,0,q),(0,-90,0),1.7) for q in (0.85,5.15)]
    [pervaz(KORN,u,p,r,q2.dz("c8b896",0.80,0.03,0.30)) for p,r,u in (((0,H-0.0,D),(0,180,0),W),((0,H,0),(0,0,0),W),((-W/2,H,D/2),(0,90,0),D),((W/2,H,D/2),(0,-90,0),D))]
    [pervaz([(0,0),(0.010,0.0),(0.020,0.012),(0.020,0.024),(0.010,0.036),(0,0.036)],u,p,r,CEV) for p,r,u in (((0,2.42,D),(0,180,0),W),((-W/2,2.42,D/2),(0,90,0),D),((0,2.42,0),(0,0,0),W),((W/2,2.72,D/2),(0,-90,0),D))]
    # kasetli tavan
    duzlem(W,D,(0,H,D/2),q2.tavan_(),(90,0,0)); 
    from ek import kirisler, sarkit; kirisler(); sarkit()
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
    with ic((0.98,1.28,0.0)): kutu((0.098,0.138,0.006),(0,0,0.003),PIR,pah=0.002,seg=2); kutu((0.085,0.125,0.010),(0,0,0.007),q2.dz('e2d5b0',0.34,0.04),pah=0.004,seg=3); [(torna([(0,0),(0.013,0),(0.013,0.003),(0.009,0.005),(0,0.005)],(q,0,0.0118),PIR,(90,0,0),n=20), boru([(q,0,0.012),(q,0.014,0.032)],0.0052,q2.dz('2a1d16',0.3),10,False)) for q in (-0.018,0.018)]; [vida((0,q,0.008),PIRE,0.004,(90,0,0)) for q in (-0.05,0.05)]
    from ek import zemin; zemin()
def pencere_():
    grup("oda")
    # söve (0,40 derin), kasa, haçlı kayıtlar, denizlik
    for s in (-1,1): kutu((0.42,1.60,0.040),(3.205,1.75,3.0+s*1.288),CEV,pah=0.004); kutu((0.034,1.72,0.125),(2.988,1.76,3.0+s*1.355),CEV,pah=0.008,seg=3); kutu((0.016,1.72,0.020),(2.968,1.76,3.0+s*1.395),CEV,pah=0.006)
    kutu((0.42,0.040,2.60),(3.205,2.532,3.0),CEV,pah=0.004); kutu((0.034,0.130,2.84),(2.988,2.610,3.0),CEV,pah=0.008,seg=3); kutu((0.062,0.034,2.96),(2.975,2.690,3.0),CEV,pah=0.010,seg=3); kutu((0.46,0.040,2.86),(3.17,0.965,3.0),MESE,pah=0.010,seg=3); kutu((0.030,0.070,2.76),(2.975,0.910,3.0),MESE,pah=0.006)
    for s in (-1,1): kutu((0.050,1.50,0.060),(3.33,1.75,3.0+s*1.235),CEV,pah=0.006)
    kutu((0.050,0.060,2.50),(3.33,2.480,3.0),CEV,pah=0.006); kutu((0.050,0.070,2.50),(3.33,1.022,3.0),CEV,pah=0.006); kutu((0.062,1.45,0.075),(3.325,1.75,3.0),CEV,pah=0.008,seg=3); kutu((0.046,0.040,2.44),(3.33,2.05,3.0),CEV,pah=0.006); [kutu((0.030,1.45,0.022),(3.335,1.75,3.0+q),CEV,pah=0.005) for q in (-0.62,0.62)]
    with ic((3.285,1.62,3.0),(0,-90,0)): kutu((0.030,0.11,0.010),(0.055,0,0.0),PIR,pah=0.003); boru([(0.055,0,0.004),(0.055,0,0.030),(0.055,-0.075,0.034)],0.006,PIR,10)
    from ek import sedir, perdeler; sedir(); perdeler(); grup("mob")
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
def ayna(s,p,**k):
    """kaplama aynalık: malzemeye parçanın ortasından ölçülen koordinat ve yarı boylar gider (kitap eşleme ve kakma için)"""
    o = kutu(s,p,AYN,eksen=1,**k); me = o.data; n = len(me.vertices); v = np.empty(n*3,np.float32); me.vertices.foreach_get("co",v); v = v.reshape(-1,3); me.attributes["loc"].data.foreach_set("vector",v[:,[1,0,2]].ravel()); a = me.attributes.new("yari",'FLOAT_VECTOR','POINT'); a.data.foreach_set("vector",np.tile(np.array([s[1]/2,s[0]/2,1.],np.float32),(n,1)).ravel()); return o
def cekmece_(w,h,p,mat,kulp=True,r=(0,0,0)):
    with ic(p,r):
        kutu((w,h,0.020),(0,0,0),mat,pah=0.004,seg=2)
        for a,b in (((w-0.05,0.010,0.008),(0,h/2-0.026)),((w-0.05,0.010,0.008),(0,-h/2+0.026)),((0.010,h-0.05,0.008),(-w/2+0.026,0)),((0.010,h-0.05,0.008),(w/2-0.026,0))): kutu(a,(b[0],b[1],0.012),mat,pah=0.004)
        if kulp: [torna([(0,0),(0.012,0),(0.012,0.003),(0.006,0.008),(0,0.010)],(s*0.048,0,0.010),PIR,(90,0,0),n=16) for s in (-1,1)]; boru([(-0.048,0,0.016),(-0.050,-0.022,0.026),(-0.030,-0.034,0.030),(0.030,-0.034,0.030),(0.050,-0.022,0.026),(0.048,0,0.016)],0.0042,PIR,10)
def ek_minder():
    from ek import minder2; minder2(0.46,0.44,0.050,(0,0.500,0),q2.dri("6e3524",0.46),q2.dri("4a2216",0.5),(3,3),7,0.004)
def masa_():
    grup("mob"); mz = 4.3
    # yönetici masası: tabla, deri sumen, iki kaide, ön perde
    kutu((2.20,0.034,1.00),(0,0.803,mz),q2.tabla(),pah=0.012,seg=4,eksen=0); kutu((2.14,0.022,0.94),(0,0.776,mz),CEVK,pah=0.006,seg=2)
    for s in (-1,1):
        with ic((s*0.80,0,mz)):
            kutu((0.52,0.66,0.86),(0,0.430,0),CEV,pah=0.004); kutu((0.56,0.10,0.90),(0,0.050,0),CEVK,pah=0.010,seg=3); [cekmece_(0.45,hh,(0,yy,0.436),CEV) for yy,hh in ((0.655,0.17),(0.475,0.17),(0.245,0.27))]
            for ry,zz,w_ in ((180,-0.432,0.40),):
                with ic((0,0.43,zz),(0,ry,0)): kutu((0.40,0.54,0.012),(0,0,0.004),CEV,pah=0.006); [kutu(a,(b[0],b[1],0.014),CEV,pah=0.006,seg=3) for a,b in (((0.42,0.020,0.016),(0,0.27)),((0.42,0.020,0.016),(0,-0.27)),((0.020,0.56,0.016),(-0.20,0)),((0.020,0.56,0.016),(0.20,0)))]; ayna((0.27,0.40,0.012),(0,0,0.012),pah=0.008)
            with ic((s*0.262,0.43,0),(0,s*90,0)):
                for q in (-0.205,0.205): ayna((0.34,0.52,0.010),(q,0,0.004),pah=0.006); [kutu(a,(q+b[0],b[1],0.012),CEV,pah=0.006,seg=3) for a,b in (((0.36,0.018,0.014),(0,0.26)),((0.36,0.018,0.014),(0,-0.26)),((0.018,0.54,0.014),(-0.17,0)),((0.018,0.54,0.014),(0.17,0)))]
    # ön perde döşemeye kadar iner (altından aydınlık parke görünüyordu); kaidelerle aynı süpürgelik
    kutu((1.10,0.665,0.022),(0,0.4225,mz-0.36),CEV,pah=0.004); kutu((1.10,0.10,0.050),(0,0.050,mz-0.360),CEVK,pah=0.010,seg=3); [ayna((0.30,0.53,0.010),(q,0.430,mz-0.373),pah=0.006) for q in (-0.36,0,0.36)]; [kutu(a,(q+b[0],0.430+b[1],mz-0.376),CEV,pah=0.005,seg=2) for q in (-0.36,0,0.36) for a,b in (((0.33,0.016,0.012),(0,0.270)),((0.33,0.016,0.012),(0,-0.270)),((0.016 if q >= 0 else 0.046,0.55,0.012),(-0.157 if q >= 0 else -0.171,0)),((0.016 if q <= 0 else 0.046,0.55,0.012),(0.157,0)))]
    cekmece_(0.96,0.085,(0,0.718,mz+0.470),CEV)
    # döner ahşap koltuk
    with ic((1.00,0,5.35),(0,35,0)):      # kalkarken kenara itilmiş: lambanın arkası boş, `geri` kadrajında kesik parça yok (arac/yerles.py)
        for i in range(4):
            a = math.tau*i/4+0.785; boru([(0,0.17,0),(math.cos(a)*0.12,0.155,math.sin(a)*0.12),(math.cos(a)*0.27,0.075,math.sin(a)*0.27)],0.024,KLT,12); torna([(0,0),(0.010,0),(0.022,0.012),(0.022,0.034),(0.010,0.046),(0,0.046)],(math.cos(a)*0.275,0.003,math.sin(a)*0.275),PIRE,n=18)
        silindir(0.034,0.09,(0,0.185,0),KLT,n=24); silindir(0.018,0.20,(0,0.31,0),CELK,n=20); kutu((0.24,0.028,0.24),(0,0.415,0),YESK,pah=0.006)
        o = kutu((0.50,0.045,0.48),(0,0.452,0),KLT,pah=0.018,seg=4); ek_minder()
        for s in (-1,1): boru([(s*0.225,0.46,-0.18),(s*0.262,0.60,-0.17),(s*0.262,0.715,-0.10)],0.017,KLT,12); boru([(s*0.262,0.668,-0.212),(s*0.262,0.690,-0.232),(s*0.262,0.715,-0.215),(s*0.264,0.724,-0.165),(s*0.272,0.730,-0.02),(s*0.262,0.735,0.16),(s*0.235,0.76,0.225)],0.024,KLT,14); kure(0.0246,(s*0.262,0.667,-0.211),KLT,n=22); torna([(0,-0.026),(0.011,-0.026),(0.013,-0.0245),(0.013,0.0245),(0.011,0.026),(0,0.026)],(s*0.262,0.688,-0.206),KLT,(0,0,90),n=20); boru([(s*0.215,0.46,0.20),(s*0.225,0.75,0.235),(s*0.215,1.02,0.285)],0.019,KLT,12); boru([(s*0.225,0.47,0.02),(s*0.262,0.71,0.03)],0.012,KLT,10,False)
        boru([(-0.225,1.02,0.283),(-0.12,1.055,0.315),(0,1.065,0.322),(0.12,1.055,0.315),(0.225,1.02,0.283)],0.034,KLT,14); [boru([(q,0.47,0.215),(q*1.02,0.75,0.262),(q*0.98,1.04,0.305)],0.0095,KLT,10) for q in (-0.15,-0.09,-0.03,0.03,0.09,0.15)]
def dolaplar_():
    # çelik dosya dolapları (sol ortadaki çekmece ayrı grup)
    for x in (-2.5,2.5):
        grup("mob")
        with ic((x,0,5.55),(0,180,0)):
            [(kutu((0.012,1.36,0.60),(s*0.294,0.71,0),SAC,pah=0.003), kutu((0.006,1.18,0.46),(s*0.300,0.71,0.0),SAC,pah=0.0028,seg=3), kutu((0.005,1.08,0.36),(s*0.3035,0.71,0.0),SAC,pah=0.0022,seg=3), [kutu((0.004,0.007,0.20),(s*0.3065,1.12+q*0.024,0.0),q2.dz('20241f',0.7),pah=0.001) for q in range(4)]) for s in (-1,1)]; kutu((0.612,0.024,0.626),(0,1.388,0.0),SAC,pah=0.008,seg=4); kutu((0.60,1.36,0.010),(0,0.71,-0.294),SAC,pah=0.002); kutu((0.56,0.05,0.54),(0,0.028,-0.01),YESK,pah=0.003); kutu((0.58,0.05,0.58),(0,0.062,0),SAC,pah=0.003)
            for yy in (0.142,0.560,0.980): kutu((0.576,0.014,0.02),(0,yy,0.29),SAC,pah=0.002)
            for i in range(3):
                yy = 0.35+i*0.42
                if x < 0 and i == 1: kutu((0.57,0.40,0.012),(0,yy,-0.20),z.duz("0c0d0c",0.9),pah=0); [kutu((0.012,0.03,0.50),(s*0.27,yy-0.13,0.02),CELK,pah=0.002) for s in (-1,1)]; continue
                ac_ = 0.055 if (x < 0 and i == 2) else 0.030 if (x > 0 and i == 1) else 0.0
                with ic((0,yy,0.300+ac_)): on_yuz(i+(3 if x > 0 else 0))
                if ac_: kutu((0.50,0.300,ac_+0.02),(0,yy-0.015,0.290+ac_/2-0.012),YESK,pah=0.002); [kutu((0.44,0.012,0.006),(0,yy+0.140+0.004*(q%2),0.282+q*0.015),z.karton(h_),(rn_*3,0,0),pah=0.001,seg=1) for q,(h_,rn_) in enumerate((('c9a45a',1),('b8785a',-1),('9fae8a',2)))]
    grup("cekmece")      # yerel: ön yüz -z'ye bakar, (0,0) çekmecenin ortası
    with ic((0,0,0.010),(0,180,0)):
        with ic((0,0,0.020)): on_yuz()
        kutu((0.50,0.010,0.50),(0,-0.165,-0.24),YESK,pah=0.002); [kutu((0.008,0.24,0.50),(s*0.25,-0.05,-0.24),YESK,pah=0.002) for s in (-1,1)]; kutu((0.50,0.24,0.008),(0,-0.05,-0.49),YESK,pah=0.002); rn = random.Random(4)
        for i in range(15): h_ = rn.choice(("c9a45a","c09a50","b98f48","d0ae68","9fae8a","b8785a")); kutu((0.44,0.245+rn.uniform(-.012,.012),0.010),(rn.uniform(-.008,.008),-0.035,-0.045-i*0.0285),z.karton(h_),(rn.uniform(-7,3),0,0),pah=0.001,seg=1); kutu((0.085,0.022,0.0012),(-0.15+(i%4)*0.10,0.096,-0.045-i*0.0285),z.kagit("ece4d0"),(rn.uniform(-7,3),0,0),pah=0)
def on_yuz(no=1):
    kutu((0.556,0.392,0.020),(0,0,-0.010),SAC,pah=0.006,seg=4); kutu((0.490,0.326,0.007),(0,0,0.001),SAC,pah=0.0032,seg=3)
    from ek2 import duz_gor; bl = ((no%3)*341/1024,(340+(no//3)*170)/1024,((no%3)*341+341)/1024,(340+(no//3)*170+170)/1024)
    with ic((0,0.080,0.005)): kutu((0.132,0.070,0.005),(0,0,0),PIRE,pah=0.0018); duz_gor(0.108,0.052,(0,0,0.0031),q2.gor('kunye','kunye',0.85),kutu_=bl); [vida((s*0.0595,0,0.0024),PIR,0.0030,(90,0,0)) for s in (-1,1)]
    with ic((0,-0.03,0.004)): [torna([(0,0),(0.0165,0),(0.0165,0.004),(0.010,0.007),(0,0.008)],(s*0.076,0,0),PIR,(90,0,0),n=22) for s in (-1,1)]; boru([(-0.076,0,0.006),(-0.076,-0.008,0.032),(-0.052,-0.012,0.040),(0.052,-0.012,0.040),(0.076,-0.008,0.032),(0.076,0,0.006)],0.0098,PIR,14)
def esya_():
    grup("esya"); rn = random.Random(11); K = lambda *a, **k: kutu(*a, **k)
    from ek2 import masaustu; masaustu(); grup("esya")
    # telefon yok: hat ayrı sahnede; radyo (sol dolap)
    with ic((-2.5,1.400,5.55),(0,180,0)):
        R_ = z.ahsap("6a3a1e",0.2,0.55,0.15); bm = bmesh.new(); nn = 22; pr = [(-0.19,0.012),(0.19,0.012),(0.19,0.19)]+[(0.19-0.05*(1-math.cos(q)),0.19+0.05*math.sin(q)) for q in [math.pi/2*i/6 for i in range(1,7)]]+[(-0.19+0.05*(1-math.cos(q)),0.19+0.05*math.sin(q)) for q in [math.pi/2*i/6 for i in range(6,0,-1)]]+[(-0.19,0.19)]
        bm.free(); levha(pr,0.19,(0,0,0),R_,pah=0.004,eksen=0); [K((0.05,0.012,0.17),(s*0.14,0.006,0),CEVK,pah=0.003) for s in (-1,1)]
        K((0.195,0.150,0.006),(-0.072,0.120,0.096),kumas("a88a54",None,dok=250.,tuyk=0.05),pah=0.002); [K((0.195,0.006,0.010),(-0.072,0.062+i*0.029,0.099),R_,pah=0.002) for i in range(5)]; K((0.205,0.010,0.012),(-0.072,0.040,0.098),PIR,pah=0.002)
        kd = z._bir("kadran",lambda m: m.son(z.hx("e8b860"),0.2,0.,isik=z.hx("ffb040"),isikg=1.6)); K((0.105,0.060,0.004),(0.105,0.170,0.096),PIR,pah=0.002); K((0.092,0.047,0.002),(0.105,0.170,0.0985),kd,pah=0); [K((0.0012,0.012 if i%5 else 0.020,0.0006),(0.066+i*0.0052,0.170,0.0998),BAKE,pah=0) for i in range(16)]; K((0.0016,0.040,0.0008),(0.118,0.170,0.1001),z.duz("a01818",0.4),pah=0)
        for xx,yy,rr in ((0.075,0.090,0.019),(0.138,0.090,0.019)): torna([(0,0),(rr,0),(rr,0.004),(rr*0.86,0.010),(rr*0.82,0.022),(rr*0.5,0.025),(0,0.025)],(xx,yy,0.095),z.duz("2a1810",0.25),(90,0,0),n=30); simit(rr*1.12,0.0018,(xx,yy,0.096),PIR,(90,0,0),n=30,m=6)
        boru([(0.12,0.22,-0.07),(0.19,0.42,-0.075)],0.0022,CELK,8,False); boru([(0.19,0.42,-0.075),(0.224,0.52,-0.077)],0.0013,CELK,6,False); kure(0.004,(0.224,0.523,-0.077),CELK,n=10)
    with ic((-2.72,1.400,5.44),(0,170,0)): [kitap((0,0.014+i*0.030,0),(0.16-i*0.006,0.027,0.22),h_,(0,r_,0)) for i,(h_,r_) in enumerate((("3a2a4a",0),("7a2e26",7),("2f4a3a",-5)))] if False else None
    # sağ dolap: paşa kılıcı saksısı (oyuncunun ilk karesinde Nihat'ın şapkasının arkasında kalır, yaprağı tüy gibi çıkmaz)
    with ic((2.56,1.400,5.55)):
        torna([(0,0),(0.105,0),(0.115,0.010),(0.150,0.215),(0.166,0.225),(0.168,0.250),(0.150,0.254),(0.138,0.225),(0,0.215)],(0,0,0),z.duz("8a4a2e",0.7,gur=0.2),n=44); torna([(0,0.002),(0.150,0.002),(0.165,0.018),(0.160,0.020),(0.146,0.008),(0,0.008)],(0,0,0),z.duz("7a4028",0.7),n=44); torna([(0,0.222),(0.139,0.218)],(0,0,0),z.duz("20140c",0.95,gur=0.4,kab=0.004,ol=70.),n=30)
        yp = z._bir("kilic",lambda m: m.son(m.kar(m.ara(m.gur(m.olc(m.loc,(26.,1.4,1.4)),1.,4,0.7),0.42,0.58),z.hx("2c4a22"),z.hx("6f8a4a")),0.42,0.,m.gur(m.loc,40.,3),0.0006,bevel=0.))
        for i in range(13):
            a = i*2.399; r0 = 0.018+0.075*math.sqrt(i/13); L_ = rn.uniform(0.13,0.24); eg = rn.uniform(0.05,0.13); bm = bmesh.new(); hal = []; nk = 12; bu = rn.uniform(-.7,.7)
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
    from ek3 import saat_, duvarlar; saat_(); duvarlar(); grup("esya")
    # duvar haritası (kapının batısı): pirinç köşeli çerçeve, renkli iğneler ve kırmızı ip
    with ic((-1.87,1.74,0.0)):
        cerceve(1.62,1.03,CEV,0.045); o = duzlem(1.56,0.988,(0,0,0.012),resim("harita","duvar_haritasi.png",None,0.75)); resuv(o,lambda c: (c[0]/1.56+0.5,c[1]/0.988+0.5)); hx_ = lambda lo,la: ((140+2720*(lo+180)/360)/3000*1.56-0.78, 0.494-(230+1360*(90-la)/180)/1900*0.988); ig = [hx_(*q) for q in ((29,41),(31,30),(23,38),(12.5,42),(-1.5,51),(2.3,48.8),(-75,24),(37,55),(-80,28))]
        for i,(a,b) in enumerate(ig): kure(0.0085,(a,b,0.026),z.duz(("c02020","1f5fae","d9a01c","2a8a4a")[i%4],0.2,gur=0.02),n=14); boru([(a,b,0.012),(a,b,0.024)],0.0012,CELK,5,False)
        for (a,b),(c,d_) in zip(ig,ig[1:]): kablo((a,b,0.019),(c,d_,0.019),0.010,0.0011,6) if False else boru([(a,b,0.020),((a+c)/2,(b+d_)/2-0.010,0.018),(c,d_,0.020)],0.0011,kumas("b01c1c"),5)
    # çerçeveler: Form Z-1, Ayın Memuru
    with ic((0,1.95,D-0.004),(0,180,0)): cerceve(0.82,1.02,PIR,0.050,True); K((0.72,0.92,0.004),(0,0,0.006),z.duz("d8cba6",0.85),pah=0); K((0.64,0.84,0.002),(0,0,0.0095),z.duz("ede4ca",0.85,gur=0.06),pah=0); [K((0.50-0.10*(i == 5),0.0035,0.0004),(-0.05*(i == 5),0.08-i*0.055,0.0108),z.duz("6d675c",0.9),pah=0) for i in range(6)]; torna([(0,0),(0.052,0),(0.060,0.004),(0.056,0.009),(0.040,0.007),(0.038,0.010),(0,0.010)],(0.2,-0.33,0.0105),z.duz("8c1418",0.25,gur=0.1),(90,0,0),n=26); [K((0.026,0.12,0.0008),(0.2+s*0.018,-0.385,0.0112),z.duz("7a1216",0.4),(0,0,s*9),pah=0) for s in (-1,1)]
    EBEVEYN.append(EBEVEYN[-1]@T((-2.36,1.95,D-0.004))@R(0,180,0)@Matrix.Scale(0.94,4))
    cerceve(0.52,0.64,CEV,0.040); K((0.45,0.57,0.003),(0,0,0.006),z.duz("d8cba6",0.85),pah=0); portre(); K((0.20,0.038,0.006),(0,-0.36,0.010),LEV,pah=0.002)
    EBEVEYN.pop()
def portre():
    """siluet büst: vesikalık havasında, sepya"""
    duzlem(0.36,0.47,(0,0,0.0085),z._bir("fon",lambda m: m.son(m.kar(m.ara(m.gur(m.loc,4.,4),0.3,0.7),z.hx("6e5a3c"),z.hx("a58d62")),0.5,0.))); sl = z.duz("1c140c",0.55,gur=0.2); om = [(-0.150,-0.235),(0.150,-0.235),(0.146,-0.150),(0.120,-0.105),(0.060,-0.075),(0.036,-0.055),(0.034,-0.030)]+[(0.062*math.cos(q)*1.0,0.045+0.080*math.sin(q)) for q in [-0.9+(math.pi+1.8)*i/22 for i in range(23)]]+[(-0.034,-0.030),(-0.036,-0.055),(-0.060,-0.075),(-0.120,-0.105),(-0.146,-0.150)]; levha(om,0.003,(0,0,0.0105),sl,pah=0,eksen=0); levha([(-0.095,0.098),(0.095,0.092),(0.090,0.104),(0.055,0.112),(0.048,0.158),(0.0,0.166),(-0.048,0.160),(-0.055,0.114),(-0.090,0.110)],0.004,(0,0,0.0115),sl,pah=0,eksen=0); levha([(-0.020,-0.075),(0.020,-0.075),(0.006,-0.100),(0.012,-0.180),(0,-0.200),(-0.012,-0.180),(-0.006,-0.100)],0.003,(0,0,0.0125),z.duz("6a1a1a",0.6),pah=0,eksen=0)
def arkalik(w,h,b,z0,mat):
    """çerçevenin arka tahtası: yalnız resmin kenarında görünen şerit (ortası resmin arkasında kalır, atlası yer)"""
    bm = bmesh.new(); D_ = [[bm.verts.new((s*(w/2-i),t*(h/2-i),z0)) for s,t in ((-1,-1),(1,-1),(1,1),(-1,1))] for i in (0,b)]; [bm.faces.new((D_[0][i],D_[0][(i+1)%4],D_[1][(i+1)%4],D_[1][i])) for i in range(4)]; return ekle(bm,mat,duz=True,eksen=0,ad="arkalik")
def cerceve(w,h,mat,k,suslu=False):
    pr = [(0,0),(0.026,0),(0.030,0.010),(0.022,0.018),(0.024,0.030),(0.012,k),(0,k)]
    for u,p,r in ((w,(0,-h/2,0),(0,0,0)),(w,(0,h/2,0),(0,0,180)),(h,(-w/2,0,0),(0,0,-90)),(h,(w/2,0,0),(0,0,90))): pervaz(pr,u,p,r,mat)
    arkalik(w,h,0.075,0.004,CEVK)
    if suslu: [torna([(0,0),(0.030,0),(0.034,0.006),(0.020,0.014),(0.010,0.012),(0,0.018)],(a*(w/2-0.022),b*(h/2-0.022),0.024),mat,(90,0,0),n=24) for a in (-1,1) for b in (-1,1)]
def askilik_():
    from ek3 import aski, semsiyelik; aski(); semsiyelik()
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
def hareketli_():
    # yerel merkezler oyundaki düğümlerin merkezleri
    grup("damga"); torna([(0,0),(0.036,0),(0.037,0.004),(0.036,0.018),(0.028,0.024),(0.012,0.030),(0.010,0.040),(0.013,0.060),(0.019,0.085),(0.022,0.108),(0.019,0.126),(0.010,0.136),(0,0.138)],(0,0,0),CEV,n=36); torna([(0.0362,0.006),(0.0385,0.010),(0.0362,0.014)],(0,0,0),PIR,n=36)
    grup("kol"); boru([(0,0,0),(0,0.19,0)],0.0075,CELK,14,False); _kit._eski[0]([(0,0.176)]+[(0.0215*math.sin(math.pi*(i/18))**0.82*(0.86+0.14*i/18),0.206-0.030*math.cos(math.pi*i/18)) for i in range(1,18)]+[(0,0.236)],(0,0,0),q2.dz("a01818",0.20,0.03),(0,0,0),32); torna([(0.0095,0.166),(0.0125,0.168),(0.0125,0.176),(0.0095,0.179)],(0,0,0),PIR,n=24); silindir(0.013,0.020,(0,0,0),PIRE,(0,0,90),20)
    from ek3 import halka_, takvim_, kurucu_; halka_(); takvim_(); kurucu_()
    grup("dosya"); kutu((0.36,0.003,0.26),(0,-0.013,0),z.karton("c29a50"),pah=0.0008); [kutu((0.335,0.0016,0.238),(0.004*math.sin(i*2.1),-0.010+i*0.0020,0.003*math.cos(i*1.7)),z.kagit("ece2c8"),(0,1.4*math.sin(i*3.),0),pah=0) for i in range(9)]; kutu((0.36,0.003,0.26),(0,0.0105,0),z.karton("c9a45a"),(0,0,0.6),pah=0.0008); kutu((0.20,0.0008,0.046),(0,0.0135,-0.05),z.duz("a01c20",0.6),pah=0); kutu((0.366,0.030,0.014),(0,0,0.075),z.duz("6d1a1c",0.7),pah=0.002)
    from ek2 import kapsul_; grup("kapsul"); kapsul_()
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
YER = {"cita":(3.02,2.4,3.0,0),"cekmece":(-2.5,0.77,5.24,0),"damga":(0.98,0.82,3.95,0),"kol":(-0.92,0.852,4.66,0),"saathalka":(-2.97+0.03,2.2,3.0,90),"takvim":(-2.985,1.75,4.5,90),"kurucu":(-1.50,1.95,5.996,180),"dosya":(-0.45,0.8375,4.15,0),"kapsul":(-0.62,0.98,4.66,0),"kure":(2.3,1.1,1.5,0)}
def hepsi():
    for f in (kabuk_,pencere_,masa_,dolaplar_,esya_,askilik_,hareketli_): f()
    from ek4 import yerde; yerde()
    kure_uv(GRUP["kure"][0])
# ---- pisir3 ayarları: zemin adası, göz noktaları (yürünen yer; ayrıca alçak/yüksek bakış), UV yoğunluğu
ZEMIN = (-3.07,-0.12,6.14)
GOZ = [(x,y,zz) for y in (1.62,1.05,2.05) for x in (-2.6,-1.5,-0.4,0.7,1.8,2.4) for zz in (0.35,1.2,2.2,3.2)]+[(x,y,zz) for y in (1.62,1.15,2.0) for x,zz in ((-1.75,4.3),(-1.6,5.6),(-0.6,5.55),(0.1,5.3),(0.7,5.6),(1.6,5.5),(1.6,4.4),(-2.2,4.7))]+[(0,1.62,-0.8),(0,1.62,0.0),(-0.4,0.55,2.6),(0.6,0.55,2.2),(1.6,0.6,3.6),(-1.8,0.6,3.6),(0,0.7,5.5)]
AGIRLIK = {"ayna":1.9,"boya2":0.50,"dzd9cfb4":0.55,"dz30595b":0.72,"tabla":1.75,"sac":0.80,"gorsirt":1.3,"gormercek":2.4,"gornot":1.8,"gorp_bakim":2.0,"gorp_basinc":2.0,"dzc3b795":0.8,"emayec3b795":0.75,"ahs6e4326":0.8,"ahs63391f":0.62,"ahs4a2a18":0.62,"gormantar":0.9,"gorp_":1.7,"gortus":2.0,"gorgosterge":2.0,"gortelefon":2.2,"gorkunye":1.6,"gorpano":1.7,"gorkagit":2.5,"gorform":1.6,"gorsaat":1.4,"gorsema":1.25,"gorfoto":1.2,"gorbelge":1.3,"gorgravur":1.0,"resimharita":1.0,"kum78202a":0.62,"kumcfc0a0":0.5,"isil":0.8,"zumrut":1.3,"emaye677a66":0.72,"ahs5c3520":1.12,"kumb07c26":0.85}
