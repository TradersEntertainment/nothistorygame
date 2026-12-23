# t62 <çözüm> <ad:hareket:n:yön:egim,...> <png>: ham | çözüm | kapak tutulur | hiçbir üçgen atılmaz
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; st=[]; son=None
for q in sys.argv[2].split(','):
    x,h,n,y,e=q.split(':'); y=float(y); e=float(e)
    if x!=son: m=olc.yukle(S+'/poz2',x); A=K.Ag(m); dk=doku_oku(KOK,x); d=np.load(S+'/%s/%s.npz'%(sys.argv[1],x)); g=K.pay_oku(m,A,d); son=x
    k=[i for i,z in enumerate(m.kare) if z[0]==h][int(n)]; r=[]
    for ad,v,at in (('ham',0,np.zeros(len(m.F),bool)),('çözüm',1,d['atik']),('kapaklı',1,d['atik']&~A.kapak),('atılan yok',1,np.zeros(len(m.F),bool))):
        V,J,W=(d['V'],d['J'],d['W']) if v else (m.V,m.J,m.W); P=deri(V,J,W,m.MW[k]); tr=np.nonzero(~at)[0]
        gz=olc.geri_kare(g,P[:,1],olc.normal_kare(m,J,W,k),olc.bakis(y,e)) if v else None
        im=ciz(m,P,y,egim=e,doku=dk,s=330.,tri=tr,geri=gz,zemin=olc.zemin(h))[0]
        r.append(yaz(im[int(im.shape[0]*.42):],'%s %s'%(q,ad)))
    st.append(yan_yana(r))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[3])
