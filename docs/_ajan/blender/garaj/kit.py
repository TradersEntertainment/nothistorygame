# kit.py — kodla modelleme takımı (bpy). Koordinatlar GODOT düzeninde yazılır (x sağ, y yukarı, z öne); sonda Blender'a çevrilir.
import bpy, bmesh, math, random
from mathutils import Matrix, Vector, Euler, noise
C4 = Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
RND = random.Random(1453)
GRUP = {}            # atlas grubu -> [obje]
_aktif = ["oda"]
def grup(ad): _aktif[0] = ad; GRUP.setdefault(ad, [])
def R(rx=0, ry=0, rz=0):   # Godot rotation_degrees (YXZ)
    r = math.radians
    return Matrix.Rotation(r(ry),4,'Y') @ Matrix.Rotation(r(rx),4,'X') @ Matrix.Rotation(r(rz),4,'Z')
def T(p): return Matrix.Translation(Vector(p))
EBEVEYN = [Matrix.Identity(4)]
class ic:                    # with ic(pos, rot): içindekiler o çerçevede
    def __init__(s, p=(0,0,0), r=(0,0,0)): s.m = T(p) @ R(*r)
    def __enter__(s): EBEVEYN.append(EBEVEYN[-1] @ s.m)
    def __exit__(s, *a): EBEVEYN.pop()
def ekle(bm, mat, p=(0,0,0), r=(0,0,0), duz=False, eksen=None, ad="p"):
    """bm (Godot yerel) -> obje. loc: malzeme koordinatı (en uzun kenar x), rnd: parçaya özgü sayı."""
    bm.normal_update()
    mn = Vector((1e9,)*3); mx = -mn
    for v in bm.verts:
        for i in range(3): mn[i] = min(mn[i], v.co[i]); mx[i] = max(mx[i], v.co[i])
    b = mx - mn
    if eksen is None: eksen = max(range(3), key=lambda i: b[i])
    sira = [eksen, (eksen+1)%3, (eksen+2)%3]
    of = Vector((RND.uniform(-20,20), RND.uniform(-20,20), RND.uniform(-20,20))); rn = RND.random()
    me = bpy.data.meshes.new(ad)
    lv = [Vector((v.co[sira[0]], v.co[sira[1]], v.co[sira[2]])) + of for v in bm.verts]
    bm.verts.index_update(); bm.to_mesh(me); bm.free()
    a = me.attributes.new("loc", 'FLOAT_VECTOR', 'POINT'); a.data.foreach_set("vector", [c for v in lv for c in v])
    a = me.attributes.new("rnd", 'FLOAT', 'POINT'); a.data.foreach_set("value", [rn]*len(lv))
    me.materials.append(mat)
    for f in me.polygons: f.use_smooth = not duz
    o = bpy.data.objects.new(ad, me); bpy.context.scene.collection.objects.link(o)
    o.matrix_world = C4 @ EBEVEYN[-1] @ T(p) @ R(*r)
    GRUP.setdefault(_aktif[0], []).append(o)
    return o
def _pah(bm, w, seg=2):
    if w <= 0: return
    e = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(28)]
    bmesh.ops.bevel(bm, geom=e, offset=w, segments=seg, profile=0.6, affect='EDGES', clamp_overlap=True)
def kutu(s, p, mat, r=(0,0,0), pah=0.006, seg=2, cekik=None, eksen=None):
    """cekik: (ust_x, ust_z) üst yüzün ölçeği"""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        k = (1,1)
        if cekik and v.co.y > 0: k = cekik
        v.co = Vector((v.co.x*s[0]*k[0], v.co.y*s[1], v.co.z*s[2]*k[1]))
    _pah(bm, min(pah, min(s)*0.3), seg)
    return ekle(bm, mat, p, r, eksen=eksen, ad="kutu")
def _serit(prof, kapali, n, uzun=0.60):
    """tornanın açılımı: birbirini izleyen kesit parçaları tek şerit (pah kenarı ada sınırı olmaz); şerit çevrede en çok 60 cm'lik dilimlere bölünür.
    Her kesit parçası için (v0, v1, şeridin ortak yarıçapı ya da None = yassı kapak, dilim sayısı, şerit no)"""
    P = list(prof)+([prof[0]] if kapali else []); par = [(a,b,math.dist(a,b)) for a,b in zip(P,P[1:])]; S = []; ac = None
    for a,b,L in par:
        dr = abs(a[0]-b[0]); mx = max(a[0],b[0]); yassi = dr > 2*abs(a[1]-b[1]) and min(a[0],b[0]) < 0.72*mx and dr > 0.006
        if yassi or L < 1e-9: S.append(None); ac = None; continue
        if ac is not None and (max(ac["mx"],mx) > 1.5*max(1e-6,min(ac["mn"],a[0],b[0])) or ac["v"]+L > 0.5): ac = None
        if ac is None: ac = {"mx":mx,"mn":min(a[0],b[0]),"v":0.,"A":0.,"R":0.,"no":len(S)}
        S.append((ac,ac["v"],ac["v"]+L)); ac["v"] += L; ac["mx"] = max(ac["mx"],mx); ac["mn"] = min(ac["mn"],a[0],b[0]); ac["A"] += L; ac["R"] += L*(a[0]+b[0])/2
    c = []
    for q in S:
        if q is None: c.append((0,0,None,1,0)); continue
        rf = q[0]["R"]/max(q[0]["A"],1e-9); c.append((q[1],q[2],max(rf,1e-4),max(1,min(n,math.ceil(TAU*rf/uzun))),q[0]["no"]))
    return c
