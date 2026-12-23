import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
x,al,dz=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]); m=olc.yukle(S+'/poz2',x); A=K.Ag(m); A.kopru=K.kopru(m,A); A.kapak|=K.ayak_ici(m,A)
c=K.duzelt(m,A=A,al_en=al,diz=dz); np.savez_compressed(S+'/g3/%s.npz'%x,J=c.J,W=c.W.astype(np.float32),V=c.V,atik=c.atik,al=c.al[A.g],degis=np.abs(c.Y-A.Y0).sum(1)[A.g]>.01)
print((c.al[A.kumas]>.02).mean(),c.al[A.kumas].mean(), c.gecmis)
