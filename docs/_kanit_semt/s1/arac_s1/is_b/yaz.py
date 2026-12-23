import json,math,random,sys,re
sys.path.insert(0,'/tmp/claude-0/s/977169568003/scratchpad/is_b_ara')
from harita import d,harita,S
x0,z0=d['R'][:2];nx,nz=d['nx'],d['nz'];occ=d['occ'];mah=d['mah'];ad=d['adlar']
dere=json.load(open(S+'/is_b_ara/dere_son.json'));P=json.load(open(S+'/is_b_ara/parsel.json'))
P=[p for p in P]
SEM=S+'/is_b/scripts/world/ist/semt/'
rnd=random.Random(29)
def O(x,z):
    i,j=int((x-x0)//2),int((z-z0)//2)
    return occ[j*nx+i] if 0<=i<nx and 0<=j<nz else 4
def dd(x,z):
    m=1e9
    for a,b in zip(dere,dere[1:]):
        dx,dz=b[0]-a[0],b[1]-a[1];t=max(0,min(1,((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz+1e-9)))
        m=min(m,math.hypot(x-a[0]-t*dx,z-a[1]-t*dz))
    return m
def ic(p,x,z,pay=0):
    y=math.radians(p[3]);u=(x-p[1])*math.cos(y)-(z-p[2])*math.sin(y);v=(x-p[1])*math.sin(y)+(z-p[2])*math.cos(y)
    pz=7.1 if p[0]=='bostan' else 6.0
    return abs(u)<p[4]*3+pay and abs(v)<p[5]*pz/2+pay
AG=d['agac'];CAM=[(c['e']*.35,-c['n']*.35) for c in json.load(open('/home/user/nothistorygame/docs/_kanit_semt/s1/kamera.json')) if c.get('goz',1.65)<5]
KON=[]   # konmus daireler
def serbest(x,z,r,tarla=True,agp=0.6):
    n=max(8,int(r*4))
    for q in range(n):
        for f in(0,.5,1):
            if O(x+math.cos(q*2*math.pi/n)*r*f,z+math.sin(q*2*math.pi/n)*r*f)!=0:return False
    if dd(x,z)<r+2.6:return False
    if any(math.hypot(x-a,z-b)<r+agp for a,b in AG):return False
    if any(math.hypot(x-a,z-b)<r+3.0 for a,b in CAM):return False
    if any(math.hypot(x-a,z-b)<r+q for a,b,q in KON):return False
    if tarla and any(ic(p,x,z,r+0.4)for p in P):return False
    return True
def yer(x,z,r,en=30,**k):
    b=None
    for a in range(-en,en+1):
        for c in range(-en,en+1):
            m=math.hypot(a,c)
            if m<=en and(b is None or m<b[0])and serbest(x+a,z+c,r,**k):b=(m,x+a,z+c)
    if b:KON.append((b[1],b[2],r));return round(b[1],1),round(b[2],1)
    print('YOK',x,z,r);return None
def evde(x,z,p=.6):
    for q in d['ev']:
        a,b=x-q['c'][0],z-q['c'][1]
        if a*a+b*b>400:continue
        c,s=math.cos(q['yaw']),math.sin(q['yaw'])
        if abs(a*c-b*s)<q['dm'][0]/2+p and abs(a*s+b*c)<q['dm'][2]/2+p:return True
    return False
def cit(lst,secim):
    """parsel kenarlarina cit: secim(p) -> (parca, boy, olasilik)"""
    o=[]
    for p in lst:
        pr,boy,ol=secim(p)
        y=math.radians(p[3]);X=(math.cos(y),-math.sin(y));Z=(math.sin(y),math.cos(y));pz=7.1 if p[0]=='bostan' else 6.0
        A=p[4]*3+1.0;B=p[5]*pz/2+1.0
        for(kn,L,yw)in((( 0,-B),A,0),((0,B),A,180),((-A,0),B,90),((A,0),B,-90)):
            if rnd.random()>ol:continue
            n=int((2*L)//boy)
            if n<2:continue
            ac=rnd.randrange(n)
            for i in range(n):
                if i==ac:continue
                t=-n*boy/2+boy*(i+.5)
                u,v=(t,kn[1]) if kn[0]==0 else(kn[0],t)
                x=p[1]+X[0]*u+Z[0]*v;z=p[2]+X[1]*u+Z[1]*v
                ok=all(O(x+math.cos(y+math.radians(yw))*s,z-math.sin(y+math.radians(yw))*s)==0 for s in(-boy/2,0,boy/2))
                if not ok or dd(x,z)<boy/2+2.4:continue
                if any(evde(x+math.cos(y+math.radians(yw))*s,z-math.sin(y+math.radians(yw))*s)for s in(-boy/2,-boy/4,0,boy/4,boy/2)):continue
                if any(math.hypot(x-a,z-b)<1.1+boy*.35 for a,b in AG):continue
                if any(math.hypot(x-a,z-b)<boy*.5+3 for a,b in CAM):continue
                if any(math.hypot(x-a,z-b)<boy*.5+q for a,b,q in KON):continue
                if any(q is not p and ic(q,x,z,0.6)for q in P):continue
                if any(math.hypot(x-a[1],z-a[2])<boy*.55 for a in o):continue
                pp=pr
                if pr=='bag_kuru60_a':pp=rnd.choice(['bag_kuru60_a','bag_kuru60_a','bag_kuru60_b','bag_kuru60_yikik'])
                o.append([pp,round(x,2),round(z,2),round((p[3]+yw)%360,1),True])
    return o
def bicim(l):
    return '\n'.join('\t'+', '.join(json.dumps(q,ensure_ascii=False) for q in l[i:i+4])+',' for i in range(0,len(l),4))
LY=[p for p in P if 'Lykos' in ad[mah[int((p[2]-z0)//2)*nx+int((p[1]-x0)//2)]]]
DE=[p for p in P if p not in LY]
# ---- Lykos yerleri
YL=[]
def koy(l,parca,x,z,r,yaw=None,kati=True,ol=None,**k):
    q=yer(x,z,r,**k)
    if q:
        e=[parca,q[0],q[1],yaw if yaw is not None else rnd.randrange(360),kati]
        if ol:e.append(ol)
        l.append(e);return q
exec(open(S+'/is_b_ara/yer_lykos.py').read())
def bas(dosya,sablon,al):
    t=open(sablon).read()
    for a,b in al.items():t=t.replace('#%s#'%a,b)
    open(SEM+dosya,'w').write(t)
ps=lambda l:'const PARSEL := [\n'+bicim([p[:6]for p in l])+'\n]'
bas('ozel_lykos.gd',S+'/is_b_ara/ozel_lykos.sablon',{'DERE':'const DERE := [\n'+bicim([list(q)for q in dere]).replace('], [','], [')+'\n]','PARSEL':ps(LY),'YER':bicim(YL)})
exec(open(S+'/is_b_ara/yer_deuteron.py').read())
print('lykos parsel',len(LY),'yer',len(YL),'| deuteron parsel',len(DE),'yer',len(YD))
def ek(dr,Pt,kutu):
    for q in P:
        pz=7.1 if q[0]=='bostan' else 6.0
        kutu((q[1],q[2]),math.radians(q[3]),q[4]*6,q[5]*pz,(0,0,0),{'bostan':(60,45,30),'bag':(120,60,140),'ekin':(220,220,90)}[q[0]])
    dr.line([Pt(*p)for p in dere],fill=(0,120,255),width=8)
    for l in IZ:dr.line([Pt(*q)for q in l],fill=(255,160,0),width=6)
    for q in BAR:kutu((q[0],q[1]),math.radians(q[2]),3,3.3,(255,0,255),(255,0,255))
    for q in YL+YD:
        if q[0].startswith('bag_'):
            b=6.4 if 'kuru' in q[0] else 3
            kutu((q[1],q[2]),math.radians(q[3]),b,.9,(255,255,255),(255,255,255))
        else:
            a=Pt(q[1],q[2]);dr.ellipse([a[0]-6,a[1]-6,a[0]+6,a[1]+6],fill=(255,0,0));dr.text((a[0]+7,a[1]-5),q[0][:14],fill=(255,255,255))
harita(-1700,-640,460,440,4,S+'/is_b_ara/h5.png',ek)
