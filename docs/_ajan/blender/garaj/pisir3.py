# pisir3.py <grup> <boy> : pisir2'nin garaj sürümü. Fazlası: (1) oyuncunun durabildiği yerlerden hiç görünmeyen yüzler atılır,
#   (2) doku payı görünme uzaklığına göre dağılır (yakındaki çekmece, uzaktaki borudan sık doku alır), (3) afis: İngilizce renk dokusu da pişer.
import sys, time, os, math; sys.path[0:0] = ['/root/is/blender/garaj']
import bpy, numpy as np; bpy.ops.wm.read_factory_settings(use_empty=True)
import atolye; from kit import *; from mathutils.bvhtree import BVHTree
G, BOY = sys.argv[1], int(sys.argv[2]); OUT = "/root/is/blender/garaj/out"; os.makedirs(OUT, exist_ok=True); sc = bpy.context.scene; t0 = time.time(); atolye.hepsi(); bpy.context.view_layer.update()
YAVAS = os.environ.get("ORNEK","4")
YERLI = G.startswith("halka") or G in ("kol","ic","levha","altcita","kepenk")      # hareketli / düğüme bağlı: görünürlük elemesi yok
def birlestir(l, ad):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.convert(target='MESH')
    if len(l) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = ad; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); return o
for i,q in enumerate(GRUP[G]):
    a = q.data.attributes.new("pno",'INT','FACE'); a.data.foreach_set("value",[i]*len(q.data.polygons))
    if len(q.modifiers): q.data.update()
def pay_(q):      # doku payı ağırlığı: okunacak baskı en sık, kablo ve arkada kalan gövde seyrek
    if q.name.startswith("et_disk"): return 3.4
    if q.name.startswith("et_koli"): return 3.2
    if q.name.startswith("et_"): return 3.6 if G == "panel" else 2.7
    if G == "panel" and max(q.dimensions) > 0.41 and min(q.dimensions) < 0.02: return 1.7
    return 1.35 if q.name.startswith("yaprak") else 1.0
