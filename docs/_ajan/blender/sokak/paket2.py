# paket2.py <hedef klasör> [ad,ad] : pişmiş parçaları oyunun içe aktaracağı biçime çevirir
#   <ad>.glb (geometri + COLOR: ışıma rengi (e/16)^(1/3), alfa lamba sırası/255), <ad>_cam.glb, _renk/_orm/_kabart.jpg
#   is_<yer>_a.webp / _b.webp (8 bit, (L/M)^(1/3)), z_*.webp zemin, yn_*.webp yansıma, sokak2.json
import sys, os, json, glob, struct, math; sys.path[0:0] = ['/root/is/blender/sokak','/root/is/blender/garaj','/root/is/blender']
import bpy, numpy as np; from PIL import Image
sys_argv = sys.argv; HED = sys.argv[1].rstrip("/")+"/"; AD = set(sys.argv[2].split(",")) if len(sys.argv) > 2 else None; O = "/root/is/blender/sokak/out/"; os.makedirs(HED,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True); import yerlesim2 as YR
DOKU = """[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=%d\ncompress/high_quality=%s\ncompress/lossy_quality=0.9\ncompress/hdr_compression=1\ncompress/normal_map=%d\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode=1\nroughness/src_normal=""\nprocess/fix_alpha_border=%s\nprocess/premult_alpha=false\nprocess/normal_map_invert_y=false\nprocess/hdr_as_srgb=false\nprocess/hdr_clamp_exposure=false\nprocess/size_limit=0\ndetect_3d/compress_to=0\n"""
SAHNE = """[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[params]\n\nnodes/root_type=""\nnodes/root_name=""\nnodes/apply_root_scale=true\nnodes/root_scale=1.0\nnodes/import_as_skeleton_bones=false\nnodes/use_node_type_suffixes=true\nmeshes/ensure_tangents=true\nmeshes/generate_lods=%s\nmeshes/create_shadow_meshes=false\nmeshes/light_baking=0\nmeshes/lightmap_texel_size=0.2\nmeshes/force_disable_compression=%s\nskins/use_named_skins=true\nanimation/import=false\nanimation/fps=30\nanimation/trimming=false\nanimation/remove_immutable_tracks=true\nanimation/import_rest_as_RESET=false\nimport_script/path=""\n_subresources={}\ngltf/naming_version=1\ngltf/embedded_image_handling=1\n"""
def imp(y,met):
    if not os.path.exists(y+".import"): open(y+".import","w").write(met)
def dok(im,ad,mod=2,hq="false",nm=2,q=90,alfa="true"): y = HED+ad; im.save(y,quality=q,**({"method":4} if ad.endswith("webp") else {"subsampling":0})); imp(y,DOKU%(mod,hq,nm,alfa)); return os.path.getsize(y)
def kod(A,M): return (np.clip(A/M,0,1)**(1/3)*255+0.5).astype(np.uint8)
def genislet(a,bos,n=6):
    from scipy import ndimage as nd
    if bos.all() or not bos.any(): return a
    d, i = nd.distance_transform_edt(bos,return_indices=True); return a[i[0],i[1]]
