import sys,io; sys.path.insert(0,'/home/user/nothistorygame/tools/model')
import numpy as np
from PIL import Image
from glb import oku,acc
def kur(yol,aci=72,on=8):
    j,b=oku(yol); sk=j['skins'][0]; ad=[j['nodes'][k].get('name','') for k in sk['joints']]
    ib=acc(j,b,sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float); B=np.linalg.inv(ib); bas={n:B[i][:3,3] for i,n in enumerate(ad)}
    pr=j['meshes'][0]['primitives'][0]; A=pr['attributes']; P=acc(j,b,A['POSITION']).astype(float); T=acc(j,b,pr['indices']).reshape(-1,3).astype(int); UV=acc(j,b,A['TEXCOORD_0']).astype(float); J=acc(j,b,A['JOINTS_0']).astype(int); W=acc(j,b,A['WEIGHTS_0']).astype(float)
    im=None
    m=j['materials'][pr.get('material',0)]['pbrMetallicRoughness']['baseColorTexture']['index']; g=j['images'][j['textures'][m]['source']]; bv=j['bufferViews'][g['bufferView']]; o=bv.get('byteOffset',0); im=Image.open(io.BytesIO(bytes(b[o:o+bv['byteLength']]))).convert('RGB')
    # iki kolu indir: X ekseni (ileri) çevresinde
    def rot(ax,a):
        ax=ax/np.linalg.norm(ax); a=np.radians(a); K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
    M=np.repeat(np.eye(4)[None],len(ad),0)
    for y in ('L','R'):
        U=bas[y+'_Upperarm']; d=bas[y+'_Hand']-U; isr=-1 if d[2]<0 else 1
        # hedef: aşağı
        R=rot(np.array([0,0,1.0]),on)@rot(np.array([1.0,0,0]),isr*aci)
        if (R@d)[1]>0: R=rot(np.array([0,0,1.0]),on)@rot(np.array([1.0,0,0]),-isr*aci)
        X=np.eye(4); X[:3,:3]=R; X[:3,3]=U-R@U
        for i,a in enumerate(ad):
            if a.startswith(y+'_') and any(q in a for q in('Upperarm','Forearm','Hand','Thumb','Index','Middle','Ring','Pinky')): M[i]=X
    Ph=np.c_[P,np.ones(len(P))]
    Q=np.einsum('nk,nkij,nj->ni',W,M[J],Ph)[:,:3]
    return dict(P=P,Q=Q,T=T,UV=UV,J=J,W=W,ad=ad,bas=bas,im=np.asarray(im),j=j,b=b)
def ciz(d,yon,mer,en,N=600):
    yon=np.array(yon,float); yon/=np.linalg.norm(yon); sag=np.cross([0,1,0],yon); sag/=np.linalg.norm(sag); ust=np.cross(yon,sag)
    Q=d['Q']-mer; x=(Q@sag/en+.5)*N; y=(.5-Q@ust/en)*N; z=Q@yon
    zb=np.full((N,N),-1e9); tb=np.full((N,N),-1); img=np.zeros((N,N,3),np.uint8); T=d['T']; H,W_=d['im'].shape[:2]
    for ti in np.nonzero((x[T].max(1)>0)&(x[T].min(1)<N)&(y[T].max(1)>0)&(y[T].min(1)<N))[0]:
        t=T[ti]; X=x[t];Y=y[t]; D=(X[1]-X[0])*(Y[2]-Y[0])-(X[2]-X[0])*(Y[1]-Y[0])
        if abs(D)<1e-9: continue
        x0,x1=int(max(0,X.min())),int(min(N-1,X.max()+1)); y0,y1=int(max(0,Y.min())),int(min(N-1,Y.max()+1))
        gx,gy=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5)
        w1=((gx-X[0])*(Y[2]-Y[0])-(X[2]-X[0])*(gy-Y[0]))/D; w2=((X[1]-X[0])*(gy-Y[0])-(gx-X[0])*(Y[1]-Y[0]))/D; w0=1-w1-w2
        ic=(w0>=0)&(w1>=0)&(w2>=0)
        if not ic.any(): continue
        zz=w0*z[t[0]]+w1*z[t[1]]+w2*z[t[2]]; s=zb[y0:y1+1,x0:x1+1]; ic&=zz>s
        s[ic]=zz[ic]; tb[y0:y1+1,x0:x1+1][ic]=ti
        uv=w0[...,None]*d['UV'][t[0]]+w1[...,None]*d['UV'][t[1]]+w2[...,None]*d['UV'][t[2]]
        c=d['im'][np.clip((uv[...,1]%1*H).astype(int),0,H-1),np.clip((uv[...,0]%1*W_).astype(int),0,W_-1)]
        yuz=D<0   # ön yüz mü
        c=(c*(1.0 if yuz else 0.45)).astype(np.uint8)
        img[y0:y1+1,x0:x1+1][ic]=c[ic]
    return img,tb
if __name__=='__main__':
    d=kur(sys.argv[1]); o=Image.new('RGB',(1800,600))
    for i,(y,yn) in enumerate((('L',(1,.0,-.5)),('L',(.6,0,-1)),('R',(.6,0,1)))):
        im,tb=ciz(d,yn,d['bas'][y+'_Upperarm']+[0,-.06,0],.36); o.paste(Image.fromarray(im),(i*600,0)); np.save(sys.argv[2]+'_%d.npy'%i,tb)
    o.save(sys.argv[2]+'.png')
