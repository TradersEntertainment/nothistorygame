#!/usr/bin/env python3
"""kumas_sarkit.py <girdi.glb> <cikti.glb> [--ad <model adı>] [--kuru]
W20 FX3-A. T pozda KOLUN ALTINDA sarkan kumaşın (şal ucu, pelerin, duvak) onarımı.
Kök: Tripo'nun deri bağlaması T pozda kolun altında sarkan kumaşı kola (ön kol / üst kol) bağlıyor; kol inince kumaş kolla ~80°
dönüp gövdenin içinden geçiyor, kalça hizasında yatay "kanat" oluyor (13 biz_kadin2 şalı; biz_erkek2/3, yakovos, kolomb,
latin_kaptan_v pelerinleri, bizans_pecheli duvağı). Gövdeye bağlı pelerinlerde (imparator, giustiniani2, macar_elci, novo_madenci)
kumaş kol açıklığında geniş düz levha kalıyor (elin 20-35 cm dışına). Ağırlığı gövdeye vermek (pelerin_onar.py --kol) tek başına
yetmez: konum da T pozun konumu.
Çözüm (benzetim + ters deri): kol T pozdan BAŞVURU POZU'na (POZ: 3° açık, 7° önde, dirsek 27°) inerken bölgenin kumaşı kütle-yay
benzetimiyle (kumas_sim.cpp, XPBD: kenar uzaması, bükülme, çift yüz bağı, gövde/kol/el derisi ve zeminle çarpışma) düşürülür; buruşuk,
yer değiştirme alanı yumuşatılarak alınır (T pozunun kıvrımları kalır). Sonra ağırlık yeniden verilir (pelerin: kenarından uyumlu yayılım,
sırttaki kumaşta baldır/ayak payı uyluk ve leğene; şal: gövde + üst kol) ve T poz konumu, o ağırlıklarla benzetilen yere çıkacak biçimde
geri çözülür: V = (toplam w_i D_i)^-1 p'. Kolun üstündeki kumaş (eksenden R içinde), gömlek önü, bacak, yüz ve öbür her köşe AYNEN
kalır (denetlenir). Köşe sayısı, üçgenler, UV, renk, iskelet, animasyonlar değişmez; dosya boyu aynı.
Gerekir: numpy, scipy, PIL, g++ (kumas_sim.so ilk kullanımda bu dizine derlenir).
Kolun taşıdığı kumaşın kol payı >= 0,15'tir: oyunda GDeri (KUMAS_KOL_PAY) bunu kolun tabanı saymaz.
Aynı model yeniden üretilirse/yüzü değişirse araç yeni GLB'ye yeniden uygulanır (iki kez UYGULANMAZ: girdi onarılmamış olmalı)."""
import sys, os, io, ctypes, subprocess
from collections import defaultdict
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
import scipy.sparse as sp
from glb import oku, acc, yaz
from el_onar import yerinde


