# araz.py — top dökümhanesi: modelleme takımının eki (kit.py üstüne). Godot düzeni: x sağ, y yukarı, -z ileri.
# Her noktaya üç ek koordinat yazılır:  yer  = topun kendi yerel konumu (is, yağ, aşınma buna göre)
#                                       lif  = parçanın kendi ekseni (x boyunca damar), merkezli
#                                       cev  = (açı rad, boyca m, yarıçap) tornada ve boruda; köşe başına (dikişsiz)
import sys
for _q in ('/root/is/blender/garaj','/root/is/blender/sokak','/root/is/blender/toplar'):
    if _q not in sys.path: sys.path.insert(0,_q)
import bpy, bmesh, math, random
import numpy as np
from mathutils import Matrix, Vector, noise
import kit
from kit import C4, EBEVEYN, GRUP, R, T, ic, grup, keskin
RND = kit.RND; TAU = math.tau; NS = noise.noise; NV = noise.noise_vector
KOK = [Matrix.Identity(4)]        # yer koordinatının sıfırı
ONEM = [1.0]                      # doku yoğunluğu ağırlığı (UV)
class kok:
    """with kok(): bundan sonra kurulan parçaların 'yer'i bu çerçeveye göre"""
    def __enter__(s): KOK.append(EBEVEYN[-1].copy())
    def __exit__(s,*a): KOK.pop()
class onem:
    def __init__(s,k): s.k = k
    def __enter__(s): ONEM.append(ONEM[-1]*s.k)
    def __exit__(s,*a): ONEM.pop()
_cev = [None]                     # torna/boru köşe koordinatı üreteci
def ekle(bm, mat, p=(0,0,0), r=(0,0,0), duz=False, eksen=None, ad="p", cev=None, uvm=None):
    bm.normal_update(); bm.verts.index_update(); co = [v.co.copy() for v in bm.verts]
    a = np.array(co); mn, mx = a.min(0), a.max(0); b = mx-mn
    if eksen is None: eksen = int(np.argmax(b))
    s = [eksen,(eksen+1)%3,(eksen+2)%3]; of = np.array([RND.uniform(-20,20) for _ in range(3)]); rn = RND.random()
    me = bpy.data.meshes.new(ad); cv = None
    if cev is not None:           # yüz köşesi başına (açı, boy, r): bm yüz sırasına göre
        cv = [cev(f,l) for f in bm.faces for l in f.loops]
    ug = [abs(f.normal[eksen]) for f in bm.faces for l in f.loops]        # yüz damara dik mi: baş kesit (yıl halkası) 1
    um = [uvm(f,l) for f in bm.faces for l in f.loops] if uvm is not None else None      # metre cinsinden şerit açılım (pisir.py paketler)
    bm.to_mesh(me); bm.free()
    M_ = EBEVEYN[-1] @ T(p) @ R(*r); Y = KOK[-1].inverted() @ M_; N = np.array(Y)
    lif = (a-(mn+mx)/2)[:,s]; yer = a @ N[:3,:3].T + N[:3,3]
    for n,v in (("loc",a[:,s]+of),("lif",lif),("yer",yer)):
        t = me.attributes.new(n,'FLOAT_VECTOR','POINT'); t.data.foreach_set("vector",np.asarray(v,np.float32).ravel())
    t = me.attributes.new("rnd",'FLOAT','POINT'); t.data.foreach_set("value",[rn]*len(a))
    t = me.attributes.new("onem",'FLOAT','POINT'); t.data.foreach_set("value",[ONEM[-1]]*len(a))
    t = me.attributes.new("ucg",'FLOAT','CORNER'); t.data.foreach_set("value",ug)
    if cv: t = me.attributes.new("cev",'FLOAT_VECTOR','CORNER'); t.data.foreach_set("vector",np.array(cv,np.float32).ravel())
    if um: t = me.attributes.new("uvm",'FLOAT_VECTOR','CORNER'); t.data.foreach_set("vector",np.array([(a_,b_,1.) for a_,b_ in um],np.float32).ravel())
    me.materials.append(mat); me.polygons.foreach_set("use_smooth",[not duz]*len(me.polygons))
    o = bpy.data.objects.new(ad,me); bpy.context.scene.collection.objects.link(o); o.matrix_world = C4 @ M_
    GRUP.setdefault(kit._aktif[0],[]).append(o); return o
