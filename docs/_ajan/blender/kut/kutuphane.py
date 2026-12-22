# kutuphane.py <liste modülü> [ad,ad] : ortak malzeme kütüphanesi. Her malzemenin yordamlı tarifi döşenebilir kareye pişer:
#   kut/out/<ad>_{renk,orm,normal}.png ; oyunda mekânlar bu kareleri paylaşır (UV1, metre), ışık ayrı atlasta (UV2).
# liste modülü: LISTE = {ad: (malzeme, kenar metre, piksel)}
import sys, time, os; sys.path[0:0] = ['/root/is/blender/buro','/root/is/blender/kut','/root/is/blender/yatak','/root/is/blender/sokak','/root/is/blender/garaj']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import importlib, numpy as np
L = importlib.import_module(sys.argv[1]).LISTE; SEC = sys.argv[2].split(",") if len(sys.argv) > 2 else list(L); OUT = "/root/is/blender/kut/out/"; DUZENLI = ("karo","yolluk","tavan")      # düzenli desen: iki kopya aynı evrede, karşıtlık artırılmaz
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.use_adaptive_sampling = False; sc.cycles.use_denoising = False; sc.render.bake.margin = 0
def ort(a, N, K, nor=False, duzenli=False):
    """komşu payı karıştırarak döşenebilir yapar (değişinti korunur)"""
    for e in (0, 1):
        a = np.moveaxis(a, e, 0); w = np.arange(K, dtype=np.float32) / K; w = (w*w*(3-2*w)).reshape(-1, 1, 1); o = a.mean((0, 1), keepdims=True)
        b = o + ((a[:K]-o)*w + (a[N:N+K]-o)*(1-w)) / (1. if duzenli else np.sqrt(w*w + (1-w)**2)); a = np.concatenate([b, a[K:N]], 0); a = np.moveaxis(a, 0, e)
    if nor:
        v = a*2-1; v /= np.maximum(np.linalg.norm(v, axis=2, keepdims=True), 1e-5); a = v*0.5+0.5
    return np.clip(a, 0, 1)
for ad in SEC:
    mt, S, N = L[ad]; K = N//4; t = time.time(); P = N+K; k = S*P/N
    me = bpy.data.meshes.new(ad); me.from_pydata([(0,0,0),(k,0,0),(k,k,0),(0,k,0)], [], [(0,1,2,3)]); me.update()
    a = me.attributes.new("loc",'FLOAT_VECTOR','POINT'); a.data.foreach_set("vector", [c for v in me.vertices for c in (v.co.x+3.1, v.co.y+1.7, 0.37)]); a = me.attributes.new("rnd",'FLOAT','POINT'); a.data.foreach_set("value", [0.3]*4)
    u = me.uv_layers.new(name="UVMap"); [setattr(u.data[i], "uv", c) for i, c in enumerate(((0,0),(1,0),(1,1),(0,1)))]
    o = bpy.data.objects.new(ad, me); sc.collection.objects.link(o); me.materials.append(mt); nt = mt.node_tree; ck = nt.nodes["CIKIS"]
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    e = nt.nodes.new("ShaderNodeEmission"); c = nt.nodes.new("ShaderNodeCombineColor"); c.inputs[0].default_value = 1.
    for i, q in ((1,"P_puruz"),(2,"P_metal")):
        s = nt.nodes[q].inputs["Color"]
        if s.is_linked: nt.links.new(s.links[0].from_socket, c.inputs[i])
        else: c.inputs[i].default_value = s.default_value[0]
    nt.links.new(c.outputs[0], e.inputs[0]); hd = nt.nodes.new("ShaderNodeTexImage"); nt.nodes.active = hd
    for tur, uc, tip in (("renk", nt.nodes["P_renk"], 'EMIT'), ("orm", e, 'EMIT'), ("normal", nt.nodes["BSDF"], 'NORMAL')):
        im = bpy.data.images.new(ad+tur, P, P, float_buffer=False); im.colorspace_settings.name = 'sRGB' if tur == "renk" else 'Non-Color'; hd.image = im
        nt.links.new(uc.outputs[0], ck.inputs[0]); sc.cycles.samples = 4; bpy.ops.object.bake(type=tip)
        A = np.empty(P*P*4, np.float32); im.pixels.foreach_get(A); A = ort(A.reshape(P, P, 4)[:, :, :3], N, K, tur == "normal", ad in DUZENLI)
        q = bpy.data.images.new(ad+tur+"d", N, N); q.colorspace_settings.name = im.colorspace_settings.name; q.pixels.foreach_set(np.dstack([A, np.ones((N, N), np.float32)]).ravel()); q.filepath_raw = f"{OUT}{ad}_{tur}.png"; q.file_format = 'PNG'; q.save()
        bpy.data.images.remove(im); bpy.data.images.remove(q)
    bpy.data.objects.remove(o); print("KUT", ad, S, N, round(time.time()-t), flush=True)
print("KUT_BITTI", flush=True)
