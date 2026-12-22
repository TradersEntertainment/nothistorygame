# benz.py : kumaş benzetimi yardımcıları (Blender'ın kumaş çözücüsü). Koordinatlar Godot düzeni (x sağ, y yukarı, z öne).
#   coz(): başlangıç duruşu V0, dikiş/kesim biçimi Vr (kumaşın gerçek boyu), hedefe giden iğneler, çarpanlar → son duruş
import bpy, bmesh, math, time, os, numpy as np
from mathutils import Vector, noise
SIM = "/root/is/blender/yatak/sim/"; os.makedirs(SIM, exist_ok=True); TAU = math.tau
def G2B(V): V = np.asarray(V, np.float64); return np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1)
def B2G(V): return np.stack([V[:, 0], V[:, 2], -V[:, 1]], 1)
def temiz():
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.frame_start = 1
def nes(V, F, ad="k"):
    me = bpy.data.meshes.new(ad); me.from_pydata([tuple(v) for v in G2B(V)], [], [tuple(int(i) for i in f) for f in F]); me.update()
    o = bpy.data.objects.new(ad, me); bpy.context.scene.collection.objects.link(o); [setattr(p, "use_smooth", True) for p in me.polygons]; return o
def carpan(o, kal=0.004, sur=20., ic=0.03):
    o.modifiers.new("c", 'COLLISION'); c = o.collision; c.thickness_outer = kal; c.thickness_inner = ic; c.cloth_friction = sur; c.damping = 0.6; return o
def kutu_c(s, p, r=0.0, ry=0., pah=0.02, us=None, **k):
    """yuvarlak kenarlı kutu çarpan"""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts: v.co = Vector((v.co.x*s[0], v.co.y*s[1], v.co.z*s[2]))
    if pah: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(pah, min(s)*0.45), segments=3, profile=0.5, affect='EDGES')
    c, q = math.cos(math.radians(ry)), math.sin(math.radians(ry)); V = [(v.co.x*c+v.co.z*q+p[0], v.co.y+p[1], -v.co.x*q+v.co.z*c+p[2]) for v in bm.verts]; bm.verts.index_update(); F = [[v.index for v in f.verts] for f in bm.faces]; bm.free(); return carpan(nes(V, F, "ck"), **k)
def kure_c(rr, p, n=24, m=14, **k):
    V = [(rr[0]*math.sin(math.pi*j/m)*math.cos(TAU*i/n)+p[0], rr[1]*math.cos(math.pi*j/m)+p[1], rr[2]*math.sin(math.pi*j/m)*math.sin(TAU*i/n)+p[2]) for j in range(m+1) for i in range(n)]
    F = [(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for j in range(m) for i in range(n)]; o = nes(V, F, "kr"); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return carpan(o, **k)
def boru_c(nok, r, n=12, **k):
    """çubuk çarpan (uçları kapalı)"""
    P = [np.array(q, float) for q in nok]; V, F = [], []
    for i, q in enumerate(P):
        t = P[min(i+1, len(P)-1)]-P[max(i-1, 0)]; t /= np.linalg.norm(t); a = np.cross(t, (0, 0, 1.) if abs(t[2]) < .9 else (0, 1., 0)); a /= np.linalg.norm(a); b = np.cross(t, a); V += [tuple(q+(a*math.cos(TAU*j/n)+b*math.sin(TAU*j/n))*r) for j in range(n)]
    for i in range(len(P)-1): F += [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j) for j in range(n)]
    F += [tuple(range(n))[::-1], tuple(range((len(P)-1)*n, len(P)*n))]; o = nes(V, F, "cb"); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return carpan(o, **k)
def ag_c(V, F, **k): return carpan(nes(V, F, "ca"), **k)
def oynat(o, yol):
    """yol: [(kare, (dx,dy,dz) Godot)]"""
    for f, d in yol: o.location = (d[0], -d[2], d[1]); o.keyframe_insert("location", frame=f)
