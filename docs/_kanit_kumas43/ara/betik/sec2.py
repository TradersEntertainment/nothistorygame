import sys; from sec import *
import os
for ad in sys.argv[1].split(','):
    m=olc.yukle(S+'/poz2',ad); A=K.Ag(m); t=deger(m,A,dict(J=m.J,W=m.W,V=m.V,atik=np.zeros(len(m.F),bool),isr=None)); r=[]
    for c in ('son','hamk','y11','y10','y01'):
        f=S+'/%s/%s%s'%(c,ad,'.npz' if c in('son','hamk') else '.ham.npz_')
        if not os.path.exists(f): continue
        d=dict(np.load(f))
        for ku,yt in ((None,0),) if c in ('son','hamk') else (('çift',.05),('çift',.004),('yeni',.05)):
            if ku:
                if hasattr(A,'_isr'): del A._isr
                d['isr']=K.isaret(m,A,ku,yt,True); d['kural']='%s %s %.3f'%(c,ku,yt)
            p=deger(m,A,d,t); r.append((p['top'],c,ku,yt,p,dict(d)))
    r.sort(key=lambda x:x[0]); os.makedirs(S+'/s2',exist_ok=True); np.savez_compressed(S+'/s2/%s.npz'%ad,**r[0][5])
    for x in [r[0]]+[q for q in r[1:] if q[1] in('son','hamk')]: p=x[4]; print('%-16s %-4s %s %.3f top %.3f puan %.3f tepe %.3f kırış %.4f | %s'%(ad,x[1],x[2],x[3],p['top'],p['puan'],p['tepe'],p['w']@p['burus'],' '.join('%s %.2f/%.2f'%(q[:6],*v) for q,v in p['har2'].items())),flush=True)
