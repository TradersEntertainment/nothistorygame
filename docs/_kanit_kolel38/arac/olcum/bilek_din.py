# dinlenme pozunda: ön kol kemiği ekseni, Hand->Middle1, ağdaki ön kol ve el ekseni arası açılar
import json,struct,sys,glob,os,numpy as np
def oku(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[20+n+8:]
    return j,bn
T={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}; N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(j,bn,i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t=T[a['componentType']]; n=N[a['type']]
    o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',0); sz=np.dtype(t).itemsize*n
    if st and st!=sz:
        r=np.stack([np.frombuffer(bn,t,n,o+k*st) for k in range(a['count'])])
    else: r=np.frombuffer(bn,t,n*a['count'],o).reshape(a['count'],n)
    r=r.astype(np.float64)
    if a.get('normalized'): r/=np.iinfo(t).max
    return r
def ang(a,b):
    return np.degrees(np.arccos(np.clip(a@b/np.linalg.norm(a)/np.linalg.norm(b),-1,1)))
for f in sorted(sum([glob.glob(d) for d in sys.argv[1:]],[])):
    try:
        j,bn=oku(f); sk=j['skins'][0]; ad=[j['nodes'][x].get('name','') for x in sk['joints']]
        ibm=acc(j,bn,sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); P={ad[i]:np.linalg.inv(ibm[i])[:3,3] for i in range(len(ad))}
        V=[];J=[];W=[]
        for nd in j['nodes']:
            if 'mesh' in nd and 'skin' in nd:
                for p in j['meshes'][nd['mesh']]['primitives']:
                    A=p['attributes']; V.append(acc(j,bn,A['POSITION'])); J.append(acc(j,bn,A['JOINTS_0']).astype(int)); W.append(acc(j,bn,A['WEIGHTS_0']))
        V=np.vstack(V);J=np.vstack(J);W=np.vstack(W); M=np.zeros((len(V),len(ad)))
        for k in range(4): np.add.at(M,(np.arange(len(V)),J[:,k]),W[:,k])
        out=[]
        for y in 'LR':
            e,w,m=P[y+'_Forearm'],P[y+'_Hand'],P[y+'_Middle1']
            g=lambda *b: M[:,[ad.index(y+'_'+x) for x in b if y+'_'+x in ad]].sum(1)
            pr=[]
            for x in ['Index','Middle','Ring','Pinky']:
                q=g(x+'1')>0.6
                if q.sum()>3: pr.append(V[q].mean(0))
            pr=np.mean(pr,0) if pr else m
            fo=w-e; L=np.linalg.norm(fo); fo/=L; s=(V-e)@fo/L; k=g('Hand','Forearm','ForearmTwist01','ForearmTwist02')>0.7
            r=np.linalg.norm(V-e-np.outer((V-e)@fo,fo),axis=1)<0.35*L
            c=lambda a,b: V[k&r&(s>a)&(s<b)].mean(0)
            bil=c(0.9,1.02); on=bil-c(0.45,0.65)
            el=pr-bil
            out.append('%s: kemik %4.0f  ag(onkol-el) %4.0f  onkol kemik-ag %3.0f  el kemik-ag %3.0f'%(y,ang(fo,m-w),ang(on,el),ang(fo,on),ang(m-w,el)))
        print('%-22s'%os.path.basename(f)[:-4],' | '.join(out))
    except Exception as x: print(os.path.basename(f),'HATA',repr(x)[:80])
