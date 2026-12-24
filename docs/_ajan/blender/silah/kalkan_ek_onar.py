"""kalkan_ek_onar.py <giris.glb> <cikis.glb>: silah_kalkan_osm2'nin alt ekindeki 1 birimlik kayma (iki yarının halkası
basamak yapıyordu). Yalnız POSITION değişir; doku, UV, üçgen aynı kalır. glTF: y yukarı, ek z=0'da."""
import sys,json,struct,numpy as np
g=bytearray(open(sys.argv[1],'rb').read());n=struct.unpack_from('<I',g,12)[0];J=json.loads(g[20:20+n]);B=20+n+8
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
for me in J['meshes']:
    for p in me['primitives']:
        a=J['accessors'][p['attributes']['POSITION']];bv=J['bufferViews'][a['bufferView']];assert a['componentType']==5126 and 'extensions' not in bv,(a,bv)
        o=B+bv.get('byteOffset',0)+a.get('byteOffset',0);st=bv.get('byteStride',12)
        V=np.array([struct.unpack_from('<3f',g,o+i*st) for i in range(a['count'])]);y,z=V[:,1],-V[:,2]
        w=(z>0)*(y<-.30)*(1-sm(.0,.30,z))*sm(.30,.42,-y)
        V[:,1]-=.0107*w;k=((abs(z)<.0016)&(y<-.30))|((abs(z)<.0062)&(y<-.462)&(V[:,0]>-.137));V[k,2]=0
        print('nokta',a['count'],'tasinan',int((w>0).sum()),'ek',int(k.sum()),'en alt sol/sag',V[(z<-.004)&(z>-.03),1].min().round(4),V[(z>.004)&(z<.03),1].min().round(4))
        for i,v in enumerate(V):struct.pack_into('<3f',g,o+i*st,*v)
        a['min']=V.min(0).tolist();a['max']=V.max(0).tolist()
j=json.dumps(J,separators=(',',':')).encode();j+=b' '*(-len(j)%4);R=g[20+n:]
open(sys.argv[2],'wb').write(struct.pack('<III',0x46546C67,2,20+len(j)+len(R))+struct.pack('<II',len(j),0x4E4F534A)+j+R)
