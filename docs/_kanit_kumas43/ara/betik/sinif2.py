import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np
from cekirdek import *; from goster import *
S='/tmp/claude-0/s/986356826775/scratchpad'
out=[]
for ad in sys.argv[2].split(','):
    m=olc.yukle(S+'/poz0',ad); dk=doku_oku(KOK,ad); V0,N0,isa,snf,renk=olc.hazirla(m)
    bo=np.full((len(m.F),3),(165.,165,165)); bo[m.bolge]=(120,120,200); bo[(snf&16)>0]=(60,60,255); bo[m.kumas]=(0,190,80); bo[(snf&32)>0]=(255,0,255); bo[m.kalca]=(255,220,0); bo[(snf&4)>0]=(255,140,0); bo[(snf&64)>0]=(255,40,0)
    P=deri(m.V,m.J,m.W,m.MW[0]); sr=[]
    for y in (20,200):
        a=ciz(m,P,y,egim=5,doku=dk,s=170.)[0]; b=ciz(m,P,y,egim=5,boya=bo,s=170.)[0]; u=int(a.shape[0]*.35); sr+=[yaz(a[u:],'%s %.2f'%(ad,m.dolu_oran)),b[u:]]
    out.append(yan_yana(sr))
rows=[]
for i in range(0,len(out),3): rows.append(yan_yana(out[i:i+3],120))
w=max(i.shape[1] for i in rows)
Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in rows],0)).save(sys.argv[1])
