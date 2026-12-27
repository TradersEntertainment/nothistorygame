# ucgen_boya.py [--yaz] [--cikti=<jpg>] ad… : modelin dokusunda komsu giysinin rengi kalmis tek tek ucgenler (biz_erkek4: bacagin arkasinda yesil etek ucgenleri). BOYA: ad -> [{kutu: GLB'de x,y,z araligi, ren: ucgenin
# duz rengi (Lab), kay: dokunun alinacagi yer (m, GLB), kem/alt/ust: kaynagin kemigi ve yukseklik araligi}]. Secilen ucgenin pikselleri, ayni kemige bagli saglam kumastan "kay" kadar yandaki noktanin rengini alir. Renk cesitleri (_c1, _c2) de boyanir. Ag degismez.
import sys,os,glob,shutil; import numpy as np; sys.path[:0]=['C:/oyun/arac/kadro','C:/oyun/ot/tools/yuz']; from PIL import Image; from scipy.spatial import cKDTree; from skimage.draw import polygon; import baslik_yumusat as BY
BOYA={'biz_erkek4':[{'kutu':[[-.12,.03],[.16,.296],[-.13,.0]],'ren':[24,-3,11],'kay':[0,-.05,0],'kem':'Calf','alt':.262,'duzsuz':1},{'kutu':[[-.1,-.065],[.32,.37],[-.075,-.02]],'ren':[24,-3,11],'kay':[0,.05,0],'alt':.4,'ust':.3}]}
TABAN={'biz_erkek4':.29,'osmanli_isci':.128,'venedik_denizci':.148,'osm_cocuk':.149}      # renk cesitlerinde bu yuksekligin altindaki baldir/uyluk (tozluk) ozgun dokudan geri alinir: cesit boyasi etek rengini tozluga da surmus
PIKSEL={'kanuni':[{'kutu':[[-.2,.2],[.672,.95],z],'leke':[[0,30],[-25,4],[-25,11]],'iyi':[[50,95],[-6,16],[16,60]],'kay':k} for z,k in (([.1,.21],[0,0,-.02]),([-.21,-.1],[0,0,.02]))],'leonardo':[{'kutu':[[-.15,.15],[.76,.86],[-.3,-.19]],'leke':[[30,100],[-12,9.5],[-15,17]],'iyi':[[18,60],[12,32],[12,40]],'kay':[0,0,-.012],'gen':7}]}
# PIKSEL: kutudaki leke rengindeki pikseller (ve 4 piksel cevresi) "kay" kadar yandaki en yakin iyi renkli pikselden dolar (Kanuni'nin kol agzinda yanik gibi koyu yer)
def piks(I,uv,n,h,w):      # donus: [(satir, sutun, ucgen)]
    R=[]
    for t in n:
        q=uv[I[t]]; r,c=polygon(q[:,1]*h-.5,q[:,0]*w-.5); m=q.mean(0); r=np.r_[r,int(m[1]*h)]; c=np.r_[c,int(m[0]*w)]; k=(r>=0)&(r<h)&(c>=0)&(c<w); R.append(np.c_[r[k],c[k],np.full(k.sum(),t)])
    return np.concatenate(R) if R else np.zeros((0,3),int)
def yer(p,I,uv,P,h,w):
    a,b,c=[uv[I[p[:,2],k]]*[w,h] for k in range(3)]; q=np.c_[p[:,1]+.5,p[:,0]+.5]; d=(b[:,0]-a[:,0])*(c[:,1]-a[:,1])-(c[:,0]-a[:,0])*(b[:,1]-a[:,1]); d=np.where(np.abs(d)<1e-9,1e-9,d); v=((q[:,0]-a[:,0])*(c[:,1]-a[:,1])-(c[:,0]-a[:,0])*(q[:,1]-a[:,1]))/d; s=((b[:,0]-a[:,0])*(q[:,1]-a[:,1])-(q[:,0]-a[:,0])*(b[:,1]-a[:,1]))/d
    v,s=np.clip(v,0,1),np.clip(s,0,1); return P[I[p[:,2],0]]*(1-v-s)[:,None]+P[I[p[:,2],1]]*v[:,None]+P[I[p[:,2],2]]*s[:,None]