def yukle(yol):
    j,b=oku(yol)
    assert len(j["meshes"])==1 and len(j["meshes"][0]["primitives"])==1
    pr=j["meshes"][0]["primitives"][0]
    V=acc(j,b,pr["attributes"]["POSITION"]).astype(float)
    J=acc(j,b,pr["attributes"]["JOINTS_0"]).astype(int)
    W=acc(j,b,pr["attributes"]["WEIGHTS_0"]).astype(float)
    F=acc(j,b,pr["indices"]).ravel().reshape(-1,3).astype(int)
    sk=j["skins"][0]
    ad_=[j["nodes"][x]["name"] for x in sk["joints"]]
    ibm=acc(j,b,sk["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1).astype(float)
    B={a:np.linalg.inv(ibm[k]) for k,a in enumerate(ad_)}
    return j,b,pr,V,J,W,F,ad_,B


def doku(j,b):
    bv=j['bufferViews'][j['images'][0]['bufferView']]; o=bv.get('byteOffset',0)
    return Image.open(io.BytesIO(bytes(b[o:o+bv['byteLength']]))).convert('RGB')


POZ=dict(abd=(3,3),sag=(7,7),dir_=(27,27))
EL_=('Hand','Thumb','Index','Middle','Ring','Pinky','Avuc')
YEN=('minotto','galata_noter')
AYAR={ # R: kolda kalan yarıçap; TIP: 'pel' pelerin/duvak, 'sal' omuz şalı; EN, HEM: bölge ağırlığı hesabının ilk tahmini
 'biz_kadin2':dict(R=.055,EN=.38,HEM=.30,TIP='sal'),
 'biz_erkek2':dict(R=.055,EN=.3,HEM=None,TIP='pel'),
 'biz_erkek3':dict(R=.055,EN=.3,HEM=None,TIP='pel'),
 # biz_erkek YOK: benzetim pelerinini parçalıyor (26 fıçı taşırken yırtık etek, kara yama); özgün modeli iyi (W20 FX3 çürütücü)
 'yakovos':dict(R=.055,EN=.3,HEM=None,TIP='pel'),
 'kolomb':dict(R=.06,EN=.3,HEM=None,TIP='pel'),
 'latin_kaptan_v':dict(R=.055,EN=.3,HEM=None,TIP='pel'),
 'imparator':dict(R=.055,EN=.3,HEM=None,TIP='pel'),
 'giustiniani2':dict(R=.055,EN=.3,HEM=None,TIP='pel'),
 'macar_elci':dict(R=.055,EN=.3,HEM=None,TIP='pel'),
 'novo_madenci':dict(R=.055,EN=.3,HEM=None,TIP='pel'),
 'bizans_pecheli':dict(R=.055,EN=.3,HEM=None,TIP='pel',RENK=lambda c:(c[:,0]>=c[:,2]+3)&(c.mean(1)>95),UZAK=.10),
}


def ss(x): x=np.clip(x,0,1); return x*x*(3-2*x)


def poli(P,s):
    """P (n,3) kırık çizgi, s uzunluklar -> noktalar (son parça uzar)"""
    L=np.linalg.norm(np.diff(P,axis=0),axis=1); C=np.r_[0,np.cumsum(L)]
    k=np.clip(np.searchsorted(C,s,side='right')-1,0,len(L)-1); t=(s-C[k])/L[k]
    return P[k]+(P[k+1]-P[k])*t[:,None]


def kemik(adl,y,*on): return [k for k,n in enumerate(adl) if n.startswith(y) and any(n[2:].startswith(o) for o in on)]


def rot(eks,a):
    eks=np.array(eks,float); eks/=np.linalg.norm(eks); K_=np.array([[0,-eks[2],eks[1]],[eks[2],0,-eks[0]],[-eks[1],eks[0],0]])
    return np.eye(3)+np.sin(a)*K_+(1-np.cos(a))*K_@K_


def yay(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b); c=np.cross(a,b); n=np.linalg.norm(c)
    return np.eye(3) if n<1e-9 else rot(c,np.arctan2(n,a@b))


def pozD(adl,B,abd=(4,4),sag=(8,8),dir_=(28,28),ic=(0,0)):
    """kemik başına delta matrisi; kol: abd dışa, sag öne, dirsek öne (derece), ic: üst kol kendi ekseninde içe"""
    D=np.repeat(np.eye(4)[None],len(adl),0)
    for k,(y,yan) in enumerate((('L_',-1),('R_',1))):
        S,E,H=(B[y+n][:3,3] for n in('Upperarm','Forearm','Hand'))
        if (E-S)[2]*yan<0: yan=-yan
        r=np.radians
        hd=np.array([np.sin(r(sag[k])),-1.*np.cos(r(sag[k])),yan*np.tan(r(abd[k]))]); hd/=np.linalg.norm(hd)
        R0=yay(E-S,hd)
        # ön kol: üst kolla hizala + dirsek öne
        ek=np.cross(hd,[1,0,0]); ek/=np.linalg.norm(ek)
        R1=rot(ek,r(dir_[k]))@yay(R0@(H-E),hd)@R0
        def M(R,p,q):
            m=np.eye(4); m[:3,:3]=R; m[:3,3]=q-R@p; return m
        D0=M(R0,S,S); E1=D0[:3,:3]@E+D0[:3,3]; D1=M(R1,E,E1)
        for i,n in enumerate(adl):
            if n.startswith(y):
                if n[2:].startswith('Upperarm'): D[i]=D0
                elif n[2:].startswith('Forearm') or n[2:6] in('Hand','Thum','Inde','Midd','Ring','Pink','Avuc'): D[i]=D1
    return D


def onar(yol,ad,ay,verbose=True):
    j,b,pr,V,J,W,F,adl,B=yukle(yol)
    n=len(V); nb=len(adl)
    _,ilk,g=np.unique(np.round(V,5),axis=0,return_index=True,return_inverse=True); g=g.ravel()
    U=V[ilk]; m=len(U)
    Y=np.zeros((m,nb)); 
    for c in range(4): np.add.at(Y,(np.arange(m),J[ilk,c]),W[ilk,c])
    Fw=g[F]
    D=pozD(adl,B,**POZ)
    def lbs(Y_,X): 
        M=np.einsum('vb,bij->vij',Y_,D); return np.einsum('vij,vj->vi',M,np.c_[X,np.ones(len(X))])[:,:3],M
    P0,_=lbs(Y,U)          # şimdiki deriyle başvuru pozu
    Pn=P0.copy(); Yn=Y.copy(); bolge=np.zeros(m)
    kol_hep=kemik(adl,'L_','Upperarm','Forearm',*EL_)+kemik(adl,'R_','Upperarm','Forearm',*EL_)
    ahep=Y[:,kol_hep].sum(1)
    R=ay['R']
    don_z=B['L_Upperarm'][2,3]; don_u=B['R_Upperarm'][2,3]; ic=(U[:,2]>min(don_z,don_u)-.0)&(U[:,2]<max(don_z,don_u)+.0)
    donor=np.nonzero((ahep<0.02)&ic)[0]
    for y in('L_','R_'):
        S,E,H=(B[y+k][:3,3] for k in('Upperarm','Forearm','Hand')); sg=np.sign(H[2]-S[2])
        T_ax=np.array([S,E,H,H+(H-E)*.9]); DU=D[adl.index(y+'Upperarm')]; DF=D[adl.index(y+'Forearm')]
        tr=lambda M,p:M[:3,:3]@p+M[:3,3]
        P_ax=np.array([tr(DU,S),tr(DU,E),tr(DF,H),tr(DF,H+(H-E)*.9)])
        a=Y[:,kemik(adl,y,'Upperarm','Forearm',*EL_)].sum(1)
        s=(U[:,2]-S[2])*sg                       # omuzdan dışa (kol boyunca)
        sp_=np.clip(s,0,None)
        ax=poli(T_ax,sp_); h=ax[:,1]-U[:,1]        # eksenin altı
        # kola uzaklık
        d=np.full(m,9.)
        for k in range(3):
            ab=T_ax[k+1]-T_ax[k]; t=np.clip(((U-T_ax[k])@ab)/(ab@ab),0,1); d=np.minimum(d,np.linalg.norm(U-T_ax[k]-t[:,None]*ab,axis=1))
        # bölge ağırlığı: kola bağlı, eksenin R altında, omuzun dışında
        be=ss((h-R)/ay.get('GEC',.05))*ss((s+.02)/.04)*(ss((a-.02)/.1) if ay['TIP']=='sal' else 1.0)
        if ay['TIP']=='pel':
            # pelerin üyeliği: omuzdan CEK'ten çok dışarıdaki kumaştan, s > 0 içinde kenar komşuluğuyla erişilen köşeler (gömlek eteği, çizme değil)
            E_=np.vstack([Fw[:,[0,1]],Fw[:,[1,2]],Fw[:,[2,0]]])
            renk_ok=np.ones(m,bool)
            if 'RENK' in ay:     # kumaşın dokusundan renk süzgeci (duvak eteğe değiyor: yalnız duvak)
                tx=np.asarray(doku(j,b)).astype(int); uvu=acc(j,b,pr['attributes']['TEXCOORD_0']).astype(float)[ilk]
                renk_ok=ay['RENK'](tx[np.clip((uvu[:,1]%1*tx.shape[0]).astype(int),0,tx.shape[0]-1),np.clip((uvu[:,0]%1*tx.shape[1]).astype(int),0,tx.shape[1]-1)])|(s>ay.get('UZAK',9.))
            dl=np.full(m,9.); zin=[B[y+k][:3,3] for k in('Thigh','Calf','Foot','ToeBase') if y+k in B]; zin.append(zin[-1]+np.array([.05,0,0]))
            for k in range(len(zin)-1):
                ab=zin[k+1]-zin[k]; t=np.clip(((U-zin[k])@ab)/(ab@ab),0,1); dl=np.minimum(dl,np.linalg.norm(U-zin[k]-t[:,None]*ab,axis=1))
            ic_=(s>.0)&(h>R*.5)&(dl>ay.get('BACAK',.075))&renk_ok; E_=E_[ic_[E_].all(1)]
            G=sp.coo_matrix((np.ones(len(E_)),(E_[:,0],E_[:,1])),shape=(m,m)).tocsr(); G=G+G.T
            uye=ic_&(s>ay.get('CEK',.045))&(h>R)
            while True:
                y2=uye|((G@uye.astype(float))>0)
                if (y2==uye).all(): break
                uye=y2
            be=be*uye
        if not (be>.5).any(): continue
        # etek ucu T'de sütun başına
        sut=np.clip((sp_/0.02).astype(int),0,40); hem=np.full(41,np.nan)
        for q in range(41):
            mm=(sut==q)&(be>.5)
            if mm.any(): hem[q]=U[mm,1].min()
        hv=np.interp(np.arange(41),np.nonzero(~np.isnan(hem))[0],hem[~np.isnan(hem)])
        hv=np.convolve(np.pad(hv,2,'edge'),np.ones(5)/5,'valid'); hemT=np.interp(sp_/0.02-.5,np.arange(41),hv)
        hedef=hemT if ay['HEM'] is None else np.minimum(hemT,ay['HEM']+ (hemT-np.nanmin(hem))*.7)
        A=poli(P_ax,sp_)                            # kol ekseninin poz karşılığı
        ka=np.clip((A[:,1]-R-hedef)/np.maximum(ax[:,1]-R-hemT,.05),.2,1.2)
        yn=A[:,1]-R-(h-R)*ka
        zt=S[2]*sg+ay['EN']*sp_
        if ay['TIP']=='pel':
            xn=U[:,0]
        else:
            xn=A[:,0]+(U[:,0]-ax[:,0])*.9
        # omuzdan içerideki (s<0) aynen
        Z=np.where(s>0,zt,U[:,2]*sg)*sg
        Q=np.stack([xn,yn,Z],1)
        Q=np.where((s>0)[:,None],Q,np.c_[U[:,0],U[:,1],U[:,2]])
        Pn=Pn*(1-be[:,None])+Q*be[:,None]
        bolge=np.maximum(bolge,be)
        # ağırlık: aşağıda donor (gövde) ağırlığı, üstte üst kol; ön kol payı söner
        ua=adl.index(y+'Upperarm')
        ti=be>1e-3
        agac=cKDTree(P0[donor]*[1,1,1]); uz,ix=agac.query(Pn[ti],k=8); gg=1/np.maximum(uz,.01)**2; gg/=gg.sum(1,keepdims=True)
        Yg=np.einsum('nk,nkb->nb',gg,Y[donor[ix]])
        # bacak/baldır payı gövdeye (etek değil: kumaş adımla açılmasın)
        pel=adl.index('Pelvis')
        bac=[k for k,nn in enumerate(adl) if nn[2:].startswith(('Thigh','Calf','Foot','Toe'))]
        if ay['TIP']=='sal':
            # şal omuzdan sarkar: gövdeyle (Spine01) gider. Leğen/bacak payı kalırsa GDeri _etek_astar onu eteğin dış yüzü sayıyor, eteğin
            # koyu yerlerini (kuşak ucu, kıvrım) şalın kremine boyuyordu
            yer=[pel]+bac+[k for k,nn in enumerate(adl) if nn in('Hip','Waist','Root')]; sp1=adl.index('Spine01')
            t_=Yg[:,yer].sum(1); Yg[:,yer]=0; Yg[:,sp1]+=t_
        else:
            Yg[:,pel]+=.6*Yg[:,bac].sum(1); Yg[:,bac]*=.4
        kolp=ay.get('KOLP',.25)*np.exp(-np.clip(h[ti]-R,0,None)/.18)+ay.get('KOLT',.22)
        Yh=Yg*(1-kolp[:,None]); Yh[:,ua]+=kolp
        Yn[ti]=Yn[ti]*(1-be[ti,None])+Yh*be[ti,None]
        if verbose: print(ad,y,'bolge',int((be>.5).sum()),'hemT %.3f'%np.nanmin(hem),'ka %.2f-%.2f'%(ka[be>.5].min(),ka[be>.5].max()))
    # en büyük 4 pay
    ti=np.nonzero(bolge>1e-3)[0]
    for i in ti:
        en=np.argsort(-Yn[i])[:4]; w=Yn[i,en].copy(); Yn[i]=0; Yn[i,en]=w/w.sum()
    return dict(j=j,b=b,pr=pr,V=V,J=J,W=W,F=F,adl=adl,B=B,g=g,ilk=ilk,U=U,Y=Y,Yn=Yn,P0=P0,Pn=Pn,Fw=Fw,D=D,bolge=bolge,ti=ti)


def gerile(o):
    ti=o['ti']; M=np.einsum('vb,bij->vij',o['Yn'][ti],o['D']); 
    Un=o['U'].copy(); q=o['Pn'][ti]
    Un[ti]=np.linalg.solve(M[:,:3,:3],(q-M[:,:3,3])[:,:,None])[:,:,0]
    o['Un']=Un; print('det min %.3f'%np.linalg.det(M[:,:3,:3]).min(),'T kayma maks %.3f'%np.linalg.norm(Un-o['U'],axis=1).max()); return o


def normaller(P,Fw,m):
    N=np.cross(P[Fw[:,1]]-P[Fw[:,0]],P[Fw[:,2]]-P[Fw[:,0]]); A=np.zeros((m,3))
    for k in range(3): np.add.at(A,Fw[:,k],N)
    return A/(np.linalg.norm(A,axis=1,keepdims=True)+1e-12)


def yaz_glb(o,cikti):
    """GLB'ye yerinde yazar (konum, normal, kemik, ağırlık) ve denetler"""
    j,b,pr=o['j'],o['b'],o['pr']; g=o['g']; m=len(o['U']); at=pr['attributes']
    deg=np.zeros(m,bool); deg[o['ti']]=True
    M=np.einsum('vb,bij->vij',o['Yn'],o['D']); Pn=np.einsum('vij,vj->vi',M,np.c_[o['Un'],np.ones(m)])[:,:3]
    kom=np.zeros(m,bool); Fw=o['Fw']; kom[Fw[deg[Fw].any(1)].ravel()]=True      # normali değişen köşeler: bölge ve komşusu
    Np=normaller(Pn,Fw,m); Nr=np.einsum('vji,vj->vi',M[:,:3,:3],Np); Nr/=np.linalg.norm(Nr,axis=1,keepdims=True)+1e-12
    N0=acc(j,b,at['NORMAL']).astype(float); Nn=np.where(kom[g][:,None],Nr[g],N0)
    # dönük üçgen yönü (Tripo ağında ters yüz) : eski normal ile eski yüz normali ters ise işaret korunur
    N0h=normaller(o['U'],Fw,m)[g]; isr=np.sign((N0h*N0).sum(1)); isr[isr==0]=1; Nn=np.where(kom[g][:,None],Nn*isr[:,None],Nn)
    V2=np.where(deg[g][:,None],o['Un'][g],o['V'])
    J2,W2=o['J'].copy(),o['W'].copy()
    for i in np.nonzero(deg[g])[0]:
        en=np.argsort(-o['Yn'][g[i]])[:4]; w=o['Yn'][g[i],en]; J2[i]=np.where(w>0,en,0); W2[i]=w/w.sum()
    jt=j['accessors'][at['JOINTS_0']]['componentType']
    V2=V2.astype(np.float32)
    yerinde(j,b,at['POSITION'],V2); yerinde(j,b,at['NORMAL'],Nn.astype(np.float32))
    yerinde(j,b,at['JOINTS_0'],J2.astype(np.uint16 if jt==5123 else np.uint8)); yerinde(j,b,at['WEIGHTS_0'],W2.astype(np.float32))
    a=j['accessors'][at['POSITION']]; a['min']=[float(x) for x in V2.min(0)]; a['max']=[float(x) for x in V2.max(0)]
    yaz(cikti,j,b)
    j3,b3=oku(cikti); p3=j3['meshes'][0]['primitives'][0]['attributes']
    W3=acc(j3,b3,p3['WEIGHTS_0']).astype(float); V3=acc(j3,b3,p3['POSITION']).astype(float)
    assert np.abs(W3.sum(1)-1).max()<1e-4 and np.isfinite(V3).all() and np.abs(V3-V2).max()<1e-6
    sab=~deg[g]; assert np.abs(V3[sab]-o['V'][sab]).max()<1e-6 and np.abs(W3[sab]-o['W'][sab]).max()<1e-6
    print('YAZILDI',cikti,'degisen kose',int(deg[g].sum()),'/',len(V2))



_so=None
def SO():
    global _so
    if _so is None:
        d=os.path.dirname(os.path.abspath(__file__)); k=d+'/kumas_sim.so'
        if not os.path.exists(k) or os.path.getmtime(k)<os.path.getmtime(d+'/kumas_sim.cpp'): subprocess.run(['g++','-O2','-ffp-contract=off','-shared','-fPIC','-o',k,d+'/kumas_sim.cpp'],check=True)
        _so=ctypes.CDLL(k); _so.kumas.restype=ctypes.c_int
    return _so
c_d=ctypes.POINTER(ctypes.c_double); c_i=ctypes.POINTER(ctypes.c_int)
def D_(a): return a.ctypes.data_as(c_d)
def I_(a): return a.ctypes.data_as(c_i)
def zemin(y=.004,g=.7,a=.05):
    n=int(2*g/a)+1; xs=np.linspace(-g,g,n); X,Z=np.meshgrid(xs,xs,indexing='ij'); V=np.stack([X.ravel(),np.full(n*n,y),Z.ravel()],1)
    q=lambda i,j:i*n+j; T=[]
    for i in range(n-1):
        for j in range(n-1): T+=[(q(i,j),q(i,j+1),q(i+1,j)),(q(i+1,j),q(i,j+1),q(i+1,j+1))]
    return V,np.array(T,int)
def benzet(yol,ad,ay,kare=70,dur=70,ns=24,verbose=True,**kw):
    p=dict(im_esik=.05,pay=.012,eris=.05,surt=.15,damp=2.5,rs=0.0,ger=0.0,buk=3e-5,yan=-1.0,bukd=1e-6,yum=0,kat=1e-6,g=-6.0,perde=1.0,r_yan=.05,r_arka=.045,ka=1.0); p.update(ay.get('SIM',{})); p.update(kw)
    POZ_=POZ; o=onar(yol,ad,ay,verbose=False)
    U,Fw,Y,bo,adl,B=o['U'],o['Fw'],o['Y'],o['bolge'],o['adl'],o['B']; m=len(U)
    if ay['TIP']=='sal':      # şalın sarkan ucu (kolun önünde): arkadaki V eteği (kolun gerisi, kısa) kolda/sırtta kalır
        for y in('L_','R_'):
            S=B[y+'Upperarm'][:3,3]; H=B[y+'Hand'][:3,3]; sg=np.sign(H[2]-S[2]); yn=(U[:,2]-S[2])*sg>-.03
            bo[yn&(U[:,0]<S[0]-.045)&(S[1]-U[:,1]<.15)]=0
    im=(bo>p['im_esik']).astype(float)
    o['p']=p
    # dikey kısalma: sütun başına (kumaş kolla aşağı indiği için etek ucu yere/bacağa inmesin)
    ka=np.ones(m)
    X0=U.copy()
    kis=ay.get('UC')           # etek ucu hedefi: T'deki uçtan en çok bu kadar aşağı (boy birimi)
    if kis is not None:
        for y in('L_','R_'):
            S,E,H=(B[y+k][:3,3] for k in('Upperarm','Forearm','Hand')); sg=np.sign(H[2]-S[2]); s=(U[:,2]-S[2])*sg
            DU=o['D'][adl.index(y+'Upperarm')]; DF=o['D'][adl.index(y+'Forearm')]; tr=lambda M,q:M[:3,:3]@q+M[:3,3]
            T_ax=np.array([S,E,H,H+(H-E)*.9]); P_ax=np.array([tr(DU,S),tr(DU,E),tr(DF,H),tr(DF,H+(H-E)*.9)])
            q=(s>0)&(bo>1e-3); sp_=np.clip(s,0,None); at=poli(T_ax,sp_)[:,1]-ay['R']; ap=poli(P_ax,sp_)[:,1]-ay['R']
            sut=np.clip((sp_/.02).astype(int),0,40); hem=np.full(41,np.nan)
            for c in range(41):
                mm=(sut==c)&(bo>.5)
                if mm.any(): hem[c]=U[mm,1].min()
            ok=~np.isnan(hem)
            if not ok.any(): continue
            hv=np.interp(np.arange(41),np.nonzero(ok)[0],hem[ok]); hv=np.convolve(np.pad(hv,2,'edge'),np.ones(5)/5,'valid'); hT=np.interp(sp_/.02-.5,np.arange(41),hv)
            k_=np.clip((ap-(hT-kis))/np.maximum(at-hT,.05),ay.get('KAEN',.35),1.0); ka=np.where(q,1+(k_-1)*np.minimum(bo,1),ka)
    # kenarlar
    e=np.sort(np.vstack([Fw[:,[0,1]],Fw[:,[1,2]],Fw[:,[2,0]]]),1); eu=np.unique(e,axis=0); eu=eu[eu[:,0]!=eu[:,1]]
    eu=eu[(im[eu]>0).any(1)]
    d=U[eu[:,0]]-U[eu[:,1]]; kk=.5*(ka[eu[:,0]]+ka[eu[:,1]]); L=np.sqrt(d[:,0]**2+d[:,2]**2+(d[:,1]*kk)**2)
    dik=np.abs(d[:,1])>.5*np.linalg.norm(d,axis=1)
    C=np.where(dik,p['ger'],p['yan'])
    # bükülme: kenarı paylaşan üçgenlerin karşı köşeleri
    kar=defaultdict(list)
    for f in Fw:
        for a in range(3):
            i,j,k=f[a],f[(a+1)%3],f[(a+2)%3]; kar[(min(i,j),max(i,j))].append(k)
    be=np.array([(v[0],v[1]) for v in kar.values() if len(v)==2 and v[0]!=v[1] and (im[v[0]]>0 or im[v[1]]>0)],int)
    db=U[be[:,0]]-U[be[:,1]]; kb=.5*(ka[be[:,0]]+ka[be[:,1]]); Lb=np.sqrt(db[:,0]**2+db[:,2]**2+(db[:,1]*kb)**2)*p.get('bukk',1.0)
    bd=np.abs(db[:,1])>.6*np.linalg.norm(db,axis=1); Es=[eu,be]; Ls=[L,Lb]; Cs=[C,np.where(bd,p['bukd'],p['buk'])]
    # katman bağı (çift yüzlü kumaş): zıt normalli en yakın köşe
    N=normaller(U,Fw,m); ti=np.nonzero(im>0)[0]; t=cKDTree(U[ti]); dd,ix=t.query(U[ti],k=min(24,len(ti)))
    zz=((N[ti][:,None]*N[ti[ix]]).sum(2)<-.3)&(dd<.03); q=zz.any(1); jx=ix[np.arange(len(ti)),zz.argmax(1)]
    tb=np.stack([ti[q],ti[jx[q]]],1); tb=np.unique(np.sort(tb,1),axis=0)
    dt=U[tb[:,0]]-U[tb[:,1]]; Es.append(tb); Ls.append(np.linalg.norm(dt,axis=1)); Cs.append(np.full(len(tb),p['kat']))
    E=np.vstack(Es).astype(np.int32); L=np.concatenate(Ls); C=np.concatenate(Cs)
    # hareket: kol iner
    nf=kare+dur; al=ss(np.arange(nf)/max(kare-1,1.0)); P0=[]
    for f in range(nf):
        w=al[f]
        pz=dict(abd=tuple(88+(x-88)*w for x in POZ_['abd']),sag=tuple(x*w for x in POZ_['sag']),dir_=tuple(x*w for x in POZ_['dir_']))
        Df=pozD(adl,B,**pz); M=np.einsum('vb,bij->vij',Y,Df); P0.append(np.einsum('vij,vj->vi',M,np.c_[U,np.ones(m)])[:,:3])
    KIN=np.ascontiguousarray(np.array(P0)).copy(); 
    yr=np.zeros(m,bool)
    if ay.get('YER'):        # yere serili etek (duvak kuyruğu): düz kalır, kumaşla birlikte içe toplanır
        yr=(bo>p['im_esik'])&(U[:,1]<ay['YER']); im[yr]=0
        for y in('L_','R_'):
            S=B[y+'Upperarm'][:3,3]; sg=np.sign(B[y+'Hand'][2,3]-S[2]); q=yr&((U[:,2]-S[2])*sg>0); zt=S[2]+(U[:,2]-S[2])*ay.get('YEREN',.4)
            for f in range(nf): KIN[f,q]=np.c_[U[q,0],U[q,1],U[q,2]*(1-al[f])+zt[q]*al[f]]
    kati=Fw[(im[Fw]==0).all(1)]; zv,zt=zemin(); BV=np.ascontiguousarray(np.concatenate([KIN,np.repeat(zv[None],nf,0)],1)); BT=np.vstack([kati,zt+m]).astype(np.int32).copy()
    G=np.tile([0,p['g'],0],(nf,1)).astype(float).copy()
    if p.get('gx'): G[:kare,0]=p['gx']          # kol inerken arkaya
    KP=[]
    for y in('L_','R_'):
        DU=o['D'][adl.index(y+'Upperarm')]; DF=o['D'][adl.index(y+'Forearm')]; tr=lambda M,q:M[:3,:3]@q+M[:3,3]
        E1=tr(DU,B[y+'Forearm'][:3,3]); H0=B[y+'Hand'][:3,3]; E0=B[y+'Forearm'][:3,3]; H1=tr(DF,H0+(H0-E0)*.75); KP.append([*E1,*H1,p['r_yan'],p['r_arka']])
    KP=np.array(KP,float); KW=(np.clip((al-.6)/.4,0,1)*p['perde']).astype(float).copy()
    X=np.ascontiguousarray(U.copy()); KOM=np.zeros(m,np.int32); TEM=np.zeros(m,np.int32)
    if p['rs']>0: KOM[im>0]=1
    say=SO().kumas(m,D_(X),D_(im.copy()),len(E),I_(E),D_(L.copy()),D_(C.copy()),nf,ns,ctypes.c_double(1/30.),D_(KIN),BV.shape[1],D_(BV),len(BT),I_(BT),D_(G),
      ctypes.c_double(p['pay']),ctypes.c_double(p['eris']),ctypes.c_double(p['surt']),ctypes.c_double(p['damp']),ctypes.c_double(p['rs']),I_(KOM),len(KP),D_(KP),D_(KW),I_(TEM))
    ok=np.isfinite(X).all(); 
    if verbose: print(ad,'dinamik',int((im>0).sum()),'kenar',len(eu),'bukulme',len(be),'bag',len(tb),'temas',say,'sonlu',ok,'y min %.3f'%X[im>0,1].min(),'uzama p99 %.2f'%np.percentile(np.linalg.norm(X[eu[:,0]]-X[eu[:,1]],axis=1)/np.maximum(L[:len(eu)],1e-4),99))
    if p['yum']:      # yer değiştirme alanını (T -> son) kumaş içinde yumuşat: buruşuk gider, T pozunun kıvrımları kalır
        A=sp.coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(m,m)).tocsr(); A=A+A.T; A.data[:]=1; dg=np.maximum(np.asarray(A.sum(1)).ravel(),1)
        T_=U.copy(); T_[:,1]=np.where(im>0,U[:,1],U[:,1]); Q=np.where((im>0)[:,None],X,o['P0']); d_=Q-T_
        for _ in range(int(p['yum'])): d_=np.where((im>0)[:,None],.4*d_+.6*(A@d_)/dg[:,None],d_)
        X=T_+d_
    if ay.get('DUZLE'):      # etek köşesindeki kıvrık bant (T pozda kolun ucundan sarkan ilmek): konumu yumuşatılır, kumaşa yapışır
        zmin,ymax,tur=ay['DUZLE']; q_=(im>0)&(np.abs(U[:,2])>zmin)&(U[:,1]<ymax); A=sp.coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(m,m)).tocsr(); A=A+A.T; A.data[:]=1; dg=np.maximum(np.asarray(A.sum(1)).ravel(),1)
        for _ in range(tur): X=np.where(q_[:,None],.5*X+.5*(A@X)/dg[:,None],X)
    if p.get('ara',0):       # çift yüzlü ince kumaş: iki yüz birbirini geçmesin (T pozundaki aralık, en az p['ara'])
        jj=ti[jx]; sel=q; i_=ti[sel]; j_=jj[sel]; Q=np.where((im>0)[:,None],X,o['P0']); s0=np.maximum(np.minimum(((U[i_]-U[j_])*N[i_]).sum(1),.012),p['ara'])
        for _ in range(14):
            Nq=normaller(Q,Fw,m); Nq*=np.sign((normaller(U,Fw,m)*N).sum(1))[:,None]; ek=s0-((Q[i_]-Q[j_])*Nq[i_]).sum(1); ek=np.clip(ek,0,.01)*.5
            dd_=np.zeros((m,3)); sy=np.zeros(m); np.add.at(dd_,i_,Nq[i_]*ek[:,None]); np.add.at(sy,i_,1); np.add.at(dd_,j_,-Nq[i_]*ek[:,None]); np.add.at(sy,j_,1)
            Q=Q+np.where((im>0)[:,None],dd_/np.maximum(sy,1)[:,None],0)
        X=Q
    o['Pn']=np.where((im>0)[:,None],X,o['P0']); o['Pn'][yr]=KIN[-1][yr]; im=np.where(yr,1.,im); o['im']=im; o['ka']=ka; return o
