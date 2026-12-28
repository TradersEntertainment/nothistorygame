import sys; sys.path.insert(0,'C:/oyun/ot/tests/_cevre/kadro_arac'); from kisi_atlas import *
j,b=oku('yeni_ag.glb'); a0=j['meshes'][0]['primitives'][0]['attributes']; a1=j['meshes'][1]['primitives'][0]['attributes']
def al(a): 
    w=acc(j,b,a['WEIGHTS_0']).astype('f8'); print('agirlik tipi',j['accessors'][a['WEIGHTS_0']]['componentType'],w.max()); w/=w.sum(1,keepdims=True); return acc(j,b,a['POSITION']).astype('f8'),acc(j,b,a['JOINTS_0']).astype(int),w
P,J,W=al(a0); Q,K,V=al(a1); sk=j['skins'][0]['joints']; ad=[j['nodes'][k].get('name') for k in sk]; jw=ad.index('Jaw'); n0=j['extras']['agiz35']['eski_kose']; print(len(P),n0,len(P)-n0)
R=P[n0:]; from scipy.spatial import cKDTree; d,i=cKDTree(Q).query(R); print('yer farki',d.max())
f=lambda J,W: np.array([[W[r][J[r]==k].sum() for k in range(len(ad))] for r in range(len(J))])
w0=f(J[n0:],W[n0:]); 
for r in range(len(R)):
    q=np.nonzero(np.linalg.norm(Q-R[r],axis=1)<1e-6)[0]; w1=f(K[q],V[q]); e=np.abs(w1-w0[r]).max()
    if e>.01: print(r,R[r].round(4),'fark',e.round(3),{ad[k]:w0[r][k].round(2) for k in np.nonzero(w0[r])[0]},{ad[k]:w1[0][k].round(2) for k in np.nonzero(w1[0])[0]})
print('halka agirlik ozeti'); 
from collections import defaultdict
s=defaultdict(float)
for r in range(len(R)):
    for k in np.nonzero(w0[r])[0]: s[ad[k]]=max(s[ad[k]],w0[r][k])
print(dict(s))
for r in range(len(R)):
    if abs(R[r][1]-.8444)<.012 and abs(R[r][2])>.02: print(R[r].round(4),{ad[k]:w0[r][k].round(2) for k in np.nonzero(w0[r])[0]})
