#!/usr/bin/env python3
"""bak.py cikti.jpg yaw(derece) parca … : yan yana önizleme (yazılım çizici)"""
import subprocess,sys,struct,os
import numpy as np
from PIL import Image,ImageDraw
Y='/tmp/claude-0/s/545219986531/scratchpad/y4/'
out,yaw,P=sys.argv[1],float(sys.argv[2]),sys.argv[3:]
def kutu(ad):
    b=open(Y+'r/'+ad+'.bin','rb').read(); n,=struct.unpack_from('i',b,0); o=4; lo=np.full(3,1e9); hi=-lo
    for _ in range(n):
        nv,ni=struct.unpack_from('ii',b,o+16); o+=24; v=np.frombuffer(b,np.float32,12*nv,o).reshape(-1,12)[:,:3]; lo=np.minimum(lo,v.min(0)); hi=np.maximum(hi,v.max(0)); o+=48*nv+4*ni
    return lo,hi
K=[kutu(p) for p in P]; t=np.radians(yaw); R=[]
x=0; A=[]; mx=0
for p,(lo,hi) in zip(P,K):
    e=hi-lo; w=abs(e[0]*np.cos(t))+abs(e[2]*np.sin(t)); c=(lo+hi)/2
    A+=[Y+'r/'+p+'.bin',str(x+w/2-(c[0]*np.cos(t)+c[2]*np.sin(t))),'0',str(-(-c[0]*np.sin(t)+c[2]*np.cos(t))),str(yaw)]; R.append(x+w/2); x+=w*1.06+.25; mx=max(mx,hi[1])
fov=28; W,H=1500,900; asp=W/H; d=max(x/2/np.tan(np.radians(fov/2))/asp, mx*.62/np.tan(np.radians(fov/2)))*1.12+3
cam=[x/2,mx*.45+d*.22,d,x/2,mx*.42,0,fov,-35,42]
subprocess.run([Y+'ras',str(W),str(H),Y+'t.ppm']+[str(q) for q in cam]+A,check=True,env={**os.environ,'RK':Y})
Image.open(Y+'t.ppm').save(out,quality=88); print(out)
