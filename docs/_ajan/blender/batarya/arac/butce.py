import json,struct,re,collections,os,glob
def tri(f):
    d=open(f,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); o={}
    for nn in j['nodes']:
        if 'mesh' in nn: o[nn['name']]=sum(j['accessors'][p['indices']]['count']//3 for p in j['meshes'][nn['mesh']]['primitives'])
    return o
T={os.path.basename(f)[:-4]:tri(f) for f in glob.glob('assets/models/g/batarya/*.glb')+glob.glob('assets/**/mevzi_esya.glb',recursive=True)}
s=open('scripts/world/ist/batarya_yer.gd').read(); C=collections.Counter()
for k,p in re.findall(r'\["(\w+)", "(\w+)",',s): C[(k,p)]+=1
L=[(c*T[k].get(p,0),k,p,c,T[k].get(p,0)) for (k,p),c in C.items()]; L.sort(reverse=True); print('esya toplam',sum(x[0] for x in L))
for x in L[:30]: print(x)
for k in ('bat_iskele','bat_siperlik','bat_doseme','bat_yer'): print(k,T.get(k))
