import sys; sys.argv=['x','/dev/null']
src=open('/tmp/claude-0/s/752809200498/scratchpad/mansetbak.py').read().split('L=[ciz')[0]; exec(src)
ad='buro_riza'; j,acc,B=oku(R+ad+'.glb'); sk=j['skins'][0]; N=j['nodes']; nm=[N[i].get('name','') for i in sk['joints']]
ibm=acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); P={n:np.linalg.inv(ibm[k])[:3,3] for k,n in enumerate(nm)}
p=j['meshes'][0]['primitives'][0]; print(len(j['meshes']),len(j['meshes'][0]['primitives']))
V=acc(p['attributes']['POSITION']).astype(float);UV=acc(p['attributes']['TEXCOORD_0']).astype(float);F=acc(p['indices']).reshape(-1,3);T=tex(j,B,p['material']);h,w=T.shape[:2]; print(w,h)
boy=np.ptp(V[:,1])
for y in 'LR':
    H=P[y+'_Hand'];A=P[y+'_Forearm'];ax=(H-A)/np.linalg.norm(H-A); q=(V-H)/boy; t=q@ax; r=np.linalg.norm(q-np.outer(t,ax),axis=1)
    c=t[F].mean(1); s=np.where((c>-0.026)&(c<0.012)&(r[F].max(1)<.06))[0]
    for i in s[np.argsort(c[s])]:
        f=F[i]; n=np.cross(V[f[1]]-V[f[0]],V[f[2]]-V[f[0]]); n/=np.linalg.norm(n)+1e-12
        L=np.random.default_rng(0).dirichlet([1,1,1],40); uv=L@UV[f]; col=T[np.clip((uv[:,1]*h).astype(int),0,h-1),np.clip((uv[:,0]*w).astype(int),0,w-1)]
        print(y,i,'t',np.round(t[f],4),'r',np.round(r[f],4),'n.ax %.1f ny %.1f'%(n@ax,n[1]),np.median(col,0).astype(int),col.std(0).astype(int))
