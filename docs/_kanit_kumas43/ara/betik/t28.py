import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
for x in sys.argv[2].split(','):
    m=olc.yukle(S+'/poz2',x); A=K.Ag(m); g=K.bacak_payi(m,A); d=np.load(S+'/%s/%s.npz'%(sys.argv[1],x)); r=[]
    for h in ('kalkis','yuru','kos'):
        ks=[q for q,z in enumerate(m.kare) if z[0]==h][::2]; o=olc.olc(m,ks,d['J'],d['W'],V=d['V'],atik=d['atik'],geri=g); r.append('%s ort %.3f en %.3f göz %.3f'%(h,(o['T']/o['S']).mean()*100,(o['T']/o['S']).max()*100,(o.get('G',o['T'])/o['S']).max()*100))
    print(x,'kapalı',K.kapali(m),dict(zip(*[q.tolist() for q in np.unique(K.isaret(m,A),return_counts=True)])),r,flush=True)
