import sys; import numpy as np
src=open("/root/is/blender/temizle.py").read(); src=src[src.index("def doldur"):]; exec(src)
from PIL import Image; from scipy.ndimage import binary_erosion
Image.MAX_IMAGE_PIXELS=None
g=sys.argv[1]; O="/root/is/blender/yatak/out/"
r=np.asarray(Image.open(O+g+"_renk.png").convert("RGB")).astype(np.float32); m0=r.max(2)>=8; m=binary_erosion(m0,iterations=1)|(~binary_erosion(~m0,iterations=3)&False)
Image.fromarray(np.clip(doldur(r,m)+.5,0,255).astype(np.uint8)).save(O+g+"_renk.png")
n=np.asarray(Image.open(O+g+"_normal.png").convert("RGB")).copy(); k=n[:,:,2]<140; n[k]=(128,128,255); Image.fromarray(n).save(O+g+"_normal.png")
print("DUZELDI",g,"renk bos",round(float((~m).mean()),4),"ters normal",int(k.sum()))
