import json,glob,os,sys
S='/tmp/claude-0/s/986356826775/scratchpad/%s/'%sys.argv[1]; r=[]
for f in glob.glob(S+'*.json'):
    d=json.load(open(f)); 
    for h,e in d.items(): r.append((e['yama'],os.path.basename(f)[:-5],h,e['oran'],e['goz'],e.get('kare'),e.get('yon')))
r.sort(reverse=True); g=set()
n=len(glob.glob(S+'*.json')); print(n,'model; yama>0.1 olan model',len({q[1] for q in r if q[0]>.1}),' yürü/dur/konuş>0.1',sorted({q[1] for q in r if q[0]>.1 and q[2] in('yuru','dur','konus')}))
for q in r:
    if q[1] in g: continue
    g.add(q[1]); print('%.2f %-20s %-10s oran %.2f'%q[:4], end=' | ' if len(g)%3 else '\n')
    if len(g)>=int(sys.argv[2]): break
print()
