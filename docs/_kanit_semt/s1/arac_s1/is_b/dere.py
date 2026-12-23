import json,math,heapq,sys
sys.path.insert(0,'/tmp/claude-0/s/977169568003/scratchpad/is_b_ara')
from harita import d,harita,S
x0,z0,w,h=d['R'];nx,nz=d['nx'],d['nz'];occ=d['occ'];H=d['h']
Y=[(-1610,-402.5),(-1470,-332.5),(-1260,-210),(-1015,-87.5)]
def seg(p):
    m=1e9
    for a,b in zip(Y,Y[1:]):
        dx,dz=b[0]-a[0],b[1]-a[1];t=max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dz)/(dx*dx+dz*dz)))
        m=min(m,math.hypot(p[0]-a[0]-t*dx,p[1]-a[1]-t*dz))
    return m
blok={}
def cost(i,j):
    if not(1<i<nx-2 and 1<j<nz-2):return None
    k=j*nx+i
    c=0
    for a in(-1,0,1):
        for b in(-1,0,1):
            o=occ[k+b*nx+a]
            if o in(2,3,4,5,6):return None
            if o==1:c+=0.5
    return 1+c*1.2+seg((x0+i*2+1,z0+j*2+1))*0.02
def yol(a,b):
    s=(int((a[0]-x0)//2),int((a[1]-z0)//2));t=(int((b[0]-x0)//2),int((b[1]-z0)//2))
    D={s:0};P={};q=[(0,s)]
    while q:
        c,u=heapq.heappop(q)
        if u==t:break
        if c>D[u]:continue
        for a_ in(-1,0,1):
            for b_ in(-1,0,1):
                if a_ or b_:
                    v=(u[0]+a_,u[1]+b_);k=cost(*v)
                    if k is None:continue
                    n=c+k*math.hypot(a_,b_)+max(0,H[v[1]*nx+v[0]]-H[u[1]*nx+u[0]])*6
                    if n<D.get(v,1e9):D[v]=n;P[v]=u;heapq.heappush(q,(n,v))
    if t not in D:print('yok',a,b);return []
    o=[t]
    while o[-1]!=s:o.append(P[o[-1]])
    return [(x0+i*2+1,z0+j*2+1)for i,j in o[::-1]]
def en_yakin(p):
    b=None
    for j in range(nz):
        for i in range(nx):
            q=(x0+i*2+1,z0+j*2+1);D_=math.hypot(q[0]-p[0],q[1]-p[1])
            if D_<30 and cost(i,j)and(b is None or D_<b[0]):b=(D_,q)
    return b[1]
pts=[en_yakin((-1608,-405)),en_yakin((-1530,-352)),en_yakin((-1452,-322)),en_yakin((-1262,-212))]
print(pts)
L=[]
for a,b in zip(pts,pts[1:]):L+=yol(a,b)
print(len(L)); 
for p in L[::6]:
    i=int((p[0]-x0)//2);j=int((p[1]-z0)//2);print(p,round(H[j*nx+i],2),occ[j*nx+i],end=' | ')
json.dump(L,open(S+'/is_b_ara/dere.json','w'))
harita(-1700,-470,460,290,4,S+'/is_b_ara/h3.png',lambda dr,P,k:dr.line([P(*p)for p in L],fill=(0,120,255),width=6))
