import json,math,sys
S='/tmp/claude-0/s/545219986531/scratchpad'
C=json.load(open(S+'/izgara/carp.json'))
ad,cx,cz,yaw=sys.argv[1],*map(float,sys.argv[2:5]); seen=set()
for a,kl in C.items():
    for k in kl:
        if ad not in str(k.get('ad','')): continue
        c,s=math.cos(yaw),math.sin(yaw); p=k['p']
        L=[((q[0]-cx)*c-(q[1]-cz)*s,(q[0]-cx)*s+(q[1]-cz)*c) for q in p]
        b=[min(l[0] for l in L),min(l[1] for l in L),max(l[0] for l in L),max(l[1] for l in L)]
        t=tuple(round(v,2) for v in b+list(k['y']))
        if t in seen: continue
        seen.add(t); print('x %.2f..%.2f z %.2f..%.2f y %.2f..%.2f'%(t[0],t[2],t[1],t[3],t[4],t[5]))
