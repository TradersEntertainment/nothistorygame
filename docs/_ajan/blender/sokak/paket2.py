# paket2.py <hedef klasör> [ad,ad] : pişmiş parçaları oyunun içe aktaracağı biçime çevirir
#   <ad>.glb (geometri + COLOR: ışıma rengi (e/16)^(1/3), alfa lamba sırası/255), <ad>_cam.glb, _renk/_orm/_kabart.jpg
#   is_<yer>_a.webp / _b.webp (8 bit, (L/M)^(1/3)), z_*.webp zemin, yn_*.webp yansıma, sokak2.json
import sys, os, json, glob, struct; sys.path[0:0] = ['/root/is/blender/sokak','/root/is/blender/garaj','/root/is/blender']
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
gr = sorted({y["ad"] for y in YR.Y}); top = 0
for g in gr:
    if not os.path.exists(O+g+".json"): print("EKSIK",g); continue
    with bpy.data.libraries.load(O+g+".blend") as (a,b): b.meshes = [m for m in a.meshes if m == g]
    me = b.meshes[0]; n = len(me.vertices); C = np.zeros((n,4),np.float32)
    if "isr" in me.attributes and "isi" in me.attributes:
        v = np.empty(n*3,np.float32); me.attributes["isr"].data.foreach_get("vector",v); k = np.empty(n,np.float32); me.attributes["isi"].data.foreach_get("value",k); k = np.round(k).astype(int); var = v.reshape(-1,3).max(1) > 1e-5; kim = sorted({int(q) for q in k[var]}); assert len(kim) < 126, g; SIRA[g] = {q:i+1 for i,q in enumerate(kim)}; C[:,:3] = np.clip(v.reshape(-1,3)/16,0,1)**(1/3); C[:,3] = np.array([SIRA[g].get(int(q),0) if t else 0 for q,t in zip(k,var)],np.float32)/255
    else: SIRA[g] = {}
    if AD and g not in AD: bpy.data.meshes.remove(me); continue
    if "tur" in me.attributes: t = np.empty(n,np.float32); me.attributes["tur"].data.foreach_get("value",t); C[:,0] = t
    ca = me.color_attributes.new("Col",'FLOAT_COLOR','POINT'); ca.data.foreach_set("color",C.ravel()); me.color_attributes.active_color = ca
    for x in ("isr","isi","gec","tur"):
        if x in me.attributes: me.attributes.remove(me.attributes[x])
    if g == "zemin" and not me.uv_layers: me.uv_layers.new(name="UVMap")
    me.materials.clear(); me.materials.append(bpy.data.materials.new(g)); o = bpy.data.objects.new(g,me); bpy.context.scene.collection.objects.link(o); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=HED+g+".glb",use_selection=True,export_format='GLB',export_image_format='NONE',export_yup=True,export_tangents=False,export_apply=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_active_vertex_color_when_no_material=True); imp(HED+g+".glb",SAHNE%("false" if g.startswith("agac") or g == "zemin" else "true","true" if g == "zemin" else "false")); bpy.data.objects.remove(o); b_ = os.path.getsize(HED+g+".glb")
    if os.path.exists(O+g+"_cam.glb"): open(HED+g+"_cam.glb","wb").write(open(O+g+"_cam.glb","rb").read()); imp(HED+g+"_cam.glb",SAHNE%("false","false"))
    for tur,hd,q,nm in (("renk","renk",86,2),("orm","orm",84,2),("normal","kabart",86,1)):
        p = O+f"{g}_{tur}.png"
        if os.path.exists(p):
            im = Image.open(p).convert("RGB")
            if tur == "orm" and im.size[0] > 1024: im = im.resize((im.size[0]//2,)*2,Image.BOX)
            b_ += dok(im,f"{g}_{hd}."+("jpg" if tur == "normal" or g.startswith("araba") else "webp"),2,"false",nm,q)
    top += b_; print("PAKET",g,"%.2f MB"%(b_/1e6),flush=True)
M_ = {}
for y in YR.Y:
    ad = y["isik"]; p = O+f"is_{ad}.npz"
    if not ad or not os.path.exists(p): continue
    d = np.load(p); A = d["A"].astype(np.float32)[::-1]; B = d["B"].astype(np.float32)[::-1]; M = M_[ad] = float(np.clip(np.percentile(A.max(-1),99.7),1.0,8.)); 
    if AD and ad not in AD and y["ad"] not in AD and "isik" not in AD: continue
    bos = A.sum(-1) < 1e-6; A = genislet(A,bos); B = genislet(B,bos); top += dok(Image.fromarray(kod(A,M)),f"is_{ad}_a.webp",2,"true",2,88)+dok(Image.fromarray((np.clip(B,0,1)*255+0.5).astype(np.uint8)).resize((A.shape[1]//(2 if A.shape[0] >= 1024 else 1),)*2,Image.BOX),f"is_{ad}_b.webp",2,"false",2,84)
if not AD or "zemin_doku" in AD:
    for a in ("asfalt","karo"): top += dok(Image.open(O+f"z_{a}_renk.png"),f"z_{a}_renk.jpg",2,"false",2,88)+dok(Image.open(O+f"z_{a}_nh.png"),f"z_{a}_nh.jpg",2,"true",2,88)
    top += dok(Image.open(O+"z_harita.png"),"z_harita.jpg",2,"true",2,94)
if os.path.exists(O+"is_zemin.npz"):
    A = np.load(O+"is_zemin.npz")["A"].astype(np.float32); M_["zemin"] = float(np.clip(np.percentile(A,99.9),1.,8.))
    if not AD or "isik" in AD or "zemin_isik" in AD: top += dok(Image.fromarray(kod(A,M_["zemin"])),"is_zemin.webp",2,"true",2,92)      # v = z artar
YN = 10.
if not AD or "yansi" in AD:
    for t in ("cephe","esya"):
        p = [O+f"yn_{k}_{t}.npz" for k in ("karsi","yakin")]
        if all(map(os.path.exists,p)):
            I = np.concatenate([np.load(q)["A"].astype(np.float32) for q in p],0); al = np.clip(I[...,3:4],0,1); c = np.where(al > 1e-3,I[...,:3]/np.maximum(al,1e-3),0); top += dok(Image.fromarray(np.dstack([kod(c,YN),(al*255+0.5).astype(np.uint8)]),"RGBA"),f"yn_{t}.webp",2,"true",2,88)
Y = [{**{k:v for k,v in y.items() if k != "yanik"},"m":round(M_.get(y["isik"],0.),4),"yan":[SIRA.get(y["ad"],{})[q] for q in y["yanik"] if q in SIRA.get(y["ad"],{})]} for y in YR.Y]
json.dump({"yer":Y,"lamba":YR.LAMBA,"mz":round(M_.get("zemin",1.),4),"yn":YN},open(HED+"sokak2.json","w"),separators=(",",":")); print("PAKET_BITTI %.1f MB"%(top/1e6),"klasör %.1f MB"%(sum(os.path.getsize(f) for f in glob.glob(HED+"*"))/1e6),flush=True)
