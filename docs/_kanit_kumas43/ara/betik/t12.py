import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from goster import cift_kare,yan_yana,yaz,KOK
from cekirdek import doku_oku
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; x=sys.argv[1]; ks=[a.split(':') for a in sys.argv[2].split(',')]
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); g=K.bacak_payi(m,A); d=np.load(S+'/%s/%s.npz'%(sys.argv[3],x)); fr=range(1,len(m.kare),2)
Y=np.zeros((A.n,m.nb)); y=np.zeros((len(m.V),m.nb))
for k in range(4): np.add.at(y,(np.arange(len(y)),d['J'][:,k]),d['W'][:,k].astype(float))
Y[A.g]=y
def yum(Y,n):
    a,b=A.E[:,0],A.E[:,1]; le=A.bacak|A.astar; s=~(le[a]|le[b]); a,b=a[s],b[s]; w=1/np.maximum(A.L[s],.004)
    t=np.zeros(A.n); np.add.at(t,a,w); np.add.at(t,b,w); Y=Y.copy()
    for _ in range(n):
        Z=np.zeros_like(Y); np.add.at(Z,a,w[:,None]*Y[b]); np.add.at(Z,b,w[:,None]*Y[a])
        u=A.kumas&(t>0); Y[u]=.5*Y[u]+.5*(Z[u]/t[u,None])
    return Y
ge=dict(atik=d['atik'],V=d['V'])
o0=olc.olc(m,fr,s=170.); t=K.puan(m,A,o0,m.J,m.W,m.V); dk=doku_oku(KOK,x); st=[]
for n in (0,4,12,30):
    Z=yum(Y,n); Z=A.astar_isle(Z,None) if n and False else Z
    J,W=A.dort(Z); o=olc.olc(m,fr,J,W,geri=g,s=170.,**ge); p=K.puan(m,A,o,J,W,d['V'],t)
    print(x,n,'puan %.3f ort %.3f en %.3f yama %.3f kesik %.2f kırış %.4f'%(p['puan'],p['del_ort'],p['del_en'],p['yama'],p['kesik'],p['w']@p['burus']),flush=True)
    sr=[]
    for h,i,yn in ks:
        k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]; im,r,_=cift_kare(m,dk,k,float(yn),300.,J,W,atik=d['atik'],V=d['V'],geri=g); sr.append(yaz(im[int(im.shape[0]*.35):],'yum %d %s%s'%(n,h,i)))
    st.append(yan_yana(sr))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[4])
