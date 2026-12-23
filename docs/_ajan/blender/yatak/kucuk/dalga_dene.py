import sys; sys.path.insert(0,'/root/is/blender'); import bpy, numpy as np
from dalga import dalga; from PIL import Image
def yuk(f): im=bpy.data.images.load(f); im.colorspace_settings.name='Non-Color'; n=im.size[0]; a=np.empty(n*n*4,np.float32); im.pixels.foreach_get(a); return a.reshape(n,n,4)
A=[yuk(f"/root/is/dalga/oda_is{i}.exr") for i in range(3)]; P=np.load("/root/is/blender/yatak/out/oda_konum.npy").astype(np.float32); sl=(slice(723,1376),slice(97,521)); o=sum(a[...,:3] for a in A)[sl].copy()
print(dalga(A,P,sum(a[...,:3] for a in A).sum(2)>0)); y=sum(a[...,:3] for a in A)[sl]
f=lambda T: (np.clip(T/np.percentile(o,60)*.6,0,1)**(1/2.2)*255).astype(np.uint8)[::-1]
Image.fromarray(np.concatenate([f(o),f(y)],1)).save('/root/is/on/cc.png')
