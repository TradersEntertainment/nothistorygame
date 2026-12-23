from dizim import *
ev=json.load(open('ev.json')); SIRA=json.load(open('sira.json'))
# 94 eve in: arazi farkı en büyük olan çekirdek dışı ev düşer
while len(ev)>94:
    i=max(range(11,len(ev)),key=lambda i:np.subtract(*olcum(*ev[i][1:4],govde(ev[i][0]))[::-1])); ev.pop(i); SIRA.pop(i)
EQ=[dort(*e[1:4],P[e[0]]) for e in ev]; KAT=[olcum(*e[1:4],govde(e[0]))[1]-.12 for e in ev]     # döşeme kotu
def bos(Q,haric=(),pay=.1,yp=1.2,form=6.,ek=()):
    if not daire_uzak(Q,F,form) or yol_uzak(Q,YL)<yp or not ayri(Q,MES,.5): return False
    return all(i in haric or np.abs(q.mean(0)-Q.mean(0)).sum()>30 or ayri(Q,q,pay) for i,q in enumerate(EQ)) and all(ayri(Q,q,pay) for q in ek)
DOLU=[]
# ---- ekler: duvar yanına yaslanan parça; yeri boş, temeli (−1,6) yere değiyor, döşemeden yukarı toprak yok
EKB={'uskudar_ek_a':(0,3.3,-4.0,2.8),'uskudar_ek_b':(0,3.3,-2.8,2.8),'uskudar_ek_c':(0,2.4,-3.6,3.0)}
ek=[]
def ek_dene(i,tur,wx,d):
    x,z,yaw=ev[i][1:4]; x0,x1,z0,z1=EKB[tur]; s=1 if d==0 else -1; k=(wx if s>0 else wx-x1, wx+x1 if s>0 else wx, z0 if s>0 else -z1, z1 if s>0 else -z0)
    Q=dort(x,z,yaw,k); lo,hi=olcum(x,z,yaw,k)
    if hi>KAT[i]+.32 or lo<KAT[i]-1.45: return False
    if not bos(Q,(i,),.05,1.0,6.,DOLU): return False
    ek.append([tur,i,wx,d]); DOLU.append(Q); return True
for t,s,wx,d in J['ek']:
    if s in SIRA: ek_dene(SIRA.index(s),t,wx,d)
W={a:J['yan'].get(a,3.0) for a in P}
for i in range(11):
    for d in (0,180):
        for t in ('uskudar_ek_c','uskudar_ek_a') if P[ev[i][0]] and ev[i][0] not in('ev_13_sira','ev_50_sira','ev_9_sira','ev_49_firin') else ('uskudar_ek_b',):
            if ek_dene(i,t,W[ev[i][0]]*(1 if d==0 else -1),d): break
if len(ek)>64:
    ek=ek[:0]+sorted(ek,key=lambda e:np.hypot(ev[e[1]][1]-F[0],ev[e[1]][2]-F[1]))[:64]
# ---- avlular: evin arkası
avlu=[]
for i,e in enumerate(ev):
    if ev[i][0]=='ev_49_firin' or (i*7)%5>2 and i>11: continue
    c=dun(*e[1:4],0,P[e[0]][2]-.1); yaw=(e[3]+180)%360; k=(-5.5,5.5,.2,8.5); Q=dort(c[0],c[1],yaw,k); lo,hi=olcum(c[0],c[1],yaw,k)
    y=max(min(KAT[i],hi-.05),lo+.0)
    y=.5*(lo+hi)
    if hi-lo>1.35 or not bos(Q,(i,),.05,.6,8.,DOLU): continue
    avlu.append([round(float(c[0]),2),round(float(c[1]),2),round(yaw,1)]); DOLU.append(Q)
# ---- mescit, iskele, kıyı kayaları, çekek
kiyi=[]
for t,X,d,kay in J['kiyi']:
    if abs(X)<16: continue
    p,a=esle(X,0); s_=np.array([math.sin(math.radians(a)),math.cos(math.radians(a))]); p=p+s_*kay; kiyi.append([t,round(float(p[0]),2),round(float(p[1]),2),round((a+d)%360,1)])
p,a=esle(0,0); iskele=[round(float(p[0]),2),round(float(p[1]),2),round(a%360,1)]
# ---- ağaçlar
TUR={'erik':'incir','nar':'incir','ihlamur':'cinar','zeytin':'zeytin','dut':'incir'}; agac=[]; cali=[]
def ag_uygun(p,r):
    Q=np.array([p+q for q in ((-r,-r),(r,-r),(r,r),(-r,r))]); return hc(*p)>1.3 and np.hypot(*(p-F))>8.5 and yol_uzak(Q,YL)>.7 and all(np.abs(q.mean(0)-p).sum()>30 or ayri(Q,q,.2) for q in EQ) and all(ayri(Q,q,.1) for q in DOLU)
