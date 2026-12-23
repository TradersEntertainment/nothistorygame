import json,math,sys
import numpy as np
S='/tmp/claude-0/s/977169568003/scratchpad'
sys.path.insert(0,S+'/is_b_ara')
from harita import d
from PIL import Image
im=np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(int)
r,g,b=im[...,0],im[...,1],im[...,2]
m=(g>120)&(g-r>25)&(g-b>45)
l=np.zeros(m.shape,int);n=0;L=[]
for y,x in zip(*np.where(m)):
    if l[y,x]:continue
    n+=1;st=[(y,x)];l[y,x]=n;o=[]
    while st:
        a,c=st.pop();o.append((a,c))
        for u,v in((a+1,c),(a-1,c),(a,c+1),(a,c-1)):
            if 0<=u<m.shape[0] and 0<=v<m.shape[1] and m[u,v] and not l[u,v]:l[u,v]=n;st.append((u,v))
    L.append(o)
L.sort(key=len,reverse=True)
K=[c for c in json.load(open(S+'/is_b_ara/kam1.json')) if c['ad']==sys.argv[2]][0];ex,ez=K['e']*.35,-K['n']*.35
nx=d['nx'];x0,z0=d['R'][:2];h=np.array(d['h']).reshape(-1)
def H(x,z):
    i=int((z-z0)//2)*nx+int((x-x0)//2)
    return float(h[i]) if 0<=i<len(h) else 0
Y=H(ex,ez)+K['goz'];f=math.tan(math.radians(K['fov']/2));eg=math.radians(K['egim']);yo=math.radians(K['yon'])
def izd(px,py):
    u=(px-480)/270*f;v=-(py-270)/270*f
    fw=(math.sin(yo)*math.cos(eg),math.sin(eg),-math.cos(yo)*math.cos(eg));rt=(math.cos(yo),0,math.sin(yo));up=(-math.sin(yo)*math.sin(eg),math.cos(eg),math.cos(yo)*math.sin(eg))
    D=[fw[i]+rt[i]*u+up[i]*v for i in range(3)];t=20
    while t<700 and Y+D[1]*t>H(ex+D[0]*t,ez+D[2]*t):t+=.5
    return ex+D[0]*t,ez+D[2]*t,t
for o in L[:6]:
    a=np.array(o);py,px=a.mean(0);c=im[a[:,0],a[:,1]].mean(0).astype(int);dolu=len(o)/((np.ptp(a[:,0])+1)*(np.ptp(a[:,1])+1))
    x,z,t=izd(px,py)
    q=sorted((round(math.hypot(q['c'][0]-x,q['c'][1]-z),1),q['tur'],q['alan']) for q in d['doku'])[:2]
    print(len(o),(int(px),int(py)),'dolu %.2f'%dolu,'std',im[a[:,0],a[:,1]].std(0).astype(int),c,'yer %.0f %.0f uz %.0f'%(x,z,t),q)
