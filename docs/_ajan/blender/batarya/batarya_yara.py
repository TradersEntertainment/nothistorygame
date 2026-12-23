# batarya_yara.py : karşı surdaki iki kuşatma yarası (GOZ_B40_11) → /root/is/cikti/bat_yara.glb + bat_yara_kenar.png
# Yaranın içi P2'nin betiğiyle kurulur (mstrbought wip/ist3d-p2: devir/ist3d/p2/arac/uret_yara.py, ic(): kırık yanak, moloz çekirdek, kopuk tuğla kuşağı);
# burada yalnız çizgi (KONT), derinlik ve yığın bizim. Duvar kesilmez: oyunda delik, duvar düzlemindeki çizgiden (kenar resmi) süzülür.
# Çerçeve: w sağa (dünya +x), y yaranın durduğu duvarın dibinden yukarı, z dışarı (dünya +z); duvarın yüzü z = 0.
import sys, os, json, math, random
P2 = os.environ.get("P2_ARAC", "/root/is/p2/agac/devir/ist3d/p2/arac"); os.chdir(P2); sys.path.insert(0, P2)
import numpy as np, bpy
import uret_yara as U, isik
from uret_dip import parca, blok
C = "/root/is/cikti/"; DER = 1.55; UST = 12.12; X0 = {"A": 35., "B": -23.}          # X0: topun x'ine göre yeri; korkuluğun tabanı UST
KONT = {"A": [(1.9, -1.2, 1.4), (3.2, -1.9, 1.8), (4.6, -2.6, 1.7), (6.0, -2.7, 2.3), (7.4, -2.2, 3.1), (8.8, -2.6, 3.7), (10.2, -3.4, 4.0), (11.4, -3.9, 4.5), (12.2, -4.4, 4.9)],
        "B": [(1.8, -3.4, -1.0), (3.4, -3.5, 0.1), (5.0, -2.9, 1.2), (6.6, -1.7, 2.0), (8.2, -1.3, 3.5), (9.6, -0.9, 4.8), (11.0, -0.3, 5.3), (12.2, -0.2, 6.5)]}
PAL = [tuple(int(k["ort_srgb"][i:i+2], 16)/255 for i in (1, 3, 5)) for k in json.load(open(P2+"/../../ortak/ref/katman_palet.json"))["katman"]]
# 105 m öteden okunsun: dolgu taşları iki kat iri, çukur derin
src = open("uret_yara.py").read(); ns = U.__dict__
g = src[src.index("def ic(S, k"):src.index("def yigin(")]
for a, b in (("((.60, .42), (.34, .26))", "((1.25, .80), (.70, .46))"), ("(.7*A_*yogun, .9*A_*yogun)", "(.40*A_*yogun, .95*A_*yogun)")): assert g.count(a) == 1, a; g = g.replace(a, b)
exec(compile(g, "ic_uzak", "exec"), ns); U.EN_D = DER
def derin(S):
    y = np.array([(s[0]+s[1])/2 for s in S]); L = np.array([(s[2]+s[3])/2 for s in S]); R = np.array([(s[4]+s[5])/2 for s in S])
    def f(w, v):
        l, r_ = np.interp(v, y, L), np.interp(v, y, R); e = np.clip(np.minimum(w-l, r_-w)/1.1, 0, 1); e = e*e*(3-2*e); t = np.clip((v-1.8)/6., 0, 1)
        m = (.55+.85*t)+.16*math.sin(1.1*w+.9*v)+.10*math.sin(2.3*w-1.7*v+1.)
        if any(s[6] == "tugla" and s[0]-.01 < v < s[1]+.01 for s in S): m -= .22
        return float(np.clip(.50+(m-.50)*e, .42, DER-.05))
    return f
