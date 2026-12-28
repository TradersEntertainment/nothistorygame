import sys; sys.path.insert(0,'C:/oyun/ot/tests/_cevre/kadro_arac'); from kisi_atlas import *
from scipy.interpolate import griddata
j,b=oku(sys.argv[1]); a=j['meshes'][0]['primitives'][0]['attributes']; W=acc(j,b,a['WEIGHTS_0']).astype('f8'); W/=np.maximum(W.sum(1,keepdims=True),1e-9); J=acc(j,b,a['JOINTS_0']).astype(int); ad=[j['nodes'][k].get('name') for k in j['skins'][0]['joints']]; P=acc(j,b,a['POSITION']).astype('f8')
w=(W*np.isin(J,[ad.index('Jaw'),ad.index('DudakAlt')])).sum(1); q=(P[:,0]>.03)&(abs(P[:,2])<.06)&(P[:,1]>.79)&(P[:,1]<.88)
S=np.arange(-.045,.0451,.0075); T=np.arange(.02,-.0551,-.005); g=griddata(P[q][:,[2,1]]-[.0004,.8444],w[q],(S[None],T[:,None]),method='linear')
print('t\\s   '+' '.join('%5.1f'%(s*1e3) for s in S))
for t,r in zip(T,g): print('%5.1f  '%(t*1e3)+' '.join('%5.2f'%x for x in r))
