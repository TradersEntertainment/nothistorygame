# her şerit için: son iki ölçüm (yeni), eski ağız aynı turda
import json,re,os
SP='/tmp/claude-0/s/980901168020/scratchpad/t/'
T=[t for t in sorted(os.listdir(SP)) if re.match(r't(1\d|2\d|3\d)[a-z]$',t)]
R={}
for t in T:
    d=SP+t+'/'
    if not os.path.exists(d+'e1.txt'): continue
    A=json.load(open(d+'anahtar.json')); E=[{m[0]:m[1:] for m in re.findall(r'^\s*([A-Z]\d+) a=(\d+) b=(\d+) c=(\d+)',open(d+f).read(),re.M)} for f in ('e1.txt','e2.txt')]
    for k,v in A.items():
        try: p='/'.join('-'.join(e[k]) for e in E)
        except KeyError: continue
        R.setdefault((v['ad'],v['kip'],v['h']),{}).setdefault(t,{})[v['surum']]=p
for x,s in sorted(R.items()):
    print(':'.join(x)); 
    for t,q in list(s.items())[-3:]: print('   ',t,'yeni',q.get('sonra','-'),'| iyi',q.get('iyi','-'),'| eski',q.get('once','-'))
