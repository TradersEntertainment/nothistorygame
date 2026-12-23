# t75 çözüm ad kare yön x0 x1 y0 y1 png [ölçek] : oyundaki renk değişimiyle yakın plan, dört hâl: ham | çözüm paysız | çözüm paylı | sınıf (işaret payı)
import sys,json; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; ck,x,k,y=sys.argv[1:5]; k=int(k); y=float(y); x0,x1,y0,y1=map(float,sys.argv[5:9]); s=float(sys.argv[10]) if len(sys.argv)>10 else 900
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=dict(np.load(S+'/%s/%s.npz'%(ck,x))); dk=doku_oku(KOK,x); g=K.pay_koy(d['isr'])[A.g]; tri=np.nonzero(~d['atik'])[0]; R=[]
kl=d['isr'][A.g][m.F].max(1); rk=np.array([(230,60,60),(60,120,240),(240,200,40),(200,60,220),(40,200,200),(250,130,30),(120,60,20),(90,90,90)]); bo=np.full((len(m.F),3),190.); bo[kl>=0]=rk[np.clip(kl[kl>=0],0,7)]
for V,J,W,gg,b,t in ((m.V,m.J,m.W,None,None,None),(d['V'],d['J'],d['W'].astype(float),None,None,tri),(d['V'],d['J'],d['W'].astype(float),g,None,tri),(d['V'],d['J'],d['W'].astype(float),g,bo,tri)):
    P=deri(V,J,W,m.MW[k]); gz=None if gg is None else olc.geri_kare(gg,P[:,1],olc.normal_kare(m,J,W,k),olc.bakis(y,10.))
    X=P@olc.bakis(y,10.).T; cx=(X[:,0].min()+X[:,0].max())/2
    im=ciz(m,P,y,egim=10.,doku=dk,s=s,geri=gz,zemin=True,boya=b,tri=t,x0=cx+x0,y0=y0,W=int((x1-x0)*s),H=int((y1-y0)*s))[0]; R.append(im)
Image.fromarray(yan_yana(R)).save(sys.argv[9]); print('işaret sınıfları',np.unique(d['isr'],return_counts=True), 'kural',d.get('kural'),'atık',d['atik'].sum())