U._dn = derin
def renk(d):
    """katman → köşe rengi (P2 gölgelendiricisinin ton, kir ve kuytu hesabı); alfa: gök payı"""
    k = d["O"][:, 0].astype(int); c = np.array(PAL)[np.clip(k, 0, len(PAL)-1)]; c = c*(.80+.40*d["C"][:, 3:4])*(1-.62*np.clip(d["C"][:, 2:3]*1.0, 0, 1)*np.array([[.64, .69, .75]]))
    return np.c_[np.clip(c, 0, 1), np.clip(d["C"][:, 0], 0, 1)]
def yigin(ad, m, H, EN, DE, tohum):
    """dipteki yelpaze: harç tozu gövde, üstünde iriden ufağa bloklar; iriler dibe yakın üst üste, ufaklar uca yuvarlanmış"""
    r = random.Random(tohum); V, F, K = [], [], []
    def h(w, d_):
        q = math.hypot((w-m)/EN, d_/DE); return H*max(0, 1-q)**1.30*(1+.16*math.sin(w*1.7+tohum)*math.sin(d_*1.3))
    nx, nz = 18, 7
    for j in range(nz+1):
        for i in range(nx+1):
            a = math.pi*i/nx; q = j/nz; w = m-math.cos(a)*EN*q*(1+.10*math.sin(3*a+tohum)); d_ = math.sin(a)*DE*q*(1+.12*math.sin(5*a+1)); V.append((w, h(w, d_)-(.12 if j == nz else 0), d_)); K.append((.565+.05*r.random(), .485+.04*r.random(), .375+.03*r.random()))
    for j in range(nz):
        for i in range(nx): b = j*(nx+1)+i; F += [(b, b+nx+1, b+nx+2), (b, b+nx+2, b+1)]
    n0 = len(V); KO = []; YR = []
    for tur, n, b0, b1 in ((0, 17, .66, 1.1), (1, 48, .40, .66), (2, 56, .24, .38)):
        for _ in range(4000):
            if n <= 0: break
            a = r.uniform(0, math.pi); q = abs(r.gauss(0, (.34, .50, .72)[tur]));
            if q > (.80, 1.05, 1.32)[tur]: continue
            w = m-math.cos(a)*EN*q; d_ = max(.1, math.sin(a)*DE*q); b = r.uniform(b0, b1)
            if any(math.hypot(w-p, d_-s) < (b+e)*.42 for p, s, e in YR): continue
            YR.append((w, d_, b)); n -= 1
            P, Hu = blok(r, b, r.uniform(1.05, 1.6), r.uniform(.6, .9)) if tur < 2 else parca(r, b, r.uniform(1., 1.6), r.uniform(.6, .9), 1, 1)
            A = np.linalg.qr(np.array([[r.gauss(0, .5)+(i == j) for i in range(3)] for j in range(3)]))[0]; P = P@A.T; P = P+[w, h(w, d_)-P[:, 1].min()-np.ptp(P[:, 1])*r.uniform(.28, .46), d_]
            c = np.array(PAL[r.choice((0, 0, 2, 2, 3, 1))])*r.uniform(.92, 1.22); c = np.array(PAL[5])*1.0 if r.random() < .10 and tur else c
            for s, e in zip(Hu.simplices, Hu.equations):
                nn = A@e[:3]
                if nn[1] < -.7: continue
                b_ = len(V); q3 = P[s]; V += [tuple(x) for x in q3]; K += [tuple(np.clip(c*(1+.10*nn[1]), 0, 1))]*3; t = (b_, b_+1, b_+2); F.append(t if np.cross(q3[1]-q3[0], q3[2]-q3[0])@nn > 0 else (b_, b_+2, b_+1))
    V = np.array(V, float); F = np.array(F); K = np.array(K); N = np.zeros_like(V)
    for i in range(3): np.add.at(N, F[:, i], np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]))
    if N[:n0, 1].sum() < 0: F[:len(F)][:2*nx*nz] = F[:2*nx*nz][:, ::-1]; N[:n0] *= -1
    N[np.linalg.norm(N, axis=1) < 1e-9] = [0, 1, 0]; N /= np.linalg.norm(N, axis=1, keepdims=True); d = {"P": V, "N": N, "C": np.full((len(V), 4), .5), "I": F[:, ::-1]}
    dv = np.array([[m-9, 0, 0.], [m+9, 0, 0.], [m+9, 12, 0.], [m-9, 12, 0.]]); isik.pisir(d, [(dv, np.array([[0, 1, 2], [0, 2, 3]]))], 64, y0=.0); return V, N, F, np.c_[K, d["C"][:, 0]]
