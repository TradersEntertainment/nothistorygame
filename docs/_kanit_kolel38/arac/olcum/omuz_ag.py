import sys, numpy as np
sys.path.insert(0,'/home/user/nothistorygame/tools/model')
from glb import oku, acc, dunyalar
def yukle(ad):
    j,b=oku('/home/user/nothistorygame/assets/models/g/kadro/%s.glb'%ad)
    nm=[n.get('name','') for n in j['nodes']]
    W=dunyalar(j)
    sk=j['skins'][0]; jo=sk['joints']; ibm=acc(j,b,sk['inverseBindMatrices']).reshape(-1,4,4)
    P=[];J=[];Wt=[];I=[];off=0
    for ni,n in enumerate(j['nodes']):
        if 'mesh' not in n or 'skin' not in n: continue
        for pr in j['meshes'][n['mesh']]['primitives']:
            A=pr['attributes']
            if 'JOINTS_0' not in A: continue
            p=acc(j,b,A['POSITION']).astype(float); P.append(p)
            J.append(acc(j,b,A['JOINTS_0']).astype(int)); w=acc(j,b,A['WEIGHTS_0']).astype(float); 
            if w.max()>1.5: w/=255. if w.max()<256 else 65535.
            Wt.append(w/w.sum(1,keepdims=True)); I.append(acc(j,b,pr['indices']).astype(int).reshape(-1,3)+off); off+=len(p)
    return j,b,nm,W,jo,ibm,np.vstack(P),np.vstack(J),np.vstack(Wt),np.vstack(I)
if __name__=='__main__':
    for ad in sys.argv[1:]:
        j,b,nm,W,jo,ibm,P,J,Wt,I=yukle(ad)
        k={nm[n]:i for i,n in enumerate(jo)}
        ph=np.c_[P,np.ones(len(P))]
        # dinlenme: bind uzayı = ibm^-1 * ... ; kemik yerleri inv(ibm)
        inv=[np.linalg.inv(ibm[i].T) for i in range(len(jo))]
        pos={n:inv[i][:3,3] for n,i in k.items()}
        boy=np.ptp(P,0).max()
        print(ad,'boy',round(boy,3),[ (n,np.round(pos[n]/boy,3)) for n in ('L_Clavicle','L_Upperarm','L_Forearm','Spine02','NeckTwist01','Head') if n in pos])
        a,bq=pos['L_Upperarm'],pos['L_Forearm']; u=(bq-a)/np.linalg.norm(bq-a); L=np.linalg.norm(bq-a)
        def w(n): return np.where(J==k[n],Wt,0).sum(1) if n in k else np.zeros(len(P))
        t=(P-a)@u; r=np.linalg.norm(P-a-np.outer(t,u),axis=1)
        yan=np.sign((P-a)@np.array([1,0,0])*u[0])
        print('  adlar',[n for n in k if n.startswith('L_')][:12])
        for lo in np.arange(-0.6,1.01,0.1):
            m=(t/L>=lo)&(t/L<lo+0.1)&(r<0.09*boy)
            if m.sum()<3: print('  %.1f bos'%lo); continue
            up=(P[m]-a)
            cols=['Spine01','Spine02','L_Clavicle','L_Upperarm','L_UpperarmTwist01','L_UpperarmTwist02','L_Forearm']
            print('  %+.1f n=%4d ust=%.3f alt=%.3f on=%.3f arka=%.3f |'%(lo,m.sum(),up[:,1].max()/boy,up[:,1].min()/boy,up[:,2].max()/boy,up[:,2].min()/boy),' '.join('%s=%.2f'%(c[:12],w(c)[m].mean()) for c in cols if c in k))
