# omuz_oyun.py [adlar]: oyunun işlediği ağda (ag0 = düzeltme kapalı, ag1 = açık) omuz ölçümü: çevre büyümesi (kol 0-90°) ve sivri kat
import sys,glob,os,numpy as np
sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from omuz_olc import M,cevre,dihed
class D(M):
    def __init__(s,dz,ad):
        b=open(f'{dz}/{ad}.bin','rb').read(); nv,ni,nk=np.frombuffer(b,np.int32,3); o=12
        def al(t,n,k):
            nonlocal o
            r=np.frombuffer(b,t,n*k,o).reshape(n,k); o+=n*k*4; return r
        V=al(np.float32,nv,3).astype(float); N=al(np.float32,nv,3); I=al(np.int32,ni//3,3); B=al(np.int32,nv,4); W=al(np.float32,nv,4)
        s.ad=ad; kem=[l.split() for l in open(f'{dz}/{ad}.txt') if l.strip()]; s.k={q[0]:i for i,q in enumerate(kem)}; s.pos={q[0]:np.array([float(x) for x in q[2:5]]) for q in kem}
        s.boy=np.ptp(V,0).max(); q=np.round(V/s.boy*1e5).astype(np.int64); u,ix,iv=np.unique(q,axis=0,return_index=True,return_inverse=True); iv=iv.ravel()
        s.P=V[ix]; s.W=np.zeros((len(ix),nk))
        for c in range(4): np.add.at(s.W,(np.arange(len(ix)),B[ix,c]),W[ix,c])
        F=iv[I]; s.F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]
        s.up=np.array([0,1.,0]); a=s.pos['L_Upperarm']-s.pos['R_Upperarm']; a[1]=0; s.sol=a/np.linalg.norm(a)
        f=s.pos['L_ToeBase']-s.pos['L_Foot']; f=f-f@s.up*s.up; f-=f@s.sol*s.sol; s.on=f/np.linalg.norm(f)
def olc(m):
    a=m.pos['L_Upperarm']; u0=m.pos['L_Forearm']-a; L=np.linalg.norm(u0); u0/=L; w=m.kol(); ms=w>.25
    yk=np.linalg.norm(m.P-a,axis=1)<.125*m.boy; Fy=m.F[yk[m.F].all(1)&(w[m.F].max(1)>.02)]; C=[];K=[]
    for ac in (8,30,60,90):
        for yn in ('on','yan'):
            t=np.radians(ac); e=m.on+.1*m.sol if yn=='on' else m.sol; e=e/np.linalg.norm(e); y=-m.up*np.cos(t)+e*np.sin(t)+.1*m.sol
            Q,R=m.poz(y); u=R@u0; C.append([cevre(Q,m.F,a,u,q*L,ms) for q in (.2,.35)]); d=dihed(Q,Fy); K.append((np.clip(np.abs(d[:,2])-30,0,None)/45*d[:,3]).sum()/m.boy*100)
    C=np.array(C); return np.nanmax(C/C[:2].mean(0)),max(K)
if __name__=='__main__':
    dz='/tmp/claude-0/s/752809200498/scratchpad/ag%s'; ads=sys.argv[1:] or sorted(os.path.basename(f)[:-4] for f in glob.glob(dz%1+'/*.bin'))
    for ad in ads:
        try:
            r=[]
            for v in (0,1): r+=list(olc(D(dz%v,ad)))
            print('%-22s cevre %.2f -> %.2f  kat %5.0f -> %5.0f'%(ad,r[0],r[2],r[1],r[3]),flush=True)
        except Exception as e: print(ad,'HATA',repr(e)[:80],flush=True)
