import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43_paketle as PK
from cekirdek import *
S='/tmp/claude-0/s/986356826775/scratchpad'
m=olc.yukle(S+'/poz2','fatih'); V0,N0,isa,snf,renk=olc.hazirla(m); F=m.F
bx,bp,pal=PK.astar_renk(m,np.zeros(len(F),bool)); b=np.zeros(len(F),bool); b[bx]=True
print('boyanan',len(bx),'dinlenmede gizli',int(m.gizli[bx].sum()),'renk',renk[bx].mean(0).round(1))
# görünen: yürüyüş ve kalkışta 8 yönde en üstteki yüz (kol dahil bütün model)
gor={}
for i,(h,q) in enumerate(m.kare):
    if h not in('yuru','kalkis'): continue
    P=deri(m.V,m.J,m.W,m.MW[i])
    for y in range(0,360,45):
        Q=P@bakis(y,10.).T; x0,y0=Q[:,0].min(),Q[:,1].min(); w=int(np.ptp(Q[:,0])*200)+2; hh=int(np.ptp(Q[:,1])*200)+2
        bas,fz,ft,fb=katmanlar(Q,F,x0,y0,200.,w,hh); u=np.nonzero(np.diff(bas)>0)[0]; t=ft[bas[u]]
        for a,n in zip(*np.unique(t[b[t]],return_counts=True)): gor[a]=gor.get(a,0)+n
tb=np.array([p['v0'] for p in m.parca])
print('parçalar',[(p['ad'],p['v0']) for p in m.parca])
for a,n in sorted(gor.items(),key=lambda e:-e[1])[:20]:
    k=m.ag[a]; il=np.nonzero(m.ag==k)[0][0]
    # dinlenmede öndeki kat: dışa doğru en yakın kumaş
    print('üçgen %d (parça %d) piksel %d orta %s yön %s %s'%(a-il,k,n,m.orta0[a].round(2),N0[a].round(1),'gizli' if m.gizli[a] else 'görünür'))
