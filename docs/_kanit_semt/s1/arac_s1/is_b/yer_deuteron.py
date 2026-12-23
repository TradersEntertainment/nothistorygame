YD=[];BAR=[];IZ=[]
import heapq
def konbar(x,z,yaw,c,r=2.3,en=22):
    q=yer(x,z,r,en)
    if q:BAR.append([q[0],q[1],yaw,c])
    return q
for n,(x,z) in enumerate(((-1400,-466),(-1405,-460),(-1396,-478),(-1355,-505),(-1350,-512),(-1428,-560),(-1322,-441),(-1326,-424),(-1470,-520))):
    q=konbar(x,z,rnd.randrange(360),n%3)
    if q and n<6:
        for t in range(2):
            a=rnd.random()*6.28
            YD.append([rnd.choice(['esya_cuval_a','esya_kup_a','esya_sepet_a']),round(q[0]+math.cos(a)*2.7,1),round(q[1]+math.sin(a)*2.7,1),rnd.randrange(360),False,1.2])
for x,z in((-1392,-486),(-1440,-540),(-1345,-520),(-1480,-505)):koy(YD,'koy_samanlik',x,z,3.3)
for x,z in((-1398,-458),(-1432,-580),(-1332,-421)):koy(YD,'esya_araba_a',x,z,1.6,ol=1.25)
for p in DE:
    if p[0]=='ekin' and p[4]*p[5]>=8: YD.append(['bostan_korkuluk',round(p[1]+rnd.uniform(-3,3),1),round(p[2]+.4,1),rnd.randrange(360),True])
YD+=cit(DE,lambda p:('bag_kuru60_a',6.4,.4) if p[0]!='bostan' else ('bag_dalcit30',3.0,.45))
def rota(a,b):
    s=(int((a[0]-x0)//2),int((a[1]-z0)//2));t=(int((b[0]-x0)//2),int((b[1]-z0)//2))
    def c(i,j):
        x,z=x0+i*2+1,z0+j*2+1
        if occ[j*nx+i] not in(0,1) or any(ic(p,x,z,1.8)for p in P) or any(math.hypot(x-q,z-w)<2.2 for q,w in AG) or any(math.hypot(x-q,z-w)<r+1.7 for q,w,r in KON) or dd(x,z)<3.5:return None
        return 2.0 if occ[j*nx+i]==1 else 1.0
    D={s:0};PP={};q=[(0,s)]
    while q:
        w,u=heapq.heappop(q)
        if u==t:break
        for i in(-1,0,1):
            for j in(-1,0,1):
                v=(u[0]+i,u[1]+j)
                if v==u or not(0<v[0]<nx and 0<v[1]<nz):continue
                k=1.5 if v==t else c(*v)
                if k is None:continue
                n=w+k*math.hypot(i,j)
                if n<D.get(v,1e9):D[v]=n;PP[v]=u;heapq.heappush(q,(n,v))
    if t not in D:print('iz yok',a,b);return
    o=[t]
    while o[-1]!=s:o.append(PP[o[-1]])
    o=[(x0+i*2+1,z0+j*2+1)for i,j in o[::-1]]
    o=[o[0]]+o[4:-3:5]+[o[-1]]
    IZ.append([[round(a,1),round(b,1)]for a,b in o])
rota((-1383,-463),(-1430,-470));rota((-1345,-420),(-1300,-430));rota((-1330,-455),(-1322,-500));rota((-1412,-505),(-1392,-540));rota((-1350,-548),(-1410,-600));rota((-1455,-470),(-1432,-540))
# bicimsiz ekin: bos alani en genis noktalar
def bosluk(x,z,r):
    n=k=0
    for i in range(-int(r),int(r)+1):
        for j in range(-int(r),int(r)+1):
            if i*i+j*j<=r*r:
                n+=1;p,q=x+i,z+j
                k+=O(p,q)==0 and not any(ic(a,p,q,1.2)for a in P) and not any(math.hypot(p-a,q-b)<3.6 for a,b in CAM)
    return k
EKA=[];kul=[]
aday=[(x0+i*2+1,z0+j*2+1)for j in range(nz)for i in range(nx)if occ[j*nx+i]==0 and 'Deuteron' in ad[mah[j*nx+i]] and -1480<x0+i*2<-1308 and -650<z0+j*2<-400]
puan=sorted(((bosluk(x,z,8),x,z)for x,z in aday),reverse=True)
def izya(x,z,r):return any(math.dist((x,z),(a[0]+(b[0]-a[0])*t/6,a[1]+(b[1]-a[1])*t/6))<r for l in IZ for a,b in zip(l,l[1:]) for t in range(7))
for r in(8,6,4.5):
    for k,x,z in puan:
        if k<45 or len(EKA)>=34:break
        if any(math.hypot(x-a,z-b)<(r+c)*1.12 for a,b,c in kul) or any(math.hypot(x-a,z-b)<r+q-1 for a,b,q in KON) or izya(x,z,r+.6):continue
        if math.hypot(x+1396,z+463)<8:continue
        EKA.append([round(x,1),round(z,1),r,rnd.randrange(180)]);kul.append((x,z,r))
print('ekin alan',len(EKA),[e for e in EKA if math.hypot(e[0]+1335,e[1]+430)<20 or math.hypot(e[0]+1395,e[1]+470)<24])
# cit parcasi izin ustunde kalmasin
def izde(x,z,r):
    return any(math.dist((x,z),(a[0]+(b[0]-a[0])*t/6,a[1]+(b[1]-a[1])*t/6))<r for l in IZ for a,b in zip(l,l[1:]) for t in range(7))
YD=[q for q in YD if not(q[0].startswith('bag_') and izde(q[1],q[2],4.6 if 'kuru' in q[0] else 3))]
bas('ozel_deuteron.gd',S+'/is_b_ara/ozel_deuteron.sablon',{'PARSEL':ps(DE),'YER':bicim(YD),'BARINAK':bicim(BAR),'EKIN':bicim(EKA),'IZ':'\n'.join('\t'+json.dumps(l)+',' for l in IZ)})
