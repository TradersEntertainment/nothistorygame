import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from dirsek_olc import *
j,bn=yukle(sys.argv[1]); sk=j['skins'][0]; ad=[j['nodes'][k]['name'] for k in sk['joints']]; ib=acc(j,bn,sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
bas={ad[i]:np.linalg.inv(ib[i])[:3,3] for i in range(len(ad))}
print(len(ad),'skins',len(j['skins']),'mesh',[(m.get('name'),len(m['primitives']),list(m['primitives'][0]['attributes'])) for m in j['meshes']], 'anim',len(j.get('animations',[])), j.get('extensionsUsed'))
for y in 'LR':
    U,F,H=bas[y+'_Upperarm'],bas[y+'_Forearm'],bas[y+'_Hand']; L=np.linalg.norm(H-F); au=(F-U)/np.linalg.norm(F-U); ax=(H-F)/L; am=(au+ax)/np.linalg.norm(au+ax)
    for a in ad:
        if a.startswith(y+'_') and 'arm' in a: print(a, 't=%.2f'%((bas[a]-F)@ax/L), 'yan=%.3f'%np.linalg.norm(np.cross(bas[a]-F,ax)))
    A=j['meshes'][0]['primitives'][0]['attributes']; P=acc(j,bn,A['POSITION']); J=acc(j,bn,A['JOINTS_0']); W=acc(j,bn,A['WEIGHTS_0']).astype(float); W/=W.sum(1,keepdims=True)
    s=(P-F)@am/L; r=np.linalg.norm((P-F)-np.outer((P-F)@am,am),axis=1)/L
    kol=np.zeros(len(P))
    for i,a in enumerate(ad):
        if a.startswith(y+'_') and ('arm' in a or 'Hand' in a): kol+=((J==i)*W).sum(1)
    for a0 in np.arange(-0.6,0.6,0.1):
        m=(s>=a0)&(s<a0+.1)&(r<.7)&(kol>.4)
        if m.sum(): print('%.1f n=%d r=%.2f kol=%.2f'%(a0,m.sum(),r[m].mean(),kol[m].mean()),{a:round(((J[m]==i)*W[m]).sum(1).mean(),2) for i,a in enumerate(ad) if ((J[m]==i)*W[m]).sum(1).mean()>.01})
