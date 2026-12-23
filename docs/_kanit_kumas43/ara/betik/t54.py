# t54: <çözüm> <k/n>: her açık modelin payın en çok değiştirdiği iki karesi (koşu/hızlı yürüyüş), üst: şimdiki, alt: kalkan payı
import sys,json; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K, os
from goster import cift_kare,yaz,KOK
from cekirdek import katmanlar,doku_oku
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; c=sys.argv[1]; k_,n_=map(int,sys.argv[2].split('/')); os.makedirs(S+'/k/t54z',exist_ok=True)
kap=[q.strip() for q in open(S+'/kapali.txt')]
for x in [q.strip() for q in open(S+'/sira8.txt') if q.strip() not in kap and (len(sys.argv)<4 or q.strip() in sys.argv[3].split(','))][k_::n_]:
    f=S+'/%s/%s.npz'%(c,x); o=S+'/k/t54z/'+x+'.png'
    if os.path.exists(o): continue
    m=olc.yukle(S+'/poz2',x); olc.hazirla(m); A=K.Ag(m); d=np.load(f) if os.path.exists(f) else dict(V=m.V,J=m.J,W=m.W,atik=np.zeros(len(m.F),bool))
    r0=K.isaret(m,A); G=[K.pay_koy(r0)[A.g],K.pay_koy(K.kalkan(m,A,r0))[A.g]]; KE=[1.,1.6]; Fk=np.where(d['atik'][:,None],0,m.F); dk=doku_oku(KOK,x); renk=m._haz[4]; L=[]
    for k in [q for q,z in enumerate(m.kare) if z[0] in ('yuru_hizli','kos')][::2]:
        P=olc.deri(d['V'],d['J'],d['W'].astype(float),m.MW[k]); N=olc.normal_kare(m,d['J'],d['W'],k); y=P[:,1]
        for yn in range(0,360,45):
            B=olc.bakis(yn,10.); X=P@B.T; x0,y0=X[:,0].min(),X[:,1].min(); w=int(np.ptp(X[:,0])*120)+2; h=int(np.ptp(X[:,1])*120)+2; u=[]
            for g in G:
                X2=X.copy(); X2[:,2]+=olc.geri_kare(g,y,N,B); u.append(K._ust(X2,Fk,x0,y0,w,h))
            q=(u[0]!=u[1])&(u[0]>=0)&(u[1]>=0); q[q]=np.linalg.norm(renk[u[0][q]]-renk[u[1][q]],axis=1)>9; L.append((int(q.sum()),k,yn))
    L.sort(reverse=True); sec=[L[0]]+[q for q in L if abs(q[2]-L[0][2]) not in(0,)][:1]; sut=[]
    for n,k,yn in sec:
        kol=[]
        for g,ke in ((G[0],1.),(G[1],1.6)):
            olc.KALK_EGIM=ke; im,_,_=cift_kare(m,dk,k,float(yn),200.,d['J'],d['W'],V=d['V'],atik=d['atik'],geri=g); im=im[-190:]; im=np.pad(im,((190-im.shape[0],0),(0,0),(0,0)),constant_values=200); w=im.shape[1]
            im=im[:,max(0,w//2-90):w//2+90]; im=np.pad(im,((0,0),(0,180-im.shape[1]),(0,0)),constant_values=200); kol.append(im.copy())
        kol[0]=yaz(kol[0],'%s %d y%d'%(x[:16],n,yn)); sut.append(np.concatenate(kol,0))
    Image.fromarray(np.concatenate(sut,1)).save(o)