def agirlik(o,ay,verbose=True):
    """kumaşın yeni ağırlığı: gövde (en yakın gövde derisi) + üst kol payı; bölge kenarında eski ağırlığa karışır"""
    U,Y,adl,B,bo,Pn,P0,im=o['U'],o['Y'],o['adl'],o['B'],o['bolge'],o['Pn'],o['P0'],o['im']; m=len(U); ti=np.nonzero(im>0)[0]
    kh=kemik(adl,'L_','Upperarm','Forearm',*EL_)+kemik(adl,'R_','Upperarm','Forearm',*EL_)
    zl,zr=sorted((B['L_Upperarm'][2,3],B['R_Upperarm'][2,3])); donor=np.nonzero((Y[:,kh].sum(1)<.02)&(U[:,2]>zl)&(U[:,2]<zr)&(im==0))[0]
    pel=adl.index('Pelvis'); bac=[k for k,nn in enumerate(adl) if nn[2:].startswith(('Thigh','Calf','Foot','Toe'))]
    if ay['TIP']=='sal':
        uz,ix=cKDTree(P0[donor]).query(Pn[ti],k=8); gg=1/np.maximum(uz,.01)**2; gg/=gg.sum(1,keepdims=True); Yg=np.einsum('nk,nkb->nb',gg,Y[donor[ix]])
        yer=[pel]+bac+[k for k,nn in enumerate(adl) if nn in('Hip','Waist','Root')]; t_=Yg[:,yer].sum(1); Yg[:,yer]=0; Yg[:,adl.index('Spine01')]+=t_
        # yan: köşe hangi kolun kumaşı (T pozdaki z)
        Yh=Yg.copy()
        for y in('L_','R_'):
            S=B[y+'Upperarm'][:3,3]; sg=np.sign(B[y+'Hand'][2,3]-S[2]); q=(U[ti,2]-S[2])*sg>-.05; h=np.clip(S[1]-U[ti,1]-ay['R'],0,None)
            k_=(ay.get('KOLP',.25)*np.exp(-h/.18)+ay.get('KOLT',.22))*q; Yh=Yh*(1-k_[:,None]); Yh[:,adl.index(y+'Upperarm')]+=k_
    else:
        # pelerin: Tripo sırttaki pelerini uyluğa ve BALDIRA bağlıyor; adımda etek ucu baldırla savrulup yırtılıyor. Arkadaki kumaşta
        # baldır/ayak payı uyluk ve leğene, uyluğun bir kısmı leğene verilir (legen 0 dereceyken konum aynı)
        dl=np.full(m,9.)
        for y in('L_','R_'):
            zin=[B[y+k][:3,3] for k in('Thigh','Calf','Foot','ToeBase') if y+k in B]; zin.append(zin[-1]+np.array([.05,0,0]))
            for k in range(len(zin)-1):
                ab=zin[k+1]-zin[k]; t=np.clip(((U-zin[k])@ab)/(ab@ab),0,1); dl=np.minimum(dl,np.linalg.norm(U-zin[k]-t[:,None]*ab,axis=1))
        fi=ss((ay.get('XE',-.03)-Pn[:,0])/.05)*ss((dl-.055)/.03)*(U[:,1]<.65); Y=Y.copy(); uy=ay.get('BALDIR',.5); lk=ay.get('UYLUK',.3)
        for y in('L_','R_'):
            cf=[k for k,nn in enumerate(adl) if nn.startswith(y) and nn[2:].startswith(('Calf','Foot','Toe'))]; th=[k for k,nn in enumerate(adl) if nn.startswith(y+'Thigh')]
            c_=Y[:,cf].sum(1)*fi; Y[:,cf]*=(1-fi)[:,None]; t_=Y[:,th].sum(1)*lk*fi; Y[:,th]*=(1-lk*fi)[:,None]; Y[:,adl.index(y+'Thigh')]+=uy*c_; Y[:,pel]+=(1-uy)*c_+t_
        ti=np.nonzero((im>0)|((fi>1e-3)&(o['Y'][:,bac].sum(1)>1e-3)))[0]; o['fi']=fi
        # bölgenin ağırlığı: kenarından (kol, sırttaki pelerin) içe uyumlu yayılım; kolun payı sönük (ön kol taşımaz)
        Yk=Y.copy(); 
        for y in('L_','R_'):
            ko=kemik(adl,y,'Upperarm','Forearm',*EL_); a_=Yk[:,ko].sum(1); Yk[:,ko]=0; Yk[:,adl.index(y+'Upperarm')]=a_*ay.get('KOLU',.45); Yk[:,adl.index('Spine01')]+=a_*(1-ay.get('KOLU',.45))
        Fw=o['Fw']; E=np.vstack([Fw[:,[0,1]],Fw[:,[1,2]],Fw[:,[2,0]]]); E=np.unique(np.sort(E,1),axis=0); w_=1/np.maximum(np.linalg.norm(Pn[E[:,0]]-Pn[E[:,1]],axis=1),.004)
        A=sp.coo_matrix((w_,(E[:,0],E[:,1])),shape=(m,m)).tocsr(); A=A+A.T; ic=np.nonzero(im>0)[0]; di=np.nonzero(im==0)[0]; Lp=(sp.diags(np.asarray(A.sum(1)).ravel()+1e-9)-A).tocsr()
        from scipy.sparse.linalg import splu
        Yic=splu(Lp[ic][:,ic].tocsc()).solve(np.asarray((A[ic][:,di]@Yk[di]))); Yh=Y.copy(); Yh[ic]=np.clip(Yic,0,1); Yh[ic]/=Yh[ic].sum(1,keepdims=True); Yh=Yh[ti]
    b_=ss((bo[ti]-.0)/1.0) if ay.get('KEN','') else bo[ti]
    Yn=Y.copy(); Yn[ti]=Y[ti]*(1-b_[:,None])+Yh*b_[:,None]
    # komşular arası ağırlık yumuşat (deri yırtılmasın)
    Fw=o['Fw']; E=np.vstack([Fw[:,[0,1]],Fw[:,[1,2]],Fw[:,[2,0]]]); A=sp.coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(m,m)).tocsr(); A=A+A.T; A.data[:]=1; dg=np.maximum(np.asarray(A.sum(1)).ravel(),1)
    for _ in range(ay.get('YUMW',4 if ay['TIP']=='sal' else 2)): Yn=np.where((im>0)[:,None],.5*Yn+.5*(A@Yn)/dg[:,None],Yn)
    for i in ti:
        en=np.argsort(-Yn[i])[:4]; w=Yn[i,en].copy(); Yn[i]=0; Yn[i,en]=w/w.sum()
    o['Yn']=Yn; o['ti']=ti; return o