def torna(prof, p, mat, r=(0,0,0), n=40, kapali=False, eksen=1, icten=False):
    """prof: [(yarıçap, y)] y ekseni çevresinde döner. Açık kabuk dışa (yassı pul +y'ye) bakar; icten: içe/aşağı (abajurun içi). Oyun yüzü tek yandan çizer."""
    bm = bmesh.new(); hal = []
    for (rr, y) in prof:
        if rr < 1e-5: hal.append([bm.verts.new((0,y,0))])
        else: hal.append([bm.verts.new((math.cos(TAU*i/n)*rr, y, math.sin(TAU*i/n)*rr)) for i in range(n)])
    cift = list(zip(hal, hal[1:])) + ([(hal[-1], hal[0])] if kapali else [])
    K_ = bm.loops.layers.float_vector.new("kuv"); D_ = _serit(prof, kapali, n)
    for (a, b), (v0, v1, rf, bol, no) in zip(cift, D_):
        for i in range(n):
            j = (i+1)%n
            if len(a) == 1 and len(b) == 1: continue
            if len(a) == 1: f = bm.faces.new((a[0], b[i], b[j])); q = ((0,i+.5),(1,i),(1,i+1))
            elif len(b) == 1: f = bm.faces.new((a[i], b[0], a[j])); q = ((0,i),(1,i+.5),(0,i+1))
            else: f = bm.faces.new((a[i], b[i], b[j], a[j])); q = ((0,i),(1,i),(1,i+1),(0,i+1))
            if rf is None: continue      # yassı yüz: hazır açılım zaten bozulmasız
            c = i*bol//n
            for l,(w,u) in zip(f.loops,q): l[K_] = (u*TAU/n*rf, v1 if w else v0, 1.+c+no*128)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if not kapali and (max(prof[0][0],prof[-1][0]) > 1e-5):      # açık kabukta yön belirsizdi (makara göbeği ve delik pulları ters dönüp görünmez oluyordu)
        T_ = sum(f.calc_area() for f in bm.faces); D_ = sum(f.calc_area()*(f.normal.x*f.calc_center_median().x+f.normal.z*f.calc_center_median().z)/max(1e-6,math.hypot(f.calc_center_median().x,f.calc_center_median().z)) for f in bm.faces)
        if abs(D_) < 0.02*T_: D_ = sum(f.calc_area()*f.normal.y for f in bm.faces)
        if (D_ < 0) != icten: bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    o = ekle(bm, mat, p, r, eksen=eksen, ad="torna")
    return keskin(o)
TAU = math.tau
def keskin(o, aci=32):
    me = o.data; bm = bmesh.new(); bm.from_mesh(me)
    for e in bm.edges: e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(aci))
    bm.to_mesh(me); bm.free(); return o
def silindir(rr, h, p, mat, r=(0,0,0), n=28, pah=0.004, r2=None, eksen=None):
    r2 = rr if r2 is None else r2; k = min(pah, h*0.3, rr*0.4); y = h/2
    pr = [(0,-y),(rr-k,-y),(rr-k*0.3,-y+k*0.3),(rr,-y+k),(r2,y-k),(r2-k*0.3,y-k*0.3),(r2-k,y),(0,y)] if k > 0 else [(0,-y),(rr,-y),(r2,y),(0,y)]
    return torna(pr, p, mat, r, n, eksen=1 if eksen is None else eksen)
def simit(RR, rr, p, mat, r=(0,0,0), n=48, m=14, bas=None, son=None):
    pr = [(RR+math.cos(TAU*i/m)*rr, math.sin(TAU*i/m)*rr) for i in range(m)]
    return torna(pr, p, mat, r, n, kapali=True)
