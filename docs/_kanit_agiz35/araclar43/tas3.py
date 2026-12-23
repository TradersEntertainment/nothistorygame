exec(open('/tmp/claude-0/s/980901168020/scratchpad/tas.py').read().split("for m in sys.argv[1:]:")[0])
from yuzey import yukle
def delta(i,P,j,b):
    ac=j['accessors'][i]
    if 'sparse' not in ac: return acc(j,b,i).astype(float)
    D=acc(j,b,i).astype(float).copy() if 'bufferView' in ac else np.zeros_like(P); sp=ac['sparse']
    bv=j['bufferViews'][sp['indices']['bufferView']]; t={5121:np.uint8,5123:np.uint16,5125:np.uint32}[sp['indices']['componentType']]
    ix=np.frombuffer(bytes(b),t,sp['count'],bv.get('byteOffset',0)+sp['indices'].get('byteOffset',0)); bv=j['bufferViews'][sp['values']['bufferView']]
    D[ix]=np.frombuffer(bytes(b),np.float32,sp['count']*3,bv.get('byteOffset',0)+sp['values'].get('byteOffset',0)).reshape(-1,3); return D
TH={'A':1.,'E':.62,'O':.66,'U':.29,'I':.32}
for m in sys.argv[1:]:
    yol='/tmp/claude-0/s/980901168020/scratchpad/g/y_%s.glb'%m
    j,b=oku(yol); a=ay[m]; p=j['meshes'][-1]['primitives'][0]; P=acc(j,b,p['attributes']['POSITION']).astype(float); UV=acc(j,b,p['attributes']['TEXCOORD_0']); J=acc(j,b,p['attributes']['JOINTS_0']); W=acc(j,b,p['attributes']['WEIGHTS_0'])
    adl=[j['nodes'][n]['name'] for n in j['skins'][0]['joints']]; ji=adl.index('Jaw')
    for k in TH:
        ad=j['meshes'][-1]['extras']['targetNames']; ac=j['accessors'][p['targets'][ad.index(k)]['POSITION']]; D=delta(p['targets'][ad.index(k)]['POSITION'],P,j,b)
        Q=P+D; th=TH[k]*a['cene']; mx,my=a['mente']
        def don(Q,w):
            R=Q.copy(); x,y=Q[:,0]-mx,Q[:,1]-my; c,s=np.cos(-th),np.sin(-th)
            R[:,0]=mx+x*c-y*s; R[:,1]=my+x*s+y*c; return Q*(1-w[:,None])+R*w[:,None]
        R=don(Q,(W*(J==ji)).sum(1)); s=R[:,2]-a['z0']; t=R[:,1]-a['y0']
        # eski ağ (dış) aynı duruşta: satır başına yüzey
        p0=j['meshes'][0]['primitives'][0]; P0=acc(j,b,p0['attributes']['POSITION']).astype(float); J0=acc(j,b,p0['attributes']['JOINTS_0']); W0=acc(j,b,p0['attributes']['WEIGHTS_0']).astype(float); W0/=W0.sum(1,keepdims=True); I0=acc(j,b,p0['indices']).reshape(-1,3).astype(int)
        R0=don(P0,(W0*(J0==ji)).sum(1))
        sel=I0[(np.abs(R0[I0][:,:,1]-a['y0']).max(1)<.05)&(R0[I0][:,:,0].min(1)>.0)]
        T=R0[sel]
        def yuz(s_,t_):
            A=T[:,:,[2,1]]-np.array([a['z0']+s_,a['y0']+t_]); d=lambda u,v:u[:,0]*v[:,1]-u[:,1]*v[:,0]
            w0,w1,w2=d(A[:,1],A[:,2]),d(A[:,2],A[:,0]),d(A[:,0],A[:,1]); S=w0+w1+w2; ok=((w0>=0)&(w1>=0)&(w2>=0))|((w0<=0)&(w1<=0)&(w2<=0)); ok&=np.abs(S)>1e-14
            if not ok.any(): return -9
            return ((w0*T[:,0,0]+w1*T[:,1,0]+w2*T[:,2,0])[ok]/S[ok]).max()
        ls=[]
        for q in np.nonzero(UV[:,0]*1024>655)[0]:
            if t[q]<-.012 or abs(s[q])>.02:
                y=yuz(s[q],t[q]); 
                if y>-9 and R[q,0]>y+.0002: ls.append((R[q,0]-y,q,s[q],t[q],R[q,0],UV[q,0]*1024,UV[q,1]*512))
        ls.sort(reverse=True)
        print(m,k,len(ls),' '.join('%.4f@s%.3f,t%.3f,uv%.0f,%.0f'%(l[0],l[2],l[3],l[5],l[6]) for l in ls[:2]))
