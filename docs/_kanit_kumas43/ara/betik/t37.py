# t37: <ad,..|hepsi> [resim kare listesi]: bacaktaki astar yaması taraması
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43_paketle as Q, os
from goster import yan_yana,yaz,KOK
from cekirdek import doku_oku,ciz,deri,bakis
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'
ad=[q.strip() for q in open(S+'/sira8.txt')] if sys.argv[1]=='hepsi' else sys.argv[1].split(',')
if len(sys.argv)>3: k,n=map(int,sys.argv[3].split('/')); ad=ad[k::n]
for x in ad:
    m=olc.yukle(S+'/poz2',x); V0,N0,isa,snf,renk=olc.hazirla(m); F=m.F
    duz=(np.ptp(m.UV[F],axis=1).max(1)<1e-6)&(m.C[F][:,:,:3].max((1,2))<0.995)&m.bolge
    K=olc._komsu(V0,F).tocoo(); R=Q.bacak_yamasi(m,duz,np.zeros(len(F),bool),K,N0,V0,renk); ix=np.nonzero(np.isfinite(R[:,0]))[0]
    print(x,'duz',duz.sum(),'yama',len(ix),'gor0',int(m.gor0[ix].sum()),'alan %.0f cm2'%(1e4*np.linalg.norm(np.cross(V0[F[ix,1]]-V0[F[ix,0]],V0[F[ix,2]]-V0[F[ix,0]]),axis=1).sum()/2),flush=True)
    if len(sys.argv)>2 and sys.argv[2]!='-':
        dk=doku_oku(KOK,x); bx,bp,pal=Q.astar_renk(m,np.zeros(len(F),bool)); st=[]; UV0,C0,F0=m.UV,m.C,m.F
        for t in range(2):
            if t:
                m.UV=np.concatenate([UV0]+[np.tile(pal[bp[i]][:2],(3,1)) for i in range(len(bx))]); m.C=np.concatenate([C0]+[np.tile([pal[bp[i]][2]]*3+[1.],(3,1)) for i in range(len(bx))]) if len(bx) else C0
                m.F=F0.copy(); m.F[bx]=len(UV0)+np.arange(3*len(bx)).reshape(-1,3)
            a1=[]
            for q in sys.argv[2].split(','):
                h,i,yn=q.split(':'); k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]; P=deri(m.V,m.J,m.W,m.MW[k])
                if t: P=np.concatenate([P,P[F0[bx]].reshape(-1,3)])
                im,_=ciz(m,P,float(yn),egim=10.,s=420.,doku=dk); a1.append(yaz(im[-420:],q))
            st.append(yan_yana(a1))
        w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(S+'/k/t37_%s.png'%x)