def kure(rr, p, mat, r=(0,0,0), s=(1,1,1), n=24):
    pr = [(max(0, math.sin(math.pi*i/14)*rr), -math.cos(math.pi*i/14)*rr) for i in range(15)]; pr[0] = (0,-rr); pr[-1] = (0,rr)
    o = torna(pr, p, mat, r, n)
    for v in o.data.vertices: v.co = Vector((v.co.x*s[0], v.co.y*s[1], v.co.z*s[2]))
    return o
def boru(nok, rr, mat, n=10, yumusat=True, adim=8, kapali=False):
    """noktalardan geçen boru/kablo (Catmull-Rom)"""
    P = [Vector(q) for q in nok]; yol = []
    if yumusat and len(P) > 2:
        for i in range(len(P) if kapali else len(P)-1):
            g = lambda k: P[k % len(P)] if kapali else P[max(0, min(len(P)-1, k))]
            a, b, c, d = g(i-1), g(i), g(i+1), g(i+2)
            for t in range(adim):
                u = t/adim; yol.append(0.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
        if not kapali: yol.append(P[-1])
    else: yol = P
    bm = bmesh.new(); hal = []; up = Vector((0,1,0)); L = len(yol); on = None
    for i, q in enumerate(yol):
        t = ((yol[(i+1)%L] - yol[i-1]) if kapali else (yol[min(i+1,L-1)] - yol[max(i-1,0)])).normalized()
        if on is None:
            on = t.cross(up); on = t.cross(Vector((1,0,0))) if on.length < 0.05 else on
        on = (on - t*on.dot(t)).normalized(); bi = t.cross(on)
        hal.append([bm.verts.new(q + (on*math.cos(TAU*k/n) + bi*math.sin(TAU*k/n))*rr) for k in range(n)])
    K_ = bm.loops.layers.float_vector.new("kuv"); U_ = [0.]
    for i in range(L-1+(1 if kapali else 0)): U_.append(U_[-1]+(yol[(i+1)%L]-yol[i]).length)
    bol = max(1,math.ceil(U_[-1]/0.60))
    for i, (a, b) in enumerate(list(zip(hal, hal[1:])) + ([(hal[-1], hal[0])] if kapali else [])):
        c = min(bol-1,int(i*bol/max(1,len(U_)-1)))
        for k in range(n):
            f = bm.faces.new((a[k], a[(k+1)%n], b[(k+1)%n], b[k]))
            for l,(u,w) in zip(f.loops,((i,k),(i,k+1),(i+1,k+1),(i+1,k))): l[K_] = (U_[u], w/n*TAU*rr, 1.+c)
    if not kapali: bm.faces.new(hal[0][::-1]); bm.faces.new(hal[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return ekle(bm, mat, ad="boru")
def sarmal(RR, rr, h, tur, p, mat, n=8, bol=26):
    N = int(tur*bol); return boru_p([(math.cos(TAU*i/bol)*RR, -h/2+h*i/N, math.sin(TAU*i/bol)*RR) for i in range(N+1)], rr, p, mat, n)
def boru_p(nok, rr, p, mat, n=8):
    with ic(p): return boru(nok, rr, mat, n, yumusat=False)
def vida(p, mat, rr=0.012, r=(0,0,0)):
    return torna([(0,0),(rr,0),(rr,rr*0.45),(rr*0.75,rr*0.8),(0,rr*0.85)], p, mat, r, 6)
def levha(nok, kal, p, mat, r=(0,0,0), pah=0.003, eksen=None):
    """xy düzleminde çokgen, z kalınlık"""
    bm = bmesh.new(); vs = [bm.verts.new((x,y,-kal/2)) for x,y in nok]; f = bm.faces.new(vs)
    g = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, verts=[v for v in g["geom"] if isinstance(v, bmesh.types.BMVert)], vec=(0,0,kal))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); _pah(bm, pah, 2)
    return ekle(bm, mat, p, r, eksen=eksen, ad="levha")
# ------------------------------------------------------------------ malzemeler
class M:
    """Düğüm yazıcı. Çıktılar: renk, puruz, metal, kabart(yükseklik m), isik (r,g,b,şiddet)"""
    def __init__(s, ad):
        s.m = bpy.data.materials.new(ad); s.m.use_nodes = True; s.t = s.m.node_tree; s.t.nodes.clear()
        s.loc = s.attr("loc").outputs["Vector"]; s.rnd = s.attr("rnd").outputs["Fac"]
        s.dunya = s.n("ShaderNodeNewGeometry").outputs["Position"]
    def n(s, tip, **k):
        d = s.t.nodes.new(tip)
        for a, b in k.items(): setattr(d, a, b)
        return d
    def attr(s, ad): d = s.n("ShaderNodeAttribute"); d.attribute_name = ad; return d
    def bag(s, a, sok):
        if a is None: return
        if isinstance(a, bpy.types.NodeSocket): s.t.links.new(a, sok)
        elif isinstance(a, (tuple, list)):
            sok.default_value = tuple(a) if len(a) == len(sok.default_value) else (*a, 1.0)
        else: sok.default_value = a if not hasattr(sok.default_value, "__len__") else [a]*len(sok.default_value)
    def olc(s, v, k):
        d = s.n("ShaderNodeVectorMath", operation='MULTIPLY'); s.bag(v, d.inputs[0]); s.bag(k, d.inputs[1]); return d.outputs[0]
    def gur(s, v, olcek=5., det=4., pur=0.55, bur=0.):
        d = s.n("ShaderNodeTexNoise"); s.bag(v, d.inputs["Vector"]); d.inputs["Scale"].default_value = olcek; d.inputs["Detail"].default_value = det
        d.inputs["Roughness"].default_value = pur; d.inputs["Distortion"].default_value = bur; return d.outputs[0]
    def vor(s, v, olcek=5., oz='F1', cik="Distance"):
        d = s.n("ShaderNodeTexVoronoi", feature=oz); s.bag(v, d.inputs["Vector"]); d.inputs["Scale"].default_value = olcek; return d.outputs[cik]
    def mat(s, op, a, b=0., c=None, kis=False):
        d = s.n("ShaderNodeMath", operation=op, use_clamp=kis); s.bag(a, d.inputs[0]); s.bag(b, d.inputs[1])
        if c is not None: s.bag(c, d.inputs[2])
        return d.outputs[0]
    def ara(s, v, a, b, c=0., d_=1.):   # smoothstep eşleme
        d = s.n("ShaderNodeMapRange", interpolation_type='SMOOTHSTEP'); s.bag(v, d.inputs[0])
        for i, x in enumerate((a,b,c,d_)): s.bag(x, d.inputs[i+1])
        return d.outputs[0]
    def kar(s, f, a, b, kip='MIX'):
        d = s.n("ShaderNodeMix", data_type='RGBA', blend_type=kip); s.bag(f, d.inputs[0]); s.bag(a, d.inputs[6]); s.bag(b, d.inputs[7]); return d.outputs[2]
    def karf(s, f, a, b):
        d = s.n("ShaderNodeMix"); s.bag(f, d.inputs[0]); s.bag(a, d.inputs[2]); s.bag(b, d.inputs[3]); return d.outputs[0]
    def ayir(s, v): d = s.n("ShaderNodeSeparateXYZ"); s.bag(v, d.inputs[0]); return d.outputs
    def kenar(s, rad=0.01, a=0.02, b=0.25, ):   # aşınan kenar 0..1
        bv = s.n("ShaderNodeBevel", samples=6); bv.inputs["Radius"].default_value = rad
        g = s.n("ShaderNodeNewGeometry"); d = s.n("ShaderNodeVectorMath", operation='DOT_PRODUCT'); s.bag(bv.outputs[0], d.inputs[0]); s.bag(g.outputs["Normal"], d.inputs[1])
        return s.ara(s.mat('SUBTRACT', 1., d.outputs["Value"]), a, b)
    def kir(s, mes=0.12):                       # kuytu 0..1 (1 = kuytu)
        d = s.n("ShaderNodeAmbientOcclusion", samples=8); d.inputs["Distance"].default_value = mes; return s.ara(d.outputs["AO"], 0.35, 0.95, 1., 0.)
    def son(s, renk, puruz=0.6, metal=0., kabart=None, guc=1., isik=None, isikg=0., bevel=0.004, alfa=None):
        b = s.n("ShaderNodeBsdfPrincipled"); o = s.n("ShaderNodeOutputMaterial"); s.t.links.new(b.outputs[0], o.inputs[0])
        s.bag(renk, b.inputs["Base Color"]); s.bag(puruz, b.inputs["Roughness"]); s.bag(metal, b.inputs["Metallic"])
        bv = s.n("ShaderNodeBevel", samples=6); bv.inputs["Radius"].default_value = bevel; nn = bv.outputs[0]
        if kabart is not None:
            bu = s.n("ShaderNodeBump"); bu.inputs["Distance"].default_value = guc; s.bag(kabart, bu.inputs["Height"]); s.bag(nn, bu.inputs["Normal"]); nn = bu.outputs[0]
        s.t.links.new(nn, b.inputs["Normal"])
        if isik is not None: s.bag(isik, b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = isikg
        # pişirme için uçlar
        for ad, v in (("renk", renk), ("puruz", puruz), ("metal", metal), ("isik", isik if isik is not None else (0,0,0))):
            e = s.n("ShaderNodeEmission"); e.name = "P_"+ad; s.bag(v, e.inputs["Color"]) if not isinstance(v, (int, float)) else s.bag((v,v,v), e.inputs["Color"])
        o.name = "CIKIS"; b.name = "BSDF"; return s.m
