import json,math,sys
S='/tmp/claude-0/s/977169568003/scratchpad'
k=[c for c in json.load(open(S+'/is_d_kam.json')) if c['ad']==sys.argv[1]][0]
x,z=k['e']*.35,-k['n']*.35
W,H=960,540
f=1/math.tan(math.radians(k['fov']/2))
yon,eg=math.radians(k['yon']),math.radians(k['egim'])
F=(math.sin(yon)*math.cos(eg),math.sin(eg),-math.cos(yon)*math.cos(eg)); R=(math.cos(yon),0,math.sin(yon))
U=(R[1]*F[2]-R[2]*F[1],R[2]*F[0]-R[0]*F[2],R[0]*F[1]-R[1]*F[0])
print('kam',round(x,1),round(z,1),k)
for a in sys.argv[2:]:
    px,py=map(float,a.split(','))
    u=(px-W/2)/(H/2)/f; v=-(py-H/2)/(H/2)/f
    d=[F[i]+u*R[i]+v*U[i] for i in range(3)]
    if d[1]<0:
        t=k['goz']/-d[1]; print(a,'->',round(x+d[0]*t,1),round(z+d[2]*t,1))
    else: print(a,'gok yonu',round(math.degrees(math.atan2(d[0],-d[2]))%360,1))
