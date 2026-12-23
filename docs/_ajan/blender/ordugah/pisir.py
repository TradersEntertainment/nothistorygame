# pisir.py <küme> <boy> [spp] : kümedeki parçalar tek atlasa pişer → /root/is/cikti/<küme>.glb + <küme>_{renk,orm,normal}.png
# Parçalar yerinde (montajlı) durur: kuytu gölgesi birbirini görür. "ayna" parçalarda yalnız x>0 yarısı pişer, sol yarı aynı dokuyu (U+1) kullanır.
import sys, time, os, json; sys.path.insert(0,'/root/is/blender/toplar')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from malzeme import *; import kume as KM
A, BOY = sys.argv[1], int(sys.argv[2]); SPP = int(sys.argv[3]) if len(sys.argv) > 3 else 16;
SPP = {"bat_sepet":6,"bat_doseme":7,"bat_uzak":6}.get(A,SPP); OUT = "/root/is/cikti"; sc = bpy.context.scene; t0 = time.time(); TN = KM.KUME[A]; par = []
def sec(l): bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]
def gorunmeyen(o, uz, engel=(), yerde=False):
    """hiçbir yönden görülmeyen yüzleri sil (parçanın kendi içinde + birlikte duran sabit engeller)"""
    from mathutils.bvhtree import BVHTree
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free()       # yamuk dörtgende ışın yüzün kendisine çarpar: önce üçgenle
    me = o.data; V = [v.co.copy() for v in me.vertices]; P = [tuple(p.vertices) for p in me.polygons]
    for e in engel: k = len(V); V += [v.co.copy() for v in e.data.vertices]; P += [tuple(i+k for i in p.vertices) for p in e.data.polygons]
    bv = BVHTree.FromPolygons(V,P); at = []; yn = []
    for i in range(160): z = 1-2*(i+0.5)/160; a = i*2.39996; q = math.sqrt(1-z*z); yn.append(Vector((q*math.cos(a),q*math.sin(a),z)))
    if yerde: yn = [d for d in yn if d.z > -0.12]          # hep yerde duran parça: alttan bakılamaz
    for p in me.polygons:
        n = p.normal; e = 0.0012; A3 = [me.vertices[v].co for v in p.vertices]; L = max((A3[0]-A3[1]).length,(A3[1]-A3[2]).length,(A3[2]-A3[0]).length); K = max(3,min(12,int(L/0.035)+2))      # uzun yüzün yalnız bir ucu açıkta kalabilir: ~3,5 cm arayla yokla
        nk = [p.center+n*e]+[(A3[0]*(i+0.2)+A3[1]*(j+0.2)+A3[2]*(K-i-j-1+0.2))/(K-0.4)+n*e for i in range(K) for j in range(K-i)]
        if not any(d.dot(n) > 0.04 and bv.ray_cast(k,d,uz)[0] is None for k in nk for d in yn): at.append(p.index)
    ters = []                                       # önü kapalı ama arkası açık yüz = ters dönmüş yüz: hata, bildir
    for i in at:
        q = me.polygons[i]; n = q.normal
        if q.area > 2e-5 and sum(1 for d in yn if d.dot(n) < -0.15 and bv.ray_cast(q.center-n*0.0012,d,uz)[0] is None) > 3: ters.append(q)
    if ters: print("TERS YUZ",o.name,len(ters),"alan %.4f m2"%sum(q.area for q in ters),"ör.",[([round(x,3) for x in y.center],[round(x,2) for x in y.normal]) for y in ters[:4]],flush=True)
    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.faces[i] for i in at],context='FACES'); bm.to_mesh(me); bm.free(); return len(at)
