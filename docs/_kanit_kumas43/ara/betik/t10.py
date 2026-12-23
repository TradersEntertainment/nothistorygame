import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
for x in sys.argv[2:]:
    m=olc.yukle(S+'/poz0',x); d=np.load(S+'/%s/%s.npz'%(sys.argv[1],x)); A=K.Ag(m); g0=K.bacak_payi(m,A); gb=A.gizli_bacak[A.g]
    for nm,g in (('6/6',g0),('6/10',np.where(gb,.10,g0)),('6/16',np.where(gb,.16,g0)),('9/14',np.where(gb,.14,np.where(g0>.03,.09,g0)))):
        o=olc.olc(m,range(0,len(m.kare),2),d['J'],d['W'].astype(float),V=d['V'],atik=d['atik'],geri=g,s=170.); f=lambda q:'%.3f/%.2f'%((o[q].mean()/o['S']*100),(o[q].max()/o['S']*100))
        print(x,nm,'oran',f('T'),'göz',f('G'),'yama',f('Y'),flush=True)
