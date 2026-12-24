import json,struct,sys,numpy as np,glob,os
def oku(p):
    b=open(p,'rb').read();n=struct.unpack('<I',b[12:16])[0];return json.loads(b[20:20+n]),b[20+n+8:]
def M(n):
    if 'matrix' in n: return np.array(n['matrix'],float).reshape(4,4).T
    m=np.eye(4);x,y,z,w=n.get('rotation',[0,0,0,1]);s=n.get('scale',[1,1,1])
    m[:3,:3]=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])@np.diag(s)
    m[:3,3]=n.get('translation',[0,0,0]);return m
for p in sorted(glob.glob(sys.argv[1]+'/*.glb')):
    g,bi=oku(p);W={}
    def yur(i,T):
        T=T@M(g['nodes'][i]);W[g['nodes'][i].get('name',str(i))]=T[:3,3]
        for c in g['nodes'][i].get('children',[]): yur(c,T)
    for r in g['scenes'][g.get('scene',0)]['nodes']: yur(r,np.eye(4))
    a=g['accessors'][g['meshes'][0]['primitives'][0]['attributes']['POSITION']]
    print(os.path.basename(p),'kutu',np.round(a['min'],3),np.round(a['max'],3))
    print('   ',{k:tuple(np.round(v,3).tolist()) for k,v in W.items() if any(s in k for s in('1','El','Bilek','Kol','kok'))and not k.endswith(('2','3'))})
