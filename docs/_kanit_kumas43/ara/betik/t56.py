# t56 <çözüm> <ad:hareket:n:yön> <png>: hangi adım (V, W, atik, geri) bozuyor; ayak yakın
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; x,h,n,y=sys.argv[2].split(':'); y=float(y)
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); dk=doku_oku(KOK,x); d=np.load(S+'/%s/%s.npz'%(sys.argv[1],x)); g=K.pay_oku(m,A,d)
k=[i for i,z in enumerate(m.kare) if z[0]==h][int(n)]; r=[]
for ad,(v,w,a,q) in dict(ham=(0,0,0,0),V=(1,0,0,0),W=(0,1,0,0),atik=(0,0,1,0),geri=(0,0,0,1),hepsi=(1,1,1,1)).items():
    V=d['V'] if v else m.V; J,W=(d['J'],d['W']) if w else (m.J,m.W); P=deri(V,J,W,m.MW[k])
    gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,J,W,k),olc.bakis(y,10.)) if q else None
    im=ciz(m,P,y,egim=10.,doku=dk,s=500.,tri=np.nonzero(~d['atik'])[0] if a else None,geri=gz,zemin=olc.zemin(m.kare[k][0]))[0]
    r.append(yaz(im[int(im.shape[0]*.72):],ad))
nf=A.F; print('atılan',d['atik'].sum(),'ayaktan',(d['atik']&(K.ayak_butun(A)[nf].any(1))).sum(),'V oynayan ayak düğümü',(np.linalg.norm(d['V']-m.V,axis=1)[np.isin(A.g,np.nonzero(K.ayak_butun(A))[0])]>1e-4).sum())
print('işaret, ayak:',np.unique(d['isr'][A.ayak],return_counts=True),'bütün:',np.unique(d['isr'][K.ayak_butun(A)],return_counts=True)) if 'isr' in d else 0
Image.fromarray(yan_yana(r)).save(sys.argv[3])
