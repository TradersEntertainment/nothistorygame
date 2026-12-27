from etiket import *
from PIL import Image
def coz(m):
    c,h,s,v,M,bas,el,ayak=etiketle(m); P,I=m['P'],m['I']; x,y,z=M.T; r=np.hypot(x,z); L=np.full(len(I),-1); S=AD.index
    hw=(h+180)%360-180     # kirmizi cevresi -180..180
    L[:]=S('kaftan')
    yes=(h>75)&(h<200)&(s>.35)&(v>.12)
    n=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
    dis=(n[:,0]*x+n[:,2]*z)/np.maximum(r,1e-6)
    koyu=(v<.32)
    L[yes&(y<.80)]=S('entari')
    on=(x>.03)&(abs(z)<.052)&(y>.17)&(y<.80); L[on&(L==S('kaftan'))&(dis>-.2)&(abs(z)<.036)]=S('entari')
    L[(y<.6)&koyu]=S('astar'); L[(y<.62)&(dis<-.25)&~yes]=S('astar'); L[(abs(z)>.2)&koyu&(s<.7)]=S('astar')
    L[(y<.33)&(r<1)&(s<.42)&(v<.42)&(np.hypot(x,abs(z)-.09)<.075)]=S('cizme'); L[(y<.11)]=S('cizme')
    L[el>.5]=S('el')
    fur=(y>.68)&(y<.87)&(hw>4)&(hw<34)&(s>.25)&(s<.72)&(v<.62)&(abs(z)<.16)&(L==S('kaftan')); L[fur]=S('kurk')
    L[bas>.5]=S('bas'); L[(y>.79)&(r<.068)&(bas<=.5)&(y<.9)&(hw>8)&(hw<40)&(v>.2)&(n[:,1]<.75)]=S('bas')
    L[(y>.86)&(s<.36)&(v>.38)&(bas>.3)]=S('sarik'); L[(y>.93)&((hw<8)|(hw>350))&(s>.55)]=S('kavuk')
    L[24030:]=S('agiz')
    return L
def yumusat(m,L,tur=6,kilit=()):
    """komsu cogunluguyla temizler (kaynatilmis kose uzerinden)"""
    I=kaynat(m['P'],1e-5)[m['I']]; e=np.sort(np.concatenate([I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]]),1); t=np.tile(np.arange(len(I)),3)
    k=e[:,0].astype(np.int64)*10**6+e[:,1]; o=np.argsort(k); k=k[o];t=t[o]; es=k[1:]==k[:-1]; a,b=t[:-1][es],t[1:][es]
    for _ in range(tur):
        S=np.zeros((len(I),len(AD))); np.add.at(S,(a,L[b]),1); np.add.at(S,(b,L[a]),1); S[np.arange(len(I)),L]+=.9; Y=S.argmax(1); Y[L==10]=10; L=Y
    # bas: yalniz en buyuk parca; kalani komsusuna (sarik/kurk) gecer
    x=(L[a]==2)&(L[b]==2); c=connected_components(coo_matrix((np.ones(x.sum()),(a[x],b[x])),(len(I),len(I))),directed=False)[1]; w=np.bincount(c[L==2]); k=(L==2)&(c!=w.argmax()); y=m['P'][m['I']][:,:,1].mean(1); L=L.copy(); L[k]=np.where(y[k]>.86,0,3)
    # sinir oluktan gecsin: sarik-alin/ense ve boyun-yaka
    from kesim import oluk_kes
    cc,h,sa,v,M,*_=etiketle(m); ust=y>.84; white=np.clip((.40-sa)/.10,-1,1)*(v>.33); rh=np.where(ust&(M[:,0]>.005),-white,0); ic=oluk_kes(m['P'],m['I'],L==2,rh); ic[L==10]=False; de=ic&(L!=2); L[(L==2)&~ic]=np.where(ust[(L==2)&~ic],0,3); alt=(L==3)&(y<.80)&(M[:,0]>.02)&(abs(M[:,2])<.04); L[alt]=6; L[ic]=2; print('oluk: degisen',int(de.sum()))
    x=(L[a]==2)&(L[b]==2); c=connected_components(coo_matrix((np.ones(x.sum()),(a[x],b[x])),(len(I),len(I))),directed=False)[1]; w=np.bincount(c[L==2]); k=(L==2)&(c!=w.argmax()); L[k]=np.where(y[k]>.86,0,3)
    # kurk: kahverengi ve turuncu komsu oyuyla, sonra oluktan
    aday=(y>.66)&(y<.88)&(L!=2)&(L!=0)&(L!=1)&(L!=8)&(L!=10); kah=np.where((h>8)&(h<31)&(sa<.77)&~((h>27)&(v>.45)),1.,0.)*(1-np.clip((sa-.68)/.10,0,1)*.8); kah[(h>75)&(h<200)]=0; kah[(v<.22)&(M[:,0]>-.02)]*=.6; q=kah.copy()
    for _ in range(12):
        S=q*1.0; n_=np.ones(len(I)); np.add.at(S,a,q[b]); np.add.at(S,b,q[a]); np.add.at(n_,a,1); np.add.at(n_,b,1); q=.35*kah+.65*S/n_
    f=aday&(q>.42); L[(L==3)&~f]=4; x=f[a]&f[b]; c=connected_components(coo_matrix((np.ones(x.sum()),(a[x],b[x])),(len(I),len(I))),directed=False)[1]; w=np.bincount(c[f]); f&=np.isin(c,np.nonzero(w>120)[0]); f=oluk_kes(m['P'],m['I'],f,np.clip((kah-.5)*2.5,-1,1),bant=.008)&aday
    # kurk icindeki delikler
    x=~f[a]&~f[b]; c=connected_components(coo_matrix((np.ones(x.sum()),(a[x],b[x])),(len(I),len(I))),directed=False)[1]; w=np.bincount(c,minlength=len(I)); dl=(~f)&aday&(w[c]<90); f|=dl; L[f]=3; print('kurk',int(f.sum()),'delik',int(dl.sum()))
    return L,(a,b)
if __name__=='__main__':
    m=yukle('fatih','C:/oyun/f2r/assets/models/g/kadro/fatih.glb'); L=coz(m); L,_=yumusat(m,L); P,I=m['P'],m['I']; np.save('etiket.npy',L)
    e=np.linalg.norm(np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]),axis=1)/2*1.8**2
    for i,a in enumerate(AD): print(a,int((L==i).sum()),'m2 %.3f'%e[L==i].sum())
    K=[]; tx=np.asarray(doku(m))
    for az in (0,50,120,180,-120,-50):
        t=np.radians(az); f=np.array([np.cos(t),0,np.sin(t)]); R=np.array([[f[2],0,-f[0]],[0,1,0],f]); 
        a=cizdoku(P,I,m['UV'],tx,R,(0,.5),.52,900,renk_tri=REN[L]/255.)[0]; K.append(a[:,150:750])
    Image.fromarray(np.hstack(K)).save('C:/oyun/kare/gece28/FATIH/z_etiket.jpg',quality=88)
