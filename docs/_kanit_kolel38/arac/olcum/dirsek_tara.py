import sys,glob,os; sys.path.insert(0,'/home/user/nothistorygame/tools/model')
import numpy as np
from glb import oku,acc
S=[]
for p in sorted(glob.glob('/home/user/nothistorygame/assets/models/g/kadro/*.glb')):
    j,b=oku(p)
    if not j.get('skins'): continue
    sk=j['skins'][0]; ad=[j['nodes'][k].get('name','') for k in sk['joints']]
    if 'L_Forearm' not in ad: continue
    ib=acc(j,b,sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float); bas={n:np.linalg.inv(ib[i])[:3,3] for i,n in enumerate(ad)}
    r=[]
    for y in ('L_','R_'):
        U,F,H=bas[y+'Upperarm'],bas[y+'Forearm'],bas[y+'Hand']; L=np.linalg.norm(H-F); au=(F-U)/np.linalg.norm(F-U); ax=(H-F)/L; am=au+ax; am/=np.linalg.norm(am)
        kemer=[i for i,a in enumerate(ad) if a.startswith(y) and ('Upperarm' in a or 'Forearm' in a)]
        en=0
        for m in j['meshes']:
            for pr in m['primitives']:
                A=pr['attributes']
                if 'JOINTS_0' not in A: continue
                P=acc(j,b,A['POSITION']).astype(float); J=acc(j,b,A['JOINTS_0']); W=acc(j,b,A['WEIGHTS_0']).astype(float)
                if W.max()>2: W/=W.sum(1,keepdims=True)
                k=(np.isin(J,kemer)*W).sum(1)>.6
                T=acc(j,b,pr['indices']).reshape(-1,3).astype(int); E=np.vstack([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]])
                s=(P-F)@am/L
                e=E[k[E].all(1)&(abs(s[E])<.6).all(1)&(np.sign(s[E[:,0]])!=np.sign(s[E[:,1]]))]
                ds=abs(s[e[:,0]]-s[e[:,1]]); en=max(en,np.percentile(ds,75) if len(ds) else 0)
        r.append(en)
    S.append((max(r),os.path.basename(p),r))
for x in sorted(S,reverse=True): print('%.2f %s %s'%(x[0],x[1],['%.2f'%v for v in x[2]]))
