# isikla3.py <gruplar,> <gi> <spp> : garajın ışığı üç katmanda pişer.
#   taban (tezgâh lambası, raf armatürü, gece lambası, kapı altı, dolgu, ışıyan yüzeyler): RNM üç yön → <ad>_is0..2.exr
#   <ad>_is3.exr: R = floresan doğrudan, G = floresan dolaylı, B = makine (doğrudan + dolaylı); lambanın kendi rengine bölünmüş tek sayı
import sys, time, os, math
KOK = "/root/is/blender/garaj"; sys.path.insert(0, KOK); sys.path.insert(1, "/root/is/blender/sokak")
import bpy, numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
import isik; from kit import *; import malz as z
OUT = os.environ.get("CIKIS", KOK + "/out/"); GR = sys.argv[1].split(","); GB = int(sys.argv[2]); SPP = int(sys.argv[3])
SAH = ["zemin","duvar","duvar_sag","duvar_on","tavan","kepenk","altcita","esya_sol","esya_sag","makine","panel","afis","levha","ic","kol","ayna"]
SAH = [a for a in SAH if os.path.exists(OUT+a+".glb")]; sc = bpy.context.scene; t0 = time.time()
Y = [(math.sqrt(2/3),0.,1/math.sqrt(3)),(-1/math.sqrt(6),1/math.sqrt(2),1/math.sqrt(3)),(-1/math.sqrt(6),-1/math.sqrt(2),1/math.sqrt(3))]
OB = {}; ISIMA = {}
for a in SAH:
    onc = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=OUT+a+".glb"); y = [o for o in bpy.data.objects if o not in onc]
    for o in [o for o in y if o.type != 'MESH']: bpy.data.objects.remove(o)
    o = [q for q in y if q.name in bpy.data.objects and q.type == 'MESH'][0]; src = [n for n in o.material_slots[0].material.node_tree.nodes if n.type == 'TEX_IMAGE'][0].image
    m = bpy.data.materials.new("s"+a); nt = m.node_tree; nt.nodes.clear(); ck = nt.nodes.new("ShaderNodeOutputMaterial"); d = nt.nodes.new("ShaderNodeBsdfDiffuse"); d.name = "D"; tr = nt.nodes.new("ShaderNodeTexImage"); tr.image = src; nt.links.new(tr.outputs[0],d.inputs[0]); nm = nt.nodes.new("ShaderNodeNormalMap"); nm.name = "YON"; nm.inputs["Color"].default_value = (.5,.5,1.,1.); son = d
    if os.path.exists(OUT+a+"_yayin.exr"):
        ey = nt.nodes.new("ShaderNodeEmission"); ty = nt.nodes.new("ShaderNodeTexImage"); ty.image = bpy.data.images.load(OUT+a+"_yayin.exr"); ty.image.colorspace_settings.name = 'Non-Color'; nt.links.new(ty.outputs[0],ey.inputs[0]); son = nt.nodes.new("ShaderNodeAddShader"); nt.links.new(d.outputs[0],son.inputs[0]); nt.links.new(ey.outputs[0],son.inputs[1]); ISIMA[a] = ey
    nt.links.new(son.outputs[0],ck.inputs[0]); o.material_slots[0].material = m
    x,y_,zz,r = isik.YER.get(a,(0,0,0,0)); o.matrix_world = isik.C4 @ T((x,y_,zz)) @ R(0,r,0) @ isik.C4.inverted() @ o.matrix_world
    if a == "kol": o.matrix_world = C4 @ T((1.55,0,-1.0)) @ R(0,-35,0) @ T((-0.37,0.71,0.05)) @ C4.inverted() @ o.matrix_world
    OB[a] = o
BISZ = ("kepenk","altcita","duvar_on"); BSZ = None      # asılı bisikletin gölgesi kepenkte ve kasasında mavimsi boya lekesi okunuyordu: bu parçalar pişerken esya_sag'ın bisikletsiz eşi durur
if any(a in BISZ for a in GR):
    import bmesh; o = OB["esya_sag"]; BSZ = o.copy(); BSZ.data = o.data.copy(); sc.collection.objects.link(BSZ); bpy.context.view_layer.update(); bm = bmesh.new(); bm.from_mesh(BSZ.data); M_ = o.matrix_world
    sil = [f for f in bm.faces if (lambda q: q.z > 1.55 and -q.y > 1.75 and q.x < 3.45)(M_ @ f.calc_center_median())]; print("BISIKLET", len(sil), flush=True); bmesh.ops.delete(bm,geom=sil,context='FACES'); bm.to_mesh(BSZ.data); bm.free(); BSZ.hide_render = True
def bisiklet(a):
    if BSZ: OB["esya_sag"].hide_render = a in BISZ; BSZ.hide_render = a not in BISZ
isik.isiklar(sc); isik.kabuk(sc); LAMBA = [o for o in sc.objects if o.type == "LIGHT"]
AIT = {i:k for k,l in isik.KUME.items() for i in l}
def kume(ad, parca=None):
    for i,o in enumerate(LAMBA): o.hide_render = AIT.get(i,"taban") != ad or parca in isik.HARIC.get(i,())
    for a,e in ISIMA.items(): e.inputs[1].default_value = 1.0 if ("makine" if a in ("makine","panel") else "taban") == ad else 0.0
