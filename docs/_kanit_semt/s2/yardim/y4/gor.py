#!/usr/bin/env python3
"""gor.py kamera.json anahtar[,…] ozel[,…] [g1,g2,t60] → on/<anahtar>_<kare>.jpg ; arazi + kalan eski evler ve sur kutuları + dökülen ozel sahneleri"""
import json,sys,os,struct,subprocess,math
import numpy as np
from PIL import Image
Y='/tmp/claude-0/s/545219986531/scratchpad/y4/'; IZ='/tmp/claude-0/s/545219986531/scratchpad/izgara/'
J=json.load(open(IZ+'izgara.json')); nx,nz,x0,z0,G=J['nx'],J['nz'],J['x0'],J['z0'],2.0
H=np.fromfile(IZ+'h.bin','<f4').reshape(nz,nx).astype(float); occ=np.fromfile(IZ+'occ.bin',np.uint8).reshape(nz,nx); C=None
def h(x,z):
    i=(x-x0)/G-.5; j=(z-z0)/G-.5; a=int(i); b=int(j); f=i-a; g=j-b
    return (H[b,a]*(1-f)+H[b,a+1]*f)*(1-g)+(H[b+1,a]*(1-f)+H[b+1,a+1]*f)*g
def yaz(ad,V,I):
    V=np.asarray(V,np.float32); I=np.asarray(I,np.int32)
    open(ad,'wb').write(struct.pack('i',1)+b'zemin'.ljust(16)+struct.pack('ii',len(V),len(I))+V.tobytes()+I.tobytes())
def cevre(cx,cz,r):
    global C
    V=[];I=[]
    def dort(P,n,c):
        k=len(V)
        for p in P: V.append([*p,*n,0,0,*c,0,0])
        I.extend([k,k+1,k+2,k,k+2,k+3])
    a0=max(0,int((cx-r-x0)/G)); a1=min(nx-2,int((cx+r-x0)/G)); b0=max(0,int((cz-r-z0)/G)); b1=min(nz-2,int((cz+r-z0)/G))
    for b in range(b0,b1):
        for a in range(a0,a1):
            P=[(x0+(a+.5+d[0])*G,H[b+d[1],a+d[0]]-.12,z0+(b+.5+d[1])*G) for d in ((0,1),(1,1),(1,0),(0,0))]
            n=np.array([-(H[b,a+1]-H[b,a])/G,1,-(H[b+1,a]-H[b,a])/G]); n/=np.linalg.norm(n)
            dort(P,n,(.30,.27,.22) if occ[b,a]==1 else (.36,.28,.17))
    dort([(cx-600,0,cz+600),(cx+600,0,cz+600),(cx+600,0,cz-600),(cx-600,0,cz-600)],(0,1,0),(.10,.17,.20))
    def kutu(p,y0,y1,c,ust):
        m=np.mean(p,0)
        for i in range(len(p)):
            A=p[i];B=p[(i+1)%len(p)]; L=math.dist(A,B)
            if L<.05: continue
            n=np.array([-(B[1]-A[1])/L,0,(B[0]-A[0])/L])
            if n[0]*(A[0]-m[0])+n[2]*(A[1]-m[1])<0: n=-n
            dort([(A[0],y0,A[1]),(B[0],y0,B[1]),(B[0],y1,B[1]),(A[0],y1,A[1])],n,c)
        dort([(q[0],y1,q[1]) for q in p],(0,1,0),ust)
    for e in J['ev']:
        x,z,yw,_,w,d=e[:6]
        if math.hypot(x-cx,z-cz)>r: continue
        c,s=math.cos(yw),math.sin(yw); p=[(x+a*c+b*s,z-a*s+b*c) for a,b in ((-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2))]
        kutu(p,min(h(*q) for q in p)-.5,max(h(*q) for q in p)+5.5,(.42,.36,.27),(.40,.16,.09))
    if C is None: C=json.load(open(IZ+'carp.json'))
    gor=set()
    for L in C.values():
        for k in L:
            ad=k.get('ad','')
            if 'suru' not in ad and 'MarmaraSur' not in ad: continue
            if len(k['p'])<4 or math.hypot(k['p'][0][0]-cx,k['p'][0][1]-cz)>r: continue
            q=[tuple(p) for p in k['p'][:4]]; t=(round(q[0][0],1),round(q[0][1],1),round(k['y'][1],1))
            if t in gor: continue
            gor.add(t); kutu(q,k['y'][0],k['y'][1],(.40,.34,.25),(.40,.34,.25))
    return V,I
K=json.load(open(sys.argv[1])); kareler=(sys.argv[4] if len(sys.argv)>4 else 'g1,g2,t60').split(',')
liste=''
for o in sys.argv[3].split(','):
    for s in open(Y+'sahne/%s.txt'%o):
        p,r_=s.split(' ',1); liste+=Y+'sahne/ag/'+p+'.bin '+r_
for an in sys.argv[2].split(','):
    for kr in kareler:
        k=K[an].get(kr)
        if not k: continue
        w=lambda a,b: (a,b) if 'x' in k else (a*.35,-b*.35)
        x,z=(k['x'],k['z']) if 'x' in k else (k['e']*.35,-k['n']*.35); y=max(h(x,z),0)+k.get('h',1.7)
        if 'bak' in k and len(k['bak'])==3: tx,ty,tz=k['bak']
        elif 'bak' in k: tx,tz=w(*k['bak']); ty=max(h(tx,tz),0)+k.get('bak_h',4)
        else: a=math.radians(k['yon']); tx,ty,tz=x+math.sin(a)*10,y+math.tan(math.radians(k.get('egim',1)))*10,z-math.cos(a)*10
        V,I=cevre(tx if k.get('h',1.7)>20 else x,tz if k.get('h',1.7)>20 else z,120); yaz(Y+'zemin.bin',V,I)
        subprocess.run([Y+'ras2','1200','675',Y+'t2.ppm']+[str(q) for q in (x,y,z,tx,ty,tz,k.get('fov',70))],input=(Y+'zemin.bin 1 0 0 0 1 0 0 0 1 0 0 0\n'+liste).encode(),check=True,env={**os.environ,'RK':Y})
        Image.open(Y+'t2.ppm').save(Y+'on/%s_%s.jpg'%(an,kr),quality=86); print(an,kr)
