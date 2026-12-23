# su_bak.py : su haritası tepeden (x -14..14); koyu mavi derin, gri ıslak kuşak
from PIL import Image, ImageDraw; import numpy as np
a=np.asarray(Image.open("/root/is/blender/sokak/out/z_harita.png").convert("RGB")).astype(float)/255; d=(a[...,1]-.5)*4; W=4096; x0=int((-14+40)/80*W); x1=int((14+40)/80*W); d=d[:,x0:x1]
r=np.zeros(d.shape+(3,)); isl=np.clip((d+1.3)/1.3,0,1); r[...]=(0.35-.2*isl)[...,None]; w=np.clip((d+.03)/.25,0,1)[...,None]; r=r*(1-w)+w*np.array([.35,.65,1.])*(.6+.4*np.clip(d/1.5,0,1))[...,None]
im=Image.fromarray((r*255).astype(np.uint8)).resize((1568,805)); q=ImageDraw.Draw(im)
for x in range(-14,15,2): q.text(((x+14)*56+2,2),str(x),fill=(255,200,0))
for z in range(4,18): y=(z-3.2)/14.375*805; q.line([(0,y),(12,y)],fill=(255,120,0)); q.text((14,y-5),str(z),fill=(0,255,120))
im.save("/root/is/w/kes.png")
