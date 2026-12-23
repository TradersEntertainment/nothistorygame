import sys,numpy as np
sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from omuz_olc import M,rot
import scipy.sparse as sp
def duzelt(m,r=.125,wit=14,it=30,lam=.5,mu=-.52,ref=(.25,.2),kenar=True,bicim=True):
    a=m.pos['L_Upperarm']; u=m.pos['L_Forearm']-a; u/=np.linalg.norm(u); c=a+u*.02*m.boy; n=len(m.P)
    d=np.linalg.norm(m.P-c,axis=1)/m.boy; g=np.clip((r-d)/(r*.45),0,1); g=g*g*(3-2*g)
    E=np.vstack([m.F[:,[0,1]],m.F[:,[1,2]],m.F[:,[2,0]]]); E=np.vstack([E,E[:,::-1]]); E=np.unique(E,axis=0)
    A=sp.csr_matrix((np.ones(len(E)),(E[:,0],E[:,1])),(n,n)); L=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
    # acik kenar (tek ucgenli kenar): yerinde kalir, uc halka icinde soner
    e0=np.sort(np.vstack([m.F[:,[0,1]],m.F[:,[1,2]],m.F[:,[2,0]]]),axis=1); ue,cn=np.unique(e0,axis=0,return_counts=True)
    hk=np.full(n,9); hk[np.unique(ue[cn==1])]=0
    for q in range(1,4):
        yn=(A@(hk==q-1).astype(float))>0; hk[yn&(hk>q)]=q
    if kenar: g=g*np.clip(hk/3.,0,1)
    w=m.kol().copy()
    for _ in range(wit): w=w+.5*g*(L@w-w)
    g=g*np.clip(w*8,0,1)
    R=rot(m.pos['L_Forearm']-a,-m.up+ref[0]*m.sol+ref[1]*m.on)
    Am=(1-w)[:,None,None]*np.eye(3)+w[:,None,None]*R
    # eski ağırlıkla görünen yer değil: yeni ağırlıkla duruş
    Q=a+np.einsum('nij,nj->ni',Am,m.P-a)
    for _ in range(it if bicim else 0):
        Q=Q+(lam*g)[:,None]*(L@Q-Q); Q=Q+(mu*g)[:,None]*(L@Q-Q)
    P=a+np.linalg.solve(Am,(Q-a)[:,:,None])[:,:,0]
    return P,w,g
if __name__=='__main__':
    from omuz_ciz import ciz
    from PIL import Image
    cik=sys.argv[1]; T=[]; kw=eval('dict(%s)'%sys.argv[3]) if len(sys.argv)>3 else {}
    for ad in sys.argv[2].split(','):
        m=M(ad); a=m.pos['L_Upperarm']; P,w,g=duzelt(m,**kw); print(ad,'kose',int((g>0).sum()),'en cok kayma/boy',round(np.linalg.norm(P-m.P,axis=1).max()/m.boy,3))
        for yeni in (0,1):
            for n in ('sarkik','on45','on90'):
                Q,_=m.poz(m.yonler()[n],P=P if yeni else None,w=w if yeni else None)
                for gz in (((.45,-1,.25),(1,-.25,.2)) if n!='on90' else ((1,-.6,.3),)):
                    y='/tmp/claude-0/s/752809200498/scratchpad/st/_o2.jpg'; ciz(Q,m.F,a-.08*m.boy*m.up,m.on,m.sol,m.up,m.boy,y,gz); T.append(Image.open(y).resize((380,380)).copy())
    k=5; o=Image.new('RGB',(k*380,-(-len(T)//k)*380))
    for i,t in enumerate(T): o.paste(t,((i%k)*380,(i//k)*380))
    o.save(cik,quality=88)
