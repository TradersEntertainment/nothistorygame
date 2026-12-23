# puanla.py <tur> : stdin'de "1"/"2" satırıyla ayrılmış puan satırları → e1/e2.txt
import sys,re
t='/tmp/claude-0/s/980901168020/scratchpad/t/'+sys.argv[1]; k=None; D={'1':[], '2':[]}
for l in sys.stdin:
    l=l.strip()
    if l in D: k=l; continue
    m=re.match(r'(\w\d{3}) a?=?(\d) b?=?(\d) c?=?(\d)',l)
    if m: D[k].append('%s a=%s b=%s c=%s'%m.groups())
for k in D: open(t+'/e%s.txt'%k,'w').write('\n'.join(D[k])+'\n')
