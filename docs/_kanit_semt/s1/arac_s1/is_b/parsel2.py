import json,math,random,sys
sys.path.insert(0,'/tmp/claude-0/s/977169568003/scratchpad/is_b_ara')
from harita import d,S
x0,z0=d['R'][:2];nx,nz=d['nx'],d['nz'];occ=d['occ'];mah=d['mah'];ad=d['adlar']
P=json.load(open(S+'/is_b_ara/parsel_tur1.json'))
CAM=[(c['e']*.35,-c['n']*.35) for c in json.load(open('/home/user/nothistorygame/docs/_kanit_semt/s1/kamera.json')) if c.get('goz',1.65)<5]
def O(x,z):
    i,j=int((x-x0)//2),int((z-z0)//2);return occ[j*nx+i] if 0<=i<nx and 0<=j<nz else 4
def ic(p,x,z,pay):
    y=math.radians(p[3]);u=(x-p[1])*math.cos(y)-(z-p[2])*math.sin(y);v=(x-p[1])*math.sin(y)+(z-p[2])*math.cos(y)
    return abs(u)<p[4]*3+pay and abs(v)<p[5]*(7.1 if p[0]=='bostan' else 6)/2+pay
seg=[(a,b) for y in d['yol'] for a,b in zip(y['pts'],y['pts'][1:]) if math.dist(a,b)>.5]
def yaw_en(x,z):
    b=None
    for p,q in seg:
        dx,dz=q[0]-p[0],q[1]-p[1];t=max(0,min(1,((x-p[0])*dx+(z-p[1])*dz)/(dx*dx+dz*dz)));m=math.hypot(x-p[0]-t*dx,z-p[1]-t*dz)
        if b is None or m<b[0]:b=(m,math.atan2(-dz,dx))
    return b[1]
BOS=[(-1396,-463,8.5),(-1352,-512,7)]  # barinak avlusu
def uygun(x,z,yaw,c,r):
    A=c*3+.7;B=r*3+.7;n=int(A*2/1.3)+1;m=int(B*2/1.3)+1;cs,sn=math.cos(yaw),math.sin(yaw)
    for a in range(n+1):
        for b in range(m+1):
            u=-A+2*A*a/n;v=-B+2*B*b/m;px,pz=x+u*cs+v*sn,z-u*sn+v*cs
            if O(px,pz)!=0 or any(ic(p,px,pz,1.0)for p in P) or any(math.hypot(px-a_,pz-b_)<3.4 for a_,b_ in CAM) or any(math.hypot(px-q[0],pz-q[1])<q[2]for q in BOS):return False
    return True
rnd=random.Random(5);nok=[]
for j in range(nz):
    for i in range(nx):
        if occ[j*nx+i]==0 and 'Deuteron' in ad[mah[j*nx+i]]:
            x,z=x0+i*2+1,z0+j*2+1
            if -1475<x<-1255 and -640<z<-405:nok.append((x,z))
rnd.shuffle(nok);nok.sort(key=lambda q:0 if math.hypot(q[0]+1331,q[1]+430)<14 else 1)
ek=0
for c,r in((4,3),(3,2),(2,2),(3,1),(2,1)):
    for x,z in nok:
        if any(ic(p,x,z,2)for p in P):continue
        y=yaw_en(x,z)
        for k in(0,90,20,-20,45):
            if uygun(x,z,y+math.radians(k),c,r):
                P.append(['ekin',round(x,2),round(z,2),round(math.degrees(y)+k,1)%360,c,r,'deu']);ek+=1;break
        if ek>34:break
print(ek,[p[1:6]for p in P if math.hypot(p[1]+1331,p[2]+430)<25]);json.dump(P,open(S+'/is_b_ara/parsel.json','w'))
