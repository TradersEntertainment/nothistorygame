import json,math,random,sys
sys.path.insert(0,'/tmp/claude-0/s/977169568003/scratchpad/is_b_ara')
from harita import d,harita,S
x0,z0,w,h=d['R'];nx,nz=d['nx'],d['nz'];occ=d['occ'];H=d['h'];mah=d['mah'];ad=d['adlar']
ALT={'Lykos bostanları':'bostan','Lykos bağları':'bag','Lykos köy mahallesi':'koy','Lykos harabeleri':'harabe','Lykos manastırı':'manastir','Lykos mezarlığı':'mezar','Deuteron':'deu','Deuteron bostanı':'bostan','Deuteron harabeleri':'deuh','sur dibi (Deuteron)':'dip'}
dere=json.load(open(S+'/is_b_ara/dere_son.json'))
def ix(x,z):return int((x-x0)//2),int((z-z0)//2)
serb=[False]*(nx*nz)
def dd(x,z):
    m=1e9
    for a,b in zip(dere,dere[1:]):
        dx,dz=b[0]-a[0],b[1]-a[1];t=max(0,min(1,((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz+1e-9)))
        m=min(m,math.hypot(x-a[0]-t*dx,z-a[1]-t*dz))
    return m
KAPALI=[]   # (x,z,r) bos kalacak yerler
for c in json.load(open('/home/user/nothistorygame/docs/_kanit_semt/s1/kamera.json')):
    if c.get('goz',1.65)<5: KAPALI.append((c['e']*.35,-c['n']*.35,4.5))
for j in range(nz):
    for i in range(nx):
        k=j*nx+i
        if occ[k]==0 and ad[mah[k]] in ALT:
            x,z=x0+i*2+1,z0+j*2+1
            serb[k]=dd(x,z)>4.6 and all(math.hypot(x-q[0],z-q[1])>q[2] for q in KAPALI)
# yol dogrultulari
seg=[]
for y in d['yol']:
    for a,b in zip(y['pts'],y['pts'][1:]):
        if math.dist(a,b)>0.5: seg.append((a,b))
def yaw_en(x,z):
    b=None
    for p,q in seg:
        dx,dz=q[0]-p[0],q[1]-p[1];t=max(0,min(1,((x-p[0])*dx+(z-p[1])*dz)/(dx*dx+dz*dz)))
        m=math.hypot(x-p[0]-t*dx,z-p[1]-t*dz)
        if b is None or m<b[0]:b=(m,math.atan2(-dz,dx))
    return b[1]
PX,PZ=6.0,7.1
def uyar(x,z):
    i,j=ix(x,z)
    return 0<=i<nx and 0<=j<nz and serb[j*nx+i]
def kare(cx,cz,yaw,c,r,pz,pay=0.8):
    """c x r karo: hucre orneklemesi 1 m"""
    A=c*PX/2+pay;B=(r*pz)/2+pay
    n=int(A*2/1.4)+1;m=int(B*2/1.4)+1
    cs,sn=math.cos(yaw),math.sin(yaw);o=[]
    for a in range(n+1):
        u=-A+2*A*a/n
        for b in range(m+1):
            v=-B+2*B*b/m
            o.append((cx+u*cs+v*sn,cz-u*sn+v*cs))
    return o
rnd=random.Random(1453)
P=[]
tohum=[(x0+i*2+1,z0+j*2+1)for j in range(nz)for i in range(nx)if serb[j*nx+i]]
rnd.shuffle(tohum)
HEDEF={'bostan':0.62,'bag':0.6,'koy':0.4,'harabe':0.22,'manastir':0.5,'mezar':0.12,'deu':0.45,'deuh':0.3,'dip':0.3}
from collections import Counter
bos=Counter(ALT[ad[mah[j*nx+i]]]for j in range(nz)for i in range(nx)if serb[j*nx+i]);dolu=Counter()
def tur_sec(a):
    t=rnd.random()
    return {'bostan':'bostan' ,'bag':'bag','koy':'bostan' if t<.65 else('ekin' if t<.8 else 'bag'),'harabe':'bag' if t<.35 else 'ekin','manastir':'bag' if t<.4 else 'bostan','mezar':'bostan','deu':'ekin' if t<.8 else 'bostan','deuh':'ekin','dip':'ekin' if t<.7 else 'bostan'}[a]
for tur in(1,2,3):
    for(x,z)in tohum[:9000 if tur<3 else 16000]:
        i,j=ix(x,z)
        if not serb[j*nx+i]:continue
        a=ALT[ad[mah[j*nx+i]]]
        if dolu[a]*4>HEDEF[a]*bos[a]*4:continue
        T=tur_sec(a);pz=PZ if T=='bostan' else 6.0
        mc,mr={1:(8,5),2:(5,3),3:(3,2)}[tur]
        mnc,mnr={1:(5,3),2:(3,2),3:(2,1)}[tur]
        yaw=yaw_en(x,z)+(math.pi/2 if rnd.random()<.3 else 0)
        c,r=mnc,mnr
        if not all(uyar(*q)for q in kare(x,z,yaw,c,r,pz)):continue
        cx,cz=x,z
        # kenar kenar buyut
        cs,sn=math.cos(yaw),math.sin(yaw);b=True
        while b:
            b=False
            for yon in rnd.sample([(1,0),(-1,0),(0,1),(0,-1)],4):
                if yon[0] and c<mc:
                    q=(cx+yon[0]*PX/2*cs,cz-yon[0]*PX/2*sn)
                    if all(uyar(*t)for t in kare(q[0],q[1],yaw,c+1,r,pz)):cx,cz=q;c+=1;b=True
                if yon[1] and r<mr:
                    q=(cx+yon[1]*pz/2*sn,cz+yon[1]*pz/2*cs)
                    if all(uyar(*t)for t in kare(q[0],q[1],yaw,c,r+1,pz)):cx,cz=q;r+=1;b=True
        P.append([T,round(cx,2),round(cz,2),round(math.degrees(yaw)%360,1),c,r,a])
        for t in kare(cx,cz,yaw,c,r,pz,1.6):
            i,j=ix(*t);k=j*nx+i
            if serb[k]:serb[k]=False;dolu[ALT[ad[mah[k]]]]+=1
print(len(P),Counter(p[0]for p in P),'karo',{t:sum(p[4]*p[5]for p in P if p[0]==t)for t in('bostan','bag','ekin')})
print({a:(bos[a],round(dolu[a]/max(1,bos[a]),2))for a in bos})
json.dump(P,open(S+'/is_b_ara/parsel.json','w'))
def ek(dr,Pt,kutu):
    for T,cx,cz,yaw,c,r,a in P:
        pz=PZ if T=='bostan' else 6.0
        kutu((cx,cz),math.radians(yaw),c*PX,r*pz,(0,0,0),{'bostan':(60,45,30),'bag':(120,60,140),'ekin':(220,220,90)}[T])
    dr.line([Pt(*p)for p in dere],fill=(0,120,255),width=8)
if __name__=='__main__': harita(-1730,-640,500,450,4,S+'/is_b_ara/h4.png',ek)
