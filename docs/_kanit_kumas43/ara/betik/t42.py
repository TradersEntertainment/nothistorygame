# t42: <çözüm> <ad> <h:i:yön> <x0,x1,y0,y1 (t40 'cozum' karesinde piksel)>: o penceredeki yüzler
import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from cekirdek import katmanlar,deri,bakis
S='/tmp/claude-0/s/986356826775/scratchpad'; c,x=sys.argv[1:3]; h,i,yn=sys.argv[3].split(':'); x0_,x1_,y0_,y1_=map(int,sys.argv[4].split(','))
m=olc.yukle(S+'/poz2',x); A=K.Ag(m); d=np.load(S+'/%s/%s.npz'%(c,x)); g=K.bacak_payi(m,A); r=K.isaret(m,A)[A.g]
k=[q for q,z in enumerate(m.kare) if z[0]==h][int(i)]; yn=float(yn); P=deri(d['V'],d['J'],d['W'],m.MW[k]); B=bakis(yn,10.); X=P@B.T; X[:,2]+=olc.geri_kare(g,P[:,1],olc.normal_kare(m,d['J'],d['W'],k),B)
F=np.where(d['atik'][:,None],0,m.F); s=520.; gx,gy=X[:,0].min()-.04,X[:,1].min()-.04; W=int((X[:,0].max()+.04-gx)*s); H=int((X[:,1].max()+.04-gy)*s)
bas,fz,ft,fb=katmanlar(X,F,gx,gy,s,W,H); n=np.diff(bas); V0,N0,isa,snf,renk=m._haz
ys,xs=np.mgrid[y0_:y1_,x0_:x1_]; sat=459-ys; p=(sat*W+xs).ravel()
from collections import Counter
for kat in range(3):
    q=p[n[p]>kat]; t=ft[bas[q]+kat]; print('kat',kat)
    for a,z in Counter(t.tolist()).most_common(7): print('  ',a,z,'y0 %.2f'%m.orta0[a,1],'N',N0[a].round(1),'renk',renk[a].round(0),'snf',snf[a],'gizli',m.gizli[a],'uzuv',m.uzuv[a],'kumas',m.kumas[a],'isr',r[F[a]],'dugum k/b/a',A.kumas[A.F[a]].astype(int),A.bacak[A.F[a]].astype(int),A.astar[A.F[a]].astype(int),'z %.3f'%0)
