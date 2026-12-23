# parca.py : yatak odasının ortak çizim parçaları ve malzemeleri (kit.py üstüne). Koordinatlar Godot düzeni.
import sys, os; sys.path[1:1] = ['/root/is/blender/sokak', '/root/is/blender/garaj']
import numpy as np
from kit import *
import kit, malz as z
KOK = os.path.dirname(os.path.abspath(__file__)); BSK = KOK+"/baski/"
# --- Pişmiş "benek" kökü: AO ve pah düğümleri az örnekle pişince renk ve normal kumlanıyordu. Kuytu kiri artık bake.py'de temizlenmiş
#     AO'dan verilir; normal, gerçek pah geometrisinden gelir (düğümle yuvarlatma yok).
def _kir(s, mes=0.12): v = s.n("ShaderNodeValue"); v.outputs[0].default_value = 0.; return v.outputs[0]
M.kir = _kir
_son0 = M.son
def _son(s, *a, **k):
    k["bevel"] = 0.; m = _son0(s, *a, **k); t = m.node_tree
    for n in [n for n in t.nodes if n.type == 'BEVEL' and n.inputs["Radius"].default_value == 0.]: t.nodes.remove(n)
    return m
M.son = _son
def kati(c, k): return tuple(max(0., min(1., x*k)) for x in c)
YOG = [1.]
class yog:
    """with yog(1.6): içindekilerin doku yoğunluğu çarpanı"""
    def __init__(s, k): s.k = k
    def __enter__(s): YOG.append(s.k)
    def __exit__(s, *a): YOG.pop()
_ekle0 = kit.ekle
def ekle(bm, mat, p=(0,0,0), r=(0,0,0), duz=False, eksen=None, ad="p"): o = _ekle0(bm, mat, p, r, duz, eksen, ad); a = o.data.attributes.new("yog", 'FLOAT', 'FACE'); a.data.foreach_set("value", [YOG[-1]]*len(o.data.polygons)); return o
kit.ekle = ekle
def agdan(V, F, mat, L=None, p=(0,0,0), r=(0,0,0), eksen=0, ad="ag", sert=False, uv=None, kat=None):
    """hazır ağ; L: malzeme koordinatı (kumaşta dikilmemiş yer); uv: köşe başına hazır açılım (tek ada, dikişsiz); kat(yüzün L ortalaması) → ada kayması"""
    bm = bmesh.new(); vs = [bm.verts.new(tuple(float(q) for q in v)) for v in V]
    for f in F:
        if len(set(f)) > 2:
            try: bm.faces.new([vs[i] for i in dict.fromkeys(f)])
            except ValueError: pass
    o = ekle(bm, mat, p, r, eksen=eksen, ad=ad)
    if L is not None: o.data.attributes["loc"].data.foreach_set("vector", np.asarray(L, np.float32).ravel())
    if uv is not None:
        me = o.data; ul = me.uv_layers.new(name="UVMap"); uv = np.asarray(uv, float); a = me.attributes.new("kum", 'INT', 'FACE'); a.data.foreach_set("value", [1]*len(me.polygons))
        for f in me.polygons:
            k = kat(np.asarray(L)[list(f.vertices)].mean(0)) if kat else 0.
            for q, v in zip(f.loop_indices, f.vertices): ul.data[q].uv = (uv[v][0]+k, uv[v][1])
    return keskin(o, 40) if sert else o
def nrm(V, F):
    V = np.asarray(V, float); N = np.zeros_like(V)
    for k in {len(f) for f in F}:
        G = np.array([f for f in F if len(f) == k]); n = np.cross(V[G[:, 1]]-V[G[:, 0]], V[G[:, 2]]-V[G[:, 0]]) if k == 3 else np.cross(V[G[:, 2]]-V[G[:, 0]], V[G[:, 3]]-V[G[:, 1]])
        for c in range(k): np.add.at(N, G[:, c], n)
    return N/np.maximum(np.linalg.norm(N, axis=1), 1e-12)[:, None]
def kenarlar(F):
    say = {}
    for f in F:
        for a, b in zip(f, f[1:]+f[:1]): say[(a, b)] = say.get((a, b), 0)+1
    return [(a, b) for (a, b) in say if (b, a) not in say]
