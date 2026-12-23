import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
for x in sys.argv[2:]:
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=dict(np.load(S+'/%s/%s.npz'%(sys.argv[1],x))); g=K.pay_koy(d['isr'])[A.g]; ks=range(1,len(m.kare),3); dur=[k for k in range(len(m.kare)) if m.kare[k][0] in('dur','konus')][::2]
    t=K.puan(m,A,olc.olc(m,ks,s=135.),m.J,m.W,m.V); at=d['atik'].copy()
    for tur in range(4):
        o=olc.olc(m,ks,d['J'],d['W'],V=d['V'],atik=at,geri=g,s=135.); p=K.puan(m,A,o,d['J'],d['W'],d['V'],t); od=olc.olc(m,dur,d['J'],d['W'],V=d['V'],atik=at,geri=g,s=200.)
        e=dict(d,atik=at); yr=float(K.yirtik(m,A,e,list(ks)[::2]).mean())
        print(x,'tur',tur,'atılan',at.sum(),'puan %.3f yırtık %.2f dur %.3f durT %d'%(p['puan'],yr,p['har']['dur'],od['T'].max()),{h:round(v,2) for h,v in p['har'].items() if h in('yuru','kos','otur','yer')})
        y=m.gizli&~at&(od['kotu']>2)&~A.kapak
        print('   aday',[(int(i),int(od['kotu'][i]),int(o['kotu'][i]),int(o['bos'][i]),int(o['iyi'][i]),round(float(A.X[A.F[i]][:,1].mean()),2)) for i in np.nonzero(y)[0]][:14])
        if not y.any(): break
        at=at|y