kit.ekle = ekle
from kit import *
from kit import _pah
kit.ekle = ekle
# ------------------------------------------------------------------ biçim
def salla(o, gen, sik, tohum=0., kilit=None):
    """elle işlenmiş: noktaları düşük sıklıklı gürültüyle oynat (m, 1/m)"""
    f = Vector((tohum*3.1,tohum*7.7,tohum*1.3))
    for v in o.data.vertices:
        k = 1. if kilit is None else kilit(v.co)
        v.co += NV(v.co*sik+f)*gen*k
    return o
BAK_SAY = []                      # recalc'in ters bıraktığı, "bak" ile düzeltilen yüzeyler
def torna2(prof, p, mat, r=(0,0,0), n=64, kapali=False, aci=30, faz=math.pi/2, dv=None, alt=1.0, bak=None):
    """torna + cev koordinatı. bak: "ic" = yüzler eksene baksın (namlu içi, delik), "dis" = eksenden dışa (namlu gövdesi; açık yüzeyde recalc şansa kalır), "ust" = +y yönüne baksın (su, barut yüzeyi). dv(açı,y,r)->r: çevre boyunca biçim"""
    bm = bmesh.new(); hal = []; idx = {}
    for k_,(rr,y) in enumerate(prof):
        if rr < 1e-5: v = bm.verts.new((0,y,0)); idx[v] = (None,y,0.,k_); hal.append([v])
        else:
            h = []
            for i in range(n):
                t = faz+TAU*i/n; q = rr if dv is None else dv(t,y,rr); v = bm.verts.new((math.cos(t)*q,y,math.sin(t)*q)); idx[v] = (i,y,rr,k_); h.append(v)
            hal.append(h)
    s = 0.; boy = []
    for k,(rr,y) in enumerate(prof):
        if k: s += math.hypot(rr-prof[k-1][0],y-prof[k-1][1])
        boy.append(s)
    boy.append(s+math.hypot(prof[0][0]-prof[-1][0],prof[0][1]-prof[-1][1])); Rm = max(1e-3,sum(q[0] for q in prof)/len(prof)*0.35+max(q[0] for q in prof)*0.65); yt = {}
    cift = list(zip(range(len(hal)),range(1,len(hal))))+([(len(hal)-1,0)] if kapali else [])
    for ia,ib in cift:
        a,b = hal[ia],hal[ib]
        if len(a) == 1 and len(b) == 1: continue
        for i in range(n):
            j = (i+1)%n
            if len(a) == 1: f = bm.faces.new((a[0],b[i],b[j]))
            elif len(b) == 1: f = bm.faces.new((a[i],b[0],a[j]))
            else: f = bm.faces.new((a[i],b[i],b[j],a[j]))
            yt[f] = (i,ia)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    if bak is None and not kapali and max(prof[0][0],prof[-1][0]) > 1e-5: bak = "dis"      # ucu açık torna: yön şansa kalmasın (F1)
    if bak:
        bm.normal_update(); top_ = 0.
        for f in bm.faces: c = f.calc_center_median(); top_ += f.calc_area()*(f.normal.y if bak == "ust" else (1. if bak == "dis" else -1.)*(f.normal.x*c.x+f.normal.z*c.z)/max(1e-6,math.hypot(c.x,c.z)))
        if top_ < 0: bmesh.ops.reverse_faces(bm,faces=bm.faces); bm.normal_update(); BAK_SAY.append((bak,round(max(q[0] for q in prof),3)))
    def cev(f,l):
        i0,_ = yt.get(f,(0,0)); i,y,rr,_ = idx[l.vert]
        t = i0+0.5 if i is None else (i if i >= i0 else i+n)
        return (faz+TAU*t/n,y,rr)
    def uvm(f,l):
        i0,ia = yt.get(f,(0,0)); i,y,rr,k = idx[l.vert]; t = i0+0.5 if i is None else (i if i >= i0 else i+n); w = TAU*t/n-math.pi; w = w if abs(w) < 1.9 else math.copysign(1.9+(abs(w)-1.9)*alt,w)      # alt < 1: görünmeyen karın dokuda dar
        return (w*Rm,boy[len(prof)] if (kapali and ia == len(prof)-1 and k == 0) else boy[k])
    bm.faces.index_update(); return keskin(ekle(bm,mat,p,r,eksen=1,ad="torna",cev=cev,uvm=uvm),aci)
