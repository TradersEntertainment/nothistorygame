import sys; sys.path.insert(0,'C:/oyun/ot/tests/_cevre/kadro_arac'); sys.path.insert(0,'.')
from kisi_atlas import *; from et2 import coz,yumusat,AD,REN; from PIL import Image; import time,pickle
m=yukle('fatih','D:/oyun_gecici/yedek_gece28/FATIH/kadro_fatih.glb'); P,I=m['P'],m['I']; m['ad']='yok'
L,_=yumusat(m,coz(m)); t0=time.time(); g=gorunen(P,I); print('gorunen %.0f sn'%(time.time()-t0),[(a,int(((L==i)&(g<1)).sum()),int((L==i).sum())) for i,a in enumerate(AD)])
YO={'sarik':1500,'kavuk':1200,'bas':3400,'kurk':900,'kaftan':1500,'astar':900,'entari':1700,'kemer':1700,'el':1700,'cizme':800,'agiz':2500}
yog=np.array([YO[a] for a in AD],float)[L]; e=np.linalg.norm(np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]),axis=1)/2; giz=(g<1)&(L!=AD.index('bas'))&(L!=AD.index('agiz'))
# gizli: komsulari da gizli olanlar kucuk
yog[giz]=260
bas=(L==AD.index('bas')); 
b=connected_components
A=Atlas(m,yog,tek=[bas])
pickle.dump((A.T,A.uv,A.ada,A.k,L,g,yog),open('atlas.pkl','wb'))
from PIL import ImageDraw
im=Image.new('RGB',(1024,2048)); d=ImageDraw.Draw(im)
for t in range(len(I)): d.polygon([tuple(x/2) for x in A.T[t]],fill=tuple(int(v) for v in REN[L[t]]),outline=(0,0,0) if bas[t] else None)
im.save('C:/oyun/kare/gece28/FATIH/z_atlas.jpg')
