# gi_temiz.py: pişmiş dolaylı ışığı (az örnekli, benekli) kenar koruyarak temizler: boş texel'ler komşudan dolar, ortanca + Gauss
import bpy, numpy as np, glob, os
from scipy.ndimage import median_filter, gaussian_filter
OUT='/root/is/blender/garaj/out/'
for y in glob.glob(OUT+'*_gi.exr'):
    if os.path.exists(y+'.ham'): kay=y+'.ham'
    else: os.rename(y,y+'.ham'); kay=y+'.ham'
    im=bpy.data.images.load(kay); w,h=im.size; a=np.empty(w*h*4,np.float32); im.pixels.foreach_get(a); a=a.reshape(h,w,4)[:,:,:3]
    dolu=(a.sum(2)>1e-6).astype(np.float32); L=a.mean(2); m=np.stack([median_filter(a[:,:,c],7) for c in range(3)],2); ml=median_filter(L,7); cok=(L>ml*1.6+0.01); a=np.where(cok[:,:,None],m,a); a=np.stack([median_filter(a[:,:,c],3) for c in range(3)],2)
    s=2.2; g=gaussian_filter(dolu,s); b=np.stack([gaussian_filter(a[:,:,c]*dolu,s) for c in range(3)],2)/np.maximum(g,1e-3)[:,:,None]; b[g<1e-3]=0
    o=bpy.data.images.new('t',w,h,float_buffer=True); o.pixels.foreach_set(np.dstack([b,np.ones((h,w),np.float32)]).astype(np.float32).ravel()); o.filepath_raw=y; o.file_format='OPEN_EXR'; o.save(); print(os.path.basename(y),round(float(L.max()),2),'->',round(float(b.max()),2))
