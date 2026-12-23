# t80 çözüm ad kare:yön,.. png x0 x1 y0 y1 ölçek : boyasız | astar_renk boyalı
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K, kumas43_paketle as PK
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; ck,ad=sys.argv[1:3]; x0,x1,y0,y1,s=map(float,sys.argv[5:10])
m=olc.yukle(S+'/poz2',ad); A=K.Ag(m); d=dict(np.load(S+'/%s/%s.npz'%(ck,ad))); dk=doku_oku(KOK,ad); g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]
bx,bp,pal=PK.astar_renk(m,d['atik']); h,w=dk.shape[:2]; bo=np.full((len(m.F),3),-1.); print('boyanan',len(bx),pal)
for i,(u,v,ton) in enumerate(pal): bo[bx[bp==i]]=dk[int(v*(h-1)),int(u*(w-1))].astype(float)*ton
R=[]
for q in sys.argv[3].split(','):
    k,y=q.split(':'); k=int(k); y=float(y); P=deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'].astype(float),k),olc.bakis(y,10.)); X=P@olc.bakis(y,10.).T; cx=(X[:,0].min()+X[:,0].max())/2
    R.append(yan_yana([ciz(m,P,y,egim=10.,doku=dk,s=s,geri=gz,zemin=True,tri=t,boya=None if b is None else b[t],x0=cx+x0,y0=y0,W=int((x1-x0)*s),H=int((y1-y0)*s))[0] for b in (None,bo)]))
w=max(i.shape[1] for i in R); n=2 if len(R)>1 else 1
R=[np.pad(i,((0,6),(0,w-i.shape[1]+8),(0,0))) for i in R]; o=[np.concatenate(R[i:i+n],1) for i in range(0,len(R),n)]; o=[np.pad(i,((0,0),(0,o[0].shape[1]-i.shape[1]),(0,0))) for i in o]; o=Image.fromarray(np.concatenate(o,0)); f=min(1,1950/max(o.size)); o.resize((int(o.size[0]*f),int(o.size[1]*f))).save(sys.argv[4])
