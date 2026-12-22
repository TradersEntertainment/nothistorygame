# pisir3.py <yer> <modül> <grup> <boy> [say] : pisir2'nin büro sürümü.
#   (1) odadan hiç görünmeyen yüzler silinir (yürünen yerden ışın), (2) UV yoğunluğu malzemeye göre (yazı/kâğıt sık, tavan seyrek), (3) kir ve AO öbür
#   parçalar yerindeyken pişer (temas karartısı), (4) ışıma tam boyda, dar payla pişer (komşu adaya sızmaz), (5) "zemin" tek kuşbakışı ada.
import sys, time, os; YER, MOD = sys.argv[1:3]; sys.path[0:0] = ['/root/is/blender/'+YER, '/root/is/blender/sokak', '/root/is/blender/garaj']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import importlib, math, numpy as np; oda = importlib.import_module(MOD)
from mathutils.bvhtree import BVHTree
from kit import *
G, BOY = sys.argv[3], int(sys.argv[4]); SAY = len(sys.argv) > 5 and sys.argv[5] == "say"; YAL = os.environ.get("TUR","renk,orm,normal,yayin").split(","); OUT = f"/root/is/blender/{YER}/out"; sc = bpy.context.scene; t0 = time.time(); oda.hepsi()
DUZ = {"zemin"}; GIZLI = {"damga","dosya","kapsul","cita"}; HAREKET = set(oda.YER); AGIRLIK = getattr(oda,"AGIRLIK",{}); GOZ = oda.GOZ
def birlestir(l, ad):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.convert(target='MESH')
    if len(l) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = ad; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); return o
TUM = {a: birlestir(l, a) for a, l in GRUP.items() if l}; ucg = lambda o: sum(len(p.vertices)-2 for p in o.data.polygons)
for a,(x,y,zz,r) in oda.YER.items(): TUM[a].matrix_world = C4 @ T((x,y,zz)) @ R(0,r,0) @ C4.inverted()
bpy.context.view_layer.update()
def ayikla(a):
    """odadaki göz noktalarının hiçbirinden görünmeyen yüzleri sil (bir halka pay bırakılır)"""
    o = TUM[a]; VV, FF = [], []; k = 0
    for b,q in TUM.items():
        if b in HAREKET: continue
        me = q.data; v = np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get("co",v); VV.append(v.reshape(-1,3)); FF += [[i+k for i in p.vertices] for p in me.polygons]; k += len(me.vertices)
    bv = BVHTree.FromPolygons([tuple(v) for v in np.concatenate(VV).tolist()], FF); me = o.data; n = len(me.polygons); g = np.array([C4 @ Vector(p) for p in GOZ],np.float32); C = np.empty(n*3,np.float32); me.polygons.foreach_get("center",C); C = C.reshape(-1,3); N = np.empty(n*3,np.float32); me.polygons.foreach_get("normal",N); N = N.reshape(-1,3); AL = np.empty(n,np.float32); me.polygons.foreach_get("area",AL)
    gor = np.zeros(n,bool); vs = me.vertices; rc = bv.ray_cast
    for i in range(n):
        c = Vector(C[i]); nn = Vector(N[i]); d = g-C[i]; u = np.sqrt((d*d).sum(1)); on = np.nonzero((d@N[i])/u > 0.01)[0]
        if len(on) == 0: continue
        kos = [vs[v].co for v in me.polygons[i].vertices]; nk = [c]+[c.lerp(v,0.90) for v in kos]
        if AL[i] > 0.004: nk += [kos[j].lerp(kos[(j+1)%len(kos)],0.5).lerp(c,0.12) for j in range(len(kos))]
        if AL[i] > 0.05: nk += [kos[j].lerp(kos[(j+k_)%len(kos)],t_).lerp(c,s_) for j in range(len(kos)) for k_ in (1,2) for t_ in (0.25,0.75) for s_ in (0.1,0.5)]
        for q in nk:
            p = q+nn*0.0008; bul = False
            for j in on:
                h = Vector(g[j])-p; L = h.length; 
                if rc(p,h/L,L)[0] is None: bul = True; break
            if bul: gor[i] = True; break
    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); tut = gor.copy()
    for i in np.nonzero(gor)[0]:
        for e in bm.faces[i].edges:
            for f in e.link_faces: tut[f.index] = True
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not tut[f.index]], context='FACES'); bm.to_mesh(me); bm.free(); return n, int(tut.sum())
if SAY:
    for a in (G.split(",") if G != "hepsi" else TUM): 
        u = ucg(TUM[a]); r = ayikla(a) if a not in HAREKET|DUZ else None; print("SAY", a, u, "->", ucg(TUM[a]), r, round(time.time()-t0), flush=True)
    sys.exit()
