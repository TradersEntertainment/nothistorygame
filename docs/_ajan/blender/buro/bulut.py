# bulut.py <en> <spp> [no,no] : pencere manzarasının bulutları (kendi modelimiz). Küre kümesi -> voksel kabuk -> karnabahar kabartması; alçak güneş sağda ve arkada.
#   Çıktı: out/bulut_<n>.png (RGBA, 16 bit). gok.py bunlarla gökyüzünü ve bulut denizini kurar.
import sys, math, random, time, numpy as np, bpy
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; EN = int(sys.argv[1]); SPP = int(sys.argv[2]); O = "/root/is/blender/buro/out/"
def hx(h): return tuple((((int(h[i:i+2],16)/255)+0.055)/1.055)**2.4 for i in (0,2,4))
def ico(k):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=k, radius=1.); o = bpy.context.object; m = o.data; V = np.array([v.co[:] for v in m.vertices]); F = np.array([p.vertices[:] for p in m.polygons]); bpy.data.objects.remove(o); return V, F
V0, F0 = ico(3)
def kume(tur, r):
    """küreler: taban düz, tepe kule kule. (x, y, z, yarıçap); genişlik ~10"""
    K = []; prof = {"kule": lambda u: 3.9*math.exp(-((u-0.12)/0.34)**2)+1.9*math.exp(-((u+0.52)/0.26)**2)+0.7, "kume": lambda u: 2.0*math.exp(-((u+0.10)/0.46)**2)+1.0*math.exp(-((u-0.55)/0.20)**2)+0.45, "serit": lambda u: 0.55+0.55*abs(math.sin(u*5.1+1))*(1-u*u)}[tur]
    n = {"kule": 15, "kume": 13, "serit": 16}[tur]
    for i in range(n):
        u = -0.92+1.84*(i+r.uniform(-.3,.3))/(n-1); h = prof(u)*(1-abs(u)**5)*r.uniform(.80,1.12); z = 0.; q = max(0.34,min(1.35,0.42+0.34*h))
        while z < h:
            K.append((u*4.6+r.uniform(-.25,.25),r.uniform(-.9,.9)*min(1,h/2),z+q*0.35,q)); z += q*0.85; q *= r.uniform(.80,.98)
    C = []      # karnabahar: her kürenin üst yarısında küçükler
    for x,y,z,q in K:
        for _ in range(int(9+7*q)):
            a = r.uniform(0,math.tau); e = math.asin(r.uniform(-.10,1.)); d = q*0.86; k = q*r.uniform(.24,.46); C.append((x+d*math.cos(e)*math.cos(a),y+d*math.cos(e)*math.sin(a),max(z+d*math.sin(e),k*0.3),k))
    return K+C
def yap(tur, tohum):
    r = random.Random(tohum); K = kume(tur,r); n = len(V0); V = np.concatenate([V0*k[3]+np.array(k[:3]) for k in K]); V[:,2] = np.where(V[:,2] < 0, V[:,2]*0.30, V[:,2]); F = np.concatenate([F0+i*n for i in range(len(K))])
    me = bpy.data.meshes.new("b"); me.vertices.add(len(V)); me.vertices.foreach_set("co",V.astype(np.float32).ravel()); me.loops.add(F.size); me.loops.foreach_set("vertex_index",F.astype(np.int32).ravel()); me.polygons.add(len(F)); me.polygons.foreach_set("loop_start",np.arange(0,F.size,3,dtype=np.int32)); me.update(); me.validate()
    o = bpy.data.objects.new("b",me); sc.collection.objects.link(o); bpy.context.view_layer.objects.active = o
    m = o.modifiers.new("v","REMESH"); m.mode = 'VOXEL'; m.voxel_size = 0.050; m.use_smooth_shade = True; s = o.modifiers.new("s","SMOOTH"); s.factor = 0.5; s.iterations = 6
    for ol,guc in ((0.62,0.20),(0.24,0.085),(0.10,0.030)):
        t = bpy.data.textures.new("t","CLOUDS"); t.noise_scale = ol; t.noise_depth = 2; d = o.modifiers.new("d","DISPLACE"); d.texture = t; d.strength = guc; d.mid_level = 0.45; d.texture_coords = 'GLOBAL'
    o.location = (0,0,0); return o
mt = bpy.data.materials.new("m"); mt.use_nodes = True; t = mt.node_tree; t.nodes.clear(); ou = t.nodes.new("ShaderNodeOutputMaterial"); d = t.nodes.new("ShaderNodeBsdfDiffuse"); d.inputs[0].default_value = (.88,.86,.88,1); tr = t.nodes.new("ShaderNodeBsdfTranslucent"); tr.inputs[0].default_value = (.95,.72,.60,1); mx = t.nodes.new("ShaderNodeMixShader"); mx.inputs[0].default_value = 0.30
t.links.new(d.outputs[0],mx.inputs[1]); t.links.new(tr.outputs[0],mx.inputs[2]); t.links.new(mx.outputs[0],ou.inputs[0])
W = bpy.data.worlds.new("w"); sc.world = W; W.use_nodes = True; bg = W.node_tree.nodes["Background"]; bg.inputs[0].default_value = (*hx("7a63b8"),1); bg.inputs[1].default_value = 0.46
def gun(yon, guc, renk, yay):      # yon: ışığın geldiği yön
    from mathutils import Vector
    l = bpy.data.lights.new("g","SUN"); l.energy = guc; l.color = hx(renk); l.angle = math.radians(yay); o = bpy.data.objects.new("g",l); sc.collection.objects.link(o); o.rotation_euler = (-Vector(yon)).to_track_quat('-Z','Y').to_euler()
gun((0.84,-0.10,0.34),8.6,"ffb873",3)         # güneş: sağda, alçakta, biraz arkada
gun((0.80,0.62,0.12),5.0,"ff9a5c",5); gun((0.40,-0.80,0.05),0.50,"ff7f74",25)      # ufuktan dönen mercan
gun((-0.55,-0.45,0.75),0.60,"8a7cf0",40)     # tepeden gökyüzü
gun((0.15,-0.30,-0.95),0.50,"ff8d70",50)     # alttan bulut denizinin ışığı
cam = bpy.data.cameras.new("k"); co = bpy.data.objects.new("k",cam); sc.collection.objects.link(co); sc.camera = co; cam.type = 'ORTHO'; cam.ortho_scale = 11.6; co.location = (0,-30,2.55); co.rotation_euler = (math.radians(90),0,0)
sc.render.engine = 'CYCLES'; sc.cycles.samples = SPP; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 6; sc.cycles.diffuse_bounces = 4; sc.cycles.transmission_bounces = 4; sc.render.film_transparent = True; sc.render.resolution_x = EN; sc.render.resolution_y = int(EN*0.60); sc.view_settings.view_transform = 'Standard'; s_ = sc.render.image_settings; s_.file_format = 'PNG'; s_.color_mode = 'RGBA'; s_.color_depth = '16'
L = [("kule",5),("kule",11),("kume",21),("kume",34),("kume",47),("serit",52),("serit",63),("kule",78)]
for i in ([int(c) for c in sys.argv[3].split(",")] if len(sys.argv) > 3 else range(len(L))):
    t0 = time.time(); o = yap(*L[i]); o.data.materials.append(mt); sc.render.filepath = O+f"bulut_{i}.png"; bpy.ops.render.render(write_still=True); print("BULUT",i,L[i],round(time.time()-t0),"sn",flush=True); bpy.data.objects.remove(o,do_unlink=True)