sc.render.engine = 'CYCLES'; c = sc.cycles; c.use_adaptive_sampling = False; c.max_bounces = 6; c.use_denoising = False; c.samples = SPP; c.sample_clamp_indirect = 4.0; sc.render.bake.margin = 8
def oidn(A, w):
    yol = "/tmp/oi_%d.exr" % os.getpid(); im = bpy.data.images.new("o",w,w,float_buffer=True); im.colorspace_settings.name = 'Non-Color'; im.pixels.foreach_set(A.ravel()); im.filepath_raw = yol; im.file_format = 'OPEN_EXR'; im.save(); bpy.data.images.remove(im)
    s2 = bpy.data.scenes.new("t"); g = bpy.data.node_groups.new("c","CompositorNodeTree"); g.interface.new_socket("Image",in_out='OUTPUT',socket_type='NodeSocketColor'); im = bpy.data.images.load(yol,check_existing=False); im.colorspace_settings.name = 'Linear Rec.709'
    n = g.nodes.new("CompositorNodeImage"); n.image = im; d = g.nodes.new("CompositorNodeDenoise"); q = g.nodes.new("NodeGroupOutput"); g.links.new(n.outputs["Image"],d.inputs["Image"]); g.links.new(d.outputs[0],q.inputs[0]); s2.compositing_node_group = g
    s2.render.engine = 'CYCLES'; s2.cycles.samples = 1; s2.render.compositor_device = 'CPU'; s2.render.resolution_x = s2.render.resolution_y = w; s2.render.use_compositing = True; k = bpy.data.objects.new("k",bpy.data.cameras.new("k")); s2.collection.objects.link(k); s2.camera = k
    st = s2.render.image_settings
    if hasattr(st,"media_type"): st.media_type = 'IMAGE'
    st.file_format = 'OPEN_EXR'; st.color_depth = '32'; st.color_mode = 'RGB'; st.exr_codec = 'ZIP'; s2.render.filepath = yol+".t.exr"; bpy.ops.render.render(write_still=True,scene=s2.name); bpy.data.scenes.remove(s2); bpy.data.images.remove(im)
    im = bpy.data.images.load(yol+".t.exr",check_existing=False); im.colorspace_settings.name = 'Non-Color'; B = np.empty(w*w*4,np.float32); im.pixels.foreach_get(B); bpy.data.images.remove(im); os.remove(yol); os.remove(yol+".t.exr"); return B.reshape(-1,4)
def yaz(A, ad):
    im = bpy.data.images.new("y",GB,GB,float_buffer=True); im.colorspace_settings.name = 'Non-Color'; A[:,3] = 1.; im.pixels.foreach_set(A.astype(np.float32).ravel()); im.filepath_raw = OUT+ad; im.file_format = 'OPEN_EXR'; im.save(); bpy.data.images.remove(im)
def pis(o, yon, gec, spp=SPP):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; nt = o.material_slots[0].material.node_tree; nm = nt.nodes["YON"]; d = nt.nodes["D"]
    for l in list(d.inputs["Normal"].links): nt.links.remove(l)
    if yon is not None: nm.inputs["Color"].default_value = (*[v*.5+.5 for v in yon],1.); nt.links.new(nm.outputs[0],d.inputs["Normal"])
    im = bpy.data.images.new("p",GB,GB,float_buffer=True); im.colorspace_settings.name = 'Non-Color'; n = nt.nodes.get("PIS") or nt.nodes.new("ShaderNodeTexImage"); n.name = "PIS"; n.image = im; nt.nodes.active = n; c.samples = spp
    bpy.ops.object.bake(type='DIFFUSE',pass_filter=gec); A = np.empty(GB*GB*4,np.float32); im.pixels.foreach_get(A); n.image = None; bpy.data.images.remove(im)
    for l in list(d.inputs["Normal"].links): nt.links.remove(l)
    A = np.clip(np.nan_to_num(A),0.,200.).reshape(-1,4); A[:,3] = 1.; return oidn(A,GB)
for a in GR:
    t = time.time(); o = OB[a]; bisiklet(a); kume("taban",a); say = []
    for y in range(3): A = pis(o,Y[y],{'DIRECT','INDIRECT'}); say.append(round(float(A[:,:3].mean()),3)); yaz(A,"%s_is%d.exr" % (a,y))
    B = np.zeros((GB*GB,4),np.float32); bol = lambda A,ad: (A[:,:3] @ np.array(z.hx(isik.RENK[ad])))/np.dot(z.hx(isik.RENK[ad]),z.hx(isik.RENK[ad]))
    kume("floresan",a); B[:,0] = bol(pis(o,None,{'DIRECT'},max(16,SPP//2)),"floresan"); B[:,1] = bol(pis(o,None,{'INDIRECT'}),"floresan"); kume("makine",a); B[:,2] = bol(pis(o,None,{'DIRECT','INDIRECT'}),"makine"); yaz(np.maximum(B,0.),a+"_is3.exr")
    print("ISIKLA", a, GB, SPP, "taban", say, "fl", round(float(B[:,0].mean()),3), round(float(B[:,1].mean()),3), "mk", round(float(B[:,2].mean()),3), "sn", round(time.time()-t), flush=True)
print("ISIKLA_BITTI", round(time.time()-t0), flush=True)
