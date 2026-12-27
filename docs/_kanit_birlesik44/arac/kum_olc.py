"""kum_olc.py <çıktı.json> k/n : son_olcu.py'nin ölçüsü, çözüm klasörü olmadan (atılan yüzler iki ağın karşılaştırmasından)"""
import sys, os, json, time
sys.path.insert(0, '/root/is/bir/tests/_kumas43')
import numpy as np, olc, son_olcu as so
from cekirdek import Model
P='/root/is/poz/'
def ckan(m):
    u,i=np.unique(np.round(m.V*2e4).astype(np.int64),axis=0,return_inverse=True); return i.reshape(-1)
def atik_bul(a,b):
    ia=ckan(a); ek=np.empty(len(b.V),int)
    from scipy.spatial import cKDTree
    for pa,pb in zip(a.parca,b.parca):
        j,n,m=pb['v0'],pa['n'],pb['n']; ek[j:j+n]=ia[pa['v0']:pa['v0']+n]
        if m>n:
            t=cKDTree(b.V[j:j+n]); d,q=t.query(b.V[j+n:j+m]); ek[j+n:j+m]=ek[j+q]
    def an(T):
        T=np.array(T); k=T.argmin(1); r=np.arange(len(T)); return list(zip(T[r,k],T[r,(k+1)%3],T[r,(k+2)%3]))
    from collections import Counter
    c=Counter(an(ek[b.F])); at=np.zeros(len(a.F),bool)
    for i,k in enumerate(an(ia[a.F])):
        if c[k]>0: c[k]-=1
        else: at[i]=True
    return at, sum(c.values())
def bir(e,y,ad):
    a=olc.yukle(P+e,ad); olc.hazirla(a); r0=olc.ozet(a,olc.olc(a))
    b=Model(P+y,ad)
    es=np.array([a.kemik.index(q) for q in b.kemik]); b.J=es[b.J]
    M=np.zeros((len(b.kare),)+a.M.shape[1:]); MW=M*0; MW[:,es]=b.MW; M[:,es]=b.M
    at,art=atik_bul(a,b)
    J,W,V,geri,_,h=so.yeni_ag(a,b,'/yok')
    a.MW,a.M,a.kok,a.kare=MW,M,b.kok,b.kare; olc.siluet(a)
    return r0, olc.ozet(a,olc.olc(a,None,J,W,V=V,atik=at,geri=geri)), int(at.sum()), int(art), len(a.F)-len(b.F)
if __name__=='__main__':
    ck,p=sys.argv[1:3]; k,n=map(int,p.split('/'))
    ads=sorted(f[:-5] for f in os.listdir(P+'k0d1') if f.endswith('.json'))[k::n]
    if len(sys.argv)>3: ads=sys.argv[3].split(',')
    o={}
    for ad in ads:
        t=time.time()
        try:
            r=[bir('k0d0','k1d0',ad),bir('k0d1','k1d1',ad)]
        except Exception as x:
            print(ad,'HATA',repr(x),flush=True); continue
        o[ad]=r; f=lambda q,s: max(x[s] for x in q.values())
        print('%-16s %s atik %s %.0fsn'%(ad,' '.join('%s %.2f>%.2f | %.2f>%.2f'%(s,f(r[0][0],s),f(r[0][1],s),f(r[1][0],s),f(r[1][1],s)) for s in('oran','goz','yama','kesik')),[x[2:] for x in r],time.time()-t),flush=True)
        json.dump(o,open(ck,'w'))
