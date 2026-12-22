# serit.py <yer> <gruplar,> <boy> : pişmiş ışıkta dar uzun adaların (silme, süpürgelik, pervaz, çerçeve) kumu: yalnız ada içinde ve boyunca ortanca süzgeç
#   (ışığın keskin kenarı korunur); ayrıca ada kıyısındaki yarım kaplı dokular içeriden doldurulur. isikla.py'den sonra, paket.py'den önce.
import sys, os, warnings; import bpy, numpy as np
from scipy import ndimage as nd
YER, B = sys.argv[1], int(sys.argv[3]); KOK = "/root/is/blender/"+YER+"/out/"; sys.path.insert(0, "/root/is/blender"); from temizle import doldur
warnings.simplefilter("ignore")
def yukle(f): im = bpy.data.images.load(f); im.colorspace_settings.name = 'Non-Color'; w, h = im.size; a = np.empty(w*h*4, np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); return a.reshape(h, w, 4)
def yaz(f, a): h, w = a.shape[:2]; im = bpy.data.images.new('y', w, h, float_buffer=True); im.colorspace_settings.name = 'Non-Color'; im.pixels.foreach_set(a.astype(np.float32).ravel()); im.filepath_raw = f; im.file_format = 'OPEN_EXR'; im.save(); bpy.data.images.remove(im)
for g in sys.argv[2].split(","):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=KOK+g+".glb"); o = [q for q in bpy.context.scene.objects if q.type == 'MESH'][0]; me = o.data; n = len(me.loops); uv = np.empty(n*2, np.float32); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)*B
    me.calc_loop_triangles(); t = np.empty(len(me.loop_triangles)*3, np.int32); me.loop_triangles.foreach_get("loops", t); T = uv[t.reshape(-1, 3)]; K = np.zeros((B, B), bool)
    for a, b, c in T:      # doku ortası üçgenin içinde mi
        x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int), 0); x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int), B); d = (b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if x1 <= x0 or y1 <= y0 or abs(d) < 1e-9: continue
        X, Y = np.meshgrid(np.arange(x0, x1)+.5, np.arange(y0, y1)+.5); u = ((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/d; v = ((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/d; K[y0:y1, x0:x1] |= (u >= 0) & (v >= 0) & (u+v <= 1)
    Ko = nd.binary_erosion(K); K2 = Ko | (K & ~nd.binary_dilation(Ko, iterations=2)); e, m = nd.label(K, np.ones((3, 3))); kt = nd.find_objects(e); A = [yukle(KOK+f"{g}_is{y}.exr") for y in range(3)]; say = 0
    for i, s in enumerate(kt):
        h, w = s[0].stop-s[0].start, s[1].stop-s[1].start; uz, dar = max(h, w), min(h, w)
        if uz < 24 or dar > 150 or uz/dar < 2.5: continue
        say += 1; M = (e[s] == i+1) & K2[s]; k = min(14, uz//6); ek = 0 if h >= w else 1
        for q in range(3):
            P = np.where(M[..., None], A[q][s][..., :3], np.nan); P = P if ek == 0 else P.transpose(1, 0, 2); D = np.pad(P, ((k, k), (0, 0), (0, 0)), constant_values=np.nan); S = np.stack([D[j:j+P.shape[0]] for j in range(2*k+1)]); R = np.nanmedian(S, 0); W = np.exp(-.5*(np.arange(-3, 4)/1.6)**2)
            D = np.pad(R, ((3, 3), (0, 0), (0, 0)), constant_values=np.nan); S = np.stack([D[j:j+P.shape[0]] for j in range(7)]); w_ = W[:, None, None, None]*~np.isnan(S); R = np.nansum(S*w_, 0)/np.maximum(w_.sum(0), 1e-6); R = R if ek == 0 else R.transpose(1, 0, 2); m_ = M & ~np.isnan(R).any(2); A[q][s][m_, :3] = R[m_]
    for q in range(3): A[q][..., :3] = doldur(A[q][..., :3], K2); yaz(KOK+f"{g}_is{q}.exr", A[q])
    print("SERIT", g, "ada", m, "suzulen", say, "kaplama", round(float(K.mean()), 3), flush=True)
