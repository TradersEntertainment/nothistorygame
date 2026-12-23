# t76 çözüm ad yön kareler x0 x1 y0 y1 png ölçek : çözüm paylı, yan yana kareler (üst: ham, orta: çözüm, alt: yeni çözüm klasörü varsa)
import sys,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; cks,x,y,ks=sys.argv[1:5]; y=float(y); x0,x1,y0,y1=map(float,sys.argv[5:9]); s=float(sys.argv[10])
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); dk=doku_oku(KOK,x); H=[]
yama=None
import json
p='/home/user/nothistorygame/assets/models/g/kadro/kumas/%s.json'%x
for ck in ['']+cks.split(','):
    R=[]
    for k in map(int,ks.split(',')):
        if ck:
            d=dict(np.load(S+'/%s/%s.npz'%(ck,x))); V,J,W=d['V'],d['J'],d['W'].astype(float); g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]
        else: V,J,W,g,t=m.V,m.J,m.W,None,None
        P=deri(V,J,W,m.MW[k]); gz=None if g is None else olc.geri_kare(g,P[:,1],olc.normal_kare(m,J,W,k),olc.bakis(y,10.))
        X=P@olc.bakis(y,10.).T; cx=(X[:,0].min()+X[:,0].max())/2
        R.append(yaz(ciz(m,P,y,egim=10.,doku=dk,s=s,geri=gz,zemin=True,tri=t,x0=cx+x0,y0=y0,W=int((x1-x0)*s),H=int((y1-y0)*s))[0],'%s k%d %s'%(ck or 'ham',k,m.kare[k][0])))
    H.append(yan_yana(R))
o=Image.fromarray(np.concatenate(H,0)); q=min(1,1950/max(o.size)); o.resize((int(o.size[0]*q),int(o.size[1]*q))).save(sys.argv[9])
