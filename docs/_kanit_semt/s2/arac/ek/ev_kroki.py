import sys,math; a=sys.argv; sys.path.insert(0,'/home/user/nothistorygame/docs/_kanit_semt/s2/arac'); sys.argv=['x']+a[1:4]
import json,os; from kroki import S,uz,J
x,z,R=map(float,a[1:4])
EV=[q for q in J['ev'] if math.hypot(q[0]-x,q[1]-z)<R*1.5+9]
def c(px,pz):
    for q in EV:
        dx,dz=px-q[0],pz-q[1]; co,s=math.cos(q[2]),math.sin(q[2])
        if abs(dx*co-dz*s)<q[4]/2 and abs(dx*s+dz*co)<q[5]/2: return 'e'
    if any(uz((px,pz),p,q)<=h for p,q,h in S): return '#'
    return '.'
n=int(R)
print('sol x=%.0f, sütun 2 m'%(x-R))
for j in range(n+1): print('%7.0f '%(z-R+2*j)+''.join(c(x-R+2*i,z-R+2*j) for i in range(n+1)))
