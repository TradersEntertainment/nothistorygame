# t61 <çözüm> <ad:hareket:n:yön:egim,...> <png>: önce, sonra, sonra-sınıf, önce-atılan
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; st=[]
for q in sys.argv[2].split(','):
    x,h,n,y,e=q.split(':'); y=float(y); e=float(e); m=olc.yukle(S+'/poz2',x); A=K.Ag(m); A.kopru=K.kopru(m,A); dk=doku_oku(KOK,x); d=np.load(S+'/%s/%s.npz'%(sys.argv[1],x)); g=K.pay_oku(m,A,d)
    k=[i for i,z in enumerate(m.kare) if z[0]==h][int(n)]; F=A.F
    b=np.full((len(F),3),190.); f=lambda q:q[F].sum(1)>=2
    b[f(A.kumas)]=(90,200,90); b[f(A.astar)]=(230,220,60); b[f(A.bacak)]=(70,110,240); b[f(A.gizli_bacak)]=(200,60,220); b[f(A.ayak)]=(230,50,40); b[A.kapak]=(255,140,0); b[A.kopru]=(0,220,220)
    b2=b.copy(); b2[d['atik']]=(20,20,20); r=[]
    for ad,v,t,bo in (('ham',0,None,None),('sonra',1,1,None),('sınıf',1,1,b),('ham: atılan kara',0,None,b2)):
        V,J,W=(d['V'],d['J'],d['W']) if v else (m.V,m.J,m.W); P=deri(V,J,W,m.MW[k]); tr=np.nonzero(~d['atik'])[0] if t else None
        gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,J,W,k),olc.bakis(y,e)) if v else None
        im=ciz(m,P,y,egim=e,doku=dk,s=430.,tri=tr,geri=gz,zemin=olc.zemin(h),boya=(bo[tr] if tr is not None else bo) if bo is not None else None)[0]
        r.append(yaz(im[int(im.shape[0]*.42):],'%s %s'%(q,ad)))
    st.append(yan_yana(r)); print(q,'kapak',A.kapak.sum(),'köprü',A.kopru.sum(),'atılan',d['atik'].sum(),'kapaktan',(d['atik']&A.kapak).sum(), str(d['kural']) if 'kural' in d else '')
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[3])
