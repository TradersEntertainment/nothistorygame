import json,struct,sys
import numpy as np
src=open('/tmp/claude-0/s/752809200498/scratchpad/kol_en.py').read().split('for ad in')[0]
exec(src)
for ad in sys.argv[1:]:
    j,acc=oku(R+ad+'.glb'); sk=j['skins'][0]; N=j['nodes']; nm=[N[i].get('name','') for i in sk['joints']]
    ibm=acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); P={n:np.linalg.inv(ibm[k])[:3,3] for k,n in enumerate(nm)}
    V=[];J=[];W=[]
    for n in N:
        if 'mesh' in n and 'skin' in n:
            for p in j['meshes'][n['mesh']]['primitives']:
                a=p['attributes']; V.append(acc(a['POSITION'])); J.append(acc(a['JOINTS_0'])); w=acc(a['WEIGHTS_0']).astype(float); W.append(w/ w.sum(1,keepdims=True))
    V=np.concatenate(V).astype(float);J=np.concatenate(J);W=np.concatenate(W); boy=np.ptp(V,axis=0).max()
    print(ad,'boy',boy,'ext',V.min(0),V.max(0), {k:P[k].round(2).tolist() for k in ('L_Upperarm','L_Forearm','L_Hand','Spine02','Pelvis') if k in P})
    for y in 'LR':
        ua=np.array([n==y+'_Upperarm' or n.startswith(y+'_UpperarmTwist') or n.startswith(y+'_Upperarm') for n in nm]); fa=np.array([n.startswith(y+'_Forearm') for n in nm])
        wu=(W*ua[J]).sum(1); wf=(W*fa[J]).sum(1)
        A=P[y+'_Upperarm'];B2=P[y+'_Forearm']; d=B2-A; L=np.linalg.norm(d); d/=L
        q=V-A; t=np.clip(q@d,0,L); r=np.linalg.norm(q-np.outer(t,d),axis=1)/boy*1.8
        s=(wu+wf)>0.15
        for lo,hi in ((0,.06),(.06,.09),(.09,.12),(.12,.16),(.16,.22),(.22,.6)):
            m=s&(r>=lo)&(r<hi)
            print(y,'r %.2f-%.2f n=%d'%(lo,hi,m.sum()), 'wu ort %.2f wf %.2f'%(wu[m].mean(),wf[m].mean()) if m.any() else '', 'z ort %.2f y ort %.2f'%((V[m]-A)[:,2].mean()/boy*1.8,(V[m]-A)[:,1].mean()/boy*1.8) if m.any() else '')
