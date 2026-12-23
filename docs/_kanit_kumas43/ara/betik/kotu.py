# kotu.py cikti.png sütun ad[:hareket] ... : oyunun yeni dökümünden, modelin en kötü karesinde önce | sonra | sınıf
import sys,json; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import numpy as np, olc, son_olcu as so
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad/'; H=[]
import inspect; at_ad='atik' in inspect.signature(ciz).parameters
for q in sys.argv[3:]:
    ad,*h=q.split(':'); r=json.load(open(S+'sono/%s.json'%ad))['sonra']; h=h[0] if h else max(r,key=lambda x:r[x]['goz']); k,y=r[h]['kare'],r[h]['yon']
    m=olc.yukle(S+'poz2',ad); olc.hazirla(m); b=Model(S+'pozs',ad); es=np.array([m.kemik.index(z) for z in b.kemik]); b.J=es[b.J]
    J,W,V,g,at,hh=so.yeni_ag(m,b,S+'son'); MW=m.MW[k].copy(); MW[es]=b.MW[k]; dk=doku_oku(KOK,ad); R=[]
    for v,j,w,mw,gg,f in ((m.V,m.J,m.W,m.MW[k],None,None),(V,J,W,MW,g,at)):
        P=deri(v,j,w,mw); gz=None if gg is None else olc.geri_kare(gg,P[:,1],olc.normal_kare(m,j,w,k),olc.bakis(y,10.))
        F0=m.F
        kw=dict(egim=10.,doku=dk,s=330.,geri=gz,zemin=True)
        if f is not None: kw['tri']=np.nonzero(~f)[0]
        im=ciz(m,P,y,**kw)[0]; R.append(yaz(im[int(im.shape[0]*.38):],'%s %s k%d y%d %.2f/%.2f'%(ad,h,k,y,r[h]['goz'],r[h]['yama'])))
    H.append(yan_yana(R))
n=int(sys.argv[2]); sat=[]
for i in range(0,len(H),n):
    q=H[i:i+n]; hh=max(z.shape[0] for z in q); sat.append(np.concatenate([np.pad(z,((0,hh-z.shape[0]+6),(0,10),(0,0)),constant_values=70) for z in q],1))
w=max(z.shape[1] for z in sat); o=Image.fromarray(np.concatenate([np.pad(z,((0,0),(0,w-z.shape[1]),(0,0)),constant_values=70) for z in sat],0))
s=min(1,1950/max(o.size)); o.resize((int(o.size[0]*s),int(o.size[1]*s))).save(sys.argv[1])