ELLE = np.array([pay_(q) for q in GRUP[G]], np.float32)
o = birlestir(GRUP[G], G); me = o.data
if not YERLI and G not in ("zemin","tavan","duvar","duvar_sag"):
    # örtüler: odadaki her şey (kaba); göz noktaları: yürünebilir alan × üç boy
    V = []; F = []; 
    dg = bpy.context.evaluated_depsgraph_get()
    for a,l in GRUP.items():
        if a.startswith("halka") or a in ("kol","ic","kepenk","altcita","levha"): continue
        for q in ([o] if a == G else l):
            ev = q.evaluated_get(dg); m_ = ev.to_mesh(); mw = q.matrix_world; b0 = len(V); V += [mw @ v.co for v in m_.vertices]; F += [[b0+i for i in p.vertices] for p in m_.polygons]; ev.to_mesh_clear()
    T_ = BVHTree.FromPolygons(V, F, epsilon=0.0); print("BVH", len(F), round(time.time()-t0), flush=True)
    GOZ = [Vector((x,-q,y)) for x,q in ((0,2.4),(-2.3,2.5),(2.0,2.5),(-2.3,1.2),(-0.5,0.9),(1.4,1.2),(2.7,1.0),(-2.4,0.0),(2.7,-0.2),(1.9,-0.1),(-1.9,-1.7),(2.7,-1.6),(2.3,-2.2),(-1.2,-0.3),(-2.6,-1.8),(0.2,-0.3),(2.8,0.5),(-2.5,0.6)) for y in (1.62,)] + [Vector((x,-q,y)) for x,q,y in ((0,0.4,0.55),(-2.0,0.4,0.6),(2.2,0.4,0.6),(0,2.4,0.6),(-2.2,-1.0,1.0),(2.6,-1.0,1.0),(1.2,2.0,2.1),(-1.4,2.0,2.1),(3.5,1.9,1.1),(0,1.5,0.9))]
    # Yürünebilir her yer (kucuk/yuru.gd oyunun çarpışmalarından çıkarır: makinenin arkası da yürünür), aynanın camı (camdan görülen yüz aynada görünür), sokaktan bakış
    YUR = []
    for s_ in open('/root/is/blender/garaj/yuru.txt').read().split('\n'):
        if '#' in s_:
            z_ = float(s_[:5]); YUR += [(-4+0.2*i,z_) for i,k_ in enumerate(s_[6:]) if k_ == '#' and i%2 == 0 and round((z_+3)/0.2)%2 == 0]
    AYNA = [Vector((3.855,-z_,y_)) for z_ in (1.62,1.9,2.18) for y_ in (0.45,1.15,1.85)]; SOK = [Vector((x_,-z_,y_)) for x_ in (-1.7,0.,1.7) for z_,y_ in ((3.5,0.6),(3.5,1.45),(5.2,1.62))]; ARKA = [Vector((x_,2.6,y_)) for x_ in (-3.4,-2.,-1.,0.,1.,2.,3.4) for y_ in (1.0,1.62)]
    GOZ2 = [Vector((x_,-z_,1.62)) for x_,z_ in YUR] + [Vector((x_,-z_,1.17)) for x_,z_ in YUR[::4]] + AYNA + SOK + ARKA; print("GOZ", len(GOZ), len(GOZ2), flush=True)
    n = len(me.polygons); C = np.empty(n*3,np.float32); me.polygons.foreach_get("center",C); C = C.reshape(-1,3); N = np.empty(n*3,np.float32); me.polygons.foreach_get("normal",N); N = N.reshape(-1,3); gor = np.zeros(n,bool); uz = np.full(n,9.,np.float32); cok = np.array([p.area > 0.004 for p in me.polygons])
    for g in GOZ:
        d = np.array(g,np.float32)-C; L = np.linalg.norm(d,axis=1); ce = (N*d).sum(1)/np.maximum(L,1e-6); aday = np.nonzero((ce > 0.02) & (L < uz))[0]      # arkaya bakanlar ve zaten daha yakından görülenler ucuz atlanır
        for i in aday:
            c = Vector(C[i]); y = (g-c); u = y.length; h = T_.ray_cast(c+Vector(N[i])*0.0012+y*(0.0015/u), y/u, u)
            if h[0] is None: gor[i] = True; uz[i] = L[i]
    ilk = int(gor.sum())
    for g in GOZ2:
        ui = np.nonzero(~gor)[0]; d = np.array(g,np.float32)-C[ui]; L = np.linalg.norm(d,axis=1); ce = (N[ui]*d).sum(1)/np.maximum(L,1e-6)
        for i in ui[ce > 0.03]:
            c = Vector(C[i]); y = (g-c); u = y.length
            if T_.ray_cast(c+Vector(N[i])*0.0012+y*(0.0015/u), y/u, u)[0] is None: gor[i] = True; uz[i] = min(uz[i],max(u,1.2))
    print("EKGOZ", G, ilk, "->", int(gor.sum()), "/", n, round(time.time()-t0), flush=True); GOZ = GOZ+AYNA[::4]+SOK[1::3]+ARKA[1::2]
    # Uzun yüz yalnız ortasından yoklanınca, ortası başka parçanın içinden geçen çubuk bütünüyle siliniyordu (mengene kolu): köşelere yakın dört nokta daha
    ek_ = 0
    for i in np.nonzero(~gor)[0]:
        f_ = me.polygons[int(i)]; c = Vector(C[i]); K_ = [me.vertices[v].co for v in f_.vertices]
        if max((k-c).length for k in K_) < 0.022: continue
        nr = Vector(N[i])
        for k in K_:
            q_ = c+(k-c)*0.82
            for g in GOZ:
                y = Vector(g)-q_; u = y.length
                if nr.dot(y)/u < 0.05: continue
                if T_.ray_cast(q_+nr*0.0012+y*(0.0015/u), y/u, u)[0] is None: gor[i] = True; uz[i] = min(uz[i],u); ek_ += 1; break
            if gor[i]: break
    print("KOSEDEN", G, ek_, round(time.time()-t0), flush=True)
    # büyük yüz: ortası ve köşeleri görünmese de bir yeri görünebilir; 5 cm'lik örgüyle yoklanır, hiç görünmüyorsa atlasta yer yemez
    kurt = 0; HP = GOZ+GOZ2[::3]
    for i in np.nonzero(cok & ~gor)[0]:
        f_ = me.polygons[int(i)]; K_ = [me.vertices[v].co for v in f_.vertices]; nr = Vector(N[i]); Q_ = []
        for a_,b_ in zip(K_[1:],K_[2:]):
            m_ = max(2,min(26,int(max((a_-K_[0]).length,(b_-K_[0]).length)/0.05))); Q_ += [K_[0]+(a_-K_[0])*((u_+.35)/m_)+(b_-K_[0])*((w_+.35)/m_) for u_ in range(m_) for w_ in range(m_-u_)]
        for q_ in Q_:
            for g in HP:
                y = Vector(g)-q_; u = y.length
                if nr.dot(y)/u > 0.04 and T_.ray_cast(q_+nr*0.0012+y*(0.0015/u), y/u, u)[0] is None: gor[i] = True; uz[i] = min(uz[i],max(u,1.2)); kurt += 1; break
            if gor[i]: break
    print("BUYUK", G, int(cok.sum()), "örgüyle kurtulan", kurt, "atılan", int((cok & ~gor).sum()), "alan", round(float(sum(me.polygons[int(i)].area for i in np.nonzero(cok & ~gor)[0])),1), "m2", round(time.time()-t0), flush=True)
    # komşu payı: görünen yüzün komşusu da kalsın (ince parçalarda delik olmasın)
    kv = np.zeros(len(me.vertices),bool); lv = np.empty(len(me.loops),np.int32); me.loops.foreach_get("vertex_index",lv); ls = np.empty(n,np.int32); me.polygons.foreach_get("loop_start",ls); lt = np.empty(n,np.int32); me.polygons.foreach_get("loop_total",lt); yf = np.repeat(np.arange(n),lt); kv[lv[gor[yf]]] = True; gor2 = np.zeros(n,bool); np.logical_or.at(gor2,yf,kv[lv]); gor2 &= gor | ~cok      # komşu payı yalnız küçük yüze: örgüyle yoklanıp görünmeyen büyük yüz (iki sacın arası, kolinin altı) kalmaz
    
    pn = np.empty(n,np.int32); me.attributes["pno"].data.foreach_get("value",pn); P = len(ELLE); uzp = np.full(P,9.,np.float32); np.minimum.at(uzp,pn,uz); ELLE *= np.clip((1.7/np.maximum(uzp,0.5))**0.75,0.42,1.5)
    if G == "duvar_on":      # dış yüz sokağın cephesiyle aynı düzlemdeydi (GARAJ2_ek3): kapı açıklığının dışında z > 3,02'ye değen yüzler gider
        vy = np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get("co",vy); zg = -vy.reshape(-1,3)[:,1]; mz = np.full(n,-9.,np.float32); np.maximum.at(mz,yf,zg[lv]); dis = (np.abs(C[:,0]) > 2.3) & (mz > 3.02); gor2 &= ~dis; print("DISYUZ", int(dis.sum()), flush=True)
    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); sil = [bm.faces[i] for i in np.nonzero(~gor2)[0]]; print("GORUNMEZ", G, len(sil), "/", n, round(time.time()-t0), flush=True); sys.exit() if __import__("os").environ.get("SAY") else None; bmesh.ops.delete(bm,geom=sil,context='FACES'); bm.to_mesh(me); bm.free()
