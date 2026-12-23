import sys,numpy as np
from PIL import Image
# yalayan ışıkta doku önizlemesi
o=[]
for d in sys.argv[2:]:
    a=np.asarray(Image.open(d+'_renk.png').convert('RGB')).astype(float)/255; q=np.asarray(Image.open(d+'_nrk.png')).astype(float)/255
    n=q[...,:2]*2-1; z=np.sqrt(np.clip(1-(n**2).sum(-1),0,1)); y,x=np.mgrid[0:1024,0:1024]/1024*1.7
    L=np.stack([0.1-x,(y-0.7),np.full_like(x,0.30)],-1); r=np.linalg.norm(L,axis=-1); L/=r[...,None]; dif=np.clip(n[...,0]*L[...,0]+n[...,1]*L[...,1]+z*L[...,2],0,1)
    c=(a**2.2)*(dif/(0.3+r**1.5)*1.6+0.05)[...,None]*q[...,3:4]*[1,.8,.55]; o.append((np.clip(c,0,1)**(1/2.2)*255).astype(np.uint8))
Image.fromarray(np.hstack(o)).resize((800*len(o),800)).save(sys.argv[1])
