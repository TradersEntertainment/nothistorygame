import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
import numpy as np, koltuk as K
d=K.kur(sys.argv[1]); T=d['T']; C=d['P'][T].mean(1); im=d['im']; H,G=im.shape[:2]
br=np.array([[i,j,k] for i in range(1,8) for j in range(1,8) for k in range(1,8) if i+j+k==10],float); br/=10
for c,s in ((np.array([.05,.655,.257]),1),(np.array([.05,.655,-.257]),-1)):
    t=np.nonzero(np.linalg.norm(C-c,axis=1)<.055)[0]
    uv=np.einsum('kc,tcd->tkd',br,d['UV'][T[t]]); px=im[(uv[...,1]%1*H).astype(int),(uv[...,0]%1*G).astype(int)].astype(int)
    n=np.cross(d['P'][T[t,1]]-d['P'][T[t,0]],d['P'][T[t,2]]-d['P'][T[t,0]]); n/=np.linalg.norm(n,axis=1)[:,None]
    print('yan',s)
    for i in np.argsort(px.max(2).mean(1)): print(t[i],np.round(C[t[i]],3),'V%.0f min%.0f'%(px[i].max(1).mean(),px[i].max(1).min()),'n',np.round(n[i],2),'uv',np.round(d['UV'][T[t[i]]].mean(0),3))
