# ön bakış: zemin_renk.jpg üstünde halının mavisi petrole, kırmızısı şarap kahvesine
import sys, numpy as np; from PIL import Image, ImageFilter
K='/root/is/kucuk_A/assets/models/g/mekan_b1/buro/zemin_renk.jpg'; S='/home/user/nothistorygame/assets/models/g/mekan_b1/buro/zemin_renk.jpg'
im=Image.open(S).convert('RGB'); N=im.size[0]; x0,x1=[int((v+3.07)/6.14*N) for v in (-1.7,1.7)]; y0,y1=[int((v+.12)/6.14*N) for v in (1.6,4.0)]
h=np.asarray(Image.open('/root/is/blender/buro/hali_ham.png').convert('RGB').filter(ImageFilter.GaussianBlur(1.4)).resize((x1-x0,y1-y0),Image.LANCZOS)).astype(np.float32)/255
a=np.asarray(im).astype(np.float32).copy()/255; c=a[y0:y1,x0:x1]
c2=np.asarray(Image.open('/root/is/dn/_p.png')) if 0 else c
mv=np.clip((h[...,2]-h[...,0])/0.18,0,1)[...,None]; kr=np.clip((h[...,0]-1.9*np.maximum(h[...,1],h[...,2]))/0.10,0,1)[...,None]
L=c.mean(-1,keepdims=True)
def ton(rgb,g): t=np.array([int(rgb[i:i+2],16) for i in (0,2,4)])/255.; return t*(0.55+0.45*L/ (L*g).sum()*g.sum())
s_=c.mean(-1,keepdims=True); c=s_+(c-s_)*0.8; k_=np.clip((s_-0.33)/0.2,0,1); c=c*(1-0.30*k_)
c=c*(1-mv)+ton(sys.argv[1],mv)*mv; c=c*(1-kr)+ton(sys.argv[2],kr)*kr
a[y0:y1,x0:x1]=c; Image.fromarray((np.clip(a,0,1)*255+.5).astype(np.uint8)).save(K,quality=91); print('hali',c.shape)
