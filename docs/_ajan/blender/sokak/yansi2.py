# yansi2.py [en] [spp] : iki yakanın düz (ortografik) gece görüntüleri, ikişer katman → out/yn_{karsi,yakin}_{cephe,esya}.npz. 64 m × 18 m; x -32..32 soldan sağa.
import sys, os, time; sys.path.insert(0,'/root/is/blender/sokak')
import bpy, numpy as np, math
import sahne2 as SH
from kit import C4, Vector
EN = int(sys.argv[1]) if len(sys.argv) > 1 else 3072; SPP = int(sys.argv[2]) if len(sys.argv) > 2 else 24; KAT = sys.argv[3].split(",") if len(sys.argv) > 3 else ["karsi_cephe","yakin_cephe","karsi_esya","yakin_esya"]; BY = EN*18//64
ESYA = ("araba","araba2","araba3","araba4","araba5","skuter","agac","agac_b","lamba","cop","moped","bisiklet","kedi_a","kedi_b","kedi_c","rogar","izgara","esik")
for kt in KAT:
    t = time.time(); yk, tr = kt.split("_"); bpy.ops.wm.read_factory_settings(use_empty=True); SH.AG.clear(); SH.ML.clear(); sc = bpy.context.scene; ob = SH.kur(sc,(0,10),46.,tam=True,atla=("tepe",),R_ic=60.)
    for o in ob.values():
        e = any(o.name.split(".")[0] == q for q in ESYA); z_ = -o.location.y; yan = (z_ > 10.) == (yk == "karsi")
        if tr == "esya" and (not (e and yan) or o.name.startswith("araba")): o.visible_camera = False      # arabaların yansıması yn_oto'dan
        if tr == "cephe" and (e or not yan): o.visible_camera = False
    sc.render.engine = 'CYCLES'; sc.cycles.samples = SPP; sc.cycles.use_adaptive_sampling = False; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 2; sc.cycles.sample_clamp_indirect = 3.; sc.cycles.transparent_max_bounces = 4; sc.render.film_transparent = True; sc.render.resolution_x = EN; sc.render.resolution_y = BY; st = sc.render.image_settings
    if hasattr(st,"media_type"): st.media_type = 'IMAGE'
    st.file_format = 'OPEN_EXR'; st.color_depth = '16'; st.color_mode = 'RGBA'
    y = 1 if yk == "karsi" else -1; z0 = 9.8 if yk == "karsi" else 10.4; c = bpy.data.cameras.new("k"); c.type = 'ORTHO'; c.ortho_scale = 64; c.clip_start = 0.01; c.clip_end = 40; k = bpy.data.objects.new("k",c); sc.collection.objects.link(k); a = C4@Vector((0,9,z0)); k.location = a; k.rotation_euler = ((C4@Vector((0,9,z0+y)))-a).to_track_quat('-Z','Y').to_euler(); sc.camera = k; f = SH.O+f"_yn{kt}.exr"; sc.render.filepath = f; bpy.ops.render.render(write_still=True); im = bpy.data.images.load(f); p = np.empty(len(im.pixels),np.float32); im.pixels.foreach_get(p); p = p.reshape(BY,EN,-1)[::-1]; p = p[:,::-1] if y == 1 else p; np.savez_compressed(SH.O+f"yn_{kt}.npz",A=p.astype(np.float16)); os.remove(f); print("YANSI",kt,p.shape,round(time.time()-t),"p99",np.percentile(p[...,:3],99).round(2),"enb",p[...,:3].max().round(1),flush=True)
print("YANSI_BITTI",flush=True)
