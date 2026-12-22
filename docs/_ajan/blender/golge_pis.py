# golge_pis.py <yer> <grup,> <boy> <spp> <sahne,> : duran eşyanın sarkıttan düşen YUMUŞAK gölgesi -> out/<ad>_golge.png (1 = ışık alır)
#   Oyunda sarkıt gerçek zamanlı; küp gölge haritası kaynağın büyüklüğünü bilmediği için boru, palto, minder kalın bıçak gibi gölge düşürüyordu.
#   Burada lamba R metre yarıçaplı; paket.py bu payı orm.r'ye (gölgelendiricinin lamba kesimi) çarpar, gerçek zamanlı gölgeyi yalnız kişiler düşürür.
import sys, os, math, time
YER = sys.argv[1]; KOK = "/root/is/blender/"+YER; sys.path.insert(0, KOK); sys.path[1:1] = ["/root/is/blender/sokak","/root/is/blender/garaj"]
import bpy, bmesh, numpy as np
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True); import isik
OUT = KOK+"/out/"; GR = sys.argv[2].split(","); BOY = int(sys.argv[3]); SPP = int(sys.argv[4]); SAH = sys.argv[5].split(","); R = float(os.environ.get("R","0.13")); sc = bpy.context.scene; t0 = time.time(); OB = {}
isik.isiklar(sc); LA = [o for o in sc.objects if o.type == "LIGHT"]; ana = LA[isik.CANLI[0]]; [bpy.data.objects.remove(o) for o in LA if o is not ana]; ana.data.shadow_soft_size = R; sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.
mt = bpy.data.materials.new("beyaz"); nt = mt.node_tree; nt.nodes.clear(); d = nt.nodes.new("ShaderNodeBsdfDiffuse"); d.inputs[0].default_value = (1,1,1,1); q = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(d.outputs[0],q.inputs[0]); im = bpy.data.images.new("g",BOY,BOY,float_buffer=True); im.colorspace_settings.name = 'Non-Color'; n = nt.nodes.new("ShaderNodeTexImage"); n.image = im; nt.nodes.active = n
for a in SAH:
    onc = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=OUT+a+".glb"); y = [o for o in bpy.data.objects if o not in onc]; ms = [o for o in y if o.type == 'MESH']; [bpy.data.objects.remove(o) for o in y if o.type != 'MESH']
    isiyan = lambda o: all(not any(k.type == 'TEX_IMAGE' for k in s.material.node_tree.nodes) for s in o.material_slots)
    for o in ms:
        if a in getattr(isik,"YER",{}): x,y_,zz,r = isik.YER[a]; o.matrix_world = isik.C4@isik.T((x,y_,zz))@isik.R(0,r,0)@isik.C4.inverted()@o.matrix_world
    OB[a] = [o for o in ms if not isiyan(o)][0]; [bpy.data.objects.remove(o) for o in ms if isiyan(o)]
    o = OB[a]; o.data.materials.clear(); o.data.materials.append(mt); [setattr(p,"material_index",0) for p in o.data.polygons]
    # lambanın kendi abajuru ışığı kesmez (kesimi gölgelendiricide)
    c = ana.location; bm = bmesh.new(); bm.from_mesh(o.data); W = o.matrix_world; s = [f for f in bm.faces if (lambda v: math.hypot(v.x-c.x,v.y-c.y) < 0.36 and v.z > c.z-0.12)(W@f.calc_center_median())]
    if s: print("ABAJUR", a, len(s)); bmesh.ops.delete(bm,geom=s,context='FACES'); bm.to_mesh(o.data)
    bm.free()
sc.render.engine = 'CYCLES'; k = sc.cycles; k.use_adaptive_sampling = False; k.max_bounces = 0; k.samples = SPP; k.use_denoising = False; sc.render.bake.margin = 6; sc.render.bake.margin_type = 'EXTEND'
def oidn(A):
    yol = f"/tmp/claude-0/s/540264792587/scratchpad/g_{os.getpid()}.exr"; j = bpy.data.images.new("t",BOY,BOY,float_buffer=True); j.colorspace_settings.name = 'Non-Color'; j.pixels.foreach_set(A); j.filepath_raw = yol; j.file_format = 'OPEN_EXR'; j.save(); s2 = bpy.data.scenes.new("t"); g = bpy.data.node_groups.new("c","CompositorNodeTree"); g.interface.new_socket("Image",in_out='OUTPUT',socket_type='NodeSocketColor'); i2 = bpy.data.images.load(yol,check_existing=False); i2.colorspace_settings.name = 'Linear Rec.709'
    a = g.nodes.new("CompositorNodeImage"); a.image = i2; b = g.nodes.new("CompositorNodeDenoise"); e = g.nodes.new("NodeGroupOutput"); g.links.new(a.outputs["Image"],b.inputs["Image"]); g.links.new(b.outputs[0],e.inputs[0]); s2.compositing_node_group = g; s2.render.engine = 'CYCLES'; s2.cycles.samples = 1; s2.render.compositor_device = 'CPU'; s2.render.resolution_x = s2.render.resolution_y = BOY; s2.render.resolution_percentage = 100; s2.render.use_compositing = True; kk = bpy.data.objects.new("k",bpy.data.cameras.new("k")); s2.collection.objects.link(kk); s2.camera = kk; st = s2.render.image_settings
    if hasattr(st,"media_type"): st.media_type = 'IMAGE'
    st.file_format = 'OPEN_EXR'; st.color_depth = '32'; st.color_mode = 'RGB'; s2.render.filepath = yol+".t.exr"; bpy.ops.render.render(write_still=True,scene=s2.name); i3 = bpy.data.images.load(yol+".t.exr"); B = np.empty(BOY*BOY*4,np.float32); i3.pixels.foreach_get(B); os.remove(yol); os.remove(yol+".t.exr"); return B
for a in GR:
    o = OB[a]; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; A = np.zeros(BOY*BOY*4,np.float32); im.pixels.foreach_set(A); bpy.ops.object.bake(type='DIFFUSE',pass_filter={'DIRECT'}); im.pixels.foreach_get(A)
    for q in OB.values(): q.visible_shadow = False
    B = np.zeros_like(A); im.pixels.foreach_set(B); bpy.ops.object.bake(type='DIFFUSE',pass_filter={'DIRECT'}); im.pixels.foreach_get(B)
    for q in OB.values(): q.visible_shadow = True
    B3 = B.reshape(-1,4)[:,0]; e = 0.02*float(np.percentile(B3[B3 > 0],50)) if (B3 > 0).any() else 1.; S = np.clip((A.reshape(-1,4)[:,0]+e)/(B3+e),0,1); Q = np.ones((BOY*BOY,4),np.float32); Q[:,:3] = S[:,None]; Q = np.clip(oidn(Q.ravel()).reshape(BOY,BOY,4)[...,0],0,1)
    j = bpy.data.images.new("s",BOY,BOY); j.colorspace_settings.name = 'Non-Color'; V = np.ones((BOY,BOY,4),np.float32); V[...,:3] = Q[...,None]; j.pixels.foreach_set(V.ravel()); j.filepath_raw = OUT+a+"_golge_ham.png"; j.file_format = 'PNG'; j.save(); print("GOLGE_PIS",a,BOY,"ort",round(float(Q.mean()),3),"sn",round(time.time()-t0),flush=True)