SAT = 96; KE = np.zeros((len(KONT), SAT, 3)); YP = {"A": (.3, 5.0, 7.2, 6.4), "B": (-1.9, 4.5, 8.0, 6.2)}
bpy.ops.wm.read_factory_settings(use_empty=True); T = [[], [], [], [], []]; n = 0
for q, (ad, kt) in enumerate(KONT.items()):
    r = random.Random(40+q); ince = []; Y = np.arange(kt[0][0], UST+.4, .62)            # çizgi yarım metrede bir kırılır
    for y in Y: ince.append((float(y), float(np.interp(y, [k[0] for k in kt], [k[1] for k in kt]))+r.uniform(-.50, .42), float(np.interp(y, [k[0] for k in kt], [k[2] for k in kt]))+r.uniform(-.42, .50)))
    S = U.cizgi("sag", ince, seed=q*3+1, alt=1.8, ust=UST+.02, X=0.); d = U.kur(ad, S, 0., 1, 7400+q, [], kork=False, y0=.0, yogun=1.0)
    I = np.asarray(d["I"]); P = d["P"]; K = renk(d); print(ad, "iç", len(I), "z", P[:, 2].min().round(2), P[:, 2].max().round(2), "y", P[:, 1].min().round(2), P[:, 1].max().round(2), "w", P[:, 0].min().round(2), P[:, 0].max().round(2), "renk", K.mean(0).round(2))
    # ağız: korkuluk da kopmuş. Çentiğin ardında iç sur görünür (düz yama, UV.y 0,5), kıyısında devrilmek üzere bloklar
    l, r_ = min(S[-1][2:4]), max(S[-1][4:6]); X_ = np.linspace(l-.15, r_+.15, 9); cv = [(x, UST-.03, -.02) for x in X_]+[(x+(.0 if 0 < i < 8 else (.35 if i else -.35)), 13.75, .30) for i, x in enumerate(X_)]; cf = [t for i in range(8) for t in ((i, i+1, i+10), (i, i+10, i+9))]
    AV, AF, AK_ = [], [], []
    for j in range(9):
        b = r.uniform(.42, .80)*(1.35 if j in (0, 8) else 1.); w = l+(r_-l)*(j+.5+r.uniform(-.25, .25))/9; G, Hu = blok(r, b, r.uniform(1.05, 1.5), r.uniform(.6, .95)); A = np.linalg.qr(np.array([[r.gauss(0, .3)+(i == k) for i in range(3)] for k in range(3)]))[0]; G = G@A.T+[w, UST-.04+b*r.uniform(.0, .30), r.uniform(-.8, -.25)]; c = np.array(PAL[r.choice((0, 2, 3))])*r.uniform(.95, 1.2)
        for s_, e in zip(Hu.simplices, Hu.equations): q3 = G[s_]; nn = A@e[:3]; t = len(AV); AV += [(x, n3) for x, n3 in zip(q3.tolist(), [nn]*3)]; AK_ += [(*np.clip(c, 0, 1), .75)]*3; AF.append((t, t+1, t+2))
    m = len(P); P = np.concatenate([P, [a[0] for a in AV], cv]); d["N"] = np.concatenate([d["N"], [a[1] for a in AV], np.tile([0, 0, 1.], (18, 1))]); K = np.concatenate([K, AK_, np.tile([.60, .55, .455, .9], (18, 1))]); I = np.concatenate([I, np.array(AF)+m, np.array(cf)+m+len(AV)]); tip = np.r_[np.ones(m+len(AV)), np.full(18, .5)]
    V2, N2, F2, K2 = yigin(ad, *YP[ad], 5+q); print(ad, "yığın", len(F2), "renk", K2.mean(0).round(2))
    T[0] += [P+[X0[ad], 0, 0], V2+[X0[ad], 0, 0]]; T[1] += [d["N"], N2]; T[2] += [I+n, F2+n+len(P)]; T[3] += [K, K2]; T[4] += [np.c_[np.full(len(P), q), tip], np.c_[np.full(len(V2), q), np.zeros(len(V2))]]; n += len(P)+len(V2)
    for i in range(SAT):
        y = (i+.5)/SAT*16.; s = [s for s in S if s[0] <= y < s[1]]
        if s: s = s[0]; t = (y-s[0])/(s[1]-s[0]); KE[q, i] = [(s[2]+(s[3]-s[2])*t)/16+.5, (s[4]+(s[5]-s[4])*t)/16+.5, 1]
