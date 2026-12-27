# pay_benzet.py <dok klasoru> <cikti.jpg> ad… : giysi derinlik payini (isik.gd KOSE, köşe alfasi 237-251) oyunu acmadan benzetir. Kisi basina satir: paysiz, payli, fark (kirmizi: payin
# degistirdigi, rengi ayri piksel). Dokum: tests/_cevre/kadro_dok.tscn. isaret_duz.py bunu kullanir.
import sys,json,glob,os; import numpy as np; from PIL import Image
sys.path.insert(0,'C:/oyun/ot/tools/yuz'); import ortak
KD='C:/oyun/f2r/assets/models/g/kadro/'
class M: pass
def yukle(dk,ad):
    d=dk+'/'+ad+'.'; m=M(); m.ad=ad; f=lambda e,t:np.fromfile(d+e+'.bin',t)
    m.v=f('v','<f4').reshape(-1,3).astype(float); n=len(m.v); m.n=f('n','<f4').reshape(-1,3).astype(float); m.uv=f('uv','<f4').reshape(-1,2).astype(float); m.bo=f('bo','<i4').reshape(n,-1); m.we=f('we','<f4').reshape(n,-1).astype(float); m.we/=np.maximum(m.we.sum(1,keepdims=True),1e-9)
    m.ix=f('ix','<i4').reshape(-1,3)[:,::-1].copy()      # Godot saat yonu -> on yuz saat yonunun tersi
    k=json.load(open(d+'kemik.json')); m.kad=[x[0] for x in k]; m.T=[np.array([x[1] for x in k]).reshape(-1,3,4)]; m.tad=['dur']
    if os.path.exists(d+'poz.bin'):
        p=json.load(open(d+'poz.json')); m.T=list(np.fromfile(d+'poz.bin','<f4').reshape(len(p),-1,3,4).astype(float)); m.tad=p
    m.cl=np.fromfile(d+'cl.bin','<f4').reshape(-1,4) if os.path.exists(d+'cl.bin') else np.ones((n,4)); a=np.floor(m.cl[:,3]*255+.5).astype(int)
    m.a=np.where((a>=237)&(a<240),a+15,np.where(a>251,0,np.where(a>=240,a,0)))
    c=sorted(glob.glob(KD+ad+'_Color*.jpg')); m.tex=np.asarray(Image.open(c[0]).convert('RGB').resize((1024,1024))) if c else np.full((8,8,3),160,np.uint8); return m
def poz(m,T): 
    H=np.c_[m.v,np.ones(len(m.v))]; return np.einsum('nk,nkij,nj->ni',m.we,T[m.bo],H),np.einsum('nk,nkij,nj->ni',m.we,T[m.bo][...,:3],m.n)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def pay(a,P,N,B):        # isik.gd KOSE ile ayni; B: satirlar ekran x, y, derinlik (+ bakana yakin). donus: kose basina geri pay (m)
    h=np.maximum(P[:,1],0); b=-B[2]; g=np.select([(a==240)|(a>=247),a==241,a==242,a==246,a==244,a==243],[.10,.025,.12,.34,.02,.10*ss(0,.3,(N@b)/np.maximum(np.linalg.norm(N,axis=1),1e-9))],0.)
    g=np.where(a==245,.025,g); g=np.maximum(g,np.select([a>=247,a>=245],[np.clip(1.6*h-.16*(a-246),0,.35),np.clip(2.5*(h-.12),0,.35)],0.)); g=np.minimum(g,np.maximum(h-.03,0)*.7/max(-b[1],.15)); return np.where(a>0,g,0)
def bakis(yaw,eg):       # yaw 0: onden (+z), derece; eg: yukaridan bakis
    y,e=np.radians(yaw),np.radians(eg); z=np.array([np.sin(y)*np.cos(e),np.sin(e),np.cos(y)*np.cos(e)]); x=np.array([np.cos(y),0,-np.sin(y)]); return np.stack([x,np.cross(z,x),z])
def ciz(m,P,B,g,mer,ol,boy,uv=None):
    Q=P@B.T; Q=Q.copy(); Q[:,2]-=g; im,t,b=ortak.cizdoku(Q,m.ix,m.uv if uv is None else uv,m.tex,np.eye(3),mer,ol,boy=boy,isik=False)[:3]; return im,t,b
def ciz2(m,P,B,mer,ol,boy):      # tam boy dokudan, 2 kat ince ornekli, isiksiz resim (m.tam ya da m.tex)
    n=boy*2; im,t,b=ciz(m,P,B,0,mer,ol,n); k=t>=0; T=getattr(m,'tam',m.tex); h,w=T.shape[:2]; bb=b[k]/b[k].sum(1,keepdims=True); u=(m.uv[m.ix[t[k]]]*bb[:,:,None]).sum(1); im=im.copy(); im[k]=T[np.clip((u[:,1]*h).astype(int),0,h-1),np.clip((u[:,0]*w).astype(int),0,w-1)]; return im.reshape(boy,2,boy,2,3).mean((1,3))
if __name__=='__main__':
    dk,cik=sys.argv[1:3]; L=sys.argv[3:]; S=[]; Y=[(20,8),(-60,8),(180,8)]
    for ad in L:
        m=yukle(dk,ad); P,N=poz(m,m.T[0]); r=[]
        for y,e in Y:
            B=bakis(y,e); Q=P@B.T; mer=(np.median(Q[:,0]),.5); a,ta,_=ciz(m,P,B,0,mer,.55,480); b,tb,_=ciz(m,P,B,pay(m.a,P,N,B),mer,.55,480); f=(np.abs(a.astype(int)-b).sum(2)>60)&(ta!=tb); c=b//2; c[f]=[255,40,40]; r+=[a,b,c]
        S.append(np.concatenate(r,1)); print(ad,{int(k):int((m.a==k).sum()) for k in np.unique(m.a)})
    Image.fromarray(np.concatenate(S,0).astype(np.uint8)).save(cik,quality=88)
