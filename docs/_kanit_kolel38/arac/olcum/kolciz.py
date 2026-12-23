# kolciz.py cikti [dosya] : kol modelini 4 yönden, arka yüz elemeli; delik = yeşil
import sys
yol=sys.argv[2]; cik=sys.argv[1]; sys.argv=['x','/dev/null']
src=open('/tmp/claude-0/s/752809200498/scratchpad/mansetbak.py').read().split('L=[ciz')[0]; exec(src)
j,acc,B=oku(yol); p=j['meshes'][0]['primitives'][0]
V=acc(p['attributes']['POSITION']).astype(float);UV=acc(p['attributes']['TEXCOORD_0']).astype(float);F=acc(p['indices']).reshape(-1,3);T=tex(j,B,p['material']);h,w=T.shape[:2]
G=2100; W=1800; H=300; out=Image.new('RGB',(W,H*4))
for k,(yx,sg) in enumerate(((1,1),(1,-1),(0,1),(0,-1))):      # bakış ekseni ve yönü
    o=1-yx; P=np.stack([V[:,2],V[:,o]*(1 if yx==1 else 1),V[:,yx]*sg],1)
    e1,e2=np.zeros(3),np.zeros(3); n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); on=n[:,yx]*sg>0
    im=np.zeros((H,W,3))+[40,200,40]; zb=np.full((H,W),-9.)
    X=(P[:,0]+0.2)*G; Yy=(P[:,1]-P[:,1].mean())*G+H/2
    for f in F[on]:
        px,py=X[f],Yy[f]; x0,x1=max(0,int(px.min())),min(W-1,int(px.max())+1); y0,y1=max(0,int(py.min())),min(H-1,int(py.max())+1)
        d=(py[1]-py[2])*(px[0]-px[2])+(px[2]-px[1])*(py[0]-py[2])
        if abs(d)<1e-9 or x1<=x0 or y1<=y0: continue
        gx,gy=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1)); l0=((py[1]-py[2])*(gx-px[2])+(px[2]-px[1])*(gy-py[2]))/d; l1=((py[2]-py[0])*(gx-px[2])+(px[0]-px[2])*(gy-py[2]))/d; l2=1-l0-l1
        z=l0*P[f[0],2]+l1*P[f[1],2]+l2*P[f[2],2]; m=(l0>=-1e-6)&(l1>=-1e-6)&(l2>=-1e-6)&(z>zb[y0:y1+1,x0:x1+1])
        if not m.any(): continue
        uv=l0[m][:,None]*UV[f[0]]+l1[m][:,None]*UV[f[1]]+l2[m][:,None]*UV[f[2]]
        im[y0:y1+1,x0:x1+1][m]=np.clip(T[np.clip((uv[:,1]%1*h).astype(int),0,h-1),np.clip((uv[:,0]%1*w).astype(int),0,w-1)]*2.2,0,255); zb[y0:y1+1,x0:x1+1][m]=z[m]
    out.paste(Image.fromarray(im.astype(np.uint8)),(0,k*H))
out.save(cik)
