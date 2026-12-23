import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from goster import yan_yana,yaz,KOK
from cekirdek import doku_oku,ciz,deri,bakis
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; x=sys.argv[1]
m=olc.yukle(S+'/poz2',x); dk=doku_oku(KOK,x); V0,N0,isa,snf,renk=olc.hazirla(m); F=m.F
uv=m.UV[F]; duz=(np.ptp(uv,axis=1).max(1)<1e-6)&m.bolge
print('duz',duz.sum(),'bolge',m.bolge.sum())
bo=np.full((len(F),3),-1.); bo[duz&m.gizli]=(255,0,255); bo[duz&~m.gizli]=(0,255,0)
st=[]
for b in (None,bo):
    a1=[]
    for q in sys.argv[2].split(','):
        h,i,yn=q.split(':'); k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]
        im,_=ciz(m,deri(m.V,m.J,m.W,m.MW[k]),float(yn),egim=10.,s=520.,doku=dk,boya=b); a1.append(yaz(im[-520:],q))
    st.append(yan_yana(a1))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(S+'/k/t36.png')
