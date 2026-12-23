# t19.py <ad> <çıktı> <kareler>: diz payı denemesi + kapak üçgenleri atılınca
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from goster import cift_kare,yan_yana,yaz,KOK
from cekirdek import doku_oku,deri
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; x=sys.argv[1]; dizler=[float(q) for q in sys.argv[4].split(',')]; kap=len(sys.argv)>5
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); A.kopru=K.kopru(m,A); g=K.bacak_payi(m,A); dk=doku_oku(KOK,x); st=[]
N=m._haz[1]; ast=A.astar[A.F].all(1)|(m.gizli&m.bolge&~A.bacak[A.F].any(1)); hem=np.percentile(A.X[A.kumas][:,1],3)
kapak=ast&(N[:,1]<-0.5)&(m._haz[0][m.F][:,:,1].mean(1)<hem+0.15); print('kapak',kapak.sum(),'gizli astar',ast.sum(),'uç',hem)
o0=olc.olc(m,range(1,len(m.kare),2),s=170.); t=K.puan(m,A,o0,m.J,m.W,m.V)
def kalk(J,W,V):
    r=[]
    for h in ('yuru','kos'):
        v=[]
        for k in [q for q,z in enumerate(m.kare) if z[0]==h]:
            P=deri(V,J,W,m.MW[k]); y=np.zeros(A.n); y[A.g]=P[:,1]-m._haz[0][:,1]; q=A.kumas&(A.X[:,1]<hem+.12)&(A.X[:,2]*0==0); v.append(np.percentile(y[q],97))
        r.append(max(v))
    return r
for dz in dizler:
    c=K.duzelt(m,A=A,al_en=1.0,diz=dz,yum=3)
    if kap: c.atik=c.atik|kapak
    p=K.puan(m,A,c.o,c.J,c.W,c.V,t); print('diz',dz,'puan %.3f ort %.3f en %.3f yama %.3f kesik %.2f kırış %.4f'%(p['puan'],p['del_ort'],p['del_en'],p['yama'],p['kesik'],p['w']@p['burus']),'uç kalkışı yuru %.2f kos %.2f'%tuple(kalk(c.J,c.W,c.V)),'atık',c.atik.sum(),flush=True)
    np.savez_compressed('%s/d_%s_%.2f.npz'%(S,x,dz),J=c.J,W=c.W.astype(np.float32),V=c.V,atik=c.atik)
    sr=[]
    for h,i,yn in [a.split(':') for a in sys.argv[3].split(',')]:
        k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]; im,_,_=cift_kare(m,dk,k,float(yn),300.,c.J,c.W,atik=c.atik,V=c.V,geri=g); sr.append(yaz(im[int(im.shape[0]*.4):],'diz %.2f %s%s y%s'%(dz,h,i,yn)))
    st.append(yan_yana(sr))
w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(sys.argv[2])
