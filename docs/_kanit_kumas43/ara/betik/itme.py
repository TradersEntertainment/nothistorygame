import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
for ad in sys.argv[1].split(','):
    r=[]
    for it in (35,25,15,7,0):
        olc.ETEK_ITME=np.radians(it); m=olc.yukle(S+'/poz2',ad); A=K.Ag(m); d=dict(np.load(S+'/son/%s.npz'%ad)); ek=[m.kemik.index(x) for x in olc.ETEK_KEMIK]
        pay=(d['W']*np.isin(d['J'],ek)).sum(1); 
        if pay.max()<.05: r.append('etek kemiği yok'); break
        ks=[i for i,k in enumerate(m.kare) if k[0] in ('yuru','yuru_hizli','kos','kalkis')]; g=K.pay_koy(d['isr'])[A.g]
        o=olc.olc(m,ks,d['J'],d['W'].astype(float),V=d['V'],atik=d['atik'],geri=g,s=150.)
        h=np.array([m.kare[k][0] for k in ks]); T=o['T']/o['S']*100; Y=o['Y']/o['S']*100
        et=np.nonzero(pay>.5)[0]; low=[]
        for k in ks: low.append(np.percentile(olc.deri(d['V'],d['J'],d['W'].astype(float),m.MW[k])[et,1],90)) 
        r.append('%d° '%it+' '.join('%s %.2f/%.2f'%(q[:6],T[h==q].max(1).mean(),Y[h==q].max(1).mean()) for q in ('yuru','yuru_hizli','kos'))+' uç %.2f'%np.mean(low))
    print(ad,'\n   '+'\n   '.join(r),flush=True)
