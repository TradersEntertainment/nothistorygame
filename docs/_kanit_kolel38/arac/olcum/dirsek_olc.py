import json,struct,sys,numpy as np
def yukle(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[20+n+8:]
    return j,bn
CT={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(j,bn,i):
    a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]; o=bv.get('byteOffset',0)+a.get('byteOffset',0); c=NC[a['type']]; d=np.dtype(CT[a['componentType']]); st=bv.get('byteStride',d.itemsize*c)
    if st==d.itemsize*c: return np.frombuffer(bn,d,a['count']*c,o).reshape(-1,c)
    return np.stack([np.frombuffer(bn,d,c,o+k*st) for k in range(a['count'])])
def dunya(j):
    n=j['nodes']; par={c:i for i,x in enumerate(n) for c in x.get('children',[])}
    def loc(x):
        if 'matrix' in x: return np.array(x['matrix']).reshape(4,4).T
        m=np.eye(4); q=x.get('rotation',[0,0,0,1]); a,b_,c,d=q
        R=np.array([[1-2*(b_*b_+c*c),2*(a*b_-c*d),2*(a*c+b_*d)],[2*(a*b_+c*d),1-2*(a*a+c*c),2*(b_*c-a*d)],[2*(a*c-b_*d),2*(b_*c+a*d),1-2*(a*a+b_*b_)]])
        m[:3,:3]=R*np.array(x.get('scale',[1,1,1])); m[:3,3]=x.get('translation',[0,0,0]); return m
    W={}
    def w(i):
        if i not in W: W[i]=(w(par[i]) if i in par else np.eye(4))@loc(n[i])
        return W[i]
    return [w(i) for i in range(len(n))]
if __name__=='__main__':
    j,bn=yukle(sys.argv[1]); 
    sk=j['skins'][0]; ad=[j['nodes'][k]['name'] for k in sk['joints']]; ib=acc(j,bn,sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    bas={ad[i]:np.linalg.inv(ib[i])[:3,3] for i in range(len(ad))}
    for y in 'LR':
        ks=[a for a in ad if a.startswith(y+'_') and ('arm' in a.lower() or 'Hand' in a or 'Twist' in a)]; print(ks)
        U,F,H=bas[y+'_Upperarm'],bas[y+'_Forearm'],bas[y+'_Hand']
        ax=(H-F)/np.linalg.norm(H-F); au=(F-U)/np.linalg.norm(F-U); print(y,'ust',np.linalg.norm(F-U),'on',np.linalg.norm(H-F),'aci',np.degrees(np.arccos(ax@au)))
        for m in j['meshes']:
            for pr in m['primitives']:
                A=pr['attributes']
                if 'JOINTS_0' not in A: continue
                P=acc(j,bn,A['POSITION']); J=acc(j,bn,A['JOINTS_0']); Wt=acc(j,bn,A['WEIGHTS_0']).astype(float); Wt=Wt/ (Wt.sum(1,keepdims=True)+1e-9)
                on=np.zeros(len(P)); us=np.zeros(len(P))
                for i,a in enumerate(ad):
                    s=((J==i)*Wt).sum(1)
                    if a.startswith(y+'_') and ('Forearm' in a or 'Hand' in a or 'Fore' in a): on+=s
                    if a.startswith(y+'_') and 'Upper' in a: us+=s
                t=(P-F)@ax; rr=np.linalg.norm((P-F)-np.outer(t,ax),axis=1); L=np.linalg.norm(H-F)
                kol=(on+us>0.6)&(abs(t)<0.5*L)&(rr<0.6*L)
                print(m.get('name'),'kose',len(P),'kol',kol.sum())
                for a0 in np.arange(-0.5,0.5,0.07):
                    s=kol&(t/L>=a0)&(t/L<a0+0.07)
                    if s.sum(): print('  t=%.2f n=%d on=%.2f (%.2f..%.2f) r=%.3f'%(a0,s.sum(),on[s].mean(),on[s].min(),on[s].max(),rr[s].mean()/L))
