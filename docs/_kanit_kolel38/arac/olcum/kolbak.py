import sys; sys.argv=['x','/dev/null']
src=open('/tmp/claude-0/s/752809200498/scratchpad/mansetbak.py').read().split('L=[ciz')[0]; exec(src)
import collections
for ad in ('kol_tolga','kol_nihat','kol_hikmet','kol_tolga_kaftan'):
    j,acc,B=oku('/home/user/nothistorygame/assets/models/g/kol/iskeletli/'+ad+'.glb')
    for me in j['meshes']:
        for p in me['primitives']:
            V=acc(p['attributes']['POSITION']).astype(float);F=acc(p['indices']).reshape(-1,3); _,ix=np.unique(np.round(V,5),axis=0,return_inverse=True); ix=ix.ravel(); f=ix[F]
            c=collections.Counter(tuple(sorted(e)) for t in f for e in ((t[0],t[1]),(t[1],t[2]),(t[2],t[0])))
            ac=[e for e,n in c.items() if n==1]; P=np.zeros((ix.max()+1,3)); P[ix]=V
            m=np.array([P[list(e)].mean(0) for e in ac]) if ac else np.zeros((0,3))
            print(ad,me.get('name'),'V',len(V),'F',len(F),'boyut',np.ptp(V,axis=0).round(3),'min',V.min(0).round(3),'açık kenar',len(ac), j['materials'][p['material']].get('doubleSided'), j['materials'][p['material']].get('alphaMode'))
            if len(m): print('  açık kenar dağılımı', m.min(0).round(3), m.max(0).round(3))
