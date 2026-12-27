# yuz_yontu.py <kadro.glb> <cikti.glb> [ayar=deger…] : ORTAK PARCA. Yuzu yontar (dosya boyu ve dizinler ayni, yalniz kose yeri, normal ve istenirse doku degisir).
#   egim=8        bas bu kadar derece one iner (kalkik cene)            nas=.917 uc=.867 : burun koku ve ucu (y)
#   kemer=.007    burun sirtinda cikinti   dus=.006 uc asagi   ileri=.002 uc one   dar=.0 burun kanadi daralir (oran)
#   leke=1        burun sirtindaki soluk (renksiz) lekeyi cevre teniyle doldurur
import sys,io,json,struct; sys.path.insert(0,'C:/oyun/arac/kadro')
import numpy as np
from PIL import Image
from kadro_ekle import ac,agac,dinlen
g,c=sys.argv[1:3]; a={'egim':0,'kemer':0,'dus':0,'ileri':0,'dar':0,'nas':0,'uc':0,'leke':0}; a.update({k:float(v) for k,v in (x.split('=') for x in sys.argv[3:])})
b=bytearray(open(g,'rb').read()); j,A=ac(g); pr=j['meshes'][0]['primitives'][0]; at=pr['attributes']; V=A(at['POSITION']).astype(float); V0=V.copy(); Nn=A(at['NORMAL']).astype(float); F=A(pr['indices']).reshape(-1,3).astype(int); UV=A(at['TEXCOORD_0'])
N,par,sira=agac(j); R,Pk=dinlen(N,par,sira); ad=[N[k].get('name') for k in j['skins'][0]['joints']]; K={N[i].get('name'):Pk[i] for i in sira}; J=A(at['JOINTS_0']).astype(int); W=A(at['WEIGHTS_0']); w=lambda n:(W*(J==ad.index(n))).sum(1)
bas=w('Head')+sum(w(n) for n in ('Jaw','Agiz_R','Agiz_L','Kas_R','Kas_L','Kapak_R','Kapak_L','DudakUst','DudakAlt') if n in ad)
if a['egim']:
    t=-np.radians(a['egim'])*np.clip(bas+.5*w('NeckTwist02'),0,1); h=K['Head']; d=V-h; V=np.c_[h[0]+d[:,0]*np.cos(t)-d[:,1]*np.sin(t),h[1]+d[:,0]*np.sin(t)+d[:,1]*np.cos(t),V[:,2]]
if a['uc']:
    n,u=a['nas'],a['uc']; L=n-u; yz=V[bas>.5]; ucx=yz[(abs(yz[:,1]-u)<.004)&(abs(yz[:,2])<.006)][:,0].max(); kx=yz[(abs(yz[:,1]-n)<.004)&(abs(yz[:,2])<.006)][:,0].max()
    s=(n-V[:,1])/L; sirt=kx+(ucx-kx)*np.clip(s,0,1); on=np.clip((V[:,0]-(sirt-.030))/.022,0,1)*(bas>.5); G=lambda x,m,q:np.exp(-((x-m)/q)**2)
    V[:,0]+=a['kemer']*G(s,.42,.34)*np.exp(-(V[:,2]/.0085)**2)*on
    q=G(s,1.0,.30)*np.exp(-(V[:,2]/.0125)**2)*on; V[:,1]-=a['dus']*q; V[:,0]+=a['ileri']*q; V[:,2]*=1-a['dar']*G(s,.95,.35)*np.exp(-(V[:,2]/.020)**2)*on
oy=np.linalg.norm(V-V0,axis=1)>1e-6; tek=np.unique(np.round(V0,5),axis=0,return_inverse=True)[1].ravel(); fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); T=np.zeros((tek.max()+1,3)); [np.add.at(T,tek[F[:,i]],fn) for i in range(3)]; Y=T[tek]; Y/=np.linalg.norm(Y,axis=1,keepdims=True)+1e-12; Nn[oy]=Y[oy]
n0=struct.unpack('<I',b[12:16])[0]
def yaz(i,v):
    x=j['accessors'][i]; bv=j['bufferViews'][x['bufferView']]; o=28+n0+bv.get('byteOffset',0)+x.get('byteOffset',0); assert x['componentType']==5126 and not bv.get('byteStride'); r=v.astype('<f4').tobytes(); b[o:o+len(r)]=r
yaz(at['POSITION'],V); yaz(at['NORMAL'],Nn); im0=j['images'][0]; bv=j['bufferViews'][im0['bufferView']]; o=28+n0+bv.get('byteOffset',0); im=Image.open(io.BytesIO(bytes(b[o:o+bv['byteLength']]))).convert('RGB')
if a['leke']:
    from PIL import ImageDraw,ImageFilter
    H,Wd=im.height,im.width; o3=V[F]; m=(bas[F].min(1)>.5)&(abs(o3[...,2]).max(1)<.028)&(o3[...,1].max(1)<a['nas']+.002)&(o3[...,1].min(1)>a['uc']-.012); M=Image.new('L',im.size,0); d=ImageDraw.Draw(M); [d.polygon([tuple(p) for p in UV[t]*[Wd,H]],fill=255) for t in F[m]]
    x=np.asarray(im).astype(float); M=np.asarray(M)>0; mx=x.max(2); sat=(mx-x.min(2))/np.maximum(mx,1); ten=M&(sat>.34)&(mx>90); kot=M&(sat<.34)&(mx>110); kot=np.asarray(Image.fromarray((kot*255).astype('uint8')).filter(ImageFilter.MaxFilter(9)))>0; kot&=M; ten&=~kot
    top=np.zeros_like(x); ag=np.zeros((H,Wd))
    for r in (6,14,30,60):       # cevre teni: once yakin, yoksa uzak
        k=lambda z:np.asarray(Image.fromarray(z.astype('float32'),mode='F').filter(ImageFilter.GaussianBlur(r))) if False else None
    from scipy.ndimage import gaussian_filter as gf
    for r in (5,12,28,60):
        w_=gf(ten.astype(float),r); y_=np.stack([gf(x[...,i]*ten,r) for i in range(3)],2)/np.maximum(w_,1e-6)[...,None]; z=(ag==0)&(w_>.02); top[z]=y_[z]; ag[z]=1
    yum=gf(kot.astype(float),2.0)[...,None]*M[...,None]; x=x*(1-yum)+np.where(ag[...,None]>0,top,x)*yum; print('leke pikseli',int(kot.sum())); im=Image.fromarray(x.clip(0,255).astype('uint8'))
    s=io.BytesIO(); im.save(s,'JPEG',quality=95); s=s.getvalue(); assert o+bv['byteLength']>=len(b)-4,'doku sonda degil'; b=b[:o]+s+b'\0'*(-len(s)%4); bv['byteLength']=len(s); j['buffers'][0]['byteLength']=len(b)-28-n0
    js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4); bi=bytes(b[28+n0:]); b=b'glTF'+struct.pack('<II',2,28+len(js)+len(bi))+struct.pack('<I',len(js))+b'JSON'+js+struct.pack('<I',len(bi))+b'BIN\0'+bi
open(c,'wb').write(bytes(b)); print('oynayan kose',int(oy.sum()),'bitti',c)