if G == "zemin":      # yalnız üst yüz; açılım düz (paketleyici altı yüzlü kutuda takılıyordu)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.normal.z < 0.5],context='FACES'); u_ = bm.loops.layers.uv.verify(); xs = [v.co.x for v in bm.verts]; ys = [v.co.y for v in bm.verts]
    for f in bm.faces:
        for l in f.loops: l[u_].uv = (0.002+0.996*(l.vert.co.x-min(xs))/(max(xs)-min(xs)),0.002+0.996*(l.vert.co.y-min(ys))/(max(ys)-min(ys)))
    bm.to_mesh(me); bm.free()
[setattr(q, 'hide_render', True) for a, l in GRUP.items() if a != G for q in l]; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
KV3 = np.empty(len(me.loops)*3,np.float32) if "kuv" in me.attributes else None
if KV3 is not None: print("KUVOKU", len(me.loops), len(me.attributes["kuv"].data), me.attributes["kuv"].domain, flush=True); me.attributes["kuv"].data.foreach_get("vector",KV3)
PNO = np.empty(len(me.polygons),np.int32); me.attributes["pno"].data.foreach_get("value",PNO)
def dilimle(anah):        # uzun/halka parçalar tek ada olunca doku boşa gidiyordu (dolu % 4): her dilim ayrı açılır
    for k in sorted(set(anah)):
        me.polygons.foreach_set("select",(anah == k)); me.update(); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0, area_weight=0.0, correct_aspect=True, scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
