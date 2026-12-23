import sys; from sec import *
import os
from delik import tara
os.makedirs(S+'/yk',exist_ok=True)
for ad in sys.argv[1].split(','):
    f=S+'/son_v3/%s.npz'%ad; d=dict(np.load(f)); m=olc.yukle(S+'/poz2',ad); A=K.Ag(m)
    if 'isr' not in d: print(ad,'atla'); continue
    r2=K.yuksek(m,A,d['isr'].copy()); e=dict(d,isr=r2); n=int((r2!=d['isr']).sum())
    if not n: print(ad,'aynı'); continue
    t=deger(m,A,dict(J=m.J,W=m.W,V=m.V,atik=np.zeros(len(m.F),bool),isr=None)); a=deger(m,A,d,t)
    b=deger(m,A,e,t); ks=range(1,len(m.kare),12); s0=float(K.ic_sira(m,A,d,d['isr'],ks).mean()); s1=float(K.ic_sira(m,A,e,r2,ks).mean()); d0=float(np.sum(K.dur_fark(m,A,d,d['isr']))); d1=float(np.sum(K.dur_fark(m,A,e,r2)))
    print('%-18s n%d %.3f > %.3f sira %.3f > %.3f dur %.3f > %.3f fark %.3f | %s'%(ad,n,a['top'],b['top'],s0,s1,d0,d1,a['top']+s0-b['top']-s1,' '.join('%s %.2f/%.2f>%.2f/%.2f'%(q[:6],*v,*b['har2'][q]) for q,v in a['har2'].items() if max(*v,*b['har2'][q])>.15)),flush=True); np.savez_compressed(S+'/yk/%s.npz'%ad,**e)
