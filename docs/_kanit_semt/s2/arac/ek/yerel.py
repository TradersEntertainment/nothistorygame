import json,math,sys
C=json.load(open('/tmp/claude-0/s/545219986531/scratchpad/izgara/carp.json')); J=json.load(open('/tmp/claude-0/s/545219986531/scratchpad/izgara/izgara.json'))
E={q[0]:q for q in J['eser']}
for a in sys.argv[1:]:
    q=E[a]; cx,cy,cz,yaw=q[1],q[2],q[3],q[4]; c,s=math.cos(yaw),math.sin(yaw)
    print(f"== {a} merkez=({cx:.1f},{cy:.2f},{cz:.1f}) yaw={math.degrees(yaw):.1f} r={q[5]:.1f}")
    L=[]
    for k in C.get(a,[]):
        P=[]
        for x,z in k['p']:
            dx,dz=x-cx,z-cz; P.append((dx*c-dz*s, dx*s+dz*c))
        x0,x1,z0,z1=min(p[0] for p in P),max(p[0] for p in P),min(p[1] for p in P),max(p[1] for p in P)
        L.append((round(k['y'][0]-cy,1),round(k['y'][1]-cy,1),round(x0,1),round(x1,1),round(z0,1),round(z1,1)))
    L=sorted(set(L),key=lambda l:-(l[3]-l[2])*(l[5]-l[4]))
    for l in L[:int(__import__("os").environ.get("N","26"))]: print(f"  y {l[0]}..{l[1]}  x {l[2]}..{l[3]}  z {l[4]}..{l[5]}")