if G.startswith("halka") or G in ("kepenk","altcita"):
    bpy.context.tool_settings.mesh_select_mode = (False,False,True); me.vertices.foreach_set("select",np.zeros(len(me.vertices),bool)); me.edges.foreach_set("select",np.zeros(len(me.edges),bool)); _c = np.empty(len(me.polygons)*3); me.polygons.foreach_get("center",_c); _c = _c.reshape(-1,3); _b = np.ptp(_c,axis=0); _s = np.argsort(-_b)
    if G.startswith("halka"): dilimle(((np.arctan2(_c[:,_s[0]],_c[:,_s[1]])/(2*np.pi)+0.5)*(24 if G != "halka2" else 20)).astype(int))
    else: dilimle(np.minimum(((_c[:,_s[0]]-_c[:,_s[0]].min())/max(_b[_s[0]],1e-6)*4).astype(int),3))
elif G != 'zemin': bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0, area_weight=0.0, correct_aspect=True, scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
if KV3 is not None and G != 'zemin' and not G.startswith("halka"):
    # boru ve torna kendi şeridiyle açılır (kit.py: kuv): hazır açılım bunları binlerce küçük adaya bölüyor, atlasın %60'ı boş kalıyordu. Ters dönen yüz (uv alanı < 0) aynalanır
    nl = len(me.loops); n = len(me.polygons); k3 = KV3.reshape(-1,3); ls = np.empty(n,np.int32); me.polygons.foreach_get("loop_start",ls); lt = np.empty(n,np.int32); me.polygons.foreach_get("loop_total",lt); pn = PNO
    var = np.minimum.reduceat(k3[:,2],ls) > 0.5; x,y = k3[:,0].astype(np.float64),k3[:,1].astype(np.float64); x2 = np.roll(np.arange(nl),-1); x2[ls+lt-1] = ls; ar = np.add.reduceat(x*y[x2]-x[x2]*y,ls); ters = np.repeat(ar < 0,lt); uv = np.empty(nl*2,np.float32); me.uv_layers.active.uv.foreach_get("vector",uv); uv = uv.reshape(-1,2); v_ = np.repeat(var,lt); pr_ = np.repeat(pn,lt)
    U = np.where(ters,-k3[:,0],k3[:,0])[v_]; V = k3[v_,1]; _,kim = np.unique(pr_[v_].astype(np.int64)*100000+np.round(k3[v_,2]).astype(np.int64),return_inverse=True); na = int(kim.max())+1; mu = np.full(na,1e9); mv = np.full(na,1e9); np.minimum.at(mu,kim,U); np.minimum.at(mv,kim,V)
    uv[v_,0] = U-mu[kim]+3.+(kim%64)*1.4; uv[v_,1] = V-mv[kim]+3.+(kim//64)*1.2; print("SERIT", na, flush=True); me.uv_layers.active.uv.foreach_set("vector",uv.ravel()); print("KUV", G, int(var.sum()), "/", n, "ters", int((ar[var] < 0).sum()), flush=True)
if G != 'zemin': bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
n = len(me.polygons); pn = np.empty(n,np.int32); me.attributes["pno"].data.foreach_get("value",pn); lt = np.empty(n,np.int32); me.polygons.foreach_get("loop_total",lt); uv = np.empty(len(me.loops)*2,np.float32); me.uv_layers.active.uv.foreach_get("vector",uv); uv = uv.reshape(-1,2)*np.repeat(ELLE[pn],lt)[:,None]; me.uv_layers.active.uv.foreach_set("vector",uv.ravel())
if G != 'zemin': bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, rotate_method='AXIS_ALIGNED', scale=True, margin_method='FRACTION', margin=(5.0 if G.startswith("esya") or G == "duvar_on" else 9.0 if BOY >= 4096 else 6.0 if BOY >= 2048 else 4.0)/BOY); bpy.ops.object.mode_set(mode='OBJECT')
uv = uv.ravel(); me.uv_layers.active.uv.foreach_get("vector",uv); u2 = uv.reshape(-1,2); ls = np.empty(n,np.int32); me.polygons.foreach_get("loop_start",ls); x,y = u2[:,0],u2[:,1]; x2 = np.roll(np.arange(len(x)),-1); x2[ls+lt-1] = ls; ar = np.abs(np.add.reduceat(x*y[x2]-x[x2]*y,ls))/2; al = np.array([p.area for p in me.polygons]); print("SIKLIK", G, "ortanca px/m", round(float(np.median(np.sqrt(np.maximum(ar,0)[al > 1e-7]/al[al > 1e-7])))*BOY), "dolu %", round(float(sum(ar))*100), flush=True)
if os.environ.get("YERLES"):      # yalnız yerleşimi dene: adaların haritası
    from PIL import Image, ImageDraw; I_ = Image.new("RGB",(1400,1400)); D_ = ImageDraw.Draw(I_)
    for p_ in me.polygons: D_.polygon([(float(u2[k][0])*1400,1400-float(u2[k][1])*1400) for k in p_.loop_indices],fill=tuple(int(60+((int(pn[p_.index])*m_)%180)) for m_ in (37,71,113)))
    I_.save(f"/root/is/goz/k/yer_{G}.png"); print("YERLES", round(time.time()-t0)); sys.exit()
