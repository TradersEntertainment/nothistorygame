import json
d=json.load(open('/tmp/claude-0/s/977169568003/scratchpad/is_d_veri.json'))['eser']['buyuk_saray']['carp']
alt=[];ust=[];bah=[]
for x in d:
    if x[0]!='k': continue
    b,p,r=x[1],x[2],int(round(x[3][1]))%180
    if b[0]==1.1: alt.append([p[0],p[2],b[1],b[2],r])
    elif b[0]==1.056: ust.append([p[0],p[2],p[1]+b[1]/2,b[2],r,0])
    elif b[0]==.48: bah.append([p[0],p[2],p[1]+b[1]/2,b[2],r])
# alt duvarın üstünde parça olmayan (kapı üstü alçak) aralıklar: alt boyunca örtülmeyen dilim
D=[u[:5] for u in ust]
for a in alt:
    ek=1 if a[4]==90 else 0
    c0=a[0] if ek else a[1]; sabit=a[1] if ek else a[0]
    ar=[]
    for u in ust:
        if u[4]!=a[4]: continue
        cu=u[0] if ek else u[1]; su=u[1] if ek else u[0]
        if abs(su-sabit)<.05 and abs(cu-c0)<a[3]/2+.1: ar.append((cu-u[3]/2,cu+u[3]/2))
    ar.sort(); s=c0-a[3]/2; 
    for q in ar+[(c0+a[3]/2,)*2]:
        if q[0]-s>.45: D.append([(s+q[0])/2 if ek else a[0], a[1] if ek else (s+q[0])/2, .1+a[2], round(q[0]-s,3), a[4]])
        s=max(s,q[1])
D=[[round(v,3) for v in a] for a in D]
print(len(D)); print('const DUVAR := '+json.dumps(D)); print('const BAHCE := '+json.dumps(bah))
