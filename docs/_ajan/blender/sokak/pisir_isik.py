# pisir_isik.py <ışık adı|zemin,...> <spp> [boy çarpanı] : yer başına üç yönlü (RNM) ışık → out/is_<ad>.npz (A: ortalama renk, B: yön payları). Bir süreç, komşu yerleri sırayla pişirir.
import sys, time, os, json; sys.path.insert(0,'/root/is/blender/sokak')
import bpy, numpy as np, math
import sahne2 as SH, yerlesim2 as YR
from kit import C4, Vector
AD, SPP = sys.argv[1].split(","), int(sys.argv[2]); CR = float(sys.argv[3]) if len(sys.argv) > 3 else 1.; O = SH.O
BOY = {"bina":1024,"ceph":1024,"agac":512,"arab":512,"tepe":1024,"esik":512,"cop":384,"lamb":256,"moped":384,"mope":384,"bisi":384,"skut":384,"kedi":192,"roga":256,"izga":192,"kabl":256,"kepe":512,"biri":192,"yapr":256}
YON = [(math.sqrt(2/3),0.,1/math.sqrt(3)),(-1/math.sqrt(6),1/math.sqrt(2),1/math.sqrt(3)),(-1/math.sqrt(6),-1/math.sqrt(2),1/math.sqrt(3))]
def hazirla(sc):
    sc.render.engine = 'CYCLES'; c = sc.cycles; c.use_adaptive_sampling = False; c.max_bounces = 4; c.diffuse_bounces = 3; c.transmission_bounces = 3; c.use_denoising = False; c.samples = SPP; c.sample_clamp_indirect = 3.0; c.sample_clamp_direct = 0.; sc.render.bake.margin = 10; sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get("IPLIK","4"))
def pisir(o, G, ad, yonlu=True):
    m = o.data.materials[0].copy(); o.data.materials[0] = m; nt = m.node_tree; n = nt.nodes.new("ShaderNodeTexImage"); nt.nodes.active = n; nm = nt.nodes["YON"]; L = []
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; h, w = G
    for y in (range(3) if yonlu else (None,)):
        im = bpy.data.images.new("p",w,h,float_buffer=True); im.colorspace_settings.name = 'Non-Color'; n.image = im
        if y is not None:
            nm.inputs["Color"].default_value = (*[v*0.5+0.5 for v in YON[y]],1.)
            if y == 0: [nt.links.new(nm.outputs[0],nt.nodes[q].inputs["Normal"]) for q in ("DIF","GEC")]
        bpy.ops.object.bake(type='DIFFUSE',pass_filter={'DIRECT','INDIRECT'}); a = np.empty(w*h*4,np.float32); im.pixels.foreach_get(a); a = np.clip(np.nan_to_num(a.reshape(h,w,4)[...,:3]),0,60); bpy.data.images.remove(im)
        if h == w or not yonlu: a = SH.temizle(a)
        L.append(np.maximum(a,0.))
    return L
def bir(ad):
    t = time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); SH.AG.clear(); SH.ML.clear(); sc = bpy.context.scene; hazirla(sc)
    if ad == "zemin":
        ob = SH.kur(sc,None,atla=("zemin","tepe","esik")); W, H, X0, Z0, Lx, Lz = int(3072*CR), int(480*CR), -48., 2.9, 96., 15.; me = bpy.data.meshes.new("d"); V, F, UV = [], [], []
        for a,b,ya,yb in ((2.9,4.85,0.001,0.001),(4.85,10.,-0.172,-0.128),(10.,15.05,-0.128,-0.172),(15.05,17.9,0.001,0.001)):
            i = len(V); V += [tuple(C4@Vector(q)) for q in ((X0,ya,a),(X0,yb,b),(X0+Lx,yb,b),(X0+Lx,ya,a))]; F.append((i,i+1,i+2,i+3)); UV += [(0,(a-Z0)/Lz),(0,(b-Z0)/Lz),(1,(b-Z0)/Lz),(1,(a-Z0)/Lz)]
        me.from_pydata(V,[],F); u = me.uv_layers.new(name="u"); u.data.foreach_set("uv",[q for p in UV for q in p]); m = bpy.data.materials.new("z"); nt = m.node_tree; nt.nodes.clear(); d = nt.nodes.new("ShaderNodeBsdfDiffuse"); d.name = "DIF"; d.inputs[0].default_value = (0.05,0.05,0.05,1); g = nt.nodes.new("ShaderNodeBsdfTranslucent"); g.name = "GEC"; nm = nt.nodes.new("ShaderNodeNormalMap"); nm.name = "YON"; nt.links.new(d.outputs[0],nt.nodes.new("ShaderNodeOutputMaterial").inputs[0]); me.materials.append(m); o = bpy.data.objects.new("zemin_d",me); sc.collection.objects.link(o); sc.render.bake.margin = 0
        A = pisir(o,(H,W),ad,False)[0]; np.savez_compressed(O+"is_zemin.npz",A=A.astype(np.float16)); print("ISIK zemin",W,H,"sn",round(time.time()-t),"ort",A.mean((0,1)).round(4),"enb",round(float(A.max()),2),flush=True); return
    y = [q for q in YR.Y if q["isik"] == ad][0]; ob = SH.kur(sc,(y["p"][0],y["p"][2]) if y["ad"] not in ("tepe",) else None if False else ((120.,12.) if y["yaw"] == 0 else (-120.,8.)),48. if y["ad"] != "tepe" else 5.,ozel=y.get("ozel",""),hedef=ad); o = ob[ad]; o.location.z += 0.03 if y["ad"] in ("rogar","izgara") else 0.; yak_ = abs(y["p"][0]) < 27 and y["ad"] != "tepe"; b = {"araba_1":1024,"esik_1":1024}.get(ad,BOY[y["ad"][:4]]); b = int((b if yak_ or b < 512 or y["ad"] == "tepe" else max(256,b//2))*CR); ts = time.time(); L = pisir(o,(b,b),ad,yak_ and not y["ad"].startswith("agac")); L = L if len(L) == 3 else L*3; A = sum(L)/3; l = np.stack([q.mean(-1) for q in L],-1); B = l/np.maximum(l.sum(-1,keepdims=True),1e-6); B[l.sum(-1) < 1e-6] = 1/3
    np.savez_compressed(O+f"is_{ad}.npz",A=A.astype(np.float16),B=B.astype(np.float16)); print("ISIK",ad,b,"kur",round(ts-t),"sn",round(time.time()-t),"ort",A.mean((0,1)).round(4),"p99",np.percentile(A,99).round(2),flush=True)
for a in AD:
    try: bir(a)
    except Exception as e: import traceback; traceback.print_exc(); print("HATA",a,e,flush=True)
print("ISIK_BITTI",len(AD),flush=True)
