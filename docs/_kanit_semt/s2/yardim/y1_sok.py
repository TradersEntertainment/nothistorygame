import json,math,sys,os
import numpy as np
S='/tmp/claude-0/s/545219986531/scratchpad'
J=json.load(open(S+'/izgara/izgara.json')); H=np.fromfile(S+'/izgara/h.bin','<f4').reshape(J['nz'],J['nx'])
def h(x,z):
    from scipy.ndimage import map_coordinates
    return float(map_coordinates(H,[[(z-J['z0'])/2-.5],[(x-J['x0'])/2-.5]],order=1,mode='nearest')[0])
x,z,r=map(float,sys.argv[1:4])
for s in J['sokak']:
    P=[(i,p) for i,p in enumerate(s['pts']) if math.hypot(p[0]-x,p[1]-z)<r]
    if len(P)>1: print(s.get('ad'),{k:v for k,v in s.items() if k not in('ad','pts')},' '.join('(%.1f,%.1f|%.1f)'%(p[0],p[1],h(*p)) for i,p in P))
print('evler'); 
for q in J['ev']:
    if math.hypot(q[0]-x,q[1]-z)<r: print([round(v,1) if isinstance(v,float) else v for v in q], end=' ')
