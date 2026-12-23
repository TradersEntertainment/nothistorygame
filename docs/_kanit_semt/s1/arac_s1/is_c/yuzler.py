import sys,math,json
sys.path.insert(0,'/tmp/claude-0/s/977169568003/scratchpad/is_c_ara');A='/tmp/claude-0/s/977169568003/scratchpad/is_c_ara/'
x0,z0,x1,z1,der=map(float,sys.argv[1:6]);kam=[tuple(map(float,k.split(','))) for k in sys.argv[6:]];sys.argv=['x']
from nokta import *
E=[k for k in json.load(open(A+'ev.json')) if 'k' in k and k['k'][1]>2.4 and k['k'][0]>3 and k['k'][2]>3 and x0<k['o'][0]<x1 and z0<k['o'][2]<z1]
for k in E:
    n=math.hypot(k['x'][0],k['x'][2]);yw=math.atan2(-k['x'][2],k['x'][0])
    for a,w,dd in((0,k['k'][0],k['k'][2]),(180,k['k'][0],k['k'][2]),(90,k['k'][2],k['k'][0]),(-90,k['k'][2],k['k'][0])):
        y=yw+math.radians(a);nx,nz=math.sin(y),math.cos(y);ux,uz=math.cos(y),-math.sin(y)
        cx=k['o'][0]+nx*dd/2;cz=k['o'][2]+nz*dd/2
        # serbest aralıklar
        ok=[]
        t=-w/2+.2
        while t<=w/2-.2:
            f=True
            for v in(min(.3,der),der*.6,der):
                px=cx+ux*t+nx*v;pz=cz+uz*t+nz*v
                if oc(px,pz) not in('bos','avlu') or d(px,pz,.05): f=False;break
            ok.append((t,f));t+=.4
        # en uzun aralık
        best=(0,0,0);s=None
        for q in ok+[(w/2,False)]:
            if q[1]: s=q[0] if s is None else s
            else:
                if s is not None and q[0]-s>best[0]: best=(q[0]-s,s,q[0])
                s=None
        if best[0]<2.6: continue
        m=(best[1]+best[2])/2;mx,mz=cx+ux*m,cz+uz*m
        g=[]
        for i,(kx,kz,ky) in enumerate(kam):
            dx,dz=mx-kx,mz-kz;u=math.hypot(dx,dz);yon=math.degrees(math.atan2(dx,-dz))%360
            if u<32 and dx*nx+dz*nz<0 and abs((yon-ky+180)%360-180)<52: g.append('k%d:%.0fm@%.0f'%(i+1,u,(yon-ky+180)%360-180))
        print('%7.1f %7.1f yaw%4.0f bos%.1f taban%.2f ust%.2f h_onu%.2f %s'%(mx,mz,(math.degrees(y)+180)%360-180,best[0],k['o'][1]-k['k'][1]/2,k['o'][1]+k['k'][1]/2,h(mx+nx,mz+nz),' '.join(g)))
