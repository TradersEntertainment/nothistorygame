import sys; sys.argv=[sys.argv[0]]+sys.argv[1:]
import json,math
C=json.load(open('/tmp/claude-0/s/545219986531/scratchpad/izgara/carp.json')); J=json.load(open('/tmp/claude-0/s/545219986531/scratchpad/izgara/izgara.json'))
E={q[0]:q for q in J['eser']}
for a in sys.argv[1:]:
    a,_,R=a.partition(':'); R=float(R or 26)
    q=E[a]; cx,cy,cz,yaw=q[1],q[2],q[3],q[4]; c,s=math.cos(yaw),math.sin(yaw); print(f"== {a} ({cx:.1f},{cy:.2f},{cz:.1f}) yaw={math.degrees(yaw):.1f}")
    L=set()
    for k in C.get(a,[]):
        P=[((x-cx)*c-(z-cz)*s,(x-cx)*s+(z-cz)*c) for x,z in k['p']]
        x0,x1,z0,z1=min(p[0] for p in P),max(p[0] for p in P),min(p[1] for p in P),max(p[1] for p in P)
        if max(abs(x0),abs(x1),abs(z0),abs(z1))<R and k['y'][1]-cy>.4: L.add((round(x0,1),round(x1,1),round(z0,1),round(z1,1),round(k['y'][0]-cy,1),round(k['y'][1]-cy,1)))
    for l in sorted(L,key=lambda l:-(l[1]-l[0])*(l[3]-l[2]))[:28]: print("  x %s..%s z %s..%s y %s..%s"%l)