sys.path.append('/root/is/blender'); import agirlikli_bl; _o = agirlikli_bl.sapma(o); agirlikli_bl.uygula(o); print('NORMAL', G, 'sapma %.1f -> %.1f derece' % (_o, agirlikli_bl.sapma(o)), flush=True)
print("UV", G, round(time.time()-t0), "tri", sum(len(p.vertices)-2 for p in me.polygons), flush=True)
sc.render.engine = 'CYCLES'; sc.cycles.use_adaptive_sampling = False; sc.render.bake.margin = 10; sc.cycles.max_bounces = 4; sc.cycles.use_denoising = False
def pis(ad, tip, spp, boy, uc=None, **k):
    t = time.time(); fl = ad == "yayin"; im = bpy.data.images.new(G+"_"+ad, boy, boy, float_buffer=fl); im.colorspace_settings.name = 'sRGB' if ad.startswith("renk") else 'Non-Color'
    for ms in o.material_slots:
        nt = ms.material.node_tree; n = nt.nodes.get("PIS") or nt.nodes.new("ShaderNodeTexImage"); n.name = "PIS"; n.image = im; nt.nodes.active = n; ck = nt.nodes["CIKIS"]
        if uc == "orm":
            e = nt.nodes.get("P_orm")
            if e is None:
                e = nt.nodes.new("ShaderNodeEmission"); e.name = "P_orm"; c = nt.nodes.new("ShaderNodeCombineColor"); ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.samples = 8; ao.inputs["Distance"].default_value = 0.35; nt.links.new(ao.outputs["AO"], c.inputs[0])
                for i, a in ((1,"P_puruz"),(2,"P_metal")):
                    s = nt.nodes[a].inputs["Color"]
                    if s.is_linked: nt.links.new(s.links[0].from_socket, c.inputs[i])
                    else: c.inputs[i].default_value = s.default_value[0]
                nt.links.new(c.outputs[0], e.inputs["Color"])
            nt.links.new(e.outputs[0], ck.inputs[0])
        elif uc: nt.links.new(nt.nodes["P_"+uc].outputs[0], ck.inputs[0])
        else: nt.links.new(nt.nodes["BSDF"].outputs[0], ck.inputs[0])
    sc.cycles.samples = spp; bpy.ops.object.bake(type=tip, **k)
    im.filepath_raw = f"{OUT}/{G}_{ad}.{'exr' if fl else 'png'}"; im.file_format = 'OPEN_EXR' if fl else 'PNG'
    if not fl: im.save()
    print("PIS", G, ad, round(time.time()-t), flush=True); return im
