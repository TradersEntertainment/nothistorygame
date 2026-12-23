import json
s=json.load(open('/tmp/claude-0/s/977169568003/scratchpad/is_d/assets/ist3d/ortak/surum.json'))
def f(a): return ','.join('%.1f'%x for x in a) if a else '-'
for p in s['paket']:
    print('==',p, len(s['paket'][p]['parca']))
    for a,k in s['paket'][p]['parca'].items():
        e=k.get('ek',{})
        u=k.get('ucgen',{})
        print(a,'/'.join(str(u[x]) for x in u),'[%s|%s]'%(f(e.get('alt')),f(e.get('ust'))),','.join(x for x in e if x not in('alt','ust')))
