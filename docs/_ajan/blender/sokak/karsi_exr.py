# karsi_exr.py <hedef.exr> : garajın eşikte kullandığı karşı yaka görüntüsü (garaj_model.gd → sokak/yansi_karsi.exr; x -24..24, y 0..18), yeni sokağın yansıma katmanlarından
import sys, numpy as np; import bpy; from PIL import Image
O = "/root/is/blender/sokak/out/"; W, H = 1536, 576; GOK = (0.030,0.036,0.062)
def oku(q): im = bpy.data.images.load(q); im.colorspace_settings.name = 'Non-Color'; w, h = im.size; a = np.empty(w*h*4,np.float32); im.pixels.foreach_get(a); return a.reshape(h,w,4)[::-1,:,:3]
c, e = [np.load(O+f"yn_karsi_{t}.npz")["A"].astype(np.float32) for t in ("cephe","esya")]; a = e[...,:3]+c[...,:3]*(1-e[...,3:4]); al = e[...,3:4]+c[...,3:4]*(1-e[...,3:4]); a += np.array(GOK,np.float32)*(1-al); h, w = a.shape[:2]; a = a[:,int(w*8/64):int(w*56/64)]
a = np.stack([np.asarray(Image.fromarray(a[...,k]).resize((W,H),Image.BOX)) for k in range(3)],-1); a = np.clip(a*2.4,0,20)      # sokak gölgelendiricisinin ışık gücü (isik_guc) pişmiş gelir
if len(sys.argv) > 2: b = oku(sys.argv[2]); print("eski ort",b.mean((0,1)).round(3),"ortanca",np.median(b,(0,1)).round(3),"p95",np.percentile(b,95).round(3),"| yeni ort",a.mean((0,1)).round(3),"ortanca",np.median(a,(0,1)).round(3),"p95",np.percentile(a,95).round(3))
if sys.argv[1] != "-":
    im = bpy.data.images.new("k",W,H,float_buffer=True); im.colorspace_settings.name = 'Non-Color'; im.pixels.foreach_set(np.dstack([a[::-1],np.ones((H,W),np.float32)]).ravel()); s = bpy.context.scene.render.image_settings
    if hasattr(s,"media_type"): s.media_type = 'IMAGE'
    s.file_format = 'OPEN_EXR'; s.color_depth = '16'; s.color_mode = 'RGB'; s.exr_codec = 'ZIP'; im.save_render(sys.argv[1]); import os; print("YAZ",sys.argv[1],os.path.getsize(sys.argv[1])//1024,"KB")
