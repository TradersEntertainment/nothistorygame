# ev yeri denetimi: python3 ev_nokta.py "x z yaw en_yari arka on"
import sys,math
sys.path.insert(0,'/tmp/claude-0/s/977169568003/scratchpad/is_c_ara')
a=sys.argv[1:];sys.argv=['x']
from nokta import *
for q in a:
    x,z,yw,e,b,f=map(float,q.split());c,s=math.cos(math.radians(yw)),math.sin(math.radians(yw))
    S={};K=set();hs=[]
    u=-e
    while u<=e+.01:
        v=-b
        while v<=f+.01:
            px=x+u*c+v*s;pz=z-u*s+v*c
            o=oc(px,pz);S[o]=S.get(o,0)+1
            K|=set((n) for n in d(px,pz,.15)); hs.append(h(px,pz)); v+=.5
        u+=.5
    print(q,'|',S,K,'h %.2f..%.2f'%(min(hs),max(hs)))