o = TUM[G]; u0 = ucg(o)
if G not in HAREKET|DUZ: ayikla(G)
print("AYIK", G, u0, "->", ucg(o), round(time.time()-t0), flush=True)
[setattr(q, 'hide_render', a != G and (a in GIZLI or G in HAREKET-{"kol"})) for a,q in TUM.items()]
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
if G in DUZ:
    x0, z0, B = oda.ZEMIN; uv = o.data.uv_layers.new(name="UVMap"); v = np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get("co",v); v = v.reshape(-1,3); lv = np.empty(len(o.data.loops),np.int32); o.data.loops.foreach_get("vertex_index",lv); U = np.stack([(v[lv,0]-x0)/B, 1-(-v[lv,1]-z0)/B],1).astype(np.float32); uv.data.foreach_set("uv",U.ravel())
else:
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.0, area_weight=0.0, correct_aspect=True, scale_to_bounds=False); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
    W_ = np.array([next((w for k,w in AGIRLIK.items() if s.material.name.startswith(k)),1.0) for s in o.material_slots],np.float32); mi = np.empty(len(o.data.polygons),np.int32); o.data.polygons.foreach_get("material_index",mi); lt = np.empty(len(o.data.polygons),np.int32); o.data.polygons.foreach_get("loop_total",lt); w = np.repeat(W_[mi],lt); uv = o.data.uv_layers.active; U = np.empty(len(o.data.loops)*2,np.float32); uv.data.foreach_get("uv",U); U = U.reshape(-1,2)*w[:,None]; o.data.calc_loop_triangles(); _t = np.empty(len(o.data.loop_triangles)*3,np.int32); o.data.loop_triangles.foreach_get('loops',_t); _q = U[_t.reshape(-1,3)]; _a = np.abs((_q[:,1,0]-_q[:,0,0])*(_q[:,2,1]-_q[:,0,1])-(_q[:,1,1]-_q[:,0,1])*(_q[:,2,0]-_q[:,0,0])).sum()/2; U *= math.sqrt(0.55/max(_a,1e-9)); uv.data.foreach_set("uv",U.ravel())
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, margin_method='ADD', margin=1.6/BOY); bpy.ops.object.mode_set(mode='OBJECT')
sys.path.append('/root/is/blender'); import agirlikli_bl; _o = agirlikli_bl.sapma(o); agirlikli_bl.uygula(o); print('NORMAL', G, 'sapma %.1f -> %.1f derece' % (_o, agirlikli_bl.sapma(o)), round(time.time()-t0), flush=True)
A3 = sum(p.area for p in o.data.polygons); U = np.empty(len(o.data.loops)*2,np.float32); o.data.uv_layers.active.data.foreach_get("uv",U); U = U.reshape(-1,2); o.data.calc_loop_triangles(); T3 = np.empty(len(o.data.loop_triangles)*3,np.int32); o.data.loop_triangles.foreach_get("loops",T3); q = U[T3.reshape(-1,3)]; e1, e2 = q[:,1]-q[:,0], q[:,2]-q[:,0]; A2 = np.abs(e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0]).sum()/2
print("UV", G, round(time.time()-t0), "doluluk", round(float(A2),2), "ort mm/piksel", round(1000*math.sqrt(A3/A2)/BOY,2), flush=True)
sc.render.engine = 'CYCLES'; sc.cycles.use_adaptive_sampling = False; sc.cycles.max_bounces = 2; sc.cycles.use_denoising = False
if len(YAL) < 4:      # TUR=renk,yayin : yalnız değişen dokular; UV önceki GLB'den alınır (geometri aynıysa)
    import json, struct; _b = open(f"{OUT}/{G}.glb","rb").read(); _n = struct.unpack("<I",_b[12:16])[0]; _j = json.loads(_b[20:20+_n]); _p = _j["meshes"][0]["primitives"][0]
    def _ac(i): _a = _j["accessors"][i]; _v = _j["bufferViews"][_a["bufferView"]]; _d = {5126:np.float32,5123:np.uint16,5125:np.uint32}[_a["componentType"]]; _k = {"SCALAR":1,"VEC2":2,"VEC3":3}[_a["type"]]; return np.frombuffer(_b,_d,_a["count"]*_k,28+_n+_v.get("byteOffset",0)+_a.get("byteOffset",0)).reshape(-1,_k)
    _P, _U, _I = _ac(_p["attributes"]["POSITION"]), _ac(_p["attributes"]["TEXCOORD_0"]), _ac(_p["indices"]).reshape(-1); _L = T3; _V = np.empty(len(o.data.loops),np.int32); o.data.loops.foreach_get("vertex_index",_V); _C = np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get("co",_C); _C = _C.reshape(-1,3); _C = np.stack([_C[:,0],_C[:,2],-_C[:,1]],1)
    _s = float(np.abs(_C[_V[_L]]-_P[_I]).max()) if len(_L) == len(_I) else 9.; print("UV_ONCEKI", G, "konum sapması (mm)", round(_s*1000,4), flush=True)
    if _s > 2e-4:      # üçgen sırası farklıysa: ağırlık merkezi + normal ile eşle
        from mathutils.kdtree import KDTree; _A = _C[_V[_L]].reshape(-1,3,3); _B = _P[_I].reshape(-1,3,3); _an = np.cross(_A[:,1]-_A[:,0],_A[:,2]-_A[:,0]); _bn = np.cross(_B[:,1]-_B[:,0],_B[:,2]-_B[:,0]); _an /= np.maximum(np.linalg.norm(_an,axis=1,keepdims=True),1e-12); _bn /= np.maximum(np.linalg.norm(_bn,axis=1,keepdims=True),1e-12); _ka, _kb = _A.mean(1)+_an*0.05, _B.mean(1)+_bn*0.05
        _k = KDTree(len(_kb)); [_k.insert(v,i) for i,v in enumerate(_kb.tolist())]; _k.balance(); _e = np.array([_k.find(v)[1] for v in _ka.tolist()]); _BB = _B[_e]; _D = np.linalg.norm(_A[:,:,None]-_BB[:,None],axis=3); _q = _D.argmin(2); _s = float(np.percentile(_D.min(2),99.99)); print("UV_ESLE", G, "sapma (mm) %99,99", round(_s*1000,4), "enb", round(float(_D.min(2).max())*1000,3), flush=True); _I = _I.reshape(-1,3)[_e[:,None],_q].reshape(-1)
    if _s > 2e-4: print("GEOMETRI_DEGISTI", G, "tam pişirme gerekir", flush=True); sys.exit(3)
    U = np.zeros((len(o.data.loops),2),np.float32); U[_L] = np.stack([_U[_I][:,0],1-_U[_I][:,1]],1); o.data.uv_layers.active.data.foreach_set("uv",U.ravel()); o.data.update()
