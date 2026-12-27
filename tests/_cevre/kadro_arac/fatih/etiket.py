import sys; sys.path.insert(0,'C:/oyun/ot/tests/_cevre/kadro_arac')
from ortak3b import *
from scipy.sparse import coo_matrix
import colorsys
AD=['sarik','kavuk','bas','kurk','kaftan','astar','entari','kemer','el','cizme','agiz']
REN=np.array([[240,240,230],[160,20,40],[230,170,130],[120,80,50],[230,110,30],[60,60,90],[30,140,70],[230,200,80],[250,120,180],[90,90,110],[255,0,0]])
def etiketle(m):
    P,UV,I=m['P'],m['UV'],m['I']; tx=np.asarray(doku(m)).astype(float)/255; T=tx.shape[0]
    # ucgen basina ortalama renk (7 ornek)
    bb=np.array([[1/3]*3,[.6,.2,.2],[.2,.6,.2],[.2,.2,.6],[.45,.45,.1],[.1,.45,.45],[.45,.1,.45]])
    c=np.zeros((len(I),3))
    for w in bb:
        q=(UV[I]*w[None,:,None]).sum(1); x=np.clip((q*T).astype(int),0,T-1); c+=tx[x[:,1],x[:,0]]/len(bb)
    r,g,b=c.T; mx=c.max(1);mn=c.min(1); s=(mx-mn)/np.maximum(mx,1e-3)
    h=np.where(mx==r,(g-b)/np.maximum(mx-mn,1e-4)%6,np.where(mx==g,(b-r)/np.maximum(mx-mn,1e-4)+2,(r-g)/np.maximum(mx-mn,1e-4)+4))*60
    M=P[I].mean(1); y=M[:,1]; ag=lambda *n: sum(agirlik(m,a) for a in n if a in m['adlar'])[I].mean(1)
    bas=ag('Head','Jaw','Agiz_R','Agiz_L','Kas_R','Kas_L','DudakUst','DudakAlt'); L=np.full(len(I),-1)
    el=ag(*[a for a in m['adlar'] if any(k in a for k in('Hand','Thumb','Index','Middle','Ring','Pinky'))]); ayak=ag(*[a for a in m['adlar'] if any(k in a for k in('Foot','Toe'))])
    return c,h,s,mx,M,bas,el,ayak
if __name__=='__main__':
    m=yukle('fatih','C:/oyun/f2r/assets/models/g/kadro/fatih.glb'); c,h,s,v,M,bas,el,ayak=etiketle(m); P,I=m['P'],m['I']
    from PIL import Image
    # acilim: govde (aci, y) once dis yuzey: yaricapi en buyuk olan
    tx=np.asarray(doku(m)); UV=m['UV']
    r=np.hypot(P[:,0]-.0,P[:,2]); th=np.arctan2(P[:,2],P[:,0])
    n=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
    dis=(n[:,0]*M[:,0]+n[:,2]*M[:,2])/np.maximum(np.hypot(M[:,0],M[:,2]),1e-6)
    kol=(abs(P[I][:,:,2])>.125).any(1)&(M[:,1]>.6)
    for ad,sec in (('dis',(dis>0)&~kol),('ic',(dis<0)&~kol)):
        Q=np.c_[th*.12,P[:,1],(r if ad=='dis' else -r)]; J=I[sec]; J=J[(np.ptp(th[J],axis=1)<3)]
        a=cizdoku(Q,J,UV,tx,np.eye(3),(0,.5),.5,1400,isik=False)[0]; Image.fromarray(a[:, 100:1300]).save('C:/oyun/kare/gece28/FATIH/z_acilim_%s.jpg'%ad,quality=88)
