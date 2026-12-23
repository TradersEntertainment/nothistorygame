import sys,re,glob
P=sys.argv[1:]; T={}
for p in P:
    for f in glob.glob(f'/root/is/log/s43_kay_{p}_*.txt'):
        k=f.split(f'kay_{p}_')[1][:-4]; t=open(f,errors='replace').read()
        if 'SCRIPT ERROR' in t: print(p,k,'SCRIPT ERROR',t.count('SCRIPT ERROR'))
        for m in re.finditer(r'KAY43 (\S+)\s+\S+\s+toplam=([\d.]+)cm enk=([\d.]+)cm/kare gomuk=([-\d.]+)cm ikiayakhavada=(\d+)',t): T.setdefault((k,m[1]),{})[p]=tuple(float(x) for x in m.groups()[1:])
son=None; S={p:[0]*4 for p in P}; n=0
for (k,m),d in sorted(T.items()):
    if len(d)<len(P): print('eksik',k,m,list(d)); continue
    n+=1
    for p in P:
        for i in range(4): S[p][i]+=d[p][i]
    a,b=d[P[0]],d[P[-1]]
    if b[1]>a[1]+0.8 or b[0]>a[0]+3 or b[2]>a[2]+0.7 or b[3]>a[3]+3: print('KOTU ',k,m,' | '.join('%s %.1f/%.2f/%.1f/%d'%((p,)+d[p]) for p in P))
    if b[1]<a[1]-0.8 or b[0]<a[0]-3: print('IYI  ',k,m,' | '.join('%s %.1f/%.2f/%.1f/%d'%((p,)+d[p]) for p in P))
for p in P: print(p,'ortalama toplam/enk/gomuk/havada',[round(x/n,2) for x in S[p]],n)
