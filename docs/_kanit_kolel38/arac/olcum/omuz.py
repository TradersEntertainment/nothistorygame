exec(open('/tmp/claude-0/s/752809200498/scratchpad/kol_en.py').read().split('for ad in')[0])
from PIL import Image,ImageDraw
ad=sys.argv[1]; aci=float(sys.argv[2]) if len(sys.argv)>2 else 68; mod=sys.argv[3] if len(sys.argv)>3 else ''
j,acc=oku(R+ad+'.glb'); sk=j['skins'][0]; N=j['nodes']; nm=[N[i].get('name','') for i in sk['joints']]
ibm=acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); G=np.linalg.inv(ibm)
par={}
for i,n in enumerate(N):
    for c in n.get('children',[]): par[c]=i
idx={sk['joints'][k]:k for k in range(len(nm))}
V=[];J=[];W=[];F=[];o=0
for n in N:
    if 'mesh' in n and 'skin' in n:
        for p in j['meshes'][n['mesh']]['primitives']:
            a=p['attributes']; v=acc(a['POSITION']); V.append(v); J.append(acc(a['JOINTS_0']).astype(int)); w=acc(a['WEIGHTS_0']).astype(float); W.append(w/w.sum(1,keepdims=True)); F.append(acc(p['indices']).reshape(-1,3).astype(int)+o); o+=len(v)
V=np.concatenate(V).astype(float);J=np.concatenate(J);W=np.concatenate(W);F=np.concatenate(F)
def rot(ax,d):
    a=np.radians(d);c,s=np.cos(a),np.sin(a); x,y,z=ax; K=np.array([[0,-z,y],[z,0,-x],[-y,x,0]]); return np.eye(3)*c+s*K+(1-c)*np.outer(ax,ax)
def poz(W,J,aci):
    M=np.tile(np.eye(4),(len(nm),1,1))
    for y,sg in (('L',1),('R',-1)):
        b=nm.index(y+'_Upperarm'); P=G[b][:3,3]; ax=np.array([1.,0,0]); 
        d=G[nm.index(y+'_Forearm')][:3,3]-P; r=rot(ax,aci)
        if (r@d)[1]>d[1]: r=rot(ax,-aci)
        T=np.eye(4);T[:3,:3]=r;T[:3,3]=P-r@P
        for k in range(len(nm)):
            q=sk['joints'][k]
            while q is not None and q!=sk['joints'][b]: q=par.get(q)
            if q is not None: M[k]=T
    S=(M[J]*W[...,None,None]).sum(1); return np.einsum('nij,nj->ni',S[:,:3,:3],V)+S[:,:3,3]
if __name__=='__main__':
    X=poz(W,J,aci); im=Image.new('RGB',(1500,750),(110,140,170)); dr=ImageDraw.Draw(im)
    print(ad,len(V),len(F),V.min(0),V.max(0)); 
    def ciz(X,ox,h,u,dp,sg,c0,z):
        P=np.stack([ox+375+(X[:,h]*sg*(1 if h==2 else -1)-c0[0])*z,375-(X[:,u]-c0[1])*z],1)
        n=np.cross(X[F[:,1]]-X[F[:,0]],X[F[:,2]]-X[F[:,0]]); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
        for i in np.argsort((X[F][:,:,dp]).mean(1)*sg):
            if n[i,dp]*sg<=0: continue
            L=0.25+0.75*max(0,n[i]@np.array([.5*sg if dp==0 else .5,.6,.6])/1.0); q=[tuple(P[k]) for k in F[i]]
            if min(a[0] for a in q)<ox or max(a[0] for a in q)>ox+750: continue
            dr.polygon(q,fill=(int(200*L),)*3)
    A=G[nm.index('L_Upperarm')][:3,3]; print('omuz',A)
    ciz(X,0,2,1,0,1,(A[2],A[1]-.05),2200); ciz(X,750,2,1,0,-1,(-A[2],A[1]-.05),2200)
    im.save('/tmp/claude-0/s/752809200498/scratchpad/st/omuz_%s.png'%ad)