def yatistir(V, F, n=3, k=.5):
    """ince buruşmayı söndürür, büyük kat kalır (kenar kendi kenar komşularıyla)"""
    V = np.asarray(V, float).copy(); E = {}; ks = {}
    for f in F:
        for a, b in zip(f, f[1:]+f[:1]): q = (min(a, b), max(a, b)); E[q] = E.get(q, 0)+1
    e = np.array(list(E)); s = np.array(list(E.values())); kn = np.zeros(len(V), bool); kn[e[s == 1].ravel()] = True; ok = (s == 1) | ~(kn[e[:, 0]] | kn[e[:, 1]])
    A = np.concatenate([e, e[:, ::-1]]); m = np.concatenate([s == 1, s == 1]) | ~kn[A[:, 0]]; A = A[m]; say = np.maximum(np.bincount(A[:, 0], minlength=len(V)), 1)[:, None]
    for i in range(n*2):
        T = np.zeros_like(V); np.add.at(T, A[:, 0], V[A[:, 1]]); V += (k if i % 2 == 0 else -k*.90)*(T/say-V)
    return V
def incelt(V, F, L, sec=None):
    """Catmull-Clark bir adım, konum ve açılım birlikte (şerit ağla aynı eğriyi izler). sec(orta, en uzun kenar) -> bool: yalnız seçilen yüzler; komşu yüz ortak kenara nokta alır, çatlak olmaz"""
    X = np.concatenate([np.asarray(V, float), np.asarray(L, float)], 1); F = [tuple(int(i) for i in f) for f in F]; S = [sec is None or bool(sec(X[list(f), :3].mean(0), max(np.linalg.norm(X[a, :3]-X[b, :3]) for a, b in zip(f, f[1:]+f[:1])))) for f in F]; n = len(X)
    fo = np.array([X[list(f)].mean(0) for f in F]); KY = {}
    for i, f in enumerate(F):
        for a, b in zip(f, f[1:]+f[:1]): KY.setdefault((min(a, b), max(a, b)), []).append(i)
    fk = {}; ek = {}; YE = []; P = [None]*n; kom = {}
    for (a, b), l in KY.items():
        if not any(S[i] for i in l): continue
        o = (X[a]+X[b])/2; ek[(a, b)] = n+len(YE); YE.append((X[a]+X[b]+fo[l[0]]+fo[l[1]])/4 if len(l) == 2 and all(S[i] for i in l) else o)
    b1 = n+len(YE); YF = []
    for i, f in enumerate(F):
        if S[i]: fk[i] = b1+len(YF); YF.append(fo[i])
    top = [[] for _ in range(n)]; sinir = [[] for _ in range(n)]
    for i, f in enumerate(F):
        for v in f: top[v].append(i)
    for (a, b), l in KY.items():
        kom.setdefault(a, []).append(b); kom.setdefault(b, []).append(a)
        if len(l) == 1: sinir[a].append(b); sinir[b].append(a)
    Y = X.copy()
    for v in range(n):
        if not top[v] or not all(S[i] for i in top[v]): continue
        if sinir[v]:
            if len(sinir[v]) == 2: Y[v] = .75*X[v]+.125*(X[sinir[v][0]]+X[sinir[v][1]])
        else: k = len(top[v]); Y[v] = (fo[top[v]].mean(0)+2*np.mean([(X[v]+X[q])/2 for q in kom[v]], 0)+(k-3)*X[v])/k
    G = []; e_ = lambda a, b: ek.get((min(a, b), max(a, b)))
    for i, f in enumerate(F):
        m = len(f)
        if S[i]: [G.append((f[j], e_(f[j], f[(j+1) % m]), fk[i], e_(f[j-1], f[j]))) for j in range(m)]
        else:
            q = []
            for a, b in zip(f, f[1:]+f[:1]): q.append(a); k = e_(a, b); q += [k] if k is not None else []
            G.append(tuple(q))
    Z = np.concatenate([Y, np.array(YE).reshape(-1, X.shape[1]), np.array(YF).reshape(-1, X.shape[1])]); return Z[:, :3], G, Z[:, 3:]
def orgu_yeni(V, L, n, m, kn, km):
    """(m+1)x(n+1) düzenli ağı Catmull-Rom ile n yönünde kn kat sıklaştırır, m yönünde km'de bir satır bırakır"""
    A = np.concatenate([np.asarray(V, float), np.asarray(L, float)], 1).reshape(m+1, n+1, -1); sat = sorted(set(list(range(0, m+1, km))+[m])); A = A[sat]; u = np.linspace(0, n, n*kn+1); i = np.minimum(u.astype(int), n-1); t = (u-i)[None, :, None]
    c = lambda j: A[:, np.clip(j, 0, n)]; a, b, d, e = c(i-1), c(i), c(i+1), c(i+2); B = .5*(2*b+(d-a)*t+(2*a-5*b+4*d-e)*t*t+(3*b-a-3*d+e)*t**3); M, N_ = len(sat)-1, n*kn; q = lambda r, s: r*(N_+1)+s
    B = B.reshape(-1, A.shape[2]); return B[:, :3], [(q(r, s), q(r, s+1), q(r+1, s+1), q(r+1, s)) for r in range(M) for s in range(N_)], B[:, 3:]
