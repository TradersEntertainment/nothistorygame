import sys; sys.argv=[sys.argv[0]]+sys.argv[1:]
src=open('/tmp/claude-0/s/752809200498/scratchpad/omuz.py').read().split("if __name__")[0]; exec(src)
B=len(nm); D=np.zeros((len(V),B)); np.add.at(D,(np.arange(len(V))[:,None],J),W)
k=np.round(V*1e5).astype(int); _,ix,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); inv=inv.ravel()
E=np.concatenate([inv[F][:,[0,1]],inv[F][:,[1,2]],inv[F][:,[2,0]]]); E=np.unique(np.sort(E,axis=1),axis=0); E=E[E[:,0]!=E[:,1]]
n=len(ix); P0=V[ix].copy(); D0=D[ix].copy()
def ort(X):
    s=np.zeros_like(X); c=np.zeros(n); np.add.at(s,E[:,0],X[E[:,1]]); np.add.at(s,E[:,1],X[E[:,0]]); np.add.at(c,E[:,0],1); np.add.at(c,E[:,1],1); return s/np.maximum(c,1)[:,None]
def yum(rp,rw,it_p,it_w,R):
    P=P0.copy();DD=D0.copy(); g=np.zeros(n)
    for y in 'LR':
        A=G[nm.index(y+'_Upperarm')][:3,3];d=G[nm.index(y+'_Forearm')][:3,3]-A;L=np.linalg.norm(d);d/=L
        q=P0-(A+d*0.02); r=np.linalg.norm(q,axis=1); g=np.maximum(g,np.clip((R-r)/(R*0.5),0,1))
    for _ in range(it_w): DD=DD+(ort(DD)-DD)*(g*rw)[:,None]
    for _ in range(it_p): P=P+(ort(P)-P)*(g*rp)[:,None]
    return P,DD/DD.sum(1,keepdims=True)
def poz2(P,DD,aci):
    M=np.tile(np.eye(4),(B,1,1))
    for y in 'LR':
        b=nm.index(y+'_Upperarm'); p=G[b][:3,3]; ax=np.array([1.,0,0]); d=G[nm.index(y+'_Forearm')][:3,3]-p; r=rot(ax,aci)
        if (r@d)[1]>d[1]: r=rot(ax,-aci)
        T=np.eye(4);T[:3,:3]=r;T[:3,3]=p-r@p
        for k_ in range(B):
            q=sk['joints'][k_]
            while q is not None and q!=sk['joints'][b]: q=par.get(q)
            if q is not None: M[k_]=T
    SS=np.einsum('nb,bij->nij',DD,M); return np.einsum('nij,nj->ni',SS[:,:3,:3],P)+SS[:,:3,3]
im=Image.new('RGB',(1200,600),(110,140,170)); dr=ImageDraw.Draw(im); FW=inv[F]
A=G[nm.index('L_Upperarm')][:3,3]
for col,(P,DD) in enumerate((yum(0,0,0,0,.1),yum(.5,.5,5,12,.095))):
    X=poz2(P,DD,aci); nr=np.cross(X[FW[:,1]]-X[FW[:,0]],X[FW[:,2]]-X[FW[:,0]]); nv=np.zeros_like(X)
    for a in range(3): np.add.at(nv,FW[:,a],nr)
    nv/=np.linalg.norm(nv,axis=1,keepdims=True)+1e-12; ox=col*600; z=2600
    Q=np.stack([ox+300+(X[:,2]-A[2])*z,300-(X[:,1]-(A[1]-.04))*z],1)
    for i in np.argsort(X[FW][:,:,0].mean(1)):
        if nr[i,0]<=0: continue
        L=0.25+0.75*max(0,nv[FW[i]].mean(0)@np.array([.5,.6,-.6])); q=[tuple(Q[k_]) for k_ in FW[i]]
        if min(a[0] for a in q)<ox or max(a[0] for a in q)>ox+600: continue
        dr.polygon(q,fill=(int(200*L),)*3)
im.save('/tmp/claude-0/s/752809200498/scratchpad/st/omuz2_%s.png'%ad)