SIRA = {}
def kucult(y):
    """köşe rengi 16 → 8 bit, UV 32 bit kayan → 16 bit tam (glTF çekirdeğinde var): köşe başına 40 → 32 bayt"""
    b = open(y,"rb").read(); n = struct.unpack("<I",b[12:16])[0]; j = json.loads(b[20:20+n]); bn = b[20+n+8:]; ac, bv = j["accessors"], j["bufferViews"]; pr = [q["attributes"] for m in j["meshes"] for q in m["primitives"]]; RK = {a[k] for a in pr for k in a if k.startswith("COLOR")}; UV = {a[k] for a in pr for k in a if k.startswith("TEXCOORD")}; cik = b""
    for i,a in enumerate(ac):
        v = bv[a["bufferView"]]; d = bn[v.get("byteOffset",0):v.get("byteOffset",0)+v["byteLength"]]
        if i in RK and a["componentType"] == 5123: d = ((np.frombuffer(d,np.uint16).astype(np.uint32)+128)//257).astype(np.uint8).tobytes(); a["componentType"] = 5121
        if i in UV and a["componentType"] == 5126:
            q = np.frombuffer(d,np.float32)
            if q.min() >= 0 and q.max() <= 1: d = np.round(q*65535).astype(np.uint16).tobytes(); a["componentType"] = 5123; a["normalized"] = True; a.pop("min",None); a.pop("max",None)
        cik += b"\0"*(-len(cik)%4); v["byteOffset"] = len(cik); v["byteLength"] = len(d); cik += d
    cik += b"\0"*(-len(cik)%4); j["buffers"] = [{"byteLength":len(cik)}]; h = json.dumps(j,separators=(",",":")).encode(); h += b" "*(-len(h)%4); open(y,"wb").write(struct.pack("<4sII",b"glTF",2,28+len(h)+len(cik))+struct.pack("<I4s",len(h),b"JSON")+h+struct.pack("<I4s",len(cik),b"BIN\0")+cik)
UZ = {"bina1b":0.26,"bina2":0.36,"bina2b":0.36,"bina3":0.26,"bina4":0.28,"bina5":0.26,"araba2":0.20,"araba3":0.20,"araba4":0.20,"araba5":0.20,"agac":0.5,"agac_b":0.5}      # uzak yerlerin sade ağı (üçgen payı)
ORTA = {"bina1b":(0.50,0.03),"bina1":(0.47,0.03),"bina3":(0.45,0.03),"bina5":(0.45,0.03),"bina4":(0.65,0.03),"bina2":(0.80,0.02),"bina2b":(0.85,0.02),"cephe":(0.90,0.),"araba":(0.95,0.),"araba2":(0.72,0.),"araba3":(0.72,0.),"araba4":(0.72,0.),"araba5":(0.72,0.),"rogar":(0.80,0.),"cop":(0.90,0.),"moped":(0.90,0.),"tepe":(0.32,0.14)}      # yakın ağ: göze görünmeyen kenar yuvarlamaları çökertilir
def uzak(y): return y["ad"] in UZ and not ((-13.5 < y["p"][0] < 25.) if y["ad"][:4] in ("arab","agac") else (-21. < y["p"][0] < 43.))
def pahsiz(bm):
    """pahlı kutuların (24 nokta, 26 yüz) milimetrelik pahını kaldırır: her köşenin üç noktası, üç ana yüzün kesişimine kaynar (44 → 12 üçgen). Ana yüzlerin doku ve ışık koordinatı değişmez."""
    import bmesh; gor = set(); H = {}; n = 0
    for v in list(bm.verts):
        if v in gor: continue
        yig = [v]; gor.add(v); P = []
        while yig:
            q = yig.pop(); P.append(q)
            for e in q.link_edges:
                w = e.other_vert(q)
                if w not in gor: gor.add(w); yig.append(w)
        if len(P) != 24: continue
        uc = {f for q in P for f in q.link_faces}; U = [f for f in uc if len(f.verts) == 3]
        if len(uc) != 26 or len(U) != 8: continue
        yer = []
        for f in U:
            N = []; D = []; ke = set(f.edges)
            for q in f.verts:
                A = [g for g in q.link_faces if g is not f and not (set(g.edges) & ke)]
                if len(A) != 1: break
                m = A[0].normal; N.append(tuple(m)); D.append(m.dot(q.co))
            if len(N) == 3 and abs(np.linalg.det(np.array(N))) > 0.3:
                k = np.linalg.solve(np.array(N),np.array(D))
                if max(np.linalg.norm(k-np.array(q.co)) for q in f.verts) < 0.03: yer.append((f,k))
        if len(yer) != 8: continue
        for f,k in yer:
            a_, b_, c_ = f.verts; a_.co = k; H[b_] = a_; H[c_] = a_
        n += 1
    bmesh.ops.weld_verts(bm,targetmap=H); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS'); return n
def sade(o,pay,yaprak=False,esik=0.11,koru=False):
    """uzak ağ: küçük kopuk parçalar (şişe, halka, vida) atılır, kalan kenar çökertmeyle azalır, normaller yeniden ağırlıklanır"""
    import bmesh, agirlikli_bl; bm = bmesh.new(); bm.from_mesh(o.data); T0 = sum(len(f.verts)-2 for f in bm.faces); (print("PAHSIZ",o.name,pahsiz(bm),"kutu") if o.name.startswith("bina") else None); gor = set(); at = []; ince = set(); bm.faces.ensure_lookup_table(); im_ = bm.faces.layers.int.new("ince") if koru else None
    bm.verts.ensure_lookup_table(); k = 0
    for v in bm.verts:
        if v in gor: continue
        yig = [v]; gor.add(v); P = []
        while yig:
            q = yig.pop(); P.append(q)
            for e in q.link_edges:
                w = e.other_vert(q)
                if w not in gor: gor.add(w); yig.append(w)
        c = [q.co for q in P]; e = [max(a[i] for a in c)-min(a[i] for a in c) for i in range(3)]; b = max(e)
        if yaprak and len(P) == 4 and b < 0.25:
            k += 1; m = sum(c,c[0]*0)/4
            if k%2: at += P
            else:
                for q in P: q.co = m+(q.co-m)*1.38
        elif b < esik: at += P
        elif koru:      # ince demir çubuk (korkuluk, parmaklık, tel): hacmi çok küçük olduğu için çökertme onu yok eder → dokunulmaz
            uc = {f for q in P for f in q.link_faces}
            if len(uc) > 60: continue
            Q = np.array([tuple(q) for q in c]); Q = Q-Q.mean(0); s3 = sorted(np.ptp(Q@np.linalg.eigh(Q.T@Q)[1],axis=0))      # parçanın kendi eksenlerinde boyutlar (dönük tahta da ince sayılır)
            if (s3[1] < 0.045 and s3[2] > 0.12 and len(uc) <= 40) or (koru == 2 and (len(uc) <= 14 or (s3[0] < 0.028 and s3[2] > 0.06))):
                for f in uc: ince.add(f.index)
    for q in ince: bm.faces[q][im_] = 1
    bmesh.ops.delete(bm,geom=at,context='VERTS'); bm.to_mesh(o.data); T1 = sum(len(f.verts)-2 for f in bm.faces); bm.free()
    if not yaprak:
        # ışıyan yüzeyler (pano, avize, harf) dokunulmaz: yalnız ötekiler seçilip çökertilir
        me = o.data; c = np.empty(len(me.vertices)*4,np.float32); me.color_attributes["Col"].data.foreach_get("color",c); isik = c.reshape(-1,4)[:,3] > 0; bpy.context.tool_settings.mesh_select_mode = (False,False,True)
        sec = np.array([not isik[list(q.vertices)].any() for q in me.polygons])
        if koru: i_ = np.zeros(len(me.polygons),np.int32); me.attributes["ince"].data.foreach_get("value",i_); sec &= i_ == 0; print("İNCE",o.name,int(i_.sum()),"yüz korunur"); me.attributes.remove(me.attributes["ince"]); me = o.data
        me.polygons.foreach_set("select",sec); me.edges.foreach_set("select",np.zeros(len(me.edges),bool)); me.vertices.foreach_set("select",np.zeros(len(me.vertices),bool)); Ts = sum(len(q.vertices)-2 for q,k_ in zip(me.polygons,sec) if k_)
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.mesh.decimate(ratio=max(0.05,min(1.,(pay*T0-(T1-Ts))/max(1,Ts)))); bpy.ops.object.mode_set(mode='OBJECT'); print("PAY",o.name,round((pay*T0-(T1-Ts))/max(1,Ts),2))
    if "custom_normal" in o.data.attributes: o.data.attributes.remove(o.data.attributes["custom_normal"])
    agirlikli_bl.uygula(o,45.); return T0, sum(len(q.vertices)-2 for q in o.data.polygons)
def yaz(ad,lod,ren):
    bpy.ops.export_scene.gltf(filepath=HED+ad+".glb",use_selection=True,export_format='GLB',export_image_format='NONE',export_yup=True,export_tangents=False,export_apply=False,export_vertex_color='ACTIVE' if ren else 'NONE',export_all_vertex_colors=False,export_active_vertex_color_when_no_material=ren); kucult(HED+ad+".glb"); imp(HED+ad+".glb",SAHNE%(lod,"true" if ad == "zemin" else "false")); return os.path.getsize(HED+ad+".glb")
def garaj_disi(x,y,z):      # cephe: tamirhanenin içine (yerel z < -0,18, y < 3,24) giren pencere/kapı dipleri ve oda tabanı garajın dışında kalır
    if abs(x) > 4.05 or y > 3.30: return x,y,z
    if z < -0.25 or (y > 3.0 and z < -0.12): return x,max(y,3.27),z      # balkonlu odanın tabanı garaj tavanının üstüne (ön kenarı da: yoksa eğik yatıp tavandan içeri iner)
    return x,y,(z if z > -0.10 else -0.10+(z+0.10)*0.65)
def cam_duzelt(b):      # glb içindeki köşe konumları yerinde düzeltilir
    import struct; b = bytearray(b); n = struct.unpack_from("<I",b,12)[0]; j = json.loads(bytes(b[20:20+n])); b0 = 28+n
    for q in {pr["attributes"]["POSITION"] for m in j["meshes"] for pr in m["primitives"]}:
        a = j["accessors"][q]; w = j["bufferViews"][a["bufferView"]]; o_ = b0+w.get("byteOffset",0)+a.get("byteOffset",0); st = w.get("byteStride",12); assert a["componentType"] == 5126
        for i in range(a["count"]): struct.pack_into("<3f",b,o_+i*st,*garaj_disi(*struct.unpack_from("<3f",b,o_+i*st)))
    return bytes(b)
gr = sorted({y["ad"] for y in YR.Y}); top = 0
for g in gr:
    if not os.path.exists(O+g+".json"): print("EKSIK",g); continue
    with bpy.data.libraries.load(O+g+".blend") as (a,b): b.meshes = [m for m in a.meshes if m == g]
    me = b.meshes[0]; n = len(me.vertices); C = np.zeros((n,4),np.float32)
    if "isr" in me.attributes and "isi" in me.attributes:
        v = np.empty(n*3,np.float32); me.attributes["isr"].data.foreach_get("vector",v); k = np.empty(n,np.float32); me.attributes["isi"].data.foreach_get("value",k); k = np.round(k).astype(int); [v.reshape(-1,3).__setitem__(k == q,v.reshape(-1,3)[k == q]*g_) for q,g_ in YR.ISIK_PAY.items()]; var = v.reshape(-1,3).max(1) > 1e-5; kim = sorted({int(q) for q in k[var]}); assert len(kim) < 126, g; SIRA[g] = {q:i+1 for i,q in enumerate(kim)}; C[:,:3] = np.clip(v.reshape(-1,3)/16,0,1)**(1/3); C[:,3] = np.array([SIRA[g].get(int(q),0) if t else 0 for q,t in zip(k,var)],np.float32)/255
    else: SIRA[g] = {}
    if AD and g not in AD: bpy.data.meshes.remove(me); continue
    if "tur" in me.attributes: t = np.empty(n,np.float32); me.attributes["tur"].data.foreach_get("value",t); C[:,0] = t
    ca = me.color_attributes.new("Col",'FLOAT_COLOR','POINT'); ca.data.foreach_set("color",C.ravel()); me.color_attributes.active_color = ca
    for x in ("isr","isi","gec","tur","harf"):
        if x in me.attributes: me.attributes.remove(me.attributes[x])
    if g == "zemin" and not me.uv_layers: me.uv_layers.new(name="UVMap")
    me.materials.clear(); me.materials.append(bpy.data.materials.new(g)); o = bpy.data.objects.new(g,me); bpy.context.scene.collection.objects.link(o); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    if g == "cephe":
        for v in me.vertices: q = garaj_disi(v.co.x,v.co.z,-v.co.y); v.co = (q[0],-q[2],q[1])
        assert not any(v.co.z < 3.26 and abs(v.co.x) < 4.05 and -v.co.y < -0.18 for v in me.vertices)
    ren = bool(SIRA[g]) or g == "zemin"
    yed = o.data.copy() if g in UZ and not g.startswith("agac") else None
    if g in ORTA: print("ORTA",g,sade(o,ORTA[g][0],esik=ORTA[g][1],koru={"bina1":2,"cephe":2,"cop":2,"moped":2}.get(g,1 if g.startswith("bina") else 0)))
    b_ = yaz(g,"false" if g.startswith("agac") or g == "zemin" else "true",ren)
    if g in UZ and any(uzak(y) for y in YR.Y if y["ad"] == g): o.data = yed or o.data; print("SADE",g,sade(o,UZ[g],g.startswith("agac"))); b_ += yaz(g+"_u","false",ren)
    bpy.data.objects.remove(o)
    if os.path.exists(O+g+"_cam.glb"): open(HED+g+"_cam.glb","wb").write(cam_duzelt(open(O+g+"_cam.glb","rb").read()) if g == "cephe" else open(O+g+"_cam.glb","rb").read()); imp(HED+g+"_cam.glb",SAHNE%("false","false"))
    for tur,hd,q,nm in (("renk","renk",86,2),("orm","orm",84,2),("normal","kabart",86,1)):
        p = O+f"{g}_{tur}.png"
        if os.path.exists(p):
            im = Image.open(p).convert("RGB")
            if tur == "orm" and im.size[0] > 1024: im = im.resize((im.size[0]//2,)*2,Image.BOX)
            b_ += dok(im,f"{g}_{hd}."+("jpg" if tur == "normal" or g.startswith("araba") else "webp"),2,"true" if tur == "renk" else "false",nm,q)      # renk yüksek nitelikli: S3TC düz boyada örgü deseni yapıyordu
    top += b_; print("PAKET",g,"%.2f MB"%(b_/1e6),flush=True)
HRF = {}
def harf_maske(g,n):
    """harf yüzlerinin ışık haritasındaki yeri: {kimlik: (satır, sütun, x, y)}; satır alttan (npz [::-1] sonrası üstten: n-1-satır)"""
    if (g,n) in HRF: return HRF[g,n]
    H = HRF[g,n] = {}
    with bpy.data.libraries.load(O+g+".blend") as (a,b): b.meshes = [m for m in a.meshes if m == g]
    me = b.meshes[0]
    if "harf" not in me.attributes: bpy.data.meshes.remove(me); return H
    k = np.empty(len(me.vertices),np.float32); me.attributes["harf"].data.foreach_get("value",k); me.calc_loop_triangles(); nt = len(me.loop_triangles); lp = np.empty(nt*3,np.int32); me.loop_triangles.foreach_get("loops",lp); vx = np.empty(nt*3,np.int32); me.loop_triangles.foreach_get("vertices",vx); nr = np.empty(nt*3,np.float32); me.loop_triangles.foreach_get("normal",nr); uv = np.empty(len(me.loops)*2,np.float32); me.uv_layers.active.uv.foreach_get("vector",uv); co = np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get("co",co)
    U = uv.reshape(-1,2)[lp].reshape(-1,3,2)*n-0.5; V = vx.reshape(-1,3); P = co.reshape(-1,3); on = (k[V[:,0]] > 0)&(nr.reshape(-1,3)[:,1] < -0.8); D = {}
    for t in np.nonzero(on)[0]:
        a,b,c = U[t]; x0,y0 = np.floor(U[t].min(0)-0.7).astype(int); x1,y1 = np.ceil(U[t].max(0)+0.7).astype(int); X, Y_ = np.meshgrid(np.arange(max(x0,0),min(x1,n-1)+1),np.arange(max(y0,0),min(y1,n-1)+1)); d = (b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(d) < 1e-9: continue
        w1 = ((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y_-a[1]))/d; w2 = ((b[0]-a[0])*(Y_-a[1])-(X-a[0])*(b[1]-a[1]))/d; pay = 0.7/max(1.0,abs(d)**0.5); ic_ = (w1 > -pay)&(w2 > -pay)&(w1+w2 < 1+pay); w1, w2 = np.clip(w1,0,1), np.clip(w2,0,1); q = P[V[t]]
        for r_,s_,u1,u2 in zip(Y_[ic_],X[ic_],w1[ic_],w2[ic_]): D.setdefault(int(k[V[t,0]]),{})[(int(r_),int(s_))] = tuple((q[0]+(q[1]-q[0])*u1+(q[2]-q[0])*u2)[[0,2]])
    for i,d in D.items(): rs = np.array(list(d)); xy = np.array(list(d.values()),np.float32); H[i] = (n-1-rs[:,0],rs[:,1],xy)
    bpy.data.meshes.remove(me); return H
def harf_duzle(g,A,B):
    """her tabela yazısının ışığı, yüz boyunca 16 cm'lik yumuşak ortalamayla (parlak dokuya ağırlık vererek) yenilenir: harf tek parça okunur"""
    for i,(r_,s_,xy) in harf_maske(g,A.shape[0]).items():
        a, b = A[r_,s_].copy(), B[r_,s_].copy(); l = a.mean(-1); gz = l > np.percentile(l,35); K = xy[gz]; ya, yb = np.empty_like(a), np.empty_like(b)
        for j in range(0,len(xy),2000): w = np.exp(-((xy[j:j+2000,None]-K[None])**2).sum(-1)/(2*0.16**2))+1e-9; w /= w.sum(1,keepdims=True); ya[j:j+2000] = w@a[gz]; yb[j:j+2000] = w@b[gz]
        A[r_,s_] = ya; B[r_,s_] = yb
M_ = {}
for y in YR.Y:
    ad = y["isik"]; p = O+f"is_{ad}.npz"
    if not ad or not os.path.exists(p): continue
    d = np.load(p); A = d["A"].astype(np.float32)[::-1]; B = d["B"].astype(np.float32)[::-1]; M = M_[ad] = float(np.clip(np.percentile(A.max(-1),99.7),1.0,8.)); 
    if AD and ad not in AD and y["ad"] not in AD and "isik" not in AD: continue
    bos = A.sum(-1) < 1e-6; A = genislet(A,bos); B = genislet(B,bos); harf_duzle(y["ad"],A,B); top += dok(Image.fromarray(kod(A,M)),f"is_{ad}_a.webp",2,"true",2,88)+dok(Image.fromarray((np.clip(B,0,1)*255+0.5).astype(np.uint8)).resize((A.shape[1]//(2 if A.shape[0] >= 1024 else 1),)*2,Image.BOX),f"is_{ad}_b.webp",2,"false",2,84)
if not AD or "zemin_doku" in AD:
    for a in ("asfalt","karo"): top += dok(Image.open(O+f"z_{a}_renk.png"),f"z_{a}_renk.jpg",2,"true",2,88)+dok(Image.open(O+f"z_{a}_nh.png"),f"z_{a}_nh.jpg",2,"true",2,88)
    top += dok(Image.open(O+"z_harita.png"),"z_harita.jpg",2,"true",2,96); top += dok(Image.open(O+"z_catlak.png"),"z_catlak.png",2,"true",2,0)
if os.path.exists(O+"is_zemin.npz"):
    A = np.load(O+"is_zemin.npz")["A"].astype(np.float32); import tasma; A = tasma.ekle(A); M_["zemin"] = float(np.clip(np.percentile(A,99.9),1.,8.))
    if not AD or "isik" in AD or "zemin_isik" in AD: top += dok(Image.fromarray(kod(A,M_["zemin"])),"is_zemin.webp",2,"true",2,92)      # v = z artar
YN = 10.
if not AD or "yansi" in AD:
    for t in ("cephe","esya"):
        p = [O+f"yn_{k}_{t}.npz" for k in ("karsi","yakin")]
        if all(map(os.path.exists,p)):
            PR = []
            for q,krs in zip(p,(True,False)):      # arabaların altı: tekerleklerin arasından arka görünmesin (yansımada kopuk lekeler)
                R_ = np.load(q)["A"].astype(np.float32); hh, ww = R_.shape[:2]; ys = 18*(1-(np.arange(hh)+.5)/hh); xs = -32+64*(np.arange(ww)+.5)/ww
                if t == "esya":
                    for y in YR.Y:
                        if y["ad"].startswith("araba") and (y["p"][2] > 10) == krs: m = (np.abs(xs-y["p"][0]) < 1.95)[None]&(ys < 0.36)[:,None]; k_ = m[...,None]*(1-R_[...,3:4]); R_[...,:3] += k_*0.003; R_[...,3:4] += k_
                PR.append(R_)
            I = np.concatenate(PR,0); al = np.clip(I[...,3:4],0,1); c = np.where(al > 1e-3,I[...,:3]/np.maximum(al,1e-3),0); top += dok(Image.fromarray(np.dstack([kod(c,YN),(al*255+0.5).astype(np.uint8)]),"RGBA"),f"yn_{t}.webp",2,"true",2,88)
if not AD or "yansi" in AD or "dukkan" in AD:      # dükkân kuşağının yakın görüntüsü (yansi3.py)
    p = [O+f"yn_{k}_dukkan.npz" for k in ("karsi","yakin")]
    if all(map(os.path.exists,p)):
        I = np.concatenate([np.load(q)["A"].astype(np.float32) for q in p],0); al = np.clip(I[...,3:4],0,1); c = np.where(al > 1e-3,I[...,:3]/np.maximum(al,1e-3),0); top += dok(Image.fromarray(np.dstack([kod(c,YN),(al*255+0.5).astype(np.uint8)]),"RGBA"),"yn_dukkan.webp",2,"true",2,86)
YK = [os.environ.get("YN","/root/is/w/yn3")+"/"+q+".png" for q in ("garaj","ucp","ucn")]
if (not AD or "yansi" in AD) and all(map(os.path.exists,YK)):      # canlı sahneden çekilen tamirhane önü ve sokağın iki ucu (yn_yaz.py)
    import subprocess; subprocess.run([sys.executable,os.path.dirname(os.path.abspath(__file__))+"/yn_yaz.py",*YK,HED]+([IC_] if os.path.exists(IC_ := os.path.dirname(YK[0])+"/ic.png") else []),check=True)
    for q in [w_ for w_ in ("yn_garaj.webp","yn_uc.webp","yn_ic.webp","yn_yolcu.webp","yn_oto.webp") if os.path.exists(HED+w_)]: imp(HED+q,DOKU%(2,"true",2,"true")); top += os.path.getsize(HED+q)
ESKI = HED+"sokak2.json"      # ışığı bu koşuda olmayan yer, paketteki eski katsayısını korur
if os.path.exists(ESKI):
    e = json.load(open(ESKI)); M_.setdefault("zemin",e["mz"]); es = {q["isik"]:q for q in e["yer"] if q["isik"]}      # yer eklenip kalkabilir: ada göre eşlenir
    for y in YR.Y:
        if y["isik"] and y["isik"] not in M_: q = es[y["isik"]]; assert q["ad"] == y["ad"]; M_[y["isik"]] = q["m"]; print("ESKI ISIK",y["isik"])
assert all(M_.get(y["isik"]) for y in YR.Y if y["isik"]), "ışığı olmayan yer"
Y = [{**{k:v for k,v in y.items() if k != "yanik"},**({"u":1} if uzak(y) else {}),"m":round(M_.get(y["isik"],0.),4),"yan":[SIRA.get(y["ad"],{})[q] for q in y["yanik"] if q in SIRA.get(y["ad"],{})]} for y in YR.Y]
HL = []      # dükkân lambalarının halesi (x, y, z, boy, güç): yalnız yanan ve yakın olanlar
for y in YR.Y:
    if not (y["ad"].startswith("bina") or y["ad"] == "cephe") or abs(y["p"][0]) > 30: continue
    for kim,p,_,g_,_ in json.load(open("/root/is/blender/sokak/out/"+y["ad"]+".json")):
        if int(kim) in (957,960,961,962,966) and int(kim) in y["yanik"]: a = math.radians(y["yaw"]); HL.append([round(y["p"][0]+p[0]*math.cos(a)+p[2]*math.sin(a),2),round(y["p"][1]+p[1],2),round(y["p"][2]-p[0]*math.sin(a)+p[2]*math.cos(a),2),0.95 if int(kim) in (957,966) else 0.62])
HL.append([11.95,3.35,17.06,1.7,1])      # eczane haçı: yeşil
json.dump({"yer":Y,"lamba":YR.LAMBA,"hale":HL,"mz":round(M_.get("zemin",1.),4),"yn":YN},open(HED+"sokak2.json","w"),separators=(",",":")); print("PAKET_BITTI %.1f MB"%(top/1e6),"klasör %.1f MB"%(sum(os.path.getsize(f) for f in glob.glob(HED+"*"))/1e6),flush=True)
