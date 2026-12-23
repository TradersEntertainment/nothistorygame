import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43, kumas43_dokum as D
from cekirdek import *; from goster import yan_yana,yaz,KOK
from PIL import Image
S='/tmp/claude-0/s/986356826775/scratchpad'
m=olc.yukle(S+'/poz0','urban'); A=kumas43.Ag(m); d=np.load(S+'/dok_urban.npz'); ku,O=d['ku'],d['O']
kem,P0,Dx,E1,E2,L,R,ATA=D.borular(A)
MW=m.MW.copy(); MW[:,:,:,:3]/=m.olcek
RK=D.kare_yaricap(A,MW,kem,P0,Dx,E1,E2,L,R,ATA)
k=[j for j,z in enumerate(m.kare) if z[0]=='otur'][0]
for b in range(6):
    M=MW[k,kem[b]]; Q=(O[k]-M[:,3])@np.linalg.inv(M[:,:3]).T-P0[b]
    t=Q@Dx[b]; r=Q-t[:,None]*Dx[b]; n=np.linalg.norm(r,axis=1); a=np.arctan2(r@E2[b],r@E1[b])%(2*np.pi)
    s=(t>0)&(t<L[b]); rr=RK[k,b,np.clip((t/L[b]*10).astype(int),0,9),(a/(2*np.pi)*12).astype(int)%12]
    X=A.X[ku]; v=X-P0[b]; tt=v@Dx[b]; d0=np.linalg.norm(v-tt[:,None]*Dx[b],axis=1); d0=np.where((tt>-.03)&(tt<L[b]+.03),d0,9)
    print(b,m.kemik[kem[b]],len(ATA[b]),'R',RK[k,b].min(1).round(3),RK[k,b].max(1).round(3),'icinde',(s&(n<rr-.004)).sum(),'d0 ile kisitli',(s&(n<rr-.004)&(d0<rr)).sum())
c=np.zeros((A.n),int); c[A.astar]=1; c[A.bacak]=2; c[A.dokum]=3; c[A.kumas]=4
kc=c[A.F]; bo=np.full((len(m.F),3),-1.0)
R_=[(150,150,150),(255,0,255),(255,80,0),(0,160,255),(0,200,80)]
tc=kc.max(1)
for q in range(1,5): bo[(kc==q).sum(1)>=2]=R_[q]
P=deri(m.V,m.J,m.W,m.MW[k]); U=np.zeros((A.n,3)); U[A.g]=P; T=U.copy(); T[ku]=O[k]; 
ims=[]
for y in (0,45,315):
    for Z in (P,T[A.g]): ims.append(ciz(m,Z,float(y),s=330.,boya=bo)[0][250:])
Image.fromarray(yan_yana(ims)).save('k/s.png')
