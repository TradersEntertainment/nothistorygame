# hepsi.py k/n : v4 boya hedefleri on/<ad>.npz (h, eski, puan, en kare/yön)
import sys,os,time; pr=sys.argv[1]; sys.argv=['x']; import on; from on import *; import onar
k,n=map(int,pr.split('/')); L=os.environ['AD'].split(',') if 'AD' in os.environ else open(S+'/son.txt').read().split()
for ad in L[k::n]:
    t0=time.time()
    try:
        m,A,d,dk,bo,c=yuk(ad); V0,N0,isa,snf,renk=olc.hazirla(m); h=onar.onar(m,A,d,bo); ix,e,mer=onar.palet(m,h)
        lb=PK.lab; esk=np.where(bo[:,:1]>=0,lb(np.maximum(bo,0)/255.),renk); yen=bo.copy()
        if len(ix): yen[ix]=labrgb(mer[e])
        yl=np.where(yen[:,:1]>=0,lb(np.maximum(yen,0)/255.),renk); f=np.linalg.norm(yl-esk,axis=1)>8
        t=np.nonzero(~d['atik'])[0]; Fk=m.F[t]; g=K.pay_koy(d['isr'])[A.g]; r=[]
        for i,(hr,_) in enumerate(m.kare):
            if hr not in ('dur','yuru','yuru_hizli','kalkis','kos') or i%3: continue
            for y in range(0,360,45): G=onar.gorunen(m,d,g,i,float(y),t,Fk); r.append((int((f[G]&(G>=0)).sum()),i,y,hr))
        q=max((x for x in r if x[3] in('yuru','yuru_hizli')),key=lambda x:x[0]); du=max(x[0] for x in r if x[3]=='dur'); np.savez_compressed('on/%s.npz'%ad,yen=yen,h=h)
        print(ad,'boya',len(ix),'renk',len(mer) if len(ix) else 0,'yürüme',q[0],'#%d %d'%(q[1],q[2]),'durma',du,'ort %.0f'%np.mean([x[0] for x in r]),'%.0fsn'%(time.time()-t0),flush=True)
    except Exception as ex: print(ad,'HATA',repr(ex),flush=True)
    kim.M.clear()
