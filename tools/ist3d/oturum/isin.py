# isin.py kam x,y [x,y…]: pikselin arkasındaki kit üçgenleri (yakından uzağa ilk 4)
import sys,json,glob; sys.path.insert(0,__import__("os").path.dirname(__import__("os").path.dirname(__import__("os").path.dirname(__import__("os").path.dirname(__import__("os").path.abspath(__file__)))))+"/tools/ist3d")
import numpy as np
from i3d import oku
from PIL import Image
S=__import__("os").environ["IST3D_S"]+"/"
KAM={1:None,3:((3.6,1.62,-4.65),(4.1,1.5,-4.25)),6:((2.2,1.62,-7.6),(4.4,.15,-4.9))}
import re
for l in open(__import__("os").path.dirname(__import__("os").path.dirname(__import__("os").path.dirname(__import__("os").path.dirname(__import__("os").path.abspath(__file__)))))+"/tests/_ist/ist3d_kare.gd"):
    m=re.match(r'\s*(\d): \["(\w+)", Vector3\(([^)]*)\), Vector3\(([^)]*)\)',l)
    if m: KAM[int(m[1])]=(eval("("+m[3]+")"),eval("("+m[4]+")"))
_g=__import__("os").environ.get("GOZ")
if _g: _v=eval("("+_g+")"); KAM[9]=(_v[:3],_v[3:])
k=int(sys.argv[1]); fov=float(__import__("os").environ.get("FOV","70"))
o,h=map(np.array,KAM[k]); o=o.astype(float); f=(h-o)/np.linalg.norm(h-o); r=np.cross(f,[0,1,0]); r/=np.linalg.norm(r); u=np.cross(r,f)
t=np.tan(np.radians(fov/2))
plan=json.load(open(S+"ara10/plan.json"))["dugum"]
AG=[]
for d in plan:
    if d["golge"] or d["ad"].endswith(("_k1","_k2")): continue
    AG.append((d["ad"],oku(S+"ara10/"+d["ad"]+".i3d")))
for a in sys.argv[2:]:
    x,y=map(float,a.split(",")); D=f+r*((x+.5)/960-1)*t*16/9+u*(1-(y+.5)/540)*t; D/=np.linalg.norm(D)
    H=[]
    for ad,g in AG:
        T=g["P"][g["I"]].astype(float); e1=T[:,1]-T[:,0]; e2=T[:,2]-T[:,0]; p=np.cross(D,e2); de=(e1*p).sum(1); de[abs(de)<1e-12]=1e-12
        s=o-T[:,0]; U=(s*p).sum(1)/de; q=np.cross(s,e1); V=(D*q).sum(1)/de; L=(e2*q).sum(1)/de
        for i in np.where((U>=0)&(V>=0)&(U+V<=1)&(L>.05))[0]:
            v=g["I"][i]; w=np.array([1-U[i]-V[i],U[i],V[i]]); O=int(g["O"][v[0]])
            H.append((L[i],ad,i,O&31,(O>>5)&127,(O>>12)&63,(w@g["C"][v]).round(),(o+D*L[i]).round(3),(w@g["N"][v]).round(2),"on" if de[i]<0 else "arka"))
    H.sort(key=lambda q:q[0]); print("piksel",a)
    for q in H[:5]: print("   %.2f m %s üç=%d kat=%d pal=%d nem=%d renk=%s yer=%s N=%s %s"%q)