def boru2(nok, rr, mat, n=10, adim=8, kapali=False, yumusat=True, uc=True, dv=None, ad="boru"):
    """boru + cev (açı, boyca metre, r). rr sayı ya da f(t 0..1)"""
    P = [Vector(q) for q in nok]; yol = []
    if yumusat and len(P) > 2:
        for i in range(len(P) if kapali else len(P)-1):
            g = lambda k: P[k%len(P)] if kapali else P[max(0,min(len(P)-1,k))]
            a,b,c,d = g(i-1),g(i),g(i+1),g(i+2)
            for t in range(adim): u = t/adim; yol.append(0.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
        if not kapali: yol.append(P[-1])
    else: yol = P
    bm = bmesh.new(); hal = []; L = len(yol); on = None; bo = [0.]; idx = {}
    for i in range(1,L): bo.append(bo[-1]+(yol[i]-yol[i-1]).length)
    top = bo[-1] or 1.
    for i,q in enumerate(yol):
        t = ((yol[(i+1)%L]-yol[i-1]) if kapali else (yol[min(i+1,L-1)]-yol[max(i-1,0)])).normalized()
        if on is None:
            on = t.cross(Vector((0,1,0))); on = t.cross(Vector((1,0,0))) if on.length < 0.05 else on
        on = (on-t*on.dot(t)).normalized(); bi = t.cross(on); rq = rr(bo[i]/top) if callable(rr) else rr; h = []
        for k in range(n):
            a = TAU*k/n; e = rq if dv is None else dv(a,bo[i],rq); v = bm.verts.new(q+(on*math.cos(a)+bi*math.sin(a))*e); idx[v] = (k,bo[i],rq); h.append(v)
        hal.append(h)
    yt = {}; son = bo[-1]+(yol[0]-yol[-1]).length
    for ia,(a,b) in enumerate(list(zip(hal,hal[1:]))+([(hal[-1],hal[0])] if kapali else [])):
        for k in range(n): f = bm.faces.new((a[k],a[(k+1)%n],b[(k+1)%n],b[k])); yt[f] = (k,ia == L-1)
    if not kapali and uc: bm.faces.new(hal[0][::-1]); bm.faces.new(hal[-1])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    def cev(f,l):
        k0,ss = yt.get(f,(0,False)); k,s,rq = idx[l.vert]; k = k if k >= k0 else k+n
        return (TAU*k/n, son if ss and s == 0. else s, rq)
    r0 = max(q[2] for q in idx.values())
    def uvm(f,l):
        if f not in yt: q = l.vert.co-f.calc_center_median(); n_ = f.normal; e = n_.orthogonal().normalized(); return (q.dot(e)-9-r0*3*(0 if idx[l.vert][1] == 0. else 1),q.dot(n_.cross(e))-9)
        c = cev(f,l); return (c[0]*r0,c[1])
    return ekle(bm,mat,ad=ad,cev=cev,uvm=uvm)
def kalas(s, p, mat, r=(0,0,0), pah=0.012, yuv=0.35, ham=0.004, n=None, tohum=None, uc=True, incel=(1.,1.), eg=None):
    """elle yontulmuş kiriş: en uzun kenar boyunca kesit süpürülür; köşe pahı ve yüz istasyondan istasyona oynar. eg(t)->(dy,dz) eğrilik"""
    e = max(range(3),key=lambda i:s[i]); a,b = (e+1)%3,(e+2)%3; L,A,B = s[e],s[a]/2,s[b]/2; rng = random.Random(tohum if tohum is not None else RND.random())
    n = n or max(1,int(round(L/0.35))); pah = min(pah,A*0.45,B*0.45); bm = bmesh.new(); hal = []; f0 = rng.uniform(-50,50)
    def g(k,t): return NS(Vector((t*L*1.7+f0,k*7.3,f0*0.3)))
    st = [0.]+[i/n for i in range(1,n)]+[1.]
    st = [0.,min(0.02,pah*0.8/L)]+st[1:-1]+[1-min(0.02,pah*0.8/L),1.] if uc else st
    for q,t in enumerate(st):
        ucta = uc and q in (0,len(st)-1); k_ = 1-(pah*0.8/max(A,B) if ucta else 0.); inA = 1+(incel[0]-1)*t; inB = 1+(incel[1]-1)*t; h = []
        dA = [A*inA*k_-(pah*0.8*(1-A/max(A,B)) if ucta else 0.)+ham*g(3+i,t) for i in range(2)]; dB = [B*inB*k_-(pah*0.8*(1-B/max(A,B)) if ucta else 0.)+ham*g(5+i,t) for i in range(2)]
        ey,ez = eg(t) if eg else (0.,0.)
        for ci,(sa,sb) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
            c = pah*(1+yuv*1.6*g(11+ci,t)); x,y = dA[0 if sa > 0 else 1],dB[0 if sb > 0 else 1]
            iki = [(sa*x,sb*(y-c)),(sa*(x-c),sb*y)]
            if sa*sb < 0: iki.reverse()
            for u,v in iki: w = [0,0,0]; w[e] = (t-0.5)*L; w[a] = u+ey; w[b] = v+ez; h.append(bm.verts.new(w))
        hal.append(h)
    ix = {v:(q,k) for q,h in enumerate(hal) for k,v in enumerate(h)}; yt = {}; CV = [0.]; P0 = hal[len(hal)//2]
    for k in range(8): CV.append(CV[-1]+(P0[(k+1)%8].co-P0[k].co).length)
    for q,(h,j) in enumerate(zip(hal,hal[1:])):
        for k in range(8): yt[bm.faces.new((h[k],h[(k+1)%8],j[(k+1)%8],j[k]))] = k
    bm.faces.new(hal[0][::-1]); bm.faces.new(hal[-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    def uvm(f,l):
        q,k = ix[l.vert]
        if f not in yt: return (l.vert.co[a]-9-(0 if q == 0 else 3*A+0.1),l.vert.co[b]-9)
        k0 = yt[f]; return (CV[k if k >= k0 else k+8],l.vert.co[e])
    return keskin(ekle(bm,mat,p,r,eksen=e,ad="kalas",uvm=uvm),50)
def levha2(nok, kal, p, mat, r=(0,0,0), pah=0.006, eksen=None, seg=1, aci=45):
    """xy çokgeni, z kalınlık; pah tek kademe (oyun ağı)"""
    bm = bmesh.new(); vs = [bm.verts.new((x,y,-kal/2)) for x,y in nok]; f = bm.faces.new(vs)
    g = bmesh.ops.extrude_face_region(bm,geom=[f]); bmesh.ops.translate(bm,verts=[v for v in g["geom"] if isinstance(v,bmesh.types.BMVert)],vec=(0,0,kal))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); _pah(bm,pah,seg); return keskin(ekle(bm,mat,p,r,eksen=eksen,ad="levha"),aci)
def kenar_damar(o, ek=2, agirlik=1.0):
    """levhanın çevre yüzlerinde (kalınlık ekseni ek) damarı kenar boyunca akıtır; yukarı bakan çevre yüzlerine doku ağırlığı verir. Yüzler ayrılır ki komşu pah etkilenmesin"""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.layers.float.new("yol_"); bm.faces.layers.int.new("cev_"); bm.normal_update(); S_ = bm.verts.layers.float["yol_"]; E_ = bm.faces.layers.int["cev_"]; L = bm.verts.layers.float_vector["lif"]; W = bm.verts.layers.float["onem"]; M3 = o.matrix_world.to_3x3()
    bo = int(np.argmax(np.ptp(np.array([v.co[:] for v in bm.verts]),0))); fs = [f for f in bm.faces if abs(f.normal[ek]) < 0.30 and abs(f.normal[bo]) < 0.80]; gor = set();      # boy eksenine dik yüz (alın) yıl halkalı kalır
    ust = lambda f: (M3 @ f.normal).normalized().z > 0.55      # doku ağırlığı ada içinde değişemez: ağırlık sınırından da ayır
    # çevreyi sıraya diz: her yüzün iki kalınlık-kenarı arasındaki yol uzunluğu
    kom = lambda f: [g for e in f.edges if abs((e.verts[0].co-e.verts[1].co)[ek]) > 0.5*(e.verts[0].co-e.verts[1].co).length for g in e.link_faces if g is not f and g in fset]
    fset = set(fs); s = 0.; sira = []
    for f in sorted(fs,key=lambda f: len(kom(f))):      # önce uçtakiler: zincir uçtan başlar
        yeni = True
        while f and f not in gor: gor.add(f); sira.append((f,yeni)); yeni = False; f = next((g for g in kom(f) if g not in gor),None)
    yol = {}; onc = None
    for f,yeni in sira:
        if yeni: s += 0.37; onc = None
        ke = [e for e in f.edges if abs((e.verts[0].co-e.verts[1].co)[ek]) > 0.5*(e.verts[0].co-e.verts[1].co).length]
        if len(ke) != 2: continue
        orta = [(e.verts[0].co+e.verts[1].co)/2 for e in ke]; ilk = 0 if not onc else min((0,1),key=lambda q:(orta[q]-onc).length); u = (orta[1]-orta[0]).length
        for q,e in enumerate(ke):
            for v in e.verts: yol[v] = s+(0. if q == ilk else u)
        s += u; onc = orta[1-ilk]
    # önce sırala (yüzler hâlâ komşuyken), sonra ayır; yol değeri köşeyle birlikte kopyalanır
    for v,q in yol.items(): v[S_] = q
    for f in fs: f[E_] = 2 if ust(f) else 1
    for f in bm.faces:
        if abs(f.normal[bo]) >= 0.80 and abs(f.normal[ek]) < 0.30: f[E_] = 3      # alın: yıl halkası sık doku ister
    bmesh.ops.split_edges(bm,edges=[e for e in bm.edges if len({g[E_] for g in e.link_faces}) > 1])
    for f in bm.faces:
        if f[E_] in (1,2):
            for v in f.verts: v[L] = Vector((v[S_],0.045,v.co[ek]))
        if f[E_] == 2:
            for v in f.verts: v[W] = ONEM[-1]*agirlik
        if f[E_] == 3:
            for v in f.verts: v[W] = ONEM[-1]*1.9
    bm.verts.layers.float.remove(bm.verts.layers.float["yol_"]); bm.faces.layers.int.remove(bm.faces.layers.int["cev_"])
    bm.to_mesh(o.data); bm.free(); o.data.update()
def ton_ver(o, r):
    """parçanın rastgele tonunu elle seç (meşede ~0,05 açık, 0,41 gri, 0,258 kızıl, 0,9 koyu)"""
    a = o.data.attributes["rnd"]; a.data.foreach_set("value",[r]*len(a.data)); return o
def percin(p, r, D, rr=0.013, h=0.010, n=10):
    """dövme kubbe başlı perçin; r ile +y dışarı"""
    return torna2([(rr,0.),(rr*0.93,h*0.45),(rr*0.58,h*0.90),(0.,h)],p,D,r,n,aci=70)
def civi(p, r, D, rr=0.014, h=0.010):
    """dört yüzlü dövme çivi başı (gül başlı)"""
    o = torna2([(rr,0.),(rr*0.95,h*0.4),(0.,h)],p,D,r,4,aci=20,faz=RND.uniform(0,1.5)); return o
def sayac(l=None): return sum(len(p.vertices)-2 for o in (l or [q for v in GRUP.values() for q in v]) for p in o.data.polygons)
