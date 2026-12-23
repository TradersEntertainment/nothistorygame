# t50: <çözüm> <parça k/n> <çıktı klasörü>: çözümün şimdiki sınıf ve payla ölçüsü (bütün kareler, 8 yön)
import sys,os,json; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad/'; c=S+sys.argv[1]+'/'; k,n=map(int,sys.argv[2].split('/')); o=S+sys.argv[3]+'/'; os.makedirs(o,exist_ok=True)
ad=[q.strip() for q in open(S+'sira8.txt')][k::n]
for x in ad:
    if os.path.exists(o+x+'.json') or not os.path.exists(c+x+'.json'): continue
    m=olc.yukle(S+'poz2',x); r0=olc.ozet(m,olc.olc(m,s=200.)); kw=dict(geri=K.bacak_payi(m))
    if os.path.exists(c+x+'.npz'): d=np.load(c+x+'.npz'); kw.update(J=d['J'],W=d['W'].astype(float),V=d['V'],atik=d['atik'])
    r=olc.ozet(m,olc.olc(m,s=200.,**kw)); json.dump(dict(once=r0,sonra=r),open(o+x+'.json','w'))
    print('%-18s'%x,*['%s %.2f>%.2f'%(q,max(e[q] for e in r0.values()),max(e[q] for e in r.values())) for q in('oran','goz','yama')],flush=True)