OZEL=[('cinar',9.6,-18.9,10.5),('cinar',4.5,-51.5,12.5),('incir',21.6,-33.,4.6),('servi',-34.5,-58,11.5),('servi',-36.,-63,12.5),('servi',-34.8,-67.5,10.5),('servi',-10.6,-73.6,11.8),('defne',-20.8,-19.4,4.2),('incir',6.4,-30.6-9,4.2)]
for t,X,Z,b in OZEL: p=esle(X,Z)[0]; agac.append([t,p[0],p[1],b])
# arkada bağ: evsiz, yolsuz iki parsel (22 x 15 m), sıralar kıyıya koşut
BAG=[]; adb=[]; MESB=dort(MESCIT[0],MESCIT[1],MESCIT[2],(-11,12,-10,20))
for X in np.arange(-104,112,3.):
    for Z in np.arange(-120,-34,3.):
        P,_a=esle(X,Z); 
        Q=np.array([esle(X+sx*12,Z+sz*8.5)[0] for sx,sz in ((-1,-1),(1,-1),(1,1),(-1,1))]); 
        if yol_uzak(Q,YL)<1.0 or not all(np.abs(q.mean(0)-P).sum()>45 or ayri(Q,q,.6) for q in EQ) or not all(ayri(Q,q,.4) for q in DOLU): continue
        if not ayri(Q,MESB,.5) or max(np.hypot(*(Q[0]-Q[1])),np.hypot(*(Q[2]-Q[3])))>50: continue
        if min(np.hypot(*(np.array(q[1:3])-P)) for q in agac)<13 or not 640<P[0]<1250: continue
        adb.append((np.hypot(*(P-F)),X,Z,P,_a,Q))
adb.sort(key=lambda q:q[0]); print('bag adayi',len(adb),[(round(q[0]),q[1],q[2]) for q in adb[:6]])
for q in adb:
    if len(BAG)<2 and all(np.hypot(*(q[3]-b[3]))>45 for b in BAG): BAG.append(q); DOLU.append(q[5])
# köyün içi: yamaçtaki bahçeler (denizden ve konma noktasından görünen boşluklar)
IC=0
for _ in range(4000):
    if IC>=52: break
    X=rng.uniform(-104,112); Z=rng.uniform(-150,-24); p,_a=esle(X,Z); t=rng.choice(['incir','defne','servi','cinar','zeytin'],p=[.34,.2,.2,.1,.16]); b={'incir':4.4,'defne':4.6,'servi':10.5,'cinar':10.,'zeytin':4.8}[t]*rng.uniform(.85,1.2)
    if Z<-85 and rng.random()<.55: continue
    if not ag_uygun(p,1.0 if t=='servi' else 1.5) or any(np.hypot(p[0]-q[1],p[1]-q[2])<6 for q in agac): continue
    agac.append([str(t),p[0],p[1],b]); IC+=1
A_=[q for q in J['agac']]; rng.shuffle(A_)
for t,X,Z,b in A_:
    X,Z,b=float(X),float(Z),float(b); p,_=esle(X,Z); t=TUR.get(t,t)
    if not (-134<X<140 and -182<Z<-10 and 650<p[0]<1250 and -890<p[1]<-410): continue
    if t=='cali':
        if ag_uygun(p,.8): cali.append([t,p[0],p[1],b])
        continue
    if len(agac)>=112 or not ag_uygun(p,1.0 if t=='servi' else 1.6): continue
    if any(np.hypot(p[0]-q[1],p[1]-q[2])<(2.2 if t=='servi' and q[0]=='servi' else 4.6) for q in agac): continue
    agac.append([t,p[0],p[1],b])
print('ev',len(ev),'ek',len(ek),'avlu',len(avlu),'agac',len(agac),'cali',len(cali),'kiyi',len(kiyi)); import collections; print(collections.Counter(a[0] for a in agac),collections.Counter(e[0] for e in ek))
json.dump(dict(ev=[[e[0],round(e[1],2),round(e[2],2),round(e[3],1),e[4]] for e in ev],ek=ek,avlu=avlu,agac=[[t,round(float(x),2),round(float(z),2),round(float(b),1)] for t,x,z,b in agac],cali=[[t,round(float(x),2),round(float(z),2),round(float(b),1)] for t,x,z,b in cali],bag=[[[round(float(p[0]),2),round(float(p[1]),2)] for p in b[5]] for b in BAG],kiyi=kiyi,iskele=iskele,mescit=[round(float(MESCIT[0]),2),round(float(MESCIT[1]),2),round(MESCIT[2]%360,1)],yol=[[[ [round(float(a),2),round(float(b),2)] for a,b in l],e] for l,e in YOL]),open('veri0.json','w'))
from ciz import ciz
V=json.load(open('veri0.json'))
def ekc(d,q):
    for D in DOLU: d.polygon([q(p) for p in D],outline=(60,60,160))
    for t,x,z,b in V['agac']: c=q((x,z)); r=2+b/3; d.ellipse([c[0]-r,c[1]-r,c[0]+r,c[1]+r],outline=(20,90,20))
    for t,x,z,a in V['kiyi']: c=q((x,z)); d.ellipse([c[0]-6,c[1]-6,c[0]+6,c[1]+6],fill=(110,110,110))
ciz(ev,YOL,1000,-690,170,'plan.png',ekc); ciz(ev,YOL,1015,-665,60,'plan_c.png',ekc)