if __name__=='__main__':
    o=dict(x[2:].split('=') for x in sys.argv[1:] if x[:2]=='--' and '=' in x); R=[]
    for ad in [a for a in sys.argv[1:] if a[:2]!='--']:
        D,I,ek=BY.oku(BY.KD+ad+'.glb')[4:7]; P=D['POSITION'].astype(float); uv=D['TEXCOORD_0'].astype(float); c=P[I].mean(1); q=uv[I].mean(1); F=sorted(glob.glob(BY.KD+ad+'_Color*.jpg'))[:1]+sorted(glob.glob(BY.KD+ad+'_c[12].jpg')); t0=np.asarray(Image.open(F[0]).convert('RGB')); L=BY.lab(t0[np.clip((q[:,1]*t0.shape[0]).astype(int),0,t0.shape[0]-1),np.clip((q[:,0]*t0.shape[1]).astype(int),0,t0.shape[1]-1)])
        kem=D['JOINTS_0'][np.arange(len(P)),D['WEIGHTS_0'].argmax(1)][I[:,0]]; isl=[]
        for b in BOYA.get(ad,[]):
            hh,ww=t0.shape[:2]; k3=uv[I]*.6+q[:,None]*.4; duz=np.ptp(t0[np.clip((k3[...,1]*hh).astype(int),0,hh-1),np.clip((k3[...,0]*ww).astype(int),0,ww-1)].astype(int),1).max(1)<14; ayni=(np.abs(L-b['ren'])<[7,2.5,4]).all(1)&(duz|bool(b.get('duzsuz'))); s=np.all([(c[:,i]>=b['kutu'][i][0])&(c[:,i]<=b['kutu'][i][1]) for i in range(3)],0)&ayni
            isl.append((b,s)); print(ad,'secilen ucgen',s.sum(),'kemik',{ek[k]:int((kem[s]==k).sum()) for k in np.unique(kem[s])})
        for f in F:
            im=np.asarray(Image.open(f).convert('RGB')).copy(); y0=im.copy(); h,w=im.shape[:2]
            for b,s in isl:
                p=piks(I,uv,np.where(s)[0],h,w); yn=(np.array([b.get('kem','') in ek[x] for x in kem]) if b.get('kem') else np.isin(kem,np.unique(kem[s])))&~ayni&(c[:,1]<b['alt'])&(c[:,1]>b.get('ust',0))&(L[:,0]>4); k=piks(I,uv,np.where(yn)[0],h,w); k=k[::max(1,len(k)//150000)]
                X=yer(p,I,uv,P,h,w)+b['kay']; j=cKDTree(yer(k,I,uv,P,h,w)).query(X)[1]; r=y0[k[j,0],k[j,1]]
                for dy in (-1,0,1):
                    for dx in (-1,0,1): im[np.clip(p[:,0]+dy,0,h-1),np.clip(p[:,1]+dx,0,w-1)]=r
                im[p[:,0],p[:,1]]=r
            for b in PIKSEL.get(ad,[]):
                from scipy.ndimage import binary_dilation as gen
                g=np.where(np.all([(c[:,i]>=b['kutu'][i][0])&(c[:,i]<=b['kutu'][i][1]) for i in range(3)],0))[0]
                if 'eksen' in b: rd=c[g][:,:2]-b['eksen']; nm=D['NORMAL'][I[g]].astype(float).mean(1); g=g[(nm[:,:2]*rd).sum(1)/np.maximum(np.linalg.norm(rd,axis=1),1e-6)>-.25]      # kolun ic yuzu karanlik kalir
                p=piks(I,uv,g,h,w); lb=BY.lab(im[p[:,0],p[:,1]]); ar=lambda A:np.all([(lb[:,i]>=A[i][0])&(lb[:,i]<=A[i][1]) for i in range(3)],0); M=np.zeros((h,w),bool); q0=ar(b['leke']); M[p[q0,0],p[q0,1]]=True; M=gen(M,iterations=int(b.get('gen',4))); kir=lb[:,1]>20; d=M[p[:,0],p[:,1]]&~kir; iyi=ar(b['iyi'])&~d
                X=yer(p,I,uv,P,h,w); j=cKDTree(X[iyi]).query(X[d]+b['kay'])[1]; im[p[d,0],p[d,1]]=im[p[iyi][j,0],p[iyi][j,1]]; print(ad,os.path.basename(f)[:24],'leke piksel',q0.sum(),'boyanan',d.sum())
            if f==F[0]: taban=im.copy()
            elif ad in TABAN:
                g=np.array(['Calf' in ek[x] or 'Thigh' in ek[x] or 'Foot' in ek[x] or 'Toe' in ek[x] for x in kem])&(c[:,1]<TABAN[ad]); p=piks(I,uv,np.where(g)[0],h,w)
                if taban.shape==im.shape: im[p[:,0],p[:,1]]=taban[p[:,0],p[:,1]]
                else: print('  boy ayri',taban.shape,im.shape)
            if 'cikti' in o:
                z=[]; 
                for T in (y0,im):
                    for yw in [float(x) for x in o.get('yaw','180,-150,0').split(',')]: z.append(BY.ciz(P,None,uv,I,np.asarray(Image.fromarray(T).resize((1024,1024))),yw,np.array([float(x) for x in o.get('mer','0,.28,0').split(',')]),float(o.get('ol',.2))))
                R.append(np.concatenate(z,1))
            if '--yaz' in sys.argv:
                y=BY.YD+os.path.basename(f); os.path.exists(y) or shutil.copy2(f,y); Image.fromarray(im).save(f,quality=95,subsampling=0)
    if R: Image.fromarray(np.concatenate(R,0).astype(np.uint8)).save(o['cikti'],quality=90)
