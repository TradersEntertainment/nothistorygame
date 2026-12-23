import sys,time,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
for x in sys.argv[1:]:
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); f=S+'/h1/%s.npz'%x; f=f if os.path.exists(f) else S+'/h2/%s.npz'%x; ks=range(1,len(m.kare),3); t=K.puan(m,A,olc.olc(m,ks,s=135.),m.J,m.W,m.V); no=np.zeros(len(m.F),bool)
    ham=dict(J=m.J,W=m.W.astype(np.float32),V=m.V,atik=no); d=dict(np.load(f),atik=no) if os.path.exists(f) else None
    for ku,yt in (('yeni',.05),('çift',.05),('çift',.015),('yok',0)):
        if hasattr(A,'_isr'): del A._isr
        r=K.isaret(m,A,ku,yt)
        for ad,e in (('çözüm',d),('ham',ham)):
            if e is None: continue
            o=olc.olc(m,ks,e['J'],e['W'],V=e['V'],atik=no,geri=K.pay_koy(r)[A.g],s=135.); p=K.puan(m,A,o,e['J'],e['W'],e['V'],t); q=float(K.ic_sira(m,A,e,r,ks[::4]).mean())
            print('%-20s %-5s %.3f %-6s puan %.3f'%(x,ku,yt,ad,p['puan']+2*q),' '.join('%s=%.2f>%.2f'%(h,t['har'][h],p['har'][h]) for h in ('dur','konus','kalkis','yuru','yuru_hizli','kos','comel','otur','yer')),flush=True)
