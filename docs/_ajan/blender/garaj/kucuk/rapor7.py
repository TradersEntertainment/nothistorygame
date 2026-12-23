import json,re,sys
S='/tmp/claude-0/s/921392673414/scratchpad/'; T='/tmp/claude-0/-home-user-nothistorygame/d420a52f-b034-52cf-b9bc-09c73c081c6d/tasks/'
tur,setn,ida,idb,eski,yeni=sys.argv[1:7]
e=json.load(open(S+setn+'.json')); R={}
for g,i in (('a',ida),('b',idb)):
    best=''
    for l in open(T+i+'.output'):
        try: j=json.loads(l)
        except: continue
        c=j.get('message',{}).get('content')
        if isinstance(c,list):
            for b in c:
                if b.get('type')=='tool_use':
                    for v in b['input'].values():
                        if isinstance(v,str) and '01:' in v[:200] and len(v)>len(best): best=v
                if b.get('type')=='text' and '01:' in b['text'][:200] and len(b['text'])>len(best): best=b['text']
        elif isinstance(c,str) and '01:' in c[:60] and len(c)>len(best): best=c
    R[g]=best
P={}
for g in 'ab':
    m=re.findall(r'(\d\d): ([\d,]+)',R[g][:400]); P[g]={k:float(v.strip(',').replace(',','.')) for k,v in m[:len(e[g])]}
K=['oyuncu','hikmet','sol','sag','panel','kapi','kapi_kapali']; V={g:{v:P[g][k] for k,v in e[g].items()} for g in 'ab'}
f=lambda x:('%g'%x).replace('.',',')
o=f'# Garaj · tur {tur} · iki taze kör eleştirmen\n\nEleştirmenlere {len(e["a"])} kare verildi: yedi yeni kare ve önceki turun aynı kareleri, karışık sırayla, hangisinin yeni olduğu söylenmeden.\n\n| kare | yeni A | yeni B | önceki A | önceki B | fark A | fark B | sonuç |\n|---|---|---|---|---|---|---|---|\n'
for k in K:
    n=[V[g].get(yeni+'_'+k) for g in 'ab']; q=[V[g].get(eski+'_'+k) for g in 'ab']
    if n[0] is None: continue
    s='geçti (ikisi de ≥ 8)' if min(n)>=8 else 'ilerledi' if q[0] is not None and min(n[i]-q[i] for i in (0,1))>=0.5 else 'geçmedi'
    o+=f'| {k} | {f(n[0])} | {f(n[1])} | '+(f'{f(q[0])} | {f(q[1])} | {n[0]-q[0]:+g} | {n[1]-q[1]:+g}'.replace('.',',') if q[0] is not None else '– | – | – | –')+f' | {s} |\n'
print(o)
for g in 'ab':
    o+=f'\n## Eleştirmen {g.upper()}\n\nKare eşlemesi: '+' · '.join(f'{k} {v}' for k,v in e[g].items())+'\n\n'+R[g].strip()+'\n'
open(f'/home/user/nothistorygame/docs/_kanit_garaj2/elestiri_{tur}.md','w').write(o); print(len(R['a']),len(R['b']))
