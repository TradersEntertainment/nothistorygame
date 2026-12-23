import json,math,sys
sys.path.insert(0,'/tmp/claude-0/s/977169568003/scratchpad/is_b_ara')
from harita import d,S
x0,z0,w,h=d['R'];nx,nz=d['nx'],d['nz'];occ=d['occ'];H=d['h']
L=json.load(open(S+'/is_b_ara/dere.json'))
# sivri donusu duzelt, x<-1398'de bitir
L=[p for p in L if p[0]<=-1399 and not(-1536<p[0]<-1524 and p[1]>-366)]
K=[L[0]]+[p for p in L[4::5]]+[L[-1]]
for _ in range(3):
    N=[K[0]]
    for a,b in zip(K,K[1:]):N+=[(a[0]*.75+b[0]*.25,a[1]*.75+b[1]*.25),(a[0]*.25+b[0]*.75,a[1]*.25+b[1]*.75)]
    K=N+[K[-1]]
# esit aralik 2,5 m + kivrim
s=0;o=[K[0]];
for a,b in zip(K,K[1:]):
    l=math.dist(a,b);t=2.5-s
    while t<=l:o.append((a[0]+(b[0]-a[0])*t/l,a[1]+(b[1]-a[1])*t/l));t+=2.5
    s=l-(t-2.5)
def bos(x,z):
    for a in(-3,0,3):
        for b in(-3,0,3):
            i,j=int((x+a-x0)//2),int((z+b-z0)//2)
            if occ[j*nx+i] in(2,3,4,5,6):return False
    return True
R=[]
for n,p in enumerate(o):
    a=o[max(0,n-1)];b=o[min(len(o)-1,n+1)];l=math.dist(a,b);nn=(-(b[1]-a[1])/l,(b[0]-a[0])/l)
    k=(2.6*math.sin(n*2.5/9.5)+1.3*math.sin(n*2.5/4.7+1))*min(1,n/5,(len(o)-1-n)/5)
    for f in(1,.6,.3,0):
        q=(p[0]+nn[0]*k*f,p[1]+nn[1]*k*f)
        if bos(*q):break
    R.append((round(q[0],1),round(q[1],1)))
print(len(R),sum(1 for q in R if not bos(*q)));json.dump(R,open(S+'/is_b_ara/dere_son.json','w'))
