# sahne2.py: dokusu pişmiş modülleri (out/<ad>.blend) yerleşime göre sahneye dizer; iç lambalar + sokak lambaları + gece göğü
import sys, os, json, math; sys.path[0:0] = ['/root/is/blender/sokak','/root/is/blender/garaj','/root/is/blender']
import bpy, numpy as np
from mathutils import Matrix, Vector
import yerlesim2 as YR
from kit import C4, T, R
O = "/root/is/blender/sokak/out/"; AG = {}; ML = {}; ALAN = (950,); LAMBA_G = 420.; hx = lambda h: tuple((lambda c: c/12.92 if c <= 0.04045 else ((c+0.055)/1.055)**2.4)(int(h[i:i+2],16)/255) for i in (0,2,4))
def ag(ad):
    if ad not in AG:
        p = O+ad+".blend"
        if not os.path.exists(p): AG[ad] = None; print("EKSIK",ad,flush=True); return None
        with bpy.data.libraries.load(p) as (a,b): b.meshes = [m for m in a.meshes if m == ad]
        AG[ad] = b.meshes[0]
    return AG[ad]
def malzeme(ad, isima):
    k = (ad,isima)
    if k in ML: return ML[k]
    m = ML[k] = bpy.data.materials.new("s_"+ad); nt = m.node_tree; nt.nodes.clear(); N = nt.nodes.new; L = nt.links.new; ck = N("ShaderNodeOutputMaterial"); d = N("ShaderNodeBsdfDiffuse"); d.name = "DIF"
    if ad == "zemin": a = N("ShaderNodeAttribute"); a.attribute_name = "tur"; r = N("ShaderNodeValToRGB"); r.color_ramp.interpolation = 'CONSTANT'; r.color_ramp.elements[0].color = (0.035,0.035,0.037,1); r.color_ramp.elements[1].position = 0.3; r.color_ramp.elements[1].color = (0.11,0.105,0.10,1); L(a.outputs["Fac"],r.inputs[0]); L(r.outputs[0],d.inputs[0])
    else: t = N("ShaderNodeTexImage"); t.image = bpy.data.images.load(O+ad+"_renk.png",check_existing=True); L(t.outputs[0],d.inputs[0])
    tr = N("ShaderNodeBsdfTranslucent"); tr.name = "GEC"; L(d.inputs[0].links[0].from_socket,tr.inputs[0]); g = N("ShaderNodeAttribute"); g.attribute_name = "gec"; mx = N("ShaderNodeMixShader"); L(g.outputs["Fac"],mx.inputs[0]); L(d.outputs[0],mx.inputs[1]); L(tr.outputs[0],mx.inputs[2]); e = N("ShaderNodeEmission"); i = N("ShaderNodeAttribute"); i.attribute_name = "isr"; L(i.outputs["Color"],e.inputs[0])
    lp = N("ShaderNodeAddShader"); L(mx.outputs[0],lp.inputs[0]); L(e.outputs[0],lp.inputs[1]); L(lp.outputs[0],ck.inputs[0]); nm = N("ShaderNodeNormalMap"); nm.name = "YON"; m.cycles.emission_sampling = "NONE"; return m
def _sondur(me, ids):
    if "isr" in me.attributes:
        n = len(me.vertices); v = np.empty(n*3,np.float32); me.attributes["isr"].data.foreach_get("vector",v); k = np.empty(n,np.float32); me.attributes["isi"].data.foreach_get("value",k); on = np.isin(np.round(k).astype(int),list(ids)); v.reshape(-1,3)[~on] = 0; kk = np.round(k).astype(int); [v.reshape(-1,3).__setitem__(kk == q,v.reshape(-1,3)[kk == q]*g) for q,g in YR.ISIK_PAY.items() if (kk == q).any()] if len(ids) != len(ALAN) else None; me.attributes["isr"].data.foreach_set("vector",v)
def koy(sc, y, tam, tek=False):
    """tam: bütün yanan yüzeyler ışır (yansıma görüntüsü, yer başına ağ); değilse yalnız lambası olmayan alanlar (kapı camı, harf) ve ağ paylaşılır (BVH bir kez kurulur). tek: pişecek nesne, kendi ağı"""
    yeni = y["ad"] not in AG; me = ag(y["ad"])
    if me is None: return None
    if not tam and yeni: _sondur(me,ALAN)
    if tam or tek: me = me.copy()
    if tam: _sondur(me,y["yanik"])
    m = malzeme(y["ad"],tam); me.materials.clear(); me.materials.append(m); o = bpy.data.objects.new(y["ad"],me); o["yer"] = y["isik"]; sc.collection.objects.link(o); o.matrix_world = yeri(y); return o
