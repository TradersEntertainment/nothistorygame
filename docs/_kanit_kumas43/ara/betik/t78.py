# t78 ad sınıf çıktı_klasörü [en] : dinlenmede başka kumaşın altında kalan dışa bakan kumaş düğümlerine işaret verir
import sys,os,shutil; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
from scipy.spatial import cKDTree
S='/tmp/claude-0/s/986356826775/scratchpad/'
def ortulu(A,en=.12,yan=.03):
    ku=(A.kumas|A.astar)&(A.pel<.5); yn=(A.N*A.dis_yon).sum(1); d=np.nonzero(ku&(yn>.2))[0]; T=cKDTree(A.X[d]); r=np.zeros(A.n,bool)
    for i,q in zip(d,T.query_ball_point(A.X[d],en+.01)):
        q=d[q]; v=A.X[q]-A.X[i]; u=v@A.dis_yon[i]; l=np.linalg.norm(v-u[:,None]*A.dis_yon[i],axis=1); r[i]=((u>.012)&(u<en)&(l<yan)).any()
    return r
if __name__=='__main__':
    ad,c,ck=sys.argv[1],int(sys.argv[2]),sys.argv[3]; m=olc.yukle(S+'poz2',ad); A=K.Ag(m); d=dict(np.load(S+'son/%s.npz'%ad)); r=ortulu(A); q=r&(d['isr']<0)&(A.X[:,1]>.05)
    print(ad,'örtülü',r.sum(),'işaretlenen',q.sum(),'kumaş',A.kumas.sum()); d['isr']=np.where(q,c,d['isr']); os.makedirs(S+ck,exist_ok=True); np.savez_compressed(S+ck+'/%s.npz'%ad,**d)
