# cesit_artik.py [--yaz] [--cikti=<jpg>] [ad…|hepsi] : kumas renk cesitlerinde (<ad>_c1.jpg, _c2.jpg) boyanmadan kalmis yer arar (vezirin mavi cesidinin ensesinde yesil leke).
# GLB'de on +X, yan Z. --yan=.2: govde ekseninden en cok bu kadar yan. --ust=.6 : yalniz boyun bu payindan yukarisi (cizme ve pabuc kumasla ayni renkte olabilir). Once --cikti ile BAK, sonra yalniz gercek kusurlulari adiyla yaz.
# Yol: taban dokusu ile cesit arasinda rengi DEGISMIS piksellerden "taban rengi -> yeni renk" cizelgesi cikarilir (Lab kutulari); ayni taban renginin cogu degismisken (PAY) degismeden kalan,
# yuzu olan ve KUMAS ucgeni (ten, kafa degil) pikseller ayni cizelgeyle boyanir. Yazmadan once eski doku D:/oyun_gecici/yedek_gece28/KADRO/ altina.
import sys,os,glob,shutil; import numpy as np; sys.path[:0]=['C:/oyun/arac/kadro','C:/oyun/ot/tools/yuz']; from PIL import Image; import baslik_yumusat as BY
from scipy import ndimage as nd
KD,YD=BY.KD,BY.YD; PAY=.6
def rgb(L):
    y=(L[...,0]+16)/116; f=np.stack([y+L[...,1]/500,y,y-L[...,2]/200],-1); c=np.where(f>.206893,f**3,(f-16/116)/7.787)*np.array([.9505,1,1.089])@np.linalg.inv(np.array([[.4124,.2126,.0193],[.3576,.7152,.1192],[.1805,.0722,.9505]])); c=np.clip(c,0,1); return np.clip(np.where(c>.0031308,1.055*c**(1/2.4)-.055,12.92*c)*255+.5,0,255).astype(np.uint8)
def B0(L): return (np.clip(L[...,0]/8,0,12).astype(int)*32+np.clip(L[...,1]/4+16,0,31).astype(int))*32+np.clip(L[...,2]/4+16,0,31).astype(int)
def raster(UV,I,h,w,sec):
    from PIL import ImageDraw; im=Image.new('L',(w,h)); d=ImageDraw.Draw(im); q=UV[I]*[w,h]
    for t in np.where(sec)[0]: d.polygon([tuple(x) for x in q[t]],fill=255)
    return np.asarray(im)>0