def pis(ad, tip, spp, boy, uc=None, pay=6, **k):
    if ad not in YAL: im = bpy.data.images.load(f"{OUT}/{G}_{ad}.png"); im.colorspace_settings.name = 'sRGB' if ad == "renk" else 'Non-Color'; return im
    t = time.time(); fl = ad == "yayin"; im = bpy.data.images.new(G+"_"+ad, boy, boy, float_buffer=fl); im.colorspace_settings.name = 'sRGB' if ad == "renk" else 'Non-Color'; sc.render.bake.margin = pay; sc.render.bake.margin_type = 'EXTEND'
    for ms in o.material_slots:
        nt = ms.material.node_tree; n = nt.nodes.get("PIS") or nt.nodes.new("ShaderNodeTexImage"); n.name = "PIS"; n.image = im; nt.nodes.active = n; ck = nt.nodes["CIKIS"]
        if uc == "orm":
            e = nt.nodes.get("P_orm")
            if e is None:
                e = nt.nodes.new("ShaderNodeEmission"); e.name = "P_orm"; c = nt.nodes.new("ShaderNodeCombineColor"); ca = nt.nodes.new("ShaderNodeMath"); ca.operation = 'MULTIPLY'
                for j,(ms_,sm) in enumerate(((0.35,8),(0.045,8))): ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.samples = sm; ao.inputs["Distance"].default_value = ms_; nt.links.new(ao.outputs["AO"], ca.inputs[j])
                nt.links.new(ca.outputs[0], c.inputs[0])
                for i, a in ((1,"P_puruz"),(2,"P_metal")):
                    s = nt.nodes[a].inputs["Color"]
                    if s.is_linked: nt.links.new(s.links[0].from_socket, c.inputs[i])
                    else: c.inputs[i].default_value = s.default_value[0]
                nt.links.new(c.outputs[0], e.inputs["Color"])
            nt.links.new(e.outputs[0], ck.inputs[0])
        elif uc: nt.links.new(nt.nodes["P_"+uc].outputs[0], ck.inputs[0])
        else: nt.links.new(nt.nodes["BSDF"].outputs[0], ck.inputs[0])
    sc.cycles.samples = spp; bpy.ops.object.bake(type=tip, **k); im.filepath_raw = f"{OUT}/{G}_{ad}.{'exr' if fl else 'png'}"; im.file_format = 'OPEN_EXR' if fl else 'PNG'
    if not fl: im.save()
    print("PIS", G, ad, round(time.time()-t), flush=True); return im
