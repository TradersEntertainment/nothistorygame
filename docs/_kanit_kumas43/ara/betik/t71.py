import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
for x in sys.argv[2:]:
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=dict(np.load(S+'/%s/%s.npz'%(sys.argv[1],x))); g=K.pay_koy(d['isr'])[A.g]; ks=list(range(1,len(m.kare),3))
    t=K.puan(m,A,olc.olc(m,ks,s=135.),m.J,m.W,m.V)
    def dene(at,ad):
        o=olc.olc(m,ks,d['J'],d['W'],V=d['V'],atik=at,geri=g,s=135.); p=K.puan(m,A,o,d['J'],d['W'],d['V'],t); yr=float(K.yirtik(m,A,dict(d,atik=at),ks[::2]).mean())
        print('%-10s %-22s atılan %3d puan %.3f yırtık %.2f'%(x,ad,at.sum(),p['puan'],yr),{h:round(v,2) for h,v in p['har'].items() if h in('dur','yuru','yuru_hizli','kos','otur','yer')},flush=True); return o
    o=dene(d['atik'],'şimdi')
    for ad,q in (('bos0 kötü>iyi',(o['bos']==0)&(o['kotu']>o['iyi'])&(o['kotu']>20)),('bos0 kötü>.3iyi',(o['bos']==0)&(o['kotu']>.3*o['iyi'])&(o['kotu']>20)),('bos<.05 kötü>iyi',(o['bos']<.05*o['kotu'])&(o['kotu']>o['iyi'])&(o['kotu']>20)),('bos0 hepsi',(o['bos']==0)&(o['kotu']>20))):
        dene(d['atik']|(q&m.gizli&~A.kapak),ad)
        if ad=='bos0 kötü>iyi': dene(d['atik']|(q&m.gizli),ad+'+kapak')