if __name__=='__main__':
    o=dict(x[2:].split('=') for x in sys.argv[1:] if x[:2]=='--' and '=' in x); A=[a for a in sys.argv[1:] if a[:2]!='--']
    if A==['hepsi']: A=sorted({os.path.basename(f)[:-7] for f in glob.glob(KD+'*_c[12].jpg')})
    R=[]
    for ad in A:
        if not os.path.exists(KD+ad+'.glb'): print(ad,'glb yok'); continue
        b,j,bn,pr,D,I,ek=BY.oku(KD+ad+'.glb'); P=D['POSITION'].astype(float); UV=D['TEXCOORD_0'].astype(float); J,W=D['JOINTS_0'],D['WEIGHTS_0']; bas=np.isin(J,[i for i,x in enumerate(ek) if x=='Head' or any(q in x for q in BY.YUZ)]); wh=(bas*W).sum(1); al=np.linalg.norm(np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]),axis=1)/2
        t0=Image.open(sorted(glob.glob(KD+ad+'_Color*.jpg'))[0]).convert('RGB'); T0=np.asarray(t0); h,w=T0.shape[:2]; L0=BY.lab(T0); nm=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); nm/=np.maximum(np.linalg.norm(nm,axis=1,keepdims=True),1e-12); nm*=np.sign((nm*D['NORMAL'][I].astype(float).mean(1)).sum(1,keepdims=True))
        gv=((wh[I].max(1)<.5)|((wh[I].max(1)<.97)&(nm[:,0]<-.2)))&(np.abs(P[I].mean(1)[:,2])<float(o.get('yan',.2)))&(P[I][:,:,1].min(1)>float(o.get('ust',.6))*P[:,1].max()); govde=raster(UV,I,h,w,gv)
        nt=np.bincount(B0(L0)[raster(UV,I,h,w,wh[I].min(1)>.97)],minlength=13*1024); tenli=nd.gaussian_filter((nt/max(nt.sum(),1)).reshape(13,32,32),.7).ravel()>.002; boy=raster(UV,I,h,w,wh[I].max(1)>=.5)
        for c in ('c1','c2'):
            f=KD+f'{ad}_{c}.jpg'
            if not os.path.exists(f): continue
            T1=np.asarray(Image.open(f).convert('RGB').resize((w,h)) if Image.open(f).size!=(w,h) else Image.open(f).convert('RGB')); L1=BY.lab(T1); dl=L1-L0; dg=np.linalg.norm(dl[...,1:],axis=2); de=dg>6; de=nd.median_filter(de.astype(np.uint8),5)>0
            B=B0(L0); n=np.bincount(B[govde],minlength=13*1024); m=np.bincount(B[govde&de],minlength=13*1024); pay=m/np.maximum(n,1)
            # seyrek kutular komsusundan tamamlanir (3B yumusatma)
            g3=lambda x: nd.gaussian_filter(x.reshape(13,32,32).astype(float),(1,1.2,1.2)).ravel()
            ms=g3(m); pay=ms/np.maximum(g3(n),1e-6); ort=np.stack([g3(np.bincount(B[govde&de],weights=dl[govde&de][:,k],minlength=13*1024))/np.maximum(ms,1e-6) for k in range(3)],1); bek=np.linalg.norm(ort[:,1:],axis=1)
            kal=govde&(dg<.55*bek[B])&(bek[B]>9)&(pay[B]>PAY)&(ms[B]>5)&~(tenli[B]&boy); kal=nd.binary_opening(kal,iterations=1)
            lb,k=nd.label(kal); s=np.bincount(lb.ravel(),minlength=k+1); s[0]=0; kal=s[lb]>=150      # tek tuk benek degil
            # yuzeydeki alan (cm2)
            q=UV[I].mean(1); px=np.clip((q*[w,h]).astype(int),0,[w-1,h-1]); us=kal[px[:,1],px[:,0]]&gv; cm=al[us].sum()*1e4
            print(f'{ad:22s} {c} kalan {int(kal.sum()):7d} px  {cm:7.0f} cm2  degisen {int((govde&de).sum()):8d}',flush=True)
            if kal.any() and ('--yaz' in sys.argv or 'cikti' in o):
                a=nd.gaussian_filter(nd.binary_dilation(kal,iterations=3).astype(float),1.5)*(govde|nd.binary_dilation(kal,iterations=4)); a=np.where(de&~nd.binary_dilation(kal,iterations=2),0,a)*np.clip(1-(dl[...,1:]*ort[B][...,1:]).sum(-1)/np.maximum(bek[B]**2,1),0,1); L=L1+a[...,None]*ort[B]*(pay[B]>.25)[...,None]; Y=np.where((a>.01)[...,None],rgb(L),T1)
                if 'cikti' in o:
                    mr=P[I[us]].reshape(-1,3).mean(0) if us.any() else P.mean(0); r=[]
                    for yw in (0,180):
                        for tx in (T1,Y): r.append(BY.ciz(P,None,UV,I,np.asarray(Image.fromarray(tx).resize((1024,1024))),yw,np.array([0,P[:,1].max()-.42,0]),.3))
                    R.append(np.concatenate(r,1))
                if '--yaz' in sys.argv:
                    os.path.exists(YD+f'{ad}_{c}.jpg') or shutil.copy2(f,YD+f'{ad}_{c}.jpg'); Image.fromarray(Y).save(f,quality=94,subsampling=0)
    if R: Image.fromarray(np.concatenate(R,0).astype(np.uint8)).save(o['cikti'],quality=88)
