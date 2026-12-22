import re,glob,os,collections
K='/root/is/w19/kapi/cevA/scripts/'
F={p:open(p,encoding='utf-8').read() for p in glob.glob(K+'**/*.gd',recursive=True)}
cls={}
for p,s in F.items():
    m=re.search(r'^class_name\s+(\w+)',s,re.M)
    if m: cls[m.group(1)]=p
ilk=re.compile(r'\bProps\.(box|cyl|solid|sphere|cone|torus|prism|capsule|tube|quad|wedge|slab|disc|ring|cylinder|plane|tri|ramp)\w*\(')
mod=re.compile(r'\bGModel\.(koy|yer|kur)\w*\(')
say={p:(len(ilk.findall(s)),len(mod.findall(s)),s.count('\n')) for p,s in F.items()}
def dep(p):
    s=F[p]; return {cls[c] for c in cls if c!='Props' and re.search(r'\b'+c+r'\b',s) and cls[c]!=p}
D={p:dep(p) for p in F}
kul=collections.defaultdict(set)
for p in F:
    b=re.match(r'chapter(\w+)\.gd$',os.path.basename(p))
    if not b: continue
    for d in D[p]:
        if '/level/' in d or '/world/' in d or '/combat/' in d: kul[d].add(b.group(1))
print('toplam ilkel',sum(a for a,_,_ in say.values()),'model',sum(b for _,b,_ in say.values()))
print('%-34s %6s %6s %s'%('dosya','ilkel','model','bolumler'))
for p,(a,b,n) in sorted(say.items(),key=lambda x:-x[1][0])[:75]:
    print('%-34s %6d %6d %s'%(p[len(K):],a,b,' '.join(sorted(kul.get(p,[]),key=lambda x:(int(re.match(r'\d+',x).group()),x)))[:110]))