def tri(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
def gorunurluk_agirligi(o, enaz=0.40):
    """ada başına: yerden bakan gözün göremediği (alta/içe bakan, örtülü) adalar daha az doku alır, görünenler keskinleşir"""
    from mathutils.bvhtree import BVHTree
    me = o.data; n = len(me.polygons); uv = np.zeros(n*6,np.float32); me.uv_layers["UV"].data.foreach_get("uv",uv); uv = uv.reshape(-1,2); bv = BVHTree.FromPolygons([v.co.copy() for v in me.vertices],[tuple(p.vertices) for p in me.polygons]); yn = []
    for i in range(70): z = 1-1.12*(i+0.5)/70; a = i*2.39996; q = math.sqrt(max(0.,1-z*z)); yn.append(Vector((q*math.cos(a),q*math.sin(a),z)))
    s = np.array([sum(1 for d in yn if d.dot(p.normal) > 0.08 and bv.ray_cast(p.center+p.normal*0.0012,d,2.5)[0] is None)/70. for p in me.polygons]); al = np.array([p.area for p in me.polygons]); ata = list(range(n)); kose = {}
    def bul(i):
        while ata[i] != i: ata[i] = ata[ata[i]]; i = ata[i]
        return i
    for p in me.polygons:
        for l in p.loop_indices:
            k = (me.loops[l].vertex_index,round(float(uv[l,0]),5),round(float(uv[l,1]),5)); j = kose.setdefault(k,p.index); a,b = bul(p.index),bul(j)
            if a != b: ata[a] = b
    kk = np.array([bul(i) for i in range(n)]); w = np.ones(n)
    for r in np.unique(kk): m_ = kk == r; w[m_] = min(1.,enaz+1.4*float((s[m_]*al[m_]).sum()/max(1e-9,al[m_].sum())))
    uv *= np.repeat(w,3)[:,None].astype(np.float32); me.uv_layers["UV"].data.foreach_set("uv",uv.ravel())
for q in TN["parca"]:
    GRUP.clear(); grup(q["ad"])
    with ic(*q.get("yer",((0,0,0),(0,0,0)))): q["kur"]()
    l = GRUP[q["ad"]]; b0 = sayac(l)
    for o in l:                                     # şeridi olmayan parçalara boş uvm
        if "uvm" not in o.data.attributes: o.data.attributes.new("uvm",'FLOAT_VECTOR','CORNER')
        if "cev" not in o.data.attributes: o.data.attributes.new("cev",'FLOAT_VECTOR','CORNER')
    sec(l); bpy.ops.object.join() if len(l) > 1 else None; o = bpy.context.object; o.name = q["ad"]; o.data.name = q["ad"]; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    if q.get("ayna"):
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],dist=1e-5,plane_co=(0,0,0),plane_no=(1,0,0),clear_inner=True); bm.to_mesh(o.data); bm.free()
    gorunmeyen(o,TN.get("uz",3.0),[p[0] for p in par if p[1]["ad"] in q.get("sabit",())],q.get("yerde") or q["ad"] in ("GulleYigini","Gabion","GeriDuvar","Kizak","Kundak")); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm,faces=bm.faces); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS'); bm.to_mesh(o.data); bm.free(); o.data.uv_layers.new(name="UV")
    # açılım: şeritli yüzler hazır, kalan yüzler smart_project; hepsi metre ölçeğine, sonra ağırlık
    me = o.data; nl = len(me.loops); u = np.zeros(nl*3,np.float32); me.attributes["uvm"].data.foreach_get("vector",u); u = u.reshape(-1,3); hazir = np.zeros(len(me.polygons),bool)
    for p in me.polygons: hazir[p.index] = u[p.loop_start,2] > 0.5
    if not hazir.all():
        me.polygons.foreach_set("select",~hazir); me.vertices.foreach_set("select",np.zeros(len(me.vertices),bool)); me.edges.foreach_set("select",np.zeros(len(me.edges),bool)); me.polygons.foreach_set("select",~hazir)
        sec([o]); bpy.context.tool_settings.mesh_select_mode = (False,False,True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.uv.smart_project(angle_limit=math.radians(58),island_margin=0.001,area_weight=0.,correct_aspect=True,scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT'); me = o.data
    uv = np.zeros(nl*2,np.float32); me.uv_layers["UV"].data.foreach_get("uv",uv); uv = uv.reshape(-1,2); on = np.zeros(len(me.vertices),np.float32); me.attributes["onem"].data.foreach_get("value",on); u = np.zeros(nl*3,np.float32); me.attributes["uvm"].data.foreach_get("vector",u); u = u.reshape(-1,3); li = np.zeros(nl,np.int32); me.loops.foreach_get("vertex_index",li)
    def al2(U,i): return abs((U[i+1,0]-U[i,0])*(U[i+2,1]-U[i,1])-(U[i+2,0]-U[i,0])*(U[i+1,1]-U[i,1]))/2
    k = [p for p in me.polygons if not hazir[p.index]]; s3 = sum(p.area for p in k); s2 = sum(al2(uv,p.loop_start) for p in k); ol = math.sqrt(s3/s2) if s2 > 0 else 1.
    hz = np.repeat(hazir,3); uv = np.where(hz[:,None],u[:,:2],uv*ol)*(on[li]*q.get("onem",1.))[:,None]; me.uv_layers["UV"].data.foreach_set("uv",uv.astype(np.float32).ravel())
    if not q.get("tekduze"): gorunurluk_agirligi(o)
    par.append((o,q)); print("AG",q["ad"],b0,"->",tri(o)*(2 if q.get("ayna") else 1),round(time.time()-t0),"sn",flush=True)
print("BAK",BAK_SAY,flush=True)
if TN.get("komsu"):                                 # pişmeyen ama gölgeleyen komşular
    GRUP.clear(); TN["komsu"](); bpy.context.view_layer.update()
sec([p[0] for p in par]); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True,rotate_method='CARDINAL',margin_method='FRACTION',margin=TN.get("pay",4.0)/(BOY or 2048),shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
if BOY == 0: BOY = 2048; SAY = True              # boy 0: yalnız üçgen + doku yoğunluğu, pişirme yok
else: SAY = False
sv = 0.; sa = 0.
for o,q in par:
    me = o.data; uv = np.zeros(len(me.loops)*2,np.float32); me.uv_layers["UV"].data.foreach_get("uv",uv); uv = uv.reshape(-1,2); a,b,c = uv[0::3],uv[1::3],uv[2::3]; sv += np.abs((b[:,0]-a[:,0])*(c[:,1]-a[:,1])-(c[:,0]-a[:,0])*(b[:,1]-a[:,1])).sum()/2; sa += sum(p.area for p in me.polygons)
print("UV doluluk",round(float(sv),3),"alan",round(sa,2),"m2, ort.",round(BOY*math.sqrt(sv/sa)),"px/m",round(time.time()-t0),"sn",flush=True)
if SAY: print("SAY",A,"toplam",sum(tri(o)*(2 if q.get("ayna") else 1)*q.get("adet",1) for o,q in par),flush=True); sys.exit()
for o,q in par:
    if q.get("ayna"):
        bm = bmesh.new(); bm.from_mesh(o.data); L = bm.loops.layers.uv["UV"]; d = bmesh.ops.duplicate(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:]); f = [g for g in d["geom"] if isinstance(g,bmesh.types.BMFace)]
        for v in [g for g in d["geom"] if isinstance(g,bmesh.types.BMVert)]: v.co.x = -v.co.x
        for y in f:
            for l in y.loops: l[L].uv.x += 1.
        bmesh.ops.reverse_faces(bm,faces=f); bmesh.ops.remove_doubles(bm,verts=[v for v in bm.verts if abs(v.co.x) < 1e-4],dist=2e-4); bm.to_mesh(o.data); bm.free()
    md = o.modifiers.new("wn",'WEIGHTED_NORMAL'); md.keep_sharp = True; md.weight = 50; sec([o]); bpy.ops.object.modifier_apply(modifier="wn")
sc.render.engine = 'CYCLES'; sc.cycles.use_adaptive_sampling = False; sc.render.bake.margin = 0; sc.cycles.max_bounces = 1; sc.cycles.use_denoising = False; sc.render.threads_mode = 'AUTO'; sec([p[0] for p in par]); ms = {s.material for o,_ in par for s in o.material_slots}; bagli = {}
if TN.get("zemin",True):
    bm = bmesh.new(); q = TN.get("teker_x")          # dönen tekerin altında zemin yok: pişen yer gölgesi tekerle birlikte dönerdi
    for a,b in (((-30,-q[1]),(-q[0],q[0]),(q[1],30)) if q else ((-30,30),)): bm.faces.new([bm.verts.new(v) for v in ((a,-30,0),(b,-30,0),(b,30,0),(a,30,0))])
    me = bpy.data.meshes.new("yer"); bm.to_mesh(me); bm.free(); z = bpy.data.objects.new("yer",me); sc.collection.objects.link(z); z.location.z = -0.004; sec([p[0] for p in par])
def doldur(im):
    """ada dışını en yakın dolu dokuyla doldur. Blender'ın kendi payı parça parça yazıp komşu adanın kenarını eziyor: pay 0, dolgu burada ortak maskeyle"""
    from scipy.ndimage import distance_transform_edt
    x = np.zeros(BOY*BOY*4,np.float32); im.pixels.foreach_get(x); x = x.reshape(BOY,BOY,4); bos = x[:,:,3] < 0.5; j = distance_transform_edt(bos,return_distances=False,return_indices=True); x = x[j[0],j[1]]; x[:,:,3] = 1.; im.pixels.foreach_set(x.ravel()); im.update(); return 1-bos.mean()
def pis(ad, tip, uc=None):
    t = time.time(); im = bpy.data.images.new(A+"_"+ad,BOY,BOY,alpha=True); im.generated_color = (0,0,0,0); im.colorspace_settings.name = 'sRGB' if ad == "renk" else 'Non-Color'
    for m in ms:
        nt = m.node_tree; n = nt.nodes.get("PIS") or nt.nodes.new("ShaderNodeTexImage"); n.name = "PIS"; n.image = im; nt.nodes.active = n; ck = nt.nodes["CIKIS"]
        if uc == "orm":
            e = nt.nodes.new("ShaderNodeEmission"); c = nt.nodes.new("ShaderNodeCombineColor"); ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.samples = 12; ao.inputs["Distance"].default_value = TN.get("ao",0.45); nt.links.new(ao.outputs["AO"],c.inputs[0])
            for i,a in ((1,"P_puruz"),(2,"P_metal")):
                s = nt.nodes[a].inputs["Color"]
                if s.is_linked: nt.links.new(s.links[0].from_socket,c.inputs[i])
                else: c.inputs[i].default_value = s.default_value[0]
            nt.links.new(c.outputs[0],e.inputs["Color"]); nt.links.new(e.outputs[0],ck.inputs[0])
        elif uc: nt.links.new(nt.nodes["P_"+uc].outputs[0],ck.inputs[0])
        else: nt.links.new(nt.nodes["BSDF"].outputs[0],ck.inputs[0])
    sc.cycles.samples = SPP if tip == "EMIT" else max(5,SPP//2); bpy.ops.object.bake(type=tip,use_clear=True); dl = doldur(im); im.filepath_raw = f"{OUT}/{A}_{ad}.png"; im.file_format = 'PNG'; im.save(); print("PIS",A,ad,"dolu %.3f"%dl,round(time.time()-t),"sn",flush=True)
pis("renk",'EMIT',"renk"); pis("orm",'EMIT',"orm"); pis("normal",'NORMAL')
m = bpy.data.materials.new(A); top_ = 0
for o,q in par:
    me = o.data; me.materials.clear(); me.materials.append(m); me.polygons.foreach_set("material_index",np.zeros(len(me.polygons),np.int32))
    for x in ("loc","rnd","lif","yer","onem","cev","uvm","ucg"):
        if x in me.attributes: me.attributes.remove(me.attributes[x])
    y = q.get("yer",((0,0,0),(0,0,0))); me.transform((C4 @ T(y[0]) @ R(*y[1])).inverted()); me.transform(C4); top_ += tri(o)*q.get("adet",1)
sec([p[0] for p in par]); bpy.ops.export_scene.gltf(filepath=f"{OUT}/{A}_ham.glb",use_selection=True,export_format='GLB',export_yup=True,export_tangents=False,export_apply=False,export_image_format='NONE')
KM.agac(A,f"{OUT}/{A}_ham.glb",f"{OUT}/{A}.glb"); print("BITTI",A,"ucgen",top_,{o.name:tri(o) for o,_ in par},round(time.time()-t0),"sn",flush=True)
