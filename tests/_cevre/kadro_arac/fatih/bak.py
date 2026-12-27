# bak.py : yeni sekil + yeni doku ile glb yazar ve Blender'da cizer. bak.py yuz|boy|hepsi
import sys; sys.path.insert(0,'C:/oyun/ot/tests/_cevre/kadro_arac')
from kisi_atlas import *; import pickle; from PIL import Image
def kur(cik,ek=None,W=2048,H=4096):
    m=yukle('fatih','D:/oyun_gecici/yedek_gece28/FATIH/kadro_fatih.glb'); I=m['I']; T,uv,ada,k,L,g,yog=pickle.load(open('atlas.pkl','rb')); P2,N2,bi,ao,_=pickle.load(open('sekil.pkl','rb')); A=Atlas.__new__(Atlas); A.m,A.T,A.uv,A.W,A.H,A.P,A.I=m,T,uv,W,H,m['P'],I
    if os.path.exists('harita1.npz'): z=np.load('harita1.npz'); t,b=z['t'],z['b']
    else: t,b,ic=A.harita(1,5); np.savez('harita1.npz',t=t,b=b)
    if os.path.exists('govde.npz'): O=np.load('govde.npz')['O'].copy()
    else:
        o=t>=0; tx=np.asarray(doku(m)); u=(m['UV'][I[t[o]]]*b[o][...,None]).sum(1)*2048-.5; O=np.zeros((H,W,3),'u1'); O[o]=np.stack([ND.map_coordinates(tx[...,c].astype('f4'),[u[:,1],u[:,0]],order=1,mode='nearest') for c in range(3)],1)
    if os.path.exists('yuz.npz'):
        z=np.load('yuz.npz'); q=z['O'].astype('f4')*z['o'][...,None]; h,w=q.shape[0]//2,q.shape[1]//2; kk=lambda a:a.reshape((h,2,w,2)+a.shape[2:]).mean((1,3)); s=kk(z['o'].astype('f4')); q=kk(q)/np.maximum(s,1e-3)[...,None]; x0,y0,x1,y1=z['kutu']; y=(s>.2)&(L[np.maximum(t[y0:y1,x0:x1],0)]==2)&(t[y0:y1,x0:x1]>=0); O[y0:y1,x0:x1][y]=q[y].astype('u1')
    # agiz ici isimasiz nokta: koyu 8x8 kare (uv1)
    bos=t<0; i=ND.distance_transform_edt(bos,return_distances=False,return_indices=True); O=O[tuple(i)]; O[H-10:H,W-10:W]=(3,3,3)
    return A.yaz_glb(cik,P2,N2,Image.fromarray(O),uv1_kara=[(W-5)/W,(H-5)/H])
if __name__=='__main__': kur('D:/oyun_gecici/FATIH/yeni.glb')