def kumas_ekle(V, F, L, mat, kal=0.004, ic=None, serit=None, ad="kumas", ters=False, eks=(0, 2), kat=None, sub=0, pay=None, **k):
    """kalınlıklı kumaş: dış yüz + yuvarlak kenar (etek, aynı adada) + iç yüz. serit: iç yüzün yalnız kenardan bu kadar yüz halkası (None: hepsi, 0: yok);
       ic: iç yüz malzemesi; eks: L'nin açılımda kullanılan iki ekseni"""
    V = np.asarray(V, float); L = np.asarray(L, float); F = [tuple(int(i) for i in f) for f in F]
    if ters: F = [f[::-1] for f in F]
    N = nrm(V, F); E = kenarlar(F); EK = 0.
    if pay:      # pay(L) -> ek kabarıklık (m): etekte içe kıvrılıp dikilmiş ikinci kat
        EK = np.array([pay(l) for l in L])[:, None]
    D = V+N*(kal/2+EK); I = V-N*kal/2; UV = L[:, eks]; T = np.zeros_like(V); TL = np.zeros_like(UV); yuz = {}
    for f in F:
        for x, y in zip(f, f[1:]+f[:1]): yuz[(x, y)] = f
    for x, y in E:
        t = np.cross(V[y]-V[x], (N[x]+N[y])/2); T[x] += t; T[y] += t; o_ = UV[list(yuz[(x, y)])].mean(0); d = UV[y]-UV[x]; n_ = np.array((d[1], -d[0])); n_ = n_ if n_.dot(o_-UV[x]) < 0 else -n_; TL[x] += n_; TL[y] += n_
    T /= np.maximum(np.linalg.norm(T, axis=1), 1e-12)[:, None]; TL /= np.maximum(np.linalg.norm(TL, axis=1), 1e-12)[:, None]; sr = sorted({v for e in E for v in e}); no = {v: i for i, v in enumerate(sr)}; r = kal/2; n = 4 if kal > 0.006 else 2
    VV, LL, UU, FF = list(D), list(L), list(UV), list(F); b0 = len(VV); ix = lambda v, q: v if q == 0 else b0+no[v]*n+q-1
    for v in sr:
        for q in range(1, n+1): a = math.pi*q/n; VV.append(V[v]+T[v]*math.sin(a)*r+N[v]*math.cos(a)*r); uz = r*a; l = L[v].copy(); l[list(eks)] += TL[v]*uz; LL.append(l); UU.append(UV[v]+TL[v]*uz)
    for x, y in E:
        for q in range(n): FF.append((ix(y, q), ix(x, q), ix(x, q+1), ix(y, q+1)))
    o = agdan(VV, FF, mat, LL, ad=ad, uv=UU, kat=kat, **k)
    if sub: md = o.modifiers.new("s", 'SUBSURF'); md.levels = md.render_levels = sub
    if serit != 0:
        G = F
        if serit is not None:
            s = set(sr); G = [f for f in F if any(i in s for i in f)]
            for _ in range(serit-1): s |= {i for f in G for i in f}; G = [f for f in F if any(i in s for i in f)]
        kul = sorted({i for f in G for i in f}); m = {v: i for i, v in enumerate(kul)}; agdan(I[kul], [tuple(m[i] for i in f)[::-1] for f in G], ic or mat, L[kul], ad=ad+"_ic", uv=UV[kul]*np.array((-1, 1)), kat=kat, **k)
    return o
# ------------------------------------------------------------------ profiller
def yuvar(P, r, n=3):
    """profil köşelerini yuvarlar. P: [(x,y)] ya da köşeye özel yarıçaplı (x,y,r)"""
    S = []; m = len(P)
    for i, p in enumerate(P):
        rr = p[2] if len(p) > 2 else r; q = Vector(p[:2])
        if i in (0, m-1) or rr <= 0: S.append(tuple(q)); continue
        a, b = Vector(P[i-1][:2])-q, Vector(P[i+1][:2])-q; k = min(rr, a.length*.48, b.length*.48); A, B = q+a.normalized()*k, q+b.normalized()*k
        for j in range(n+1): t = j/n; S.append(tuple(A*(1-t)**2+q*2*t*(1-t)+B*t*t))
    return S
