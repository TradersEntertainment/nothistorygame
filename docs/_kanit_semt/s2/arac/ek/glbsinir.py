import sys,glob,os,json,struct
for d in sys.argv[1:]:
  for y in sorted(glob.glob(d)):
    h=open(y,'rb').read(); jl=struct.unpack('<I',h[12:16])[0]; j=json.loads(h[20:20+jl]); s=[]
    for nd in j['nodes']:
        if 'mesh' not in nd or not (nd['name'].endswith('_k0') or '_k' not in nd['name']): continue
        t=nd.get('translation',[0,0,0]); lo=[1e9]*3; hi=[-1e9]*3; u=0
        for p in j['meshes'][nd['mesh']]['primitives']:
            a=j['accessors'][p['attributes']['POSITION']]
            for i in range(3): lo[i]=min(lo[i],a['min'][i]+t[i]); hi[i]=max(hi[i],a['max'][i]+t[i])
            u+=j['accessors'][p['indices']]['count']//3
        s.append("%s x%.1f..%.1f y%.2f..%.1f z%.1f..%.1f u%d"%(nd['name'],lo[0],hi[0],lo[1],hi[1],lo[2],hi[2],u))
    print(os.path.basename(y)[:-4],'|',' ; '.join(s[:3]))