renk = pis("renk",'EMIT',5 if BOY < 3000 else 4,BOY,"renk"); orm = pis("orm",'EMIT',4,BOY//2 if BOY > 1024 else BOY,"orm",4); nor = pis("normal",'NORMAL',4,BOY)
f = f"{OUT}/{G}_yayin.exr"
if any(s.material.node_tree.nodes["P_isik"].inputs["Color"].is_linked or max(s.material.node_tree.nodes["P_isik"].inputs["Color"].default_value[:3]) > 0 for s in o.material_slots):
    if "yayin" in YAL: yay = pis("yayin",'EMIT',4,max(64,BOY//2),"isik",2); yay.save()
elif os.path.exists(f): os.remove(f)
m = bpy.data.materials.new(G); nt = m.node_tree; b = nt.nodes["Principled BSDF"]
def t(im): n = nt.nodes.new("ShaderNodeTexImage"); n.image = im; return n
nt.links.new(t(renk).outputs[0], b.inputs["Base Color"])
o.data.materials.clear(); o.data.materials.append(m); o.matrix_world = Matrix.Identity(4)
for p in o.data.polygons: p.material_index = 0
for x in ("loc","rnd","resuv"):
    if x in o.data.attributes: o.data.attributes.remove(o.data.attributes[x])
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=f"{OUT}/{G}.glb", use_selection=True, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=90, export_yup=True, export_tangents=False, export_apply=False)
print("BITTI", G, round(time.time()-t0), os.path.getsize(f"{OUT}/{G}.glb")//1024, "KB", flush=True)