def yeri(y): return C4@T(y["p"])@R(0,y["yaw"],0)@C4.inverted()
def lamba(sc, p, g, renk, r): l = bpy.data.lights.new("i",'POINT'); l.energy = g; l.color = renk; l.shadow_soft_size = r; o = bpy.data.objects.new("i",l); o.location = p; sc.collection.objects.link(o); return o
# vitrinden dışarı dökülen ışık: cam düzleminin önünde, sokağa ve biraz aşağı bakan alan lambası (içeriyi yakmaz) — ad: kimlik, x, en, renk, güç
DOKUM = {"bina1":(900,-0.1,2.4,(1.0,0.78,0.50),27.),"bina3":(901,2.2,4.6,(0.78,0.90,1.0),24.),"bina5":(902,-3.475,2.9,(1.0,0.56,0.22),15.),"bina4":(903,-3.15,2.2,(1.0,0.45,0.13),5.),"bina1b":(904,-0.5,2.0,(0.42,0.52,1.0),4.)}
def dokum(sc, M, x, en, renk, g):
    l = bpy.data.lights.new("d",'AREA'); l.shape = 'RECTANGLE'; l.size = en; l.size_y = 1.5; l.energy = g; l.color = renk; o = bpy.data.objects.new("d",l); o.location = M@Vector((x,1.45,0.12)); o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = (M.to_3x3()@Vector((0,-0.36,0.93))).to_track_quat('-Z','Y'); o.visible_camera = False; o.visible_glossy = False; sc.collection.objects.link(o)
def kur(sc, mer=None, R_ag=48., tam=False, atla=(), R_ic=15., ozel="", hedef="-"):
    """mer: (x,z) yakınındakiler; None: hepsi"""
    n = 0; ob = {}
    for y in YR.Y:
        d = 0. if mer is None else math.hypot(y["p"][0]-mer[0],y["p"][2]-mer[1])
        if y["ad"] in atla or y.get("ozel","") not in ("",ozel) or (y["ad"] not in ("zemin","tepe","esik","kablolar") and d > R_ag) or (y["ad"] == "tepe" and mer is not None and abs(mer[0]) < 60 and not tam): continue
        o = koy(sc,y,tam,y["isik"] == hedef)
        if o is None: continue
        ob[y["isik"] or y["ad"]] = o; j = O+y["ad"]+".json"
        if os.path.exists(j):
            M = yeri(y)@C4
            if y["ad"] in DOKUM and DOKUM[y["ad"]][0] in y["yanik"]: dokum(sc,M,*DOKUM[y["ad"]][1:])
            for kim,p,renk,g,yar in json.load(open(j)):
                if int(kim) in y["yanik"]:
                    q = M@Vector(p); dq = 0 if mer is None else math.hypot(q.x-mer[0],-q.y-mer[1])
                    if dq < R_ic*(1 if g < 40 else 6): lamba(sc,q,g*YR.LAMBA_PAY.get(int(kim),1.),renk,yar); n += 1
    for p in YR.LAMBA:
        if mer is None or math.hypot(p[0]-mer[0],p[2]-mer[1]) < 60: lamba(sc,C4@Vector(p),LAMBA_G,hx("ff9c48"),0.11); n += 1
    w = bpy.data.worlds.new("w"); sc.world = w; b = w.node_tree.nodes["Background"]; b.inputs[0].default_value = (*GOK,1); b.inputs[1].default_value = 1.; print("SAHNE",len(ob),"ağ",n,"lamba",flush=True); return ob
GOK = (0.044,0.060,0.116)
def oidn(yol):
    s2 = bpy.data.scenes.new("t"); g = bpy.data.node_groups.new("c","CompositorNodeTree"); g.interface.new_socket("Image",in_out='OUTPUT',socket_type='NodeSocketColor'); im = bpy.data.images.load(yol,check_existing=False); im.colorspace_settings.name = 'Linear Rec.709'
    n = g.nodes.new("CompositorNodeImage"); n.image = im; d = g.nodes.new("CompositorNodeDenoise"); q = g.nodes.new("NodeGroupOutput"); g.links.new(n.outputs["Image"],d.inputs["Image"]); g.links.new(d.outputs[0],q.inputs[0]); s2.compositing_node_group = g
    s2.render.engine = 'CYCLES'; s2.cycles.samples = 1; s2.render.compositor_device = 'CPU'; s2.render.resolution_x, s2.render.resolution_y = im.size; s2.render.resolution_percentage = 100; s2.render.use_compositing = True; k = bpy.data.objects.new("k",bpy.data.cameras.new("k")); s2.collection.objects.link(k); s2.camera = k; st = s2.render.image_settings
    if hasattr(st,"media_type"): st.media_type = 'IMAGE'
    st.file_format = 'OPEN_EXR'; st.color_depth = '32'; st.color_mode = 'RGB'; st.exr_codec = 'ZIP'; s2.render.filepath = yol+".t.exr"; bpy.ops.render.render(write_still=True,scene=s2.name); r = bpy.data.images.load(yol+".t.exr",check_existing=False); r.colorspace_settings.name = 'Non-Color'; w, h = r.size; a = np.empty(w*h*r.channels,np.float32); r.pixels.foreach_get(a); a = a.reshape(h,w,r.channels)[...,:3].copy(); bpy.data.images.remove(r); os.remove(yol+".t.exr"); bpy.data.scenes.remove(s2); return a
def temizle(A):
    """A (h,w,3) → OIDN'den geçmiş A"""
    h, w = A.shape[:2]; im = bpy.data.images.new("t",w,h,float_buffer=True); im.colorspace_settings.name = 'Non-Color'; im.pixels.foreach_set(np.dstack([A,np.ones((h,w),np.float32)]).astype(np.float32).ravel()); y = f"/root/is/blender/sokak/out/_t{os.getpid()}.exr"; im.filepath_raw = y; im.file_format = 'OPEN_EXR'; im.save(); bpy.data.images.remove(im); r = oidn(y); os.remove(y); return r