P, N, I, K, UV = [np.concatenate(t) for t in T]
# sarım: yüzün normali köşe normaliyle aynı yanda
yn = np.cross(P[I[:, 1]]-P[I[:, 0]], P[I[:, 2]]-P[I[:, 0]]); te = (yn*N[I].mean(1)).sum(1) < 0; I[te] = I[te][:, ::-1]
np.savez(C+"bat_yara.npz", P=P, N=N, I=I, K=K, UV=UV, KE=KE)
me = bpy.data.meshes.new("Yara"); me.from_pydata([(p[0], -p[2], p[1]) for p in P], [], [tuple(map(int, t)) for t in I]); me.update()
ca = me.color_attributes.new("Color", "BYTE_COLOR", "POINT"); ca.data.foreach_set("color_srgb", K.astype(np.float32).ravel()); uv = me.uv_layers.new(name="UVMap"); L = np.array([l.vertex_index for l in me.loops]); uv.data.foreach_set("uv", (UV*[1, -1]+[0, 1])[L].astype(np.float32).ravel())          # glTF v'yi çevirir
for p in me.polygons: p.use_smooth = True
me.normals_split_custom_set_from_vertices([(a, -c, b) for a, b, c in N]); ob = bpy.data.objects.new("Yara", me); bpy.context.collection.objects.link(ob)
bpy.ops.export_scene.gltf(filepath=C+"bat_yara.glb", export_format="GLB", export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_materials="NONE", export_normals=True, export_yup=True)
G = "/home/user/nothistorygame/scripts/world/ist/batarya_yara.gd"; ust = [max(i for i in range(SAT) if KE[q, i, 2]) for q in range(len(KONT))]
for q, u in enumerate(ust): KE[q, u:] = KE[q, u]                       # korkuluğun boyunca ağız sürer
f = lambda v: "[" + ", ".join("%.2f" % x for x in v) + "]"
open(G, "w").write("extends RefCounted\n## class_name YOK. OTOMATİK: docs/_ajan/blender/batarya/batarya_yara.py yazar (karşı surdaki iki kuşatma yarasının duvardaki çizgisi).\n## Satır: %d dilim, 16 m; [sol], [sağ] (m, topun x'ine göre). Çizgi yoksa sol = sağ.\n" % SAT+"const SATIR := %d\n" % SAT+"const KENAR := [\n"+"".join("\t[%s,\n\t\t%s],\n" % tuple(f([(KE[q, i, j]*16-8+X0[k]) if KE[q, i, 2] else X0[k] for i in range(SAT)]) for j in (0, 1)) for q, k in enumerate(KONT))+"]\n")
print("toplam üçgen", len(I), "köşe", len(P), "glb", os.path.getsize(C+"bat_yara.glb"))