SIM={ # model başına benzetim ayarı (UC: etek ucu T'dekinden en çok bu kadar iner)
 '*':dict(UC=.03,SIM=dict(buk=1e-4,yum=10,perde=0)),
 'biz_kadin2':dict(UC=0.,R=.05,SIM=dict(buk=1e-3,bukd=1e-4,yum=2,perde=0,surt=.02,kare=140,dur=240,damp=4,g=-10)),
 'biz_erkek3':dict(UC=.03,DUZLE=(.27,.42,12),SIM=dict(buk=1e-4,yum=14,perde=0)),
 'bizans_pecheli':dict(UC=0.,YER=.035,YEREN=.45,BALDIR=.4,UYLUK=.3,XE=.03,SIM=dict(buk=3e-5,yum=3)),
}
def tam(yol,ad,**kw):
    ay=dict(AYAR[ad]); e=SIM.get(ad,SIM['*']); ay.update({k:v for k,v in e.items() if k!='SIM'}); k2=dict(e['SIM']); k2.update(kw)
    for k in('UC','R','KOLP','KOLT'):
        if k in k2: ay[k]=k2.pop(k)
    o=benzet(yol,ad,ay,**k2); o['ad']=ad; agirlik(o,ay); gerile(o); return o


def yen_don(yol,ad,ac=80.,T0=.15,T1=.8):
    """ÇAN YEN (minotto, galata_noter): T pozda bileğin ALTINDA sarkan geniş yen ağzı, kol inince gövdeye doğru dönüp karnın önünde
    öbür yenle kesişiyordu (yatay kırmızı/lacivert raf). Yen ağzı ön kolun ekseni çevresinde dirsekten bileğe artan açıyla (en çok ac)
    alttan ARKAYA döner: kol inince yen ön kolun altında/arkasında, ön kol kalkınca (jest) altında sarkar. Ağırlık aynen."""
    j,b,pr,V,J,W,F,adl,B=yukle(yol); n=len(V)
    _,ilk,g=np.unique(np.round(V,5),axis=0,return_index=True,return_inverse=True); g=g.ravel(); U=V[ilk]; m=len(U)
    Y=np.zeros((m,len(adl)))
    for c in range(4): np.add.at(Y,(np.arange(m),J[ilk,c]),W[ilk,c])
    Un=U.copy(); bol=np.zeros(m); kumas=np.ones(m)
    if ad=='galata_noter':      # el derisi yenle karışmasın: dokuda mavi-gri kumaş
        tx=np.asarray(doku(j,b)).astype(int); uv=acc(j,b,pr['attributes']['TEXCOORD_0']).astype(float)[ilk]
        c=tx[np.clip((uv[:,1]%1*tx.shape[0]).astype(int),0,tx.shape[0]-1),np.clip((uv[:,0]%1*tx.shape[1]).astype(int),0,tx.shape[1]-1)]; kumas=(c[:,2]>=c[:,0]-4)*1.
    for y in('L_','R_'):
        E,H=B[y+'Forearm'][:3,3],B[y+'Hand'][:3,3]; L=np.linalg.norm(H-E); ax=(H-E)/L; sg=np.sign(ax[2])
        f=Y[:,kemik(adl,y,'Forearm')].sum(1); el=Y[:,kemik(adl,y,*EL_)].sum(1)
        t=(U-E)@ax/L; r=(U-E)-np.outer(t*L,ax); rn=np.linalg.norm(r,axis=1)
        w=ss((t-T0)/(T1-T0))*ss((f+el-.5)/.3)*(t<1.25)*np.where(el>.4,(rn>.045)*1.,1.)*np.maximum(kumas,(t<.8)*1.)
        # alttan (T'de -Y) arkaya (-X): eksen çevresinde
        th=np.radians(ac)*w
        d0=np.array([0,-1,0.]); d0-=ax*(d0@ax); d0/=np.linalg.norm(d0); d1=np.array([-1.,0,0]); d1-=ax*(d1@ax)+d0*(d1@d0); d1/=np.linalg.norm(d1)
        a0=r@d0; a1=r@d1
        q=E+np.outer(t*L,ax)+np.outer(a0*np.cos(th)-a1*np.sin(th),d0)+np.outer(a0*np.sin(th)+a1*np.cos(th),d1)
        mm=w>1e-3; Un[mm]=q[mm]; bol[mm]=w[mm]
    ti=np.nonzero(bol>1e-3)[0]
    return dict(j=j,b=b,pr=pr,V=V,J=J,W=W,F=F,adl=adl,B=B,g=g,ilk=ilk,U=U,Y=Y,Yn=Y.copy(),Un=Un,Fw=g[F],D=pozD(adl,B,**POZ),bolge=bol,ti=ti,ad=ad)

if __name__=='__main__':
    a=[x for x in sys.argv[1:] if not x.startswith('--')]
    if '--ad' in sys.argv: ad=sys.argv[sys.argv.index('--ad')+1]; a.remove(ad)
    else: ad=os.path.basename(a[0])[:-4]
    if ad in YEN:
        o=yen_don(a[0],ad)
        if '--kuru' not in sys.argv: yaz_glb(o,a[1])
        sys.exit(0)
    if ad not in AYAR: print('KUMAS',ad,'ayarda yok:',' '.join(AYAR)); sys.exit(2)
    o=tam(a[0],ad)
    if '--kuru' not in sys.argv: yaz_glb(o,a[1])