def cubuk(u, prof, mat, p=(0,0,0), r=(0,0,0), m0=0., m1=0., uc=False, eksen=0):
    """x boyunca profil: prof [(d,h)] d → +y, h → +z; uçlar gönye: x0 = -u/2 - m0*d, x1 = u/2 + m1*d"""
    bm = bmesh.new(); A = [bm.verts.new((-u/2-m0*d, d, h)) for d, h in prof]; B = [bm.verts.new((u/2+m1*d, d, h)) for d, h in prof]
    for i in range(len(prof)-1): bm.faces.new((A[i], B[i], B[i+1], A[i+1]))
    if uc: bm.faces.new(A); bm.faces.new(B[::-1])
    al = sum((prof[i][0]*prof[i+1][1]-prof[i+1][0]*prof[i][1]) for i in range(len(prof)-1))
    if al > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return keskin(ekle(bm, mat, p, r, eksen=eksen, ad="cubuk"), 40)
def cerceve(w, h, prof, mat, p=(0,0,0), r=(0,0,0), ic_=False):
    """gönyeli çerçeve; w,h iç ölçü, profil dışa (ic_: içe) açılır. Her kenar ayrı parça: damar kendi yönünde"""
    s = -1. if ic_ else 1.; prof = [(d, q) for d, q in prof]
    with ic(p, r):
        for a, u, k in ((0, w, h/2), (180, w, h/2), (90, h, w/2), (-90, h, w/2)):
            with ic((0, 0, 0), (0, 0, a)): cubuk(u, [(s*d, q) for d, q in prof], mat, (0, k, 0), m0=1., m1=1.)
def levha_delik(w, h, delik, derin, mat, pah=0.003, arka=0.03, p=(0,0,0), r=(0,0,0), eksen=0):
    """ön yüzü z=0 düz levha, dikdörtgen çukurlar (x0,x1,y0,y1); tek ağ, pahlı"""
    xs = sorted({-w/2, w/2, *[q for d in delik for q in d[:2]]}); ys = sorted({-h/2, h/2, *[q for d in delik for q in d[2:4]]}); bm = bmesh.new(); G = {(i, j): bm.verts.new((x, y, 0)) for i, x in enumerate(xs) for j, y in enumerate(ys)}
    for i in range(len(xs)-1):
        for j in range(len(ys)-1):
            cx, cy = (xs[i]+xs[i+1])/2, (ys[j]+ys[j+1])/2
            if any(d[0] < cx < d[1] and d[2] < cy < d[3] for d in delik): continue
            bm.faces.new((G[(i, j)], G[(i+1, j)], G[(i+1, j+1)], G[(i, j+1)]))
    [bm.verts.remove(v) for v in list(bm.verts) if not v.link_faces]
    dis = [e for e in bm.edges if len(e.link_faces) == 1]; g = bmesh.ops.extrude_edge_only(bm, edges=dis); yv = [v for v in g["geom"] if isinstance(v, bmesh.types.BMVert)]
    for v in yv: v.co.z = -arka if (abs(abs(v.co.x)-w/2) < 1e-6 or abs(abs(v.co.y)-h/2) < 1e-6) else -derin
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.z*f.calc_area() for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    if pah > 0: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .7 and all(abs(v.co.z) < 1e-6 for v in e.verts)], offset=pah, segments=2, profile=.6, affect='EDGES', clamp_overlap=True)
    return keskin(ekle(bm, mat, p, r, eksen=eksen, ad="levha"), 50)
def gobek(w, h, mat, yuk=0.008, egim=0.034, duz_=0.006, p=(0,0,0), r=(0,0,0), eksen=1):
    """kabarık kapı göbeği: düz kenar, eğimli alan, düz orta; hepsi tek ağ"""
    bm = bmesh.new(); K = [(0., 0.), (duz_, 0.), (duz_+.002, .0012), (duz_+egim-.002, yuk-.0012), (duz_+egim+.002, yuk)]; H = []
    for a, b in K: x, y = w/2-a, h/2-a; H.append([bm.verts.new(q) for q in ((-x, -y, b), (x, -y, b), (x, y, b), (-x, y, b))])
    for a, b in zip(H, H[1:]): [bm.faces.new((a[i], a[(i+1) % 4], b[(i+1) % 4], b[i])) for i in range(4)]
    bm.faces.new(H[-1]); return keskin(ekle(bm, mat, p, r, eksen=eksen, ad="gobek"), 50)
def yumru(s, us, mat, p=(0,0,0), r=(0,0,0), n=10, f=None, eksen=None):
    """üstelips kutu (yumuşak eşya: çanta, minder); f(co)->co ek biçim"""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=2); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=n, use_grid_fill=True)
    for v in bm.verts:
        c = v.co.copy(); q = Vector([math.copysign(abs(math.sin(x*math.pi/2))**.9, x) for x in c]); L = (abs(q.x)**us[0]+abs(q.y)**us[1]+abs(q.z)**us[2])**(1/max(us)) if max(us) == min(us) else max((abs(q.x)**us[0]+abs(q.y)**us[1]+abs(q.z)**us[2])**(1/4.), .3); q = q/L; v.co = Vector((q.x*s[0]/2, q.y*s[1]/2, q.z*s[2]/2)); v.co = Vector(f(v.co)) if f else v.co
    return ekle(bm, mat, p, r, eksen=eksen, ad="yumru")
