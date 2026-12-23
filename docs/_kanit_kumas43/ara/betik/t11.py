import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'; x=sys.argv[1]
m=olc.yukle(S+'/poz0',x); g=K.bacak_payi(m); fr=range(0,len(m.kare),2)
for z in sys.argv[2:]:
    if z=='-': o=olc.olc(m,fr)
    else:
        d=np.load(S+'/%s/%s.npz'%(z,x)); o=olc.olc(m,fr,d['J'],d['W'].astype(float),V=d['V'],atik=d['atik'],geri=g)
    r={}
    for i,k in enumerate(o['kareler']): r.setdefault(m.kare[k][0],[]).append(o['K'][i].max()/olc.S*100)
    print(x,z,'kesik ort %.2f cm'%(o['K'].mean()/olc.S*100),' '.join('%s=%.0f'%(h,max(v)) for h,v in r.items() if max(v)>1.5),flush=True)
