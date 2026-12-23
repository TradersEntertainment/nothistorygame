import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
import numpy as np
from PIL import Image
from collections import Counter
import koltuk as K
d=K.kur(sys.argv[1],aci=float(sys.argv[3]) if len(sys.argv)>3 else 72)
o=Image.new('RGB',(1800,1200))
ad=d['ad']; dom=np.array([ad[d['J'][i][np.argmax(d['W'][i])]] for i in range(len(d['P']))])
sinif={'Spine01':(200,60,60),'Spine02':(230,140,60),'Waist':(150,0,150),'Pelvis':(90,0,90),'Hip':(90,0,90)}
def renk(n):
    if n in sinif: return sinif[n]
    if 'Clavicle' in n: return (240,240,60)
    if 'UpperarmTwist01' in n: return (60,200,60)
    if 'UpperarmTwist02' in n: return (60,220,220)
    if 'Upperarm' in n: return (0,120,0)
    if 'Forearm' in n: return (60,60,230)
    if 'Neck' in n: return (120,120,120)
    return (255,255,255)
R=np.array([renk(n) for n in dom])
for i,(y,yn) in enumerate((('L',(.6,0,-1)),('L',(1,0,-.3)),('R',(.6,0,1)))):
    m=d['bas'][y+'_Upperarm']+[0.03,-.09,0]
    im,tb=K.ciz(d,yn,m,.17); o.paste(Image.fromarray(im),(i*600,0))
    T=d['T']; g=np.zeros((600,600,3),np.uint8); ok=tb>=0; c=R[T[tb[ok]]].mean(1); g[ok]=c
    o.paste(Image.fromarray(g),(i*600,600))
    # görünen arka yüzler
    yon=np.array(yn,float); q=d['Q'][T]; n=np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0]); vis=np.unique(tb[ok]); 
    s=[Counter(),Counter()]
    for t in vis: s[int(n[t]@yon<0)][tuple(sorted(set(dom[T[t]])))]+=1
    print(y,yn,'on',s[0].most_common(6),'\n   arka',s[1].most_common(8))
o.save(sys.argv[2])
