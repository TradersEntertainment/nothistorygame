# puan.py <tur>: e1.txt, e2.txt + anahtar.json → tablo
import sys,json,re
d='/tmp/claude-0/s/980901168020/scratchpad/t/%s/'%sys.argv[1]
A=json.load(open(d+'anahtar.json'))
E=[{m[0]:m[1:] for m in re.findall(r'^\s*([A-Z]\d+) a=(\d+) b=(\d+) c=(\d+)',open(d+f).read(),re.M)} for f in ('e1.txt','e2.txt')]
T={}
for k,v in A.items(): T.setdefault((v['ad'],v['kip'],v['h']),{})[v['surum']]=k
for x,s in T.items():
    print(':'.join(x), '| eski', *['-'.join(e[s['once']]) if 'once' in s else 'yok' for e in E], '| iyi', *['-'.join(e[s['iyi']]) if 'iyi' in s else 'yok' for e in E], '| yeni', *['-'.join(e[s['sonra']]) for e in E], '|', s['sonra'], 'GECTI' if min(int(q) for e in E for q in e[s['sonra']])>=8 else '')
