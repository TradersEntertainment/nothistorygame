import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np,kumas43
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'
ad=sys.argv[1]; m=olc.yukle(S+'/poz0',ad); dk=doku_oku(KOK,ad); d=np.load(S+'/dok_%s.npz'%ad); A=kumas43.Ag(m)
ku,O=d['ku'],d['O']
from scipy.spatial import cKDTree
ic=np.nonzero(A.astar)[0]
# astar en yakın kumaş düğümünün ötelemesiyle
q,i=cKDTree(A.X[ku]).query(A.X[ic]) if len(ic) else (None,None)
st=[]
kis=[]
for x in sys.argv[3:]:
    h,k,ys=x.split(':'); k=[j for j,z in enumerate(m.kare) if z[0]==h][int(k)]
    sr=[]
    for y in ys.split(','):
        P=deri(m.V,m.J,m.W,m.MW[k]); R=P.copy()
        U=np.zeros((A.n,3)); U[A.g]=P; T=U.copy(); T[ku]=O[k]
        if len(ic): T[ic]=U[ic]+(O[k]-U[ku])[i]
        for Z in (P,T[A.g]):
            im,(a,b,w_,h_)=ciz(m,Z,float(y),egim=10,doku=dk,s=230.0); sr.append(yaz(im[int(im.shape[0]*.25):],'%s%s y%s'%(h,m.kare[k][1],y)))
    st.append(yan_yana(sr))
w=max(i.shape[1] for i in st)
Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[2])
