import json,sys,numpy as np
sys.path.insert(0,'/tmp/claude-0/s/883452612122/scratchpad/uskudar')
from egim import H,h
from scipy.ndimage import gaussian_filter1d
J=json.load(open('/tmp/claude-0/s/883452612122/scratchpad/koy/p12/devir/ist3d/p12/cikti/uskudar.json'))
F=np.array([1015.,-665.])
# --- çizilen arazi ağı (LOD0, 6 m; köşegen (i+1,j)-(i,j+1))
def hc(x,z,a=6.):
    x=np.asarray(x,float); z=np.asarray(z,float); u=(x+2304)/a; v=(z+2304)/a; i=np.floor(u); j=np.floor(v); fu=u-i; fv=v-j; X=lambda p:p*a-2304
    A=h(X(i),X(j)); B=h(X(i+1),X(j)); C=h(X(i),X(j+1)); D=h(X(i+1),X(j+1))
    return np.where(fu+fv<=1, A+(B-A)*fu+(C-A)*fv, D+(C-D)*(1-fu)+(B-D)*(1-fv))
# --- kıyı çizgisi: iskele ekseninden (F'den denize) iki yana, h=0 kesişmesi eksene dik taramayla değil, kaba köşelerle çekilip inceltilir
K=np.array([(760,-600),(848,-628),(873,-654),(930,-662),(956,-658),(983,-666),(1003,-692),(1027,-710),(1044,-737),(1067,-747),(1110,-812),(1180,-870),(1240,-900)],float)
def sik(P,ad=1.):
    L=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]; s=np.arange(0,L[-1],ad); return np.stack([np.interp(s,L,P[:,k]) for k in (0,1)],1)
def normal(P):   # karaya bakan birim normal
    t=np.gradient(P,axis=0); t/=np.hypot(*t.T)[:,None]; n=np.stack([-t[:,1],t[:,0]],1); return n   # t = +x doğru; kara +z/sağ yanda
def oturt(P,it=6):
    for _ in range(it):
        n=normal(gaussian_filter1d(P,6,axis=0,mode='nearest')); d=np.arange(-30,30.01,.25)
        Q=P[:,None]+n[:,None]*d[None,:,None]; v=h(np.clip(Q[...,0],641,1259),np.clip(Q[...,1],-899,-401)); 
        o=[]
        for i in range(len(P)):
            s=np.where((v[i,:-1]<=0)&(v[i,1:]>0))[0]
            o.append(d[s[np.argmin(abs(d[s]))]] if len(s) else 0.)
        P=P+n*np.array(o)[:,None]; P=gaussian_filter1d(P,2,axis=0,mode='nearest')
    return P
KIYI=oturt(sik(K))
CUR=sik(gaussian_filter1d(KIYI,22,axis=0,mode='nearest'))
# yerel x: +x = kıyı boyunca eksi yön (P12'nin +x'i); köken: F'nin denize dik ayağı
N=normal(CUR)
def ayak(p): i=np.argmin(np.hypot(*(CUR-p).T)); return i
i0=ayak(F)
def esle(x,z):
    """köy yereli (x kıyı boyu, z deniz +) → v2 nokta, dönüş (derece, Godot y)"""
    i=np.clip(i0-x,2,len(CUR)-3); a=int(np.floor(i)); f=i-a; c=CUR[a]*(1-f)+CUR[a+1]*f; n=N[a]*(1-f)+N[a+1]*f; n/=np.hypot(*n)
    # kıyının gerçek çizgisi: eğrinin üstünden denize/karaya kayma, içeride söner
    dd=np.arange(-40,40.01,.25); q=c+n*dd[:,None]; v=h(q[:,0],q[:,1]); s=np.where((v[:-1]<=0)&(v[1:]>0))[0]; k=dd[s[np.argmin(abs(dd[s]))]] if len(s) else 0.
    d=-z+k*np.exp(-max(-z,0)/45.); p=c+n*d; s_=-n
    return p, np.degrees(np.arctan2(s_[0],s_[1]))
if __name__=='__main__':
    print('i0',i0,CUR[i0],'normal',N[i0],'F yerel z',-np.hypot(*(F-CUR[i0])))
    for x in range(-140,141,20): p,a=esle(x,0); print(x,p.round(1),round(a,1),'h',round(float(h(*p)),2),'20/40/80 m iceride',[round(float(h(*esle(x,-q)[0])),1) for q in (20,40,80,120,160)])
