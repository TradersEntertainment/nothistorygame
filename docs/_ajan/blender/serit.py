# serit.py <yer> <gruplar,> <boy> : pişmiş ışıkta dar uzun adaların (silme, süpürgelik, pervaz, çerçeve) kumu: yalnız ada içinde ve boyunca ortanca süzgeç
#   (ışığın keskin kenarı korunur). Yarım kaplı kenar dokuları YALNIZ kendi adasından, adalar arası boşluk en yakın adadan dolar: komşu adanın ışığı kenara sızıp
#   çizgi bırakmaz. isikla.py'den sonra, serit2.py ve paket.py'den önce.
import sys, os, warnings; import bpy, numpy as np
from scipy import ndimage as nd; from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
YER, B = sys.argv[1], int(sys.argv[3]); KOK = "/root/is/blender/"+YER+"/out/"; warnings.simplefilter("ignore")
def yukle(f): im = bpy.data.images.load(f); im.colorspace_settings.name = 'Non-Color'; w, h = im.size; a = np.empty(w*h*4, np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); return a.reshape(h, w, 4)
def yaz(f, a): h, w = a.shape[:2]; im = bpy.data.images.new('y', w, h, float_buffer=True); im.colorspace_settings.name = 'Non-Color'; im.pixels.foreach_set(a.astype(np.float32).ravel()); im.filepath_raw = f; im.file_format = 'OPEN_EXR'; im.save(); bpy.data.images.remove(im)
def adalar(uv, t):      # üçgen -> ada: köşesinin yeri aynı olan üçgenler
    _, k = np.unique(np.round(uv[t]*64).astype(np.int64)@np.array([1 << 24, 1]), return_inverse=True); k = k.reshape(-1, 3); n = k.max()+1; i = np.concatenate([k[:, 0], k[:, 1]]); j = np.concatenate([k[:, 1], k[:, 2]]); _, e = connected_components(coo_matrix((np.ones(len(i)), (i, j)), (n, n)), directed=False); return e[k[:, 0]]+1
KOMSU = sorted(((y, x) for y in range(-3, 4) for x in range(-3, 4) if (y, x) != (0, 0)), key=lambda q: q[0]**2+q[1]**2)
for g in sys.argv[2].split(","):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=KOK+g+".glb"); o = [q for q in bpy.context.scene.objects if q.type == 'MESH'][0]; me = o.data; n = len(me.loops); uv = np.empty(n*2, np.float32); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)*B
    me.calc_loop_triangles(); t = np.empty(len(me.loop_triangles)*3, np.int32); me.loop_triangles.foreach_get("loops", t); t = t.reshape(-1, 3); T = uv[t]; KIM = adalar(uv, t); I = np.zeros((B, B), np.int32); Y_ = np.zeros((B, B), np.int32)
    for (a, b, c), kim in zip(T, KIM):      # I: doku ortası üçgenin içinde; Y_: ortası dışarıda ama kenarı değiyor
        x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)-.7).astype(int), 0); x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)+.7).astype(int), B); d = (b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if x1 <= x0 or y1 <= y0 or abs(d) < 1e-9: continue
        X, Y = np.meshgrid(np.arange(x0, x1)+.5, np.arange(y0, y1)+.5); u = ((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/d; v = ((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/d; w = 1-u-v; A2 = abs(d); ic = (u >= 0) & (v >= 0) & (w >= 0)
        kn = (u*A2/max(1e-6, np.hypot(*(c-a))) >= -.75) & (v*A2/max(1e-6, np.hypot(*(b-a))) >= -.75) & (w*A2/max(1e-6, np.hypot(*(c-b))) >= -.75); I[y0:y1, x0:x1][ic] = kim; Y_[y0:y1, x0:x1][kn] = kim
    K = I > 0; kom = lambda M, y, x: np.roll(M, (y, x), (0, 1))
    Ko = K.copy()
    for y, x in ((0, 1), (0, -1), (1, 0), (-1, 0)): Ko &= kom(I, y, x) == I
    yakin = np.zeros_like(K)
    for y, x in KOMSU[:20]: yakin |= kom(Ko, y, x) & (kom(I, y, x) == I)
    K2 = Ko | (K & ~yakin)      # güvenilir doku: ada içi, ya da içi olmayacak kadar dar adanın kendisi
    E = np.where(K, I, Y_); A = [yukle(KOK+f"{g}_is{y}.exr") for y in range(3)]; say = 0; kt = nd.find_objects(I)
    for i, s in enumerate(kt):
        if s is None: continue
        h, w = s[0].stop-s[0].start, s[1].stop-s[1].start; uz, dar = max(h, w), min(h, w)
        if uz < 24 or dar > 150 or uz/dar < 2.5: continue
        say += 1; M = (I[s] == i+1) & K2[s]; k = min(14, uz//6); ek = 0 if h >= w else 1
        for q in range(3):
            P = np.where(M[..., None], A[q][s][..., :3], np.nan); P = P if ek == 0 else P.transpose(1, 0, 2); D = np.pad(P, ((k, k), (0, 0), (0, 0)), constant_values=np.nan); S = np.stack([D[j:j+P.shape[0]] for j in range(2*k+1)]); R = np.nanmedian(S, 0); W = np.exp(-.5*(np.arange(-3, 4)/1.6)**2)
            D = np.pad(R, ((3, 3), (0, 0), (0, 0)), constant_values=np.nan); S = np.stack([D[j:j+P.shape[0]] for j in range(7)]); w_ = W[:, None, None, None]*~np.isnan(S); R = np.nansum(S*w_, 0)/np.maximum(w_.sum(0), 1e-6); R = R if ek == 0 else R.transpose(1, 0, 2); m_ = M & ~np.isnan(R).any(2); A[q][s][m_, :3] = R[m_]
    by, bx = np.nonzero((E > 0) & ~K2); kay = np.full(len(by), -1, np.int64); kim = E[by, bx]      # kenar dokusu: kendi adasının en yakın güvenilir dokusu
    for y, x in KOMSU:
        yy, xx = np.clip(by+y, 0, B-1), np.clip(bx+x, 0, B-1); uy = (kay < 0) & K2[yy, xx] & (I[yy, xx] == kim); kay[uy] = yy[uy]*B+xx[uy]
    var = kay >= 0; dol = K2.copy(); dol[by[var], bx[var]] = True; dol |= K
    _, (iy, ix) = nd.distance_transform_edt(~dol, return_indices=True)
    for q in range(3):
        R = A[q][..., :3]; R[by[var], bx[var]] = R.reshape(-1, 3)[kay[var]]; A[q][..., :3] = R[iy, ix]; yaz(KOK+f"{g}_is{q}.exr", A[q])
    print("SERIT", g, "ada", int(KIM.max()), "suzulen", say, "kenar", int(var.sum()), "kaplama", round(float(K.mean()), 3), flush=True)