S_ = int(YAVAS); renk = pis("renk",'EMIT',S_,BOY,"renk"); 
if G in ("afis","levha"):
    for m in bpy.data.materials:
        for nd in (m.node_tree.nodes if m.node_tree else []):
            if nd.name == "BASKI" and os.path.exists(f"/root/is/blender/garaj/baski/{nd.label}_en.png"): nd.image = bpy.data.images.load(f"/root/is/blender/garaj/baski/{nd.label}_en.png",check_existing=True)
    pis("renk_en",'EMIT',S_,BOY,"renk")
orm = pis("orm",'EMIT',S_,min(BOY,2048),"orm"); nor = pis("normal",'NORMAL',min(S_,2),min(BOY,3072))
for ms in o.material_slots: ms.material.node_tree.nodes["P_isik"].inputs[1].default_value = ms.material.node_tree.nodes["BSDF"].inputs["Emission Strength"].default_value      # ışıma gücü dokuda (ampul ile kadran aynı parlamasın)
yay = pis("yayin",'EMIT',4,max(64,BOY//4),"isik"); a = np.empty(len(yay.pixels),np.float32); yay.pixels.foreach_get(a); a = a.reshape(-1,4)[:,:3]
f = f"{OUT}/{G}_yayin.exr"
if a.max() > 0.01: yay.save()
elif os.path.exists(f): os.remove(f)
print("YAYIN", G, round(float(a.max()),2), flush=True)
m = bpy.data.materials.new(G); nt = m.node_tree; b = nt.nodes["Principled BSDF"]
def t(im): n = nt.nodes.new("ShaderNodeTexImage"); n.image = im; return n
nt.links.new(t(renk).outputs[0], b.inputs["Base Color"])
o.data.materials.clear(); o.data.materials.append(m)
for p in o.data.polygons: p.material_index = 0
for x in ("loc","rnd","resuv","pno","kuv"):
    if x in o.data.attributes: o.data.attributes.remove(o.data.attributes[x])
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=f"{OUT}/{G}.glb", use_selection=True, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=85, export_yup=True, export_tangents=False, export_apply=False)
if G == "kepenk":      # oyun için yedi ayrı dilim (Kanat0…6): kökü dilimin ortası, atlas ortak
    bm0 = bmesh.new(); bm0.from_mesh(me); L_ = []
    for k in range(7):
        b2 = bm0.copy(); y0 = 0.25+k*0.345; bmesh.ops.delete(b2,geom=[f for f in b2.faces if abs(f.calc_center_median().z-y0) > 0.176],context='FACES'); m2 = bpy.data.meshes.new("Kanat%d" % k); b2.to_mesh(m2); b2.free(); m2.materials.append(m); q = bpy.data.objects.new("Kanat%d" % k,m2); sc.collection.objects.link(q); m2.transform(Matrix.Translation(-(C4 @ Vector((0,y0,atolye.D/2-0.02))))); q.location = C4 @ Vector((0,y0,atolye.D/2-0.02)); agirlikli_bl.uygula(q); L_.append(q)
    bpy.ops.object.select_all(action='DESELECT'); [q.select_set(True) for q in L_]; bpy.context.view_layer.objects.active = L_[0]; bpy.ops.export_scene.gltf(filepath=f"{OUT}/kanat.glb", use_selection=True, export_format='GLB', export_image_format='NONE', export_yup=True); print("KANAT", [len(q.data.polygons) for q in L_], flush=True)
print("BITTI", G, round(time.time()-t0), os.path.getsize(f"{OUT}/{G}.glb")//1024, "KB", flush=True)
