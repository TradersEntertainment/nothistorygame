# pano.py <yer> <x,y,z> <sahne grupları,> [spp] : odanın yansıma panoraması (merkez = Godot -Z, sağ = +X) -> out/yansima.exr
import sys, math
YER = sys.argv[1]; KOK = "/root/is/blender/" + YER; sys.path.insert(0, KOK); sys.path[1:1] = ["/root/is/blender/sokak", "/root/is/blender/garaj"]
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import isik
from mathutils import Vector
sc = bpy.context.scene; P = [float(v) for v in sys.argv[2].split(",")]
for a in sys.argv[3].split(","): bpy.ops.import_scene.gltf(filepath=f"{KOK}/out/{a}.glb")
isik.isiklar(sc)
if hasattr(isik, "kabuk"): isik.kabuk(sc)
c = bpy.data.cameras.new("k"); c.type = 'PANO'; c.panorama_type = 'EQUIRECTANGULAR'; o = bpy.data.objects.new("k", c); sc.collection.objects.link(o); sc.camera = o
o.location = (P[0], -P[2], P[1]); o.rotation_euler = (math.radians(90), 0, 0)
r = sc.render; r.engine = 'CYCLES'; sc.cycles.samples = int(sys.argv[4]) if len(sys.argv) > 4 else 64; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 5
sc.cycles.sample_clamp_direct = float(__import__("os").environ.get("TEPE","0")); sc.cycles.sample_clamp_indirect = 4.0
r.resolution_x, r.resolution_y, r.resolution_percentage = 1024, 512, 100; st = r.image_settings
if hasattr(st, "media_type"): st.media_type = 'IMAGE'
st.file_format = 'OPEN_EXR'; st.color_depth = '16'; st.color_mode = 'RGB'; st.exr_codec = 'ZIP'; r.filepath = KOK + "/out/yansima.exr"
bpy.ops.render.render(write_still=True); S_ = float(__import__("os").environ.get("SIK", "0"))
if S_:      # SIK=1.4: parlak yerler renk tonunu koruyarak sıkışır (kanal kanal kırpma ılık izi griye çeviriyordu)
    import OpenEXR as X, numpy as np
    c_ = X.File(r.filepath).channels(); a_ = (c_["RGB"].pixels if "RGB" in c_ else np.stack([c_[k].pixels for k in "RGB"], -1)).astype(np.float32); m_ = a_.max(-1, keepdims=True); d_ = S_*0.5
    y_ = np.where(m_ > d_, d_+(S_-d_)*(1-np.exp(-(m_-d_)/(S_-d_))), m_); X.File({"compression": X.ZIP_COMPRESSION, "type": X.scanlineimage}, {"RGB": np.ascontiguousarray(a_*y_/np.maximum(m_, 1e-6), np.float16)}).write(r.filepath)
print("PANO", YER, flush=True)
