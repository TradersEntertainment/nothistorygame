import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np,struct,glob,os
from glb import oku
from scipy.spatial import cKDTree
S='/tmp/claude-0/s/986356826775/scratchpad'; K='/home/user/nothistorygame/assets/models/g/kadro/'
def acc(j,b,i):
    a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]; n={'VEC2':2,'VEC3':3}[a['type']]; t={5126:'f4',5123:'u2',5121:'u1'}[a['componentType']]
    o=bv.get('byteOffset',0)+a.get('byteOffset',0); st=bv.get('byteStride',0) or n*int(t[1]); r=np.frombuffer(bytes(b[o:o+st*a['count']]),np.uint8)
    r=np.lib.stride_tricks.as_strided(r,(a['count'],n*int(t[1])),(st,1)).copy().view('<'+t).astype(float); 
    return r/({'u2':65535,'u1':255}.get(t,1) if a.get('normalized') else 1)
for x in ([a.split()[0] for a in open(S+'/sira.txt')] if len(sys.argv)<2 else sys.argv[1].split(',')):
    m=olc.yukle(S+'/poz2',x); j,b=oku(K+x+'.glb'); p=j['meshes'][0]['primitives'][0]['attributes']; P=acc(j,b,p['POSITION']); U=acc(j,b,p['TEXCOORD_0'])
    d,i=cKDTree(np.c_[P,U]).query(np.c_[m.V,m.UV]) if hasattr(m,'UV') else (np.array([9.]),0)
    if np.mean(d<2e-3)<.9: print(x,'eşleşen %.2f'%np.mean(d<2e-3), 'yalnız yer %.2f'%np.mean(cKDTree(P).query(m.V)[0]<1e-3), P.shape,m.V.shape)
print('bitti')
