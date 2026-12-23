import re,json,sys
r=[]
for l in open(sys.argv[1]+'/isaret.txt'):
    p=l.split(); 
    if 'HAM' in p[:2]: r.append((float(p[3]),p[0],'HAM',float(p[3]))); continue
    m=re.search(r'puan ham ([\d.]+) > (-?[\d.]+)',l)
    if m: r.append((float(m[2]),p[0],' '.join(p[1:5]),float(m[1])))
r.sort(reverse=True); print(len(r),'ort ham %.3f > %.3f'%(sum(q[3] for q in r)/len(r),sum(q[0] for q in r)/len(r)))
print(' | '.join('%s %.2f>%.2f %s'%(q[1],q[3],q[0],q[2]) for q in r[:int(sys.argv[2])]))