def izgara(nx, nz): return [(j*(nx+1)+i, (j+1)*(nx+1)+i, (j+1)*(nx+1)+i+1, j*(nx+1)+i+1) for j in range(nz) for i in range(nx)]
def coz(V0, F, Vr=None, kare=90, pin=None, hedef=None, hk=(1, 30), basinc=0., bgrup=None, dikis=False, kutle=0.12, ger=40., kes=12., bukul=0.8, kalite=8, kend=0.0045, mes=0.004, sur=20., hava=1.5, sonum=8., kucul=0., ad="kumas", zaman=1.):
    sc = bpy.context.scene; o = nes(V0, F, ad); o.shape_key_add(name="Basis"); kr = None
    if Vr is not None: kr = o.shape_key_add(name="rest"); kr.data.foreach_set("co", G2B(Vr).astype(np.float32).ravel()); kr.value = 0.
    if hedef is not None: kh = o.shape_key_add(name="hedef"); kh.data.foreach_set("co", G2B(hedef).astype(np.float32).ravel()); kh.value = 0.; kh.keyframe_insert("value", frame=hk[0]); kh.value = 1.; kh.keyframe_insert("value", frame=hk[1])
    md = o.modifiers.new("c", 'CLOTH'); s = md.settings; c = md.collision_settings
    if pin is not None:
        g = o.vertex_groups.new(name="pin")
        for i, w in (pin.items() if isinstance(pin, dict) else ((i, 1.) for i in pin)): g.add([int(i)], float(w), 'REPLACE')
        s.vertex_group_mass = "pin"; s.pin_stiffness = 1.
    s.quality = kalite; s.time_scale = zaman; s.mass = kutle; s.air_damping = hava; s.bending_model = 'ANGULAR'
    s.tension_stiffness = ger; s.compression_stiffness = ger; s.shear_stiffness = kes; s.bending_stiffness = bukul; s.tension_damping = sonum; s.compression_damping = sonum; s.shear_damping = sonum; s.bending_damping = 0.5; s.shrink_min = kucul
    if kr: s.rest_shape_key = kr
    if basinc:
        s.use_pressure = True; s.uniform_pressure_force = basinc
        if bgrup is not None:
            g = o.vertex_groups.new(name="bas"); [g.add([int(i)], float(w), 'REPLACE') for i, w in bgrup.items()]; s.vertex_group_pressure = "bas"
    c.use_collision = True; c.collision_quality = 3; c.distance_min = mes; c.friction = sur; c.use_self_collision = kend > 0; c.self_distance_min = max(kend, 0.0011); c.self_friction = 8.
    md.point_cache.frame_start = 1; md.point_cache.frame_end = kare; sc.frame_end = kare; t = time.time()
    for f in range(1, kare+1): sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); m = o.evaluated_get(dg).to_mesh(); A = np.empty(len(m.vertices)*3, np.float32); m.vertices.foreach_get("co", A); A = B2G(A.reshape(-1, 3))
    print("COZ", ad, len(A), "köşe", kare, "kare", round(time.time()-t, 1), "sn", "y", A[:, 1].min().round(3), A[:, 1].max().round(3), "nan" if np.isnan(A).any() else "", flush=True)
    bpy.data.objects.remove(o); sc.frame_set(1); return A
def kaydet(ad, V, F, L, **ek): np.savez_compressed(SIM+ad+".npz", V=np.asarray(V, np.float32), F=np.array([list(f)+[-1]*(4-len(f)) for f in F], np.int32), L=np.asarray(L, np.float32), **ek); print("KAYIT", ad, len(V), len(F), flush=True)
def oku(ad): d = np.load(SIM+ad+".npz"); return d["V"], [tuple(int(i) for i in f if i >= 0) for f in d["F"]], d["L"]
def yumusat(V, F, tur=2, k=0.4):
    """Laplace: benzetimin ağ boyundaki titremesini alır, kıvrımı bozmaz"""
    V = np.array(V, np.float64); E = np.array([(f[i], f[(i+1) % len(f)]) for f in F for i in range(len(f))]); n = np.zeros(len(V)); np.add.at(n, E[:, 0], 1); np.add.at(n, E[:, 1], 1)
    for q in (k, -k*1.04)*tur:
        T = np.zeros_like(V); np.add.at(T, E[:, 0], V[E[:, 1]]); np.add.at(T, E[:, 1], V[E[:, 0]]); V += (T/np.maximum(n, 1)[:, None]-V)*q
    return V
def onizle(par, yol, goz, bak, fov=45, en=900, spp=24, isik=None):
    """par: [(V,F,L|None,renk,cizgi)] hızlı bakış karesi"""
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
    for V, F, L, renk, cz in par:
        o = nes(V, F); m = bpy.data.materials.new("m"); nt = m.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*renk, 1); b.inputs["Roughness"].default_value = 0.9; o.data.materials.append(m)
        if L is not None and cz:
            a = o.data.attributes.new("loc", 'FLOAT_VECTOR', 'POINT'); a.data.foreach_set("vector", np.asarray(L, np.float32).ravel()); at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = "loc"; sp = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(at.outputs["Vector"], sp.inputs[0]); w = nt.nodes.new("ShaderNodeMath"); w.operation = 'PINGPONG'; nt.links.new(sp.outputs[0], w.inputs[0]); w.inputs[1].default_value = cz; g = nt.nodes.new("ShaderNodeMath"); g.operation = 'GREATER_THAN'; nt.links.new(w.outputs[0], g.inputs[0]); g.inputs[1].default_value = cz*0.75
            mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = 'RGBA'; nt.links.new(g.outputs[0], mx.inputs[0]); mx.inputs[6].default_value = (*renk, 1); mx.inputs[7].default_value = (*[min(1, x*3+.05) for x in renk], 1); nt.links.new(mx.outputs[2], b.inputs["Base Color"])
    w = bpy.data.worlds.new("w"); sc.world = w; w.node_tree.nodes["Background"].inputs[0].default_value = (.35, .45, .7, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .6
    l = bpy.data.lights.new("l", 'AREA'); l.energy = 60; l.size = .6; l.color = (1, .9, .75); lo = bpy.data.objects.new("l", l); sc.collection.objects.link(lo); q = Vector(G2B(np.array([isik or (goz[0]+1.6, goz[1]+.9, goz[2]-1.2)]))[0]); lo.location = q
    c = bpy.data.cameras.new("c"); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(fov); c.clip_start = .01; k = bpy.data.objects.new("c", c); sc.collection.objects.link(k); a, h = [Vector(G2B(np.array([v]))[0]) for v in (goz, bak)]; k.location = a; k.rotation_euler = (h-a).to_track_quat('-Z', 'Y').to_euler(); lo.rotation_euler = (h-q).to_track_quat('-Z', 'Y').to_euler(); sc.camera = k
    r = sc.render; r.engine = 'CYCLES'; sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 3; r.resolution_x = en; r.resolution_y = en*9//16; r.filepath = yol; sc.view_settings.view_transform = 'AgX'; bpy.ops.render.render(write_still=True)
