# sekil + kapanma + harita onbellegi
import sys; sys.path.insert(0,'C:/oyun/ot/tests/_cevre/kadro_arac')
from kisi_atlas import *; import pickle,time; from sekil import yontem
def yumat(P,I,a,sec,tur=5):
    k_=kaynat(P,1e-5); J=k_[I[sec]]; n=k_.max()+1; e=np.concatenate([J[:,[0,1]],J[:,[1,2]],J[:,[2,0]]]); e=np.r_[e,e[:,::-1]]; G=coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)).tocsr(); d=np.asarray(G.sum(1)).ravel(); v=np.zeros(n); v[k_]=a; y=P[np.unique(k_,return_index=True)[1]][:,1]; w=(d>0)*np.clip((.868-y)/.01,.15,1)*.6
    for _ in range(tur): v=v+w*(G@v/np.maximum(d,1)-v)
    return v[k_]
def sinif(**k): return type('A',(),k)
m=yukle('fatih','D:/oyun_gecici/yedek_gece28/FATIH/kadro_fatih.glb'); P,I=m['P'],m['I']; T,uv,ada,k,L,g,yog=pickle.load(open('atlas.pkl','rb'))
ay={'tur':30,'kisa':.55,'dar':.06,'buyut':1.06,'in_':.010}
ay.update({a.split('=')[0]:float(a.split('=')[1]) for a in sys.argv[1:]}); ay['tur']=int(ay['tur'])
P2,N2,bi=yontem(m,L,ay); t=time.time(); ao=kapanma(P2,I[:24030],N2); ao=yumat(P2,I,ao,L==2); print('ao %.0f'%(time.time()-t),np.percentile(ao,[1,10,50,90]))
pickle.dump((P2,N2,bi,ao,ay),open('sekil.pkl','wb'))
