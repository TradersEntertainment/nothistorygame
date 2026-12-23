import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components
S='/tmp/claude-0/s/986356826775/scratchpad'; st=[]
for x in sys.argv[2].split(','):
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); dk=doku_oku(KOK,x)
    bel=m.bel_y*m.olcek; q=(A.kumas|A.astar)&(A.X[:,1]<bel+.05); ix=np.nonzero(q)[0]; yer=np.full(A.n,-1); yer[ix]=np.arange(len(ix))
    a,b=yer[A.E].T; s=(a>=0)&(b>=0); n,e=connected_components(sp.coo_matrix((np.ones(s.sum()),(a[s],b[s])),shape=(len(ix),)*2),directed=False)
    say=np.bincount(e,minlength=n); sr=np.argsort(-say); pal=[(230,50,40),(70,110,240),(90,200,90),(255,140,0),(200,60,220),(0,200,200)]
    b_=np.full((len(A.F),3),190.); lab=np.full(A.n,-1); lab[ix]=e
    top=[]
    for c,p in zip(sr[:6],pal):
        nd=lab==c; b_[nd[A.F].sum(1)>=2]=p; top.append((int(say[c]),'x%.2f'%A.X[nd][:,0].mean(),'y%.2f-%.2f'%(A.X[nd][:,1].min(),A.X[nd][:,1].max())))
    print(x,n,top)
    k=[i for i,z in enumerate(m.kare) if z[0]=='dur'][2]; r=[]
    for y in (0.,90.,180.,225.):
        P=deri(m.V,m.J,m.W,m.MW[k]); r+=[yaz(ciz(m,P,y,egim=8.,doku=dk,s=170.)[0],x),ciz(m,P,y,egim=8.,doku=dk,s=170.,boya=b_)[0]]
    st.append(yan_yana(r))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[1])
