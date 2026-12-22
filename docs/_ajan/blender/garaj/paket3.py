# paket3.py <hedef klasör> [ad,ad] : out/ → oyunun içe aktaracağı dosyalar (+ .import). paket.py'nin garaj sürümü: is3 katmanı, İngilizce baskı,
#   yarım EXR'de gereksiz mantis bitleri kırpılır (göz görmez, ZIP yarıya iner), kapi → kanat (yedi dilim)
import sys, os, glob, re; sys.path[0:0] = ['/root/is/blender']
import numpy as np, bpy
from PIL import Image
src = open('/home/user/nothistorygame/docs/_ajan/blender/paket.py').read().rsplit("\nmain()",1)[0]; P = {}; exec(compile(src,"paket","exec"),P); DOKU, SAHNE, imp, glb = P["DOKU"], P["SAHNE"], P["imp"], P["glb"]
Image.MAX_IMAGE_PIXELS = None; K = "/root/is/blender/garaj/out/"; H = sys.argv[1].rstrip("/")+"/"; AD = sys.argv[2].split(",") if len(sys.argv) > 2 else None; os.makedirs(H,exist_ok=True)
def exr(k, h, bit=6):
    im = bpy.data.images.load(k,check_existing=False); w,e = im.size; a = np.empty(w*e*4,np.float32); im.pixels.foreach_get(a); a = np.clip(np.nan_to_num(a.reshape(-1,4)),0.,6e4); hf = a[:,:3].astype(np.float16).view(np.uint16); s = 10-bit
    hf = (np.minimum(hf.astype(np.uint32)+(1 << (s-1)),0x7bff) & np.uint32(0xffff ^ ((1 << s)-1))).astype(np.uint16); a[:,:3] = hf.view(np.float16); a[:,3] = 1.
    sc = bpy.context.scene; st = sc.render.image_settings
    if hasattr(st,"media_type"): st.media_type = "IMAGE"
    st.file_format = "OPEN_EXR"; st.color_depth = "16"; st.color_mode = "RGB"; st.exr_codec = "ZIP"; sc.view_settings.view_transform = "Raw"
    o = bpy.data.images.new("t",w,e,float_buffer=True); o.pixels.foreach_set(a.ravel()); o.save_render(h,scene=sc); d = bpy.data.images.load(h,check_existing=False); c = np.empty(w*e*4,np.float32); d.pixels.foreach_get(c); f = float(np.abs(c.reshape(-1,4)[:,:3]-a[:,:3]).max()); assert f < 0.02*max(1,a[:,:3].max()), (k,f); [bpy.data.images.remove(i) for i in (im,o,d)]
top = 0
for g in sorted(glob.glob(K+"*.glb")):
    ad = os.path.basename(g)[:-4]
    if AD and ad not in AD: continue
    if ad == "kepenk": pass        # geometri kanat.glb'de
    else: glb(g,H+ad+".glb"); imp(H+ad+".glb",SAHNE % "false")
    for tur,hed,q,nm in (("renk","renk",90,2),("renk_en","en_renk",90,2),("orm","orm",86,2),("normal","kabart",90,1)):
        p = K+ad+"_"+tur+".png"
        if os.path.exists(p):
            im = Image.open(p).convert("RGB"); im = im.resize((2048,2048),Image.BOX) if tur == "orm" and im.size[0] > 2048 else im; y = H+ad+"_"+hed+".jpg"; im.save(y,quality=q,subsampling=0 if tur != "orm" else 2,optimize=True); imp(y,DOKU % (2,"false",nm))
    for t in ("is0","is1","is2","is3","yayin"):
        e = K+ad+"_"+t+".exr"
        if os.path.exists(e): exr(e,H+ad+"_"+t+".exr"); imp(H+ad+"_"+t+".exr",DOKU % (2,"false",2))
    b = sum(os.path.getsize(f) for f in glob.glob(H+ad+"[._]*"))/1e6; top += b; print("PAKET",ad,round(b,1),"MB",flush=True)
if os.path.exists(K+"yansima.exr") and (not AD or "yansima" in AD): exr(K+"yansima.exr",H+"yansima.exr",7); imp(H+"yansima.exr",DOKU % (2,"false",2))
print("TOPLAM",round(sum(os.path.getsize(f) for f in glob.glob(H+"*"))/1e6,1),"MB")
