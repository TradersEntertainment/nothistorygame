import sys,math; sys.path.insert(0,'/home/user/nothistorygame/docs/_kanit_semt/s2/arac'); sys.argv=['x','-620','-280','90']
import arsa; from kroki import S,uz
J=arsa.J; n=(0.281,-0.96); u=(0.96,0.281)
def e(x,k): return (x+n[0]*k, -288+(x+640)*.2927+n[1]*k)
EV=[q for q in J['ev'] if math.hypot(q[0]+620,q[1]+280)<110]
def dolu(p,yari):
    for q in EV:
        dx,dz=p[0]-q[0],p[1]-q[1]; c,s=math.cos(q[2]),math.sin(q[2])
        if abs(dx*c-dz*s)<q[4]/2+yari and abs(dx*s+dz*c)<q[5]/2+yari: return 'e'
    if any(uz(p,a,b)<=h+yari*.5 for a,b,h in S): return '#'
    return '.'
for k in (22,19,16,13,10,7,4,-4,-7,-10,-13,-16,-19,-22):
    print('%4d '%k+''.join(dolu(e(x,k),.3) for x in range(-700,-530,2)))
print('     '+''.join('|' if (x%20==0) else ' ' for x in range(-700,-530,2)),'ilk sütun -700')
print([round(arsa.al(arsa.H,*e(x,6)),1) for x in range(-700,-530,20)])
