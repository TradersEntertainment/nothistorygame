import sys,time; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
for x in sys.argv[2:]:
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=dict(np.load(S+'/%s/%s.npz'%(sys.argv[1],x))); ks=range(1,len(m.kare),3); t=K.puan(m,A,olc.olc(m,ks,s=135.),m.J,m.W,m.V); no=np.zeros(len(m.F),bool)
    dik=np.array([m.kare[k][0] in K.DIK for k in ks])
    for ad,e in (('eski',dict(d,atik=no)),('iç .02',K.ic_kat_agirlik(m,A,dict(d,atik=no),.02)),('iç .04',K.ic_kat_agirlik(m,A,dict(d,atik=no))),('iç .08',K.ic_kat_agirlik(m,A,dict(d,atik=no),.08)),('ham',dict(J=m.J,W=m.W.astype(np.float32),V=m.V,atik=no))):
        o=olc.olc(m,ks,e['J'],e['W'],V=e['V'],atik=no,geri=K.pay_koy(d['isr'])[A.g],s=135.); p=K.puan(m,A,o,e['J'],e['W'],e['V'],t)
        print('%-20s %-7s puan %.3f + ic %.3f'%(x,ad,p['puan'],.35*float((p['w']*dik)@(o['I'].mean(1)/o['S']*100))),' '.join('%s=%.2f>%.2f'%(h,t['har'][h],p['har'][h]) for h in ('dur','kalkis','yuru','yuru_hizli','kos','comel','otur','yer')),flush=True)
