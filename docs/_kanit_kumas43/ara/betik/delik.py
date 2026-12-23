# delik.py: her model/kare/yön: kumaşın DIŞ yüzünün önünde görünen bacak/ayak lekesi (sınırının %85'i kumaş) → üçgen, işaret, derinlik
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np,kumas43 as K,kumas43_renk as RK, os
from scipy.ndimage import label,binary_dilation
S='/tmp/claude-0/s/986356826775/scratchpad'; CK=os.environ.get('CK','son_v3')
def tara(ad,ATLA=dict(kalkis=2,yuru=1,yuru_hizli=1,kos=1,dur=3,konus=4),yon=range(0,360,45),en=.8):
    f=S+'/%s/%s.npz'%(CK,ad); m=olc.yukle(S+'/poz2',ad); A=K.Ag(m)
    d=dict(np.load(f)) if os.path.exists(f) else dict(V=m.V,J=m.J,W=m.W,atik=np.zeros(len(m.F),bool),isr=np.full(A.n,-1))
    g=K.pay_koy(d['isr'])[A.g]; t=np.nonzero(~d['atik'])[0]; F=A.F; ay=A.ayak[F].any(1); ba=(A.bacak[F].sum(1)>=2)|ay; R=[]; sr={}
    for k,(h,j) in enumerate(m.kare):
        sr[h]=sr.get(h,-1)+1
        if h not in ATLA or sr[h]%ATLA[h]: continue
        for y in yon:
            G=RK.gorunen(m,d,g,k,float(y),t,m.F[t]); dl=G>=0; B=dl&ba[np.maximum(G,0)]; ku=dl&~B&m.bolge[np.maximum(G,0)]; L,n=label(B)
            for i in range(1,n+1):
                q=L==i; a=q.sum()
                if a<8: continue
                e=binary_dilation(q)&~q
                if ku[e].mean()<en: continue
                u,c=np.unique(G[q],return_counts=True); R.append((a/RK.OLCEK**2*1e4,h,j,y,u,c))
    return m,A,d,R
if __name__=='__main__':
    for ad in sys.argv[1].split(','):
        m,A,d,R=tara(ad); R.sort(key=lambda x:-x[0]); print('%-16s leke %d toplam %.0f cm2 en %.1f | %s'%(ad,len(R),sum(r[0] for r in R),R[0][0] if R else 0,' '.join('%.0f@%s:%d:%d'%(r[0],r[1],r[2],r[3]) for r in R[:6])),flush=True)
        if len(sys.argv)>2:
            top={}
            for r in R:
                for u,c in zip(r[4],r[5]): top[u]=top.get(u,0)+c
            for u in sorted(top,key=lambda z:-top[z])[:int(sys.argv[2])]: print('   ',u,'px',top[u],'isr',d['isr'][A.F[u]],'gizli',m.gizli[u],'ayak',A.ayak[A.F[u]].any(),'O',np.round(A.X[A.F[u]].mean(0),2))
