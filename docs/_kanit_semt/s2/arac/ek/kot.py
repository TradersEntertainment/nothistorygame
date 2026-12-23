import sys; sys.path.insert(0,'/home/user/nothistorygame/docs/_kanit_semt/s2/arac'); a=sys.argv; sys.argv=['x']+a[1:4]
import arsa
from kroki import S as SK,uz
J=arsa.J
x,z,R=map(float,a[1:4]); d=float(a[4]) if len(a)>4 else 4
def ev(px,pz):
    import math
    for e in J['ev']:
        dx,dz=px-e[0],pz-e[1]
        if abs(dx)+abs(dz)<16:
            c,s=math.cos(e[2]),math.sin(e[2]); lx,lz=dx*c-dz*s,dx*s+dz*c
            if abs(lx)<e[4]/2 and abs(lz)<e[5]/2: return True
n=int(2*R/d)+1
print('        '+''.join('%6.0f'%(x-R+i*d) for i in range(n)))
for j in range(n):
    pz=z-R+j*d
    print('%7.0f '%pz+''.join('%5.1f%s'%(arsa.al(arsa.H,x-R+i*d,pz),'#' if any(uz((x-R+i*d,pz),p,q)<=h for p,q,h in SK) else 'e' if ev(x-R+i*d,pz) else ' ') for i in range(n)))
