import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; st=[]
for x in sys.argv[2].split(','):
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); dk=doku_oku(KOK,x); P=deri(m.V,m.J,m.W,m.MW[0]); F=A.F
    b=np.full((len(F),3),190.); f=lambda q:q[F].sum(1)>=2
    b[f(A.kumas)]=(90,200,90); b[f(A.astar)]=(230,220,60); b[f(A.bacak)]=(70,110,240); b[f(A.gizli_bacak)]=(200,60,220); b[f(A.ayak)]=(230,50,40)
    sr=[]
    for y,e in ((0,8.),(90,8.),(180,8.),(45,-50.)):
        for bo in (None,b):
            im=ciz(m,P,float(y),egim=e,doku=dk,s=420.,boya=bo)[0]; h=im.shape[0]; sr.append(yaz(im[int(h*.68):] if e>0 else im[int(h*.35):int(h*.8)],x+' %d'%y))
    st.append(yan_yana(sr))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[1])
