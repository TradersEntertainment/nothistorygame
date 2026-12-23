# kol_en.py: üst kol ve ön kol yeninin yarıçapı (kemik eksenine uzaklık, ortanca ve p90) / boy; model başına
import json,struct,sys,glob,os
import numpy as np
R='/home/user/nothistorygame/assets/models/g/kadro/'
def oku(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[20+n+8:]
    def acc(i):
        a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]
        dt={5126:np.float32,5123:np.uint16,5121:np.uint8,5125:np.uint32}[a['componentType']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
        o=bv.get('byteOffset',0)+a.get('byteOffset',0); st=bv.get('byteStride',0); sz=np.dtype(dt).itemsize*c
        if st and st!=sz:
            return np.stack([np.frombuffer(B,dt,c,o+k*st) for k in range(a['count'])])
        return np.frombuffer(B,dt,c*a['count'],o).reshape(a['count'],c)
    return j,acc
for ad in sys.argv[1:]:
    j,acc=oku(R+ad+'.glb'); sk=j['skins'][0]; N=j['nodes']; nm=[N[i].get('name','') for i in sk['joints']]
    ibm=acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); P={n:np.linalg.inv(ibm[k])[:3,3] for k,n in enumerate(nm)}
    V=[];J=[];W=[]
    for n in N:
        if 'mesh' in n and 'skin' in n:
            for p in j['meshes'][n['mesh']]['primitives']:
                a=p['attributes']; V.append(acc(a['POSITION'])); J.append(acc(a['JOINTS_0'])); w=acc(a['WEIGHTS_0']).astype(float); W.append(w/ w.sum(1,keepdims=True))
    V=np.concatenate(V).astype(float);J=np.concatenate(J);W=np.concatenate(W); up=np.argmax(np.ptp(V,axis=0)); boy=np.ptp(V[:,up])
    out=[]
    for seg,(a,b) in {'ust':('Upperarm','Forearm'),'on':('Forearm','Hand')}.items():
        for y in 'LR':
            m=np.array([n.startswith(y+'_'+a) for n in nm]); w=(W*m[J]).sum(1); s=w>0.6; A=P[y+'_'+a];B2=P[y+'_'+b]; d=B2-A; L=np.linalg.norm(d); d/=L
            q=V[s]-A; t=q@d; r=np.linalg.norm(q-np.outer(t,d),axis=1); k=(t>0.25*L)&(t<0.8*L)
            out.append('%s_%s %.3f/%.3f'%(seg,y,np.median(r[k])/boy,np.percentile(r[k],90)/boy) if k.any() else '-')
    print('%-20s boy %.2f  '%(ad,boy),'  '.join(out))
