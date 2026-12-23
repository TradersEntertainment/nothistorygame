# kadrodaki modellerde omuz: kol T'den hedef yöne dönünce kesit çevresi ve sivri kat (dihedral)
import sys, glob, os, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from omuz_ag import yukle
from scipy.spatial import ConvexHull
def rot(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); c=a@b; s=np.linalg.norm(v)
    if s<1e-9: return np.eye(3)
    v/=s; K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); th=np.arctan2(s,c)
    return np.eye(3)+np.sin(th)*K+(1-np.cos(th))*K@K
def ang_rot(R,f):
    th=np.arccos(np.clip((np.trace(R)-1)/2,-1,1))
    if th<1e-9: return np.eye(3)
    v=np.array([R[2,1]-R[1,2],R[0,2]-R[2,0],R[1,0]-R[0,1]])/(2*np.sin(th)); K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); t=th*f
    return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
class M:
    def __init__(s,ad):
        j,b,nm,W,jo,ibm,P,J,Wt,I=yukle(ad); s.ad=ad
        k={nm[n]:i for i,n in enumerate(jo)}; s.k=k
        inv=[np.linalg.inv(ibm[i].T) for i in range(len(jo))]; s.pos={n:inv[i][:3,3] for n,i in k.items()}
        s.boy=np.ptp(P,0).max()
        # kaynaşık köşe
        q=np.round(P/s.boy*1e5).astype(np.int64); u,ix,iv=np.unique(q,axis=0,return_index=True,return_inverse=True); iv=iv.ravel()
        s.P=P[ix]; s.W=np.zeros((len(ix),len(jo)))
        for c in range(4): np.add.at(s.W,(np.arange(len(ix)),J[ix,c]),Wt[ix,c])
        F=iv[I]; s.F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]; s.iv=iv
        s.up=np.array([0,1.,0]); a=s.pos['L_Upperarm']-s.pos['R_Upperarm']; a[1]=0; s.sol=a/np.linalg.norm(a)
        # ön: ayak parmağı yönü
        f=s.pos['L_ToeBase']-s.pos['L_Foot']; f=f-f@s.up*s.up; f-=f@s.sol*s.sol; s.on=f/np.linalg.norm(f)
    def kol(s,yan='L_'):
        return s.W[:,[i for n,i in s.k.items() if n.startswith(yan) and any(x in n for x in ('Upperarm','Forearm','Hand','Thumb','Index','Middle','Ring','Pinky'))]].sum(1)
    def poz(s,yon,ara=False,P=None,w=None):
        P=s.P if P is None else P; w=s.kol() if w is None else w
        a=s.pos['L_Upperarm']; R=rot(s.pos['L_Forearm']-a,yon); Q=(P-a)@R.T+a
        if not ara: return P*(1-w)[:,None]+Q*w[:,None],R
        H=(P-a)@ang_rot(R,.5).T+a
        return P*np.clip(1-2*w,0,1)[:,None]+H*(1-np.abs(2*w-1))[:,None]+Q*np.clip(2*w-1,0,1)[:,None],R
    def yonler(s):
        d=s.up*-1; L=s.sol; n=s.on
        return {'sarkik':d+.12*L,'yan45':d+L,'on45':d+n+.15*L,'on90':n+.1*L}
def cevre(P,F,a,u,t,m):
    d=(P-a)@u-t; f=F[m[F].min(1)]; s=d[f]; f=f[(s.min(1)<0)&(s.max(1)>0)]
    X=[]
    for i,j in ((0,1),(1,2),(2,0)):
        p,q=f[:,i],f[:,j]; c=d[p]*d[q]<0; k=d[p][c]/(d[p][c]-d[q][c]); X.append(P[p][c]+k[:,None]*(P[q][c]-P[p][c]))
    X=np.vstack(X) if X else np.zeros((0,3))
    if len(X)<6: return np.nan
    e=np.cross(u,[0,1.,.3]); e/=np.linalg.norm(e); g=np.cross(u,e); Y=np.c_[(X-a)@e,(X-a)@g]
    try: return ConvexHull(Y).area
    except Exception: return np.nan
def dihed(P,F):
    n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); al=np.linalg.norm(n,axis=1); n/=al[:,None]+1e-12
    E={}
    out=[]
    for t in range(3):
        a=F[:,t]; b=F[:,(t+1)%3]
        for i,(x,y) in enumerate(zip(a,b)):
            k=(min(x,y),max(x,y))
            if k in E:
                j,c=E[k]; dis=(P[F[j]].mean(0)-P[x])@n[i]     # <0: dışbükey
                th=np.degrees(np.arccos(np.clip(n[i]@n[j],-1,1))); out.append((k[0],k[1],th if dis<0 else -th,np.linalg.norm(P[x]-P[y])))
            else: E[k]=(i,t)
    return np.array(out)
if __name__=='__main__':
    ads=sys.argv[1:] or [os.path.basename(f)[:-4] for f in sorted(glob.glob('/home/user/nothistorygame/assets/models/g/kadro/*.glb'))]
    for ad in ads:
        try:
            m=M(ad); a=m.pos['L_Upperarm']; u0=m.pos['L_Forearm']-a; L=np.linalg.norm(u0); u0=u0/L; w=m.kol(); ms=w>.25
            yk=np.linalg.norm(m.P-a,axis=1)<.12*m.boy; Fy=m.F[yk[m.F].all(1)&(w[m.F].max(1)>.02)]
            c0=[cevre(m.P,m.F,a,u0,t*L,ms) for t in (.15,.3,.45,.7)]; d0=dihed(m.P,Fy); r=[]
            for n,y in m.yonler().items():
                Q,R=m.poz(y); u=R@u0; c=[cevre(Q,m.F,a,u,t*L,ms) for t in (.15,.3,.45,.7)]
                bu=max(c[i]/c0[i] for i in range(3)); d=dihed(Q,Fy); siv=((d[:,2]>45)*d[:,3]*(d[:,2]-45)/45).sum()/m.boy*100-((d0[:,2]>45)*d0[:,3]*(d0[:,2]-45)/45).sum()/m.boy*100
                r+= [bu,siv]
            print('%-24s'%ad,' '.join('%s=%.2f/%4.1f'%(n,r[2*i],r[2*i+1]) for i,n in enumerate(m.yonler())),' T kalinlik=%.3f %.3f | en=%.2f siv=%.1f'%(c0[1]/m.boy,c0[3]/m.boy,np.nanmax(r[::2]),max(r[1::2])),flush=True)
        except Exception as e: print(ad,'HATA',repr(e)[:80],flush=True)
