# t29: <çözüm> <ad> <hareketler> <n>: en kötü n kare-yön, işaretli resim + döküm
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from goster import cift_kare,yan_yana,yaz,KOK
from cekirdek import doku_oku
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'; c,x,hs,nn=sys.argv[1],sys.argv[2],sys.argv[3].split(','),int(sys.argv[4])
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); g=K.bacak_payi(m,A); d=np.load(S+'/%s/%s.npz'%(c,x)); dk=doku_oku(KOK,x); snf=m._haz[3]; a1=[];a2=[]
ay=K.ayak_ici(m,A); print('ayak_ici',ay.sum(),dict(zip(*[q.tolist() for q in np.unique(K.isaret(m,A),return_counts=True)]))); kw=dict(V=d['V'],atik=d['atik']|ay,geri=g); L=[]
for h in hs:
    ks=[q for q,z in enumerate(m.kare) if z[0]==h]; o=olc.olc(m,ks,d['J'],d['W'],**kw); T=o['T']/o['S']*100
    for i in np.argsort(-T.max(1))[:nn]: L.append((h,int(i),ks[i],int(T[i].argmax()),T[i].max()))
for h,i,k,y,t in L:
    yn=y*45.; im,r,_=cift_kare(m,dk,k,yn,300.,d['J'],d['W'],**kw); a1.append(yaz(im,'%s %s%d y%d %.2f%%'%(x,h,i,yn,t))); a2.append(r)
    o=olc.olc(m,[k],d['J'],d['W'],cift=True,yonler=[yn],**kw) if 0 else olc.olc(m,[k],d['J'],d['W'],cift=True,**kw); p=o['cift']
    q,n=np.unique(p[:,1:3],axis=0,return_counts=True); s=np.argsort(-n)[:5]; print(h,i,yn,'%.2f'%t)
    for (a,b),z in zip(q[s],n[s]): print('   ',a,b,'px',z,'A y %.2f snf %d N %s renk %s dug %s isr %s'%(m.orta0[a,1],snf[a],m._haz[1][a].round(1),m._haz[4][a].round(0),A.bacak[A.F[a]].astype(int),K.isaret(m,A)[A.F[a]]),'| B y %.2f snf %d N %s renk %s'%(m.orta0[b,1],snf[b],m._haz[1][b].round(1),m._haz[4][b].round(0)))
st=[yan_yana(a1),yan_yana(a2)]; w=max(i.shape[1] for i in st); Image.fromarray(np.concatenate([np.pad(i,((0,6),(0,w-i.shape[1]),(0,0)),constant_values=120) for i in st],0)).save(S+'/k/t29.png')
