# karsi.py ad çözüm1,çözüm2,.. : hareket başına ort delinme en kötü yön / yama, en kötü kare; durma
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
def deg(m,A,d,s=150.):
    ks=[i for i,k in enumerate(m.kare) if k[0] in ('dur','kalkis','yuru','yuru_hizli','kos','otur','comel')]
    o=olc.olc(m,ks,d['J'],d['W'].astype(float),V=d['V'],atik=d['atik'],geri=K.pay_koy(d['isr'])[A.g] if 'isr' in d else None,s=s); h=np.array([m.kare[k][0] for k in ks]); return h,o['T']/o['S']*100,o['Y']/o['S']*100
if __name__=='__main__':
    for ad in sys.argv[1].split(','):
        m=olc.yukle(S+'/poz2',ad); A=K.Ag(m)
        for c in sys.argv[2].split(','):
            d=dict(np.load(S+'/%s/%s.npz'%(c,ad))); 
            if 'isr' not in d: d['isr']=K.isaret(m,A)
            h,T,Y=deg(m,A,d); print('%-14s %-10s'%(ad,c),' '.join('%s %.2f(%.2f)/%.2f(%.2f)'%(q[:7],T[h==q].max(1).mean(),T[h==q].max(),Y[h==q].max(1).mean(),Y[h==q].max()) for q in ('dur','kalkis','yuru','yuru_hizli','kos','otur','comel')),'atık',int(d['atik'].sum()),flush=True)
