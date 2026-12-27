# paket.py: ORTAK PARCA. UV adalarini dikdortgen atlasa siki yerlestirir (en kucuk kutuya dondurur, uzun ada yatik durur, piksel payi kesin).
#   U2=paketle(U,F,en,boy,pay=5): U nx2 (metre olcekli, kose basina), F kx3 (kose numaralari). Donen U2 0..1 ; olcek hep ayni (yogunluk korunur)
import numpy as np
def adalar(n,F):
    p=np.arange(n)
    def bul(i):
        while p[i]!=i: p[i]=p[p[i]]; i=p[i]
        return i
    for a,b,c in F:
        a,b,c=bul(a),bul(b),bul(c); p[b]=a; p[c]=a
    r=np.array([bul(i) for i in range(n)]); return np.unique(r,return_inverse=True)[1]
def yerles(kut,en,boy):
    """skyline: kutular (w,h) tam sayi, yukseklige gore sirali; sigmazsa None"""
    sk=[(0,0,en)]; yer=[]
    for w,h in kut:
        iyi=None
        for i,(x,y,l) in enumerate(sk):
            if x+w>en: continue
            yy=y; k=i; kal=w
            while kal>0: yy=max(yy,sk[k][1]); kal-=sk[k][2]; k+=1
            if yy+h<=boy and (iyi is None or (yy+h,x)<iyi[:2]): iyi=(yy+h,x,yy)
        if iyi is None: return None
        ust,x,y=iyi; yer.append((x,y)); ys=[]; 
        for a,b,l in sk:
            if a+l<=x or a>=x+w: ys.append((a,b,l)); continue
            if a<x: ys.append((a,b,x-a))
            if a+l>x+w: ys.append((x+w,b,a+l-x-w))
        ys.append((x,ust,w)); ys.sort(); sk=[]
        for s in ys:
            if sk and sk[-1][1]==s[1] and sk[-1][0]+sk[-1][2]==s[0]: sk[-1]=(sk[-1][0],s[1],sk[-1][2]+s[2])
            else: sk.append(s)
    return yer
def paketle(U,F,en,boy,pay=5):
    U=np.asarray(U,float); ad=adalar(len(U),F); n=ad.max()+1; Q=[]; sira=np.argsort(ad,kind='stable'); sn=np.searchsorted(ad[sira],np.arange(n+1))
    for k in range(n):
        ix=sira[sn[k]:sn[k+1]]; q=U[ix]; iyi=None
        for a in np.radians(np.arange(0,90,3)):
            c,s=np.cos(a),np.sin(a); r=q@np.array([[c,-s],[s,c]]); b=r.max(0)-r.min(0); al=b[0]*b[1]+1e-9*a
            if iyi is None or al<iyi[0]*.985: iyi=(al,r,b)
        r,b=iyi[1],iyi[2]
        if b[1]>b[0]: r=np.stack([r[:,1],-r[:,0]],1); b=b[::-1]
        Q.append((ix,r-r.min(0),b))
    tb=max(q[2][0] for q in Q); alan=sum(q[2][0]*q[2][1] for q in Q); lo,hi=0.,min((en-2*pay)/tb,np.sqrt(en*boy/alan)); son=None
    for _ in range(16):
        o=(lo+hi)/2 if son is not None or _ else hi*.8
        kut=[(max(1,int(np.ceil(q[2][0]*o))+pay),max(1,int(np.ceil(q[2][1]*o))+pay),i) for i,q in enumerate(Q)]; kut.sort(key=lambda t:(-t[1],-t[0])); y=yerles([(a,b) for a,b,_i in kut],en-pay,boy-pay)
        if y is None: hi=o
        else: lo=o; son=(o,[(k[2],p) for k,p in zip(kut,y)])
    assert son is not None,'atlasa sigmadi'
    o,Y=son; R=np.zeros_like(U)
    for i,(x,y) in Y: ix,r,b=Q[i]; R[ix]=(r*o+[x+pay,y+pay])/[en,boy]
    return R,o,n
