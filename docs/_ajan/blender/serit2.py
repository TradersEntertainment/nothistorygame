# serit2.py <yer> <gruplar,> <boy> : pah ve çıta gibi 1-5 doku eninde adalar geniş komşularından çok karanlık pişince karede kesik kesik siyah çizgi bırakıyor.
#   Dar adanın dokusu, 3 cm içindeki geniş adaların ortalamasının TABAN payından karanlık kalamaz (yön oranı korunur). serit.py'den sonra, paket.py'den önce.
import sys, os; import bpy, numpy as np
from scipy import ndimage as nd; from scipy.spatial import cKDTree
YER, B = sys.argv[1], int(sys.argv[3]); KOK = "/root/is/blender/"+YER+"/out/"; TABAN = float(os.environ.get("TABAN", .62)); TAVAN = float(os.environ.get("TAVAN", 1.35)); DAR = float(os.environ.get("DAR", 5.5))*B/2048
def yukle(f): im = bpy.data.images.load(f); im.colorspace_settings.name = 'Non-Color'; w, h = im.size; a = np.empty(w*h*4, np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); return a.reshape(h, w, 4)
def yaz(f, a): h, w = a.shape[:2]; im = bpy.data.images.new('y', w, h, float_buffer=True); im.colorspace_settings.name = 'Non-Color'; im.pixels.foreach_set(a.astype(np.float32).ravel()); im.filepath_raw = f; im.file_format = 'OPEN_EXR'; im.save(); bpy.data.images.remove(im)
for g in sys.argv[2].split(","):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=KOK+g+".glb"); o = [q for q in bpy.context.scene.objects if q.type == 'MESH'][0]; me = o.data; n = len(me.loops); uv = np.empty(n*2, np.float32); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)*B
    me.calc_loop_triangles(); m = len(me.loop_triangles); t = np.empty(m*3, np.int32); me.loop_triangles.foreach_get("loops", t); v = np.empty(m*3, np.int32); me.loop_triangles.foreach_get("vertices", v); co = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3); T = uv[t.reshape(-1, 3)]; X3 = co[v.reshape(-1, 3)]
    K = np.zeros((B, B), bool); P = np.zeros((B, B, 3), np.float32)
    for (a, b, c), (p, q, r) in zip(T, X3):
        x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)-.7).astype(int), 0); x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)+.7).astype(int), B); d = (b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if x1 <= x0 or y1 <= y0 or abs(d) < 1e-9: continue
        X, Y = np.meshgrid(np.arange(x0, x1)+.5, np.arange(y0, y1)+.5); u = ((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/d; w = ((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/d; e = .7/max(1e-3, min(np.hypot(*(b-a)), np.hypot(*(c-a)), np.hypot(*(c-b)))); ic = (u >= -e) & (w >= -e) & (u+w <= 1+e)
        K[y0:y1, x0:x1] |= ic; u, w = np.clip(u, 0, 1)[..., None], np.clip(w, 0, 1)[..., None]; P[y0:y1, x0:x1][ic] = (p+u*(q-p)+w*(r-p))[ic]
    en = nd.distance_transform_edt(K); genis = nd.maximum_filter(en, size=int(2*DAR)+1)*2 > DAR; D = K & ~genis; G = K & (en*2 > DAR*.8); A = [yukle(KOK+f"{g}_is{y}.exr") for y in range(3)]; top = sum(a[..., :3] for a in A); L = top@np.array((.3, .5, .2), np.float32)
    iy, ix = np.nonzero(G); s = max(1, len(iy)//900000); iy, ix = iy[::s], ix[::s]; ag = cKDTree(P[iy, ix]); dy, dx = np.nonzero(D); u, k = ag.query(P[dy, dx], k=12, distance_upper_bound=.03, workers=-1); var = np.isfinite(u); kk = np.where(var, k, 0); w = var/(u*0+1) if False else np.where(var, 1/(.004+np.where(var, u, 1.)), 0.); W = w.sum(1); ok = W > 0
    renk = (top[iy, ix][kk]*w[..., None]).sum(1)/np.maximum(W, 1e-9)[:, None]; hed = TABAN*(L[iy, ix][kk]*w).sum(1)/np.maximum(W, 1e-9); az = ok & (L[dy, dx] < hed); say = int(az.sum()); y_, x_ = dy[az], dx[az]
    tav = np.where(var, L[iy, ix][kk], 0.).max(1)*TAVAN+.0005; cok = ok & (L[dy, dx] > tav); oran = (tav/np.maximum(L[dy, dx], 1e-6))[cok]      # komşu adadan sızan parlak çizgi
    for q in range(3): A[q][dy[cok], dx[cok], :3] *= oran[:, None]
    ek = np.maximum(TABAN*renk[az]-top[y_, x_], 0.)/3
    for q in range(3): A[q][y_, x_, :3] += ek; yaz(KOK+f"{g}_is{q}.exr", A[q])
    print("SERIT2", g, "dar", int(D.sum()), "genis", int(G.sum()), "acilan", say, "kisilan", int(cok.sum()), flush=True)
