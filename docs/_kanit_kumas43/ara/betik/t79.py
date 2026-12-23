# t79 ad kare:yön,.. png x0 x1 y0 y1 ölçek: çözüm; renk | tek renk üçgenler (kırmızı: görünen düz, sarı: gizli düz) | sınıf bitleri
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; ad=sys.argv[1]; x0,x1,y0,y1,s=map(float,sys.argv[4:9])
m=olc.yukle(S+'/poz2',ad); V0,N0,isa,snf,renk=olc.hazirla(m); d=dict(np.load(S+'/son/%s.npz'%ad)); A=K.Ag(m); dk=doku_oku(KOK,ad); g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]
uv=m.UV[m.F]; duz=(np.ptp(uv,axis=1).max(1)<1e-6)&m.bolge; bo=np.full((len(m.F),3),-1.); bo[duz&~m.gizli]=(255,0,255); bo[duz&m.gizli]=(255,255,0)
b2=np.full((len(m.F),3),185.); f=A.F; b2[A.bacak[f].sum(1)>1]=(70,110,240); b2[A.kumas[f].sum(1)>1]=(90,200,90); b2[A.astar[f].sum(1)>1]=(230,220,60)
R=[]
for q in sys.argv[2].split(','):
    k,y=q.split(':'); k=int(k); y=float(y); P=deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'].astype(float),k),olc.bakis(y,10.)); X=P@olc.bakis(y,10.).T; cx=(X[:,0].min()+X[:,0].max())/2
    R.append(yan_yana([ciz(m,P,y,egim=10.,doku=dk,s=s,geri=gz,zemin=True,tri=t,boya=None if b is None else b[t],x0=cx+x0,y0=y0,W=int((x1-x0)*s),H=int((y1-y0)*s))[0] for b in (None,bo,b2)]))
w=max(i.shape[1] for i in R); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0))) for i in R],0)).save(sys.argv[3])
u,c=np.unique((renk[duz]/6).round(),axis=0,return_counts=True); print('düz',duz.sum(),'görünen',(duz&~m.gizli).sum(),[(z.tolist(),int(n)) for z,n in sorted(zip(u*6,c),key=lambda q:-q[1])[:6]])
