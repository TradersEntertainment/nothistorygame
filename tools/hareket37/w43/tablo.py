import json,sys
# tablo.py <anahtar> <A.json> <B.json> ...: şerit başına iki eleştirmenin puanı
k=json.load(open(sys.argv[1])); p={}
for f in sys.argv[2:]:
    for r in json.load(open(f)): p.setdefault(r['kod'],[]).append(r)
def ad(c):
    v=k.get(c); return v if isinstance(v,str) else json.dumps(v)
s=[(min([min(x['temas'] or 0,x['agirlik'] or 0,x['kayma'] or 0,x['genel'] or 0) for x in r]),c,r) for c,r in p.items()]
for m,c,r in sorted(s,key=lambda x:x[0]): print(m,ad(c),c,' | '.join('%s/%s/%s/%s'%(x['temas'],x['agirlik'],x['kayma'],x['genel']) for x in r))
