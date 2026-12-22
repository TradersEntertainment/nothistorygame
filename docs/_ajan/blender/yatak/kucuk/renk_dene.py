# renk_dene.py <g> <sodyum gücü> <mavi güç> <gruplar,> : küçük projedeki pişmiş ışıkta sodyum payını ayırıp rengini değiştirir (yeniden pişirmeden önce deneme)
import sys, bpy, numpy as np
g,ks,kb=map(float,sys.argv[1:4]); H="/root/is/kucuk/assets/models/g/mekan_b1/yatak/"; sc=bpy.context.scene; st=sc.render.image_settings
if hasattr(st,"media_type"): st.media_type="IMAGE"
st.file_format="OPEN_EXR"; st.color_depth="16"; st.color_mode="RGB"; st.exr_codec="ZIP"; sc.view_settings.view_transform="Raw"
import shutil, os
for ad in sys.argv[4].split(","):
    for i in ([0,1,2] if ad!="yansima" else [None]):
        f=H+ad+("_is%d"%i if i is not None else "")+".exr"; y="/tmp/claude-0/s/798419598014/scratchpad/asil_"+os.path.basename(f)
        if not os.path.exists(y): shutil.copy(f,y)
        im=bpy.data.images.load(y); w,e=im.size; a=np.empty(w*e*4,np.float32); im.pixels.foreach_get(a); a=a.reshape(-1,4)
        rs=np.clip((a[:,0]-.24*a[:,2])/(1-.0043),0,None); mv=np.clip(a[:,:3]-rs[:,None]*np.array([1,.27,.018]),0,None)
        a[:,:3]=mv*kb+rs[:,None]*np.array([1,g,.018])*ks; o=bpy.data.images.new("t",w,e,float_buffer=True); o.pixels.foreach_set(a.ravel()); o.save_render(f,scene=sc); print("RENK",f.split("/")[-1])