def loft(hal, mat, L=None, p=(0,0,0), r=(0,0,0), kapak=(True, True), eksen=0, sert=None):
    """kesit halkaları (her biri n nokta) → kapalı gövde"""
    bm = bmesh.new(); H = [[bm.verts.new(tuple(q)) for q in h] for h in hal]; n = len(hal[0])
    for a, b in zip(H, H[1:]): [bm.faces.new((a[i], a[(i+1) % n], b[(i+1) % n], b[i])) for i in range(n)]
    if kapak[0]: bm.faces.new(H[0][::-1])
    if kapak[1]: bm.faces.new(H[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); o = ekle(bm, mat, p, r, eksen=eksen, ad="loft"); return keskin(o, sert) if sert else o
def resuv(o, f): me = o.data; a = me.attributes.new("resuv", 'FLOAT_VECTOR', 'POINT'); a.data.foreach_set("vector", [c for v in me.vertices for c in (*f(v.co), 0.)]); return o
# ------------------------------------------------------------------ malzemeler
def resim(ad, puruz=0.82, kabart=0.):
    """baskı: resuv koordinatında düz mürekkep; kabartma yok"""
    def f(m):
        i = m.n("ShaderNodeTexImage", interpolation='Cubic', extension='EXTEND'); i.image = bpy.data.images.load(BSK+ad+".png", check_existing=True); m.bag(m.attr("resuv").outputs["Vector"], i.inputs[0]); return m.son(m.kar(.42, i.outputs[0], (.060, .070, .100)) if ad == "afis" else i.outputs[0], puruz)      # afiş karanlık odada kendi ışığı varmış gibi parlıyordu
    return z._bir("resim"+ad+str(puruz), f)
def ybo(h, puruz=0.5, ton=1., kab=0.00025):
    """temiz yarı mat boya: çok hafif ton dalgası, fırça izi; kir yalnız dipte (yerden 6 cm)"""
    def f(m):
        c = z.hx(h); g = m.gur(m.dunya, 1.7, 3, .5); d = m.ayir(m.dunya); a = m.kar(m.ara(g, .3, .7), kati(c, 1-.035*ton), kati(c, 1+.025*ton)); a = m.kar(m.ara(m.mat('ADD', d[2], m.mat('MULTIPLY', m.gur(m.dunya, 14., 3), .03)), .012, .075, .30*ton, 0.), a, kati(c, .45))
        fr = m.gur(m.olc(m.loc, (3., 55., 55.)), 1., 2, .5); return m.son(a, puruz, 0., fr, kab)
    return z._bir("ybo"+h+str(puruz)+str(ton), f)
def duvarb(h, catlak=True):
    """mat duvar boyası: rulo izi, geniş ton; pürüz 0,93 (duvarda parıltı yok)"""
    def f(m):
        w = m.dunya; c = z.hx(h); g = m.gur(w, .8, 4, .55); g2 = m.gur(w, 5., 4, .55); d = m.ayir(w); a = m.kar(m.ara(g, .32, .70), kati(c, .93), kati(c, 1.05)); a = m.kar(m.ara(g2, .55, .80, 0., .10), a, kati(c, .72)); a = m.kar(m.ara(d[2], .08, .34, .16, 0.), a, kati(c, .5))
        # el malası: üst üste binen geniş sıvama yayları (sırtı açık, dibi koyu), aşağı indikçe yıllanmış ton
        ma = m.gur(m.olc(w, (1., 1., 1.7)), 7.5, 4, .62); mb = m.gur(m.olc(w, (1.5, 1.5, .8)), 15., 3, .6); si = m.ara(m.mat('ABSOLUTE', m.mat('SUBTRACT', ma, .5)), 0., .055, 1., 0.); a = m.kar(m.mat('MULTIPLY', si, .10), a, kati(c, 1.22)); a = m.kar(m.ara(mb, .52, .74, 0., .20), a, kati(c, .70)); a = m.kar(m.ara(d[2], .15, 1.70, .24, 0.), a, kati(c, .62))
        ru = m.gur(w, 46., 2, .5); kb = m.mat('ADD', m.mat('MULTIPLY', ru, .5), m.mat('ADD', m.mat('MULTIPLY', ma, 3.2), m.mat('ADD', m.mat('MULTIPLY', mb, 1.5), m.mat('MULTIPLY', si, .14))))
        if catlak:
            ct = m.mat('MULTIPLY', m.ara(m.vor(m.kar(.14, w, m.n_renk(w)), .5, 'DISTANCE_TO_EDGE'), 0., .0035, 1., 0.), m.ara(m.gur(w, .7, 3), .575, .65)); a = m.kar(m.mat('MULTIPLY', ct, .55), a, kati(c, .34)); kb = m.mat('SUBTRACT', kb, ct)
        return m.son(a, .93, 0., kb, .0009)
    return z._bir("duvarb"+h+str(catlak), f)
def ahs(h, cila=.5, kont=1., olc=1., lif=1., kab=.0007, dalga=1.):
    """uzun damarlı ahşap: loc.x damar boyunca; geniş yıl halkası + ince lif (en ince bant ≥ 5 mm), parçadan parçaya ton"""
    def f(m):
        c = z.hx(h); v = m.loc; wr = m.gur(m.olc(v, ((.55 if dalga > .8 else .22)*olc, 3.0*olc, 3.0*olc)), 1.5, 3, .5); d = m.ayir(v); fz = m.mat('ADD', m.mat('MULTIPLY', m.mat('ADD', d[1], m.mat('MULTIPLY', d[2], .6)), 26.*olc), m.mat('MULTIPLY', wr, 7.5*dalga)); hal = m.mat('ABSOLUTE', m.mat('SINE', m.mat('MULTIPLY', fz, math.pi))); hal = m.ara(hal, .10, .95, 1., 0.)
        lf = m.gur(m.olc(v, (2.6, 62., 62.)), 1., 2, .6); gn = m.gur(m.olc(v, (.8, 5., 5.)), 1.3, 3, .55); a = m.kar(m.mat('MULTIPLY', hal, .55*kont), kati(c, 1.10), kati(c, .52)); a = m.kar(m.ara(lf, .36, .72, .34*lif, 0.), a, kati(c, .48)); a = m.kar(m.ara(gn, .35, .72, 0., .30), a, kati(c, .62)); a = m.kar(m.mat('MULTIPLY', m.rnd, .30), a, kati(c, .66))
        return m.son(a, m.karf(m.ara(gn, .3, .7), cila-.02, cila+.04), 0., m.mat('SUBTRACT', m.mat('MULTIPLY', lf, .5), m.mat('MULTIPLY', hal, .35)), kab)
    return z._bir(f"ahs{h}{cila}{kont}{olc}{lif}{kab}{dalga}", f)
def parke(h="7a5232", en=.125, boy=.92, cila=.47):
    """tek parça döşeme: tahtalar ve derzler dokuda (derz kabartma, ayrı parça değil). Boy Godot z yönünde"""
    def f(m):
        c = z.hx(h); w = m.dunya; d = m.ayir(w); X = m.mat('ADD', d[0], 2.); Yy = m.mat('ADD', d[1], 9.); sr = m.mat('FLOOR', m.mat('DIVIDE', X, en))
        def bg(a, b=0.): n = m.n("ShaderNodeTexWhiteNoise", noise_dimensions='2D'); k = m.n("ShaderNodeCombineXYZ"); m.bag(a, k.inputs[0]); m.bag(b, k.inputs[1]); m.bag(k.outputs[0], n.inputs[0]); return n.outputs[0]
        yy = m.mat('DIVIDE', m.mat('ADD', Yy, m.mat('MULTIPLY', bg(sr), boy)), boy); no = m.mat('FLOOR', yy); r1, r2 = bg(sr, no), bg(m.mat('ADD', sr, 71.), no); fx = m.mat('FRACT', m.mat('DIVIDE', X, en)); fy = m.mat('FRACT', yy)
        ux = m.mat('MULTIPLY', m.mat('MINIMUM', fx, m.mat('SUBTRACT', 1., fx)), en); uy = m.mat('MULTIPLY', m.mat('MINIMUM', fy, m.mat('SUBTRACT', 1., fy)), boy); uz = m.mat('MINIMUM', ux, uy); dz = m.ara(uz, .0006, .0024, 1., 0.); pah_ = m.ara(uz, .0010, .0058, 1., 0.)
        k = m.n("ShaderNodeCombineXYZ"); m.bag(m.mat('ADD', Yy, m.mat('MULTIPLY', r1, 40.)), k.inputs[0]); m.bag(m.mat('ADD', X, m.mat('MULTIPLY', r2, 9.)), k.inputs[1]); m.bag(m.mat('MULTIPLY', r1, 5.), k.inputs[2]); v = k.outputs[0]
        wr = m.gur(m.olc(v, (.7, 4., 1.)), 1.6, 3, .5); hal = m.mat('ABSOLUTE', m.mat('SINE', m.mat('MULTIPLY', m.mat('ADD', m.mat('MULTIPLY', m.ayir(v)[1], 24.), m.mat('MULTIPLY', wr, 8.)), math.pi))); hal = m.ara(hal, .1, .95, 1., 0.); lf = m.gur(m.olc(v, (3., 90., 1.)), 1., 3, .6); gn = m.gur(m.olc(v, (1., 7., 1.)), 1.2, 3)
        a = m.kar(r1, kati(c, .56), kati(c, 1.34)); a = m.kar(m.mat('MULTIPLY', r2, .34), a, z.hx("8a5a36")); a = m.kar(m.ara(bg(m.mat('ADD', sr, 133.), no), .72, .80, 0., .34), a, z.hx("6b5240")); a = m.kar(m.mat('MULTIPLY', hal, .42), a, kati(c, .42)); a = m.kar(m.ara(lf, .36, .72, .40, 0.), a, kati(c, .36)); a = m.kar(m.ara(gn, .4, .75, 0., .28), a, kati(c, .5)); a = m.kar(m.mat('MULTIPLY', dz, .88), a, kati(c, .10))
        kb = m.mat('SUBTRACT', m.mat('ADD', m.mat('MULTIPLY', lf, .10), m.mat('MULTIPLY', m.mat('SUBTRACT', r2, .5), .0)), m.mat('ADD', m.mat('MULTIPLY', dz, 1.), m.mat('MULTIPLY', pah_, .35)))
        return m.son(a, m.karf(dz, m.karf(r1, cila-.06, cila+.08), .85), 0., kb, .0011)
    return z._bir("parke"+h+str(cila), f)
def kms(h, h2=None, tip=0, per=.05, kal=.22, tuy=.16, kenar=None, dikis=None, h3=None, puruz=.94, kir=0., kuy=.50, bant=()):
    """kumaş: geniş ton, yumuşak hav (dokuma ayrıntısı oyunun gölgelendiricisinde). tip 1 boy çizgisi, 2 ekose, 3 çapraz, 4 enine bant.
       kenar (x0,x1,z0,z1,en): etek dikişi: kenara en uzaklıkta kıvrım çizgisi ve teyel"""
    def f(m):
        c = z.hx(h); d = m.ayir(m.loc); g = m.gur(m.loc, 3.4, 4, .55); hv = m.gur(m.loc, 95., 2, .6); a = m.kar(m.ara(g, .3, .72), kati(c, .90), kati(c, 1.07)); kb = m.mat('MULTIPLY', hv, .35)
        if h2:
            cz = lambda e, p=per, k=kal: m.ara(m.mat('PINGPONG', e, p/2), p/2*(1-k)-.0006, p/2*(1-k)+.0006); e = {1: d[0], 2: d[0], 3: m.mat('ADD', d[0], d[1]), 4: d[2]}[tip]; k = cz(e)
            if tip == 2: k = m.mat('MULTIPLY', m.mat('ADD', k, cz(d[2])), .5)
            a = m.kar(k, a, m.kar(m.ara(g, .3, .72), kati(z.hx(h2), .92), kati(z.hx(h2), 1.05)))
            if h3: a = m.kar(cz(m.mat('ADD', e, per*.33), per, kal*.35), a, z.hx(h3))
        a = m.kar(m.ara(hv, .42, .78, 0., tuy), a, kati(c, 1.5))
        if kenar:
            x0, x1, z0, z1, en = kenar; uz = m.mat('MINIMUM', m.mat('MINIMUM', m.mat('SUBTRACT', d[0], x0), m.mat('SUBTRACT', x1, d[0])), m.mat('MINIMUM', m.mat('SUBTRACT', d[2], z0), m.mat('SUBTRACT', z1, d[2])))
            ol = m.ara(m.mat('ABSOLUTE', m.mat('SUBTRACT', uz, en)), .0, .0042, 1., 0.); a = m.kar(m.mat('MULTIPLY', ol, .38), a, kati(c, .35)); ty = m.mat('MULTIPLY', m.ara(m.mat('ABSOLUTE', m.mat('SUBTRACT', uz, en-.0045)), .0008, .0020, 1., 0.), m.ara(m.mat('PINGPONG', m.mat('ADD', d[0], d[2]), .0055), .0018, .0026)); ty = m.mat('MULTIPLY', ty, 0. if dikis == '-' else 1.); a = m.kar(m.mat('MULTIPLY', ty, .75), a, z.hx(dikis) if dikis and dikis != '-' else kati(c, 1.9)); kb = m.mat('ADD', m.mat('SUBTRACT', kb, m.mat('MULTIPLY', ol, 1.6)), m.mat('ADD', m.mat('MULTIPLY', ty, .8), m.mat('MULTIPLY', m.ara(uz, en-.001, en+.002, 1., 0.), .5)))
        for bz, be, bh in bant: a = m.kar(m.ara(m.mat('ABSOLUTE', m.mat('SUBTRACT', d[2], bz)), be-.0004, be+.0004, .82, 0.), a, z.hx(bh))      # etek boyunca işlemeli bant
        if kir:      # kullanılmış çarşafın yumuşak kırışığı: gürültünün eş yükselti çizgisi boyunca uzun, ince sırtlar (3 mm)
            def sirt(olc, w): q = m.mat('ABSOLUTE', m.mat('SUBTRACT', m.gur(m.olc(m.loc, olc), 1., 2, .45), .5)); return m.mat('POWER', m.ara(q, 0., w, 1., 0.), 1.6)
            yer = m.ara(m.gur(m.loc, 2.6, 2), .38, .62, .25, 1.); kb = m.mat('ADD', kb, m.mat('MULTIPLY', m.mat('MULTIPLY', m.mat('ADD', sirt((3.4, 1., 7.5), .085), m.mat('MULTIPLY', sirt((8., 1., 5.), .07), .55)), yer), 3.0*kir))
        if kuy: a = m.kar(m.mat('MULTIPLY', m.kir(.085), kuy), a, kati(c, .30))      # kıvrım dibi: ay ve gök ışığı yumuşak, hacmi renk de taşır
        return m.son(a, puruz, 0., kb, .0009)
    return z._bir(f"kms{h}{h2}{tip}{per}{kal}{kenar}{h3}{puruz}{kir}{kuy}{bant}", f)
def dz(h, puruz=.6, met=0., gur=.05, kab=.0002, ol=30.):
    """düz sade yüzey (plastik, deri, kâğıt): beneksiz"""
    def f(m): c = z.hx(h); g = m.gur(m.dunya, 6., 3, .5); return m.son(m.kar(m.ara(g, .3, .7), kati(c, 1-gur), kati(c, 1+gur)), puruz, met, m.gur(m.dunya, ol, 2), kab)
    return z._bir(f"dz{h}{puruz}{met}{gur}{kab}{ol}", f)
def mtl(h, puruz=.35): return dz(h, puruz, 1., .06, .00012, 40.)
def yaprak_sayfa(h="d9cfb6"):
    """kitap ağzı: ince yaprak çizgileri (loc.y yükseklik)"""
    def f(m): c = z.hx(h); d = m.ayir(m.dunya); s = m.mat('SINE', m.mat('MULTIPLY', d[2], TAU/.0034)); g = m.gur(m.olc(m.dunya, (3., 3., 160.)), 1., 2); return m.son(m.kar(m.ara(m.mat('ADD', m.mat('MULTIPLY', s, .25), g), .2, .9), kati(c, .72), kati(c, 1.06)), .9, 0., s, .0002)
    return z._bir("sayfa"+h, f)

def krt(h="b48a5a"):
    """karton: düz, hafif oluk"""
    def f(m): c = z.hx(h); d = m.ayir(m.loc); g = m.gur(m.dunya, 5., 3, .5); return m.son(m.kar(m.ara(g, .3, .7), kati(c, .86), kati(c, 1.06)), .88, 0., m.mat('SINE', m.mat('MULTIPLY', d[0], TAU/.0085)), .00012)
    return z._bir("krt"+h, f)
def hasir(h="a5814c"):
    def f(m): c = z.hx(h); g = m.gur(m.olc(m.loc, (6., 60., 60.)), 1., 3, .6); g2 = m.gur(m.dunya, 7., 3); return m.son(m.kar(m.mat('MULTIPLY', m.rnd, .4), m.kar(m.ara(g, .3, .72), kati(c, .6), kati(c, 1.12)), kati(c, .55)), .72, 0., g, .0005)
    return z._bir("hasir"+h, f)
def yaprak(h="2f5a34"):
    def f(m): c = z.hx(h); d = m.ayir(m.attr("resuv").outputs["Vector"]); o = m.ara(m.mat('ABSOLUTE', m.mat('SUBTRACT', d[0], .5)), .010, .032, 1., 0.); y = m.ara(m.mat('PINGPONG', m.mat('ADD', d[1], m.mat('MULTIPLY', m.mat('ABSOLUTE', m.mat('SUBTRACT', d[0], .5)), -.55)), .055), .0, .010, 1., 0.); g = m.gur(m.loc, 14., 3); a = m.kar(m.ara(g, .3, .7), kati(c, .75), kati(c, 1.2)); a = m.kar(m.mat('MULTIPLY', m.mat('MAXIMUM', o, m.mat('MULTIPLY', y, .4)), .6), a, z.hx("a8bf78")); return m.son(a, .46, 0., m.mat('SUBTRACT', 0., m.mat('MAXIMUM', o, m.mat('MULTIPLY', y, .5))), .0008)
    return z._bir("yaprak"+h, f)
