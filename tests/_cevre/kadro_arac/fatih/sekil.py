import sys; sys.path.insert(0,'C:/oyun/ot/tests/_cevre/kadro_arac')
from kisi_atlas import *
from scipy.sparse import csr_matrix
SS=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def yontem(m,L,ayar=None):
    """yeni kose yerleri ve normaller (kaynatilmis)"""
    P0,I=m['P'],m['I']; k=kaynat(P0,1e-5); n=k.max()+1; ilk=np.zeros(n,int); ilk[k]=np.arange(len(k)); Q=P0[ilk].copy(); J=k[I]
    e=np.unique(np.sort(np.concatenate([J[:,[0,1]],J[:,[1,2]],J[:,[2,0]]]),1),axis=0); e=e[e[:,0]!=e[:,1]]; G=csr_matrix((np.ones(2*len(e)),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(n,n)); dg=np.maximum(np.asarray(G.sum(1)).ravel(),1)
    basv=np.zeros(n); basv[k[I[L==2]].ravel()]=1; agz=np.zeros(n); agz[J[24030:].ravel()]=1
    hw=np.zeros(n); np.maximum.at(hw,k,sum(agirlik(m,a) for a in ('Head','Jaw','Agiz_R','Agiz_L','Kas_R','Kas_L','DudakUst','DudakAlt')))
    x,y,z=Q.T; az=abs(z)
    # 1) sakal kabartisini erit: yanak-cene-boyun ustu; dudak ve burun korunur
    dud=np.exp(-((y-.8525)/.0045)**2-(z/.0135)**2)*(x>.06)
    # sakal bolgesi: agiz cevresi + cene + favori sirti
    alt=1-SS(.858,.868,y+0*az)                       # burun altindan asagi
    fav=SS(.030,.036,az)*(1-SS(.900,.915,y))*SS(.0,.02,x)            # yanlar (favori) kulaga kadar
    w=np.clip(np.maximum(alt*SS(-.005,.02,x),fav),0,1)*basv*(1-np.clip(dud*1.3,0,1))*(1-agz)
    w[hw<.3]*=.5
    kulak=(az>.040)&(x<.012)&(y>.855); w[kulak]=0
    D=G.multiply(1/dg[:,None]).tocsr()
    R=Q.copy()
    for i in range(ayar.get('tur',30)): R+= (w*.55)[:,None]*(D@R-R)
    # yanak ve elmacik: hafif
    yn=basv*SS(.012,.018,az)*SS(.858,.868,y)*(1-SS(.878,.884,y))*SS(.0,.03,x)
    for i in range(8): R+=(yn*.5)[:,None]*(D@R-R)
    # bas parcasinin sinir halkasi (sarik kenari, yaka): testere disi kalmasin
    s1=np.zeros(n,bool); s1[J[(L==2)]]=1; s2=np.zeros(n,bool); s2[J[(L!=2)&(L!=10)]]=1; sn=s1&s2; es=np.sort(np.concatenate([J[:,[0,1]],J[:,[1,2]],J[:,[2,0]]]),1); lb=np.tile(L==2,3); u,iv=np.unique(es,axis=0,return_inverse=True); iv=iv.ravel(); c1=np.bincount(iv,lb,len(u)); c2=np.bincount(iv,~lb,len(u)); se=u[(c1>0)&(c2>0)]; H=csr_matrix((np.ones(2*len(se)),(np.r_[se[:,0],se[:,1]],np.r_[se[:,1],se[:,0]])),(n,n)); hd=np.asarray(H.sum(1)).ravel(); hm=hd>=2; HD=H.multiply(1/np.maximum(hd,1)[:,None]).tocsr(); R0=R.copy()
    for i in range(14): R+=(hm*.5)[:,None]*(HD@R-R)
    ky=R-R0; u_=np.linalg.norm(ky,axis=1); R=R0+ky*np.minimum(1,.0045/np.maximum(u_,1e-9))[:,None]; print('sinir kose',int(hm.sum()),'en cok kayma',u_.max().round(4))
    for i in range(3): R+=((basv>0)&~hm&(np.asarray(H.sum(1)).ravel()==0)&((G@hm.astype(float))>0)&(y>.87))[:,None]*.35*(D@R-R)
    # 2) sivri sakal kisalir
    x0_,y0_,z0_=x,y,z; x,y,z=R.T
    # Bellini burnu: sirtta kemer, ucu hafif asagi, kanatlar dar
    bs=basv*SS(.066,.078,x)*(1-SS(.95,1,x)); km=np.exp(-((y-.8832)/.0062)**2)*np.exp(-(z/.0052)**2)*bs; ut=np.exp(-((y-.8705)/.0042)**2)*np.exp(-(z/.0060)**2)*bs*SS(.080,.090,x)
    R[:,0]+=ayar.get('kemer',.0022)*km; R[:,1]-=ayar.get('uca',.0020)*ut; R[:,0]+=ayar.get('ucb',.0006)*ut; x,y,z=R.T; hs=SS(.35,.8,hw)*basv; kk=ayar.get('kisa',.55); ys=.846; d=np.clip(ys-y,0,1); y2=y+d*(1-kk)*hs*SS(.012,.035,x); 
    # 3) cene daralir, sivrilir
    dr=ayar.get('dar',.10)*(1-SS(.835,.872,y))*hs; z2=z*(1-dr); x2=x
    # cene ucu: kisa sivri sakal (asagi ve one)
    R=np.c_[x2,y2,z2]; fr=(x2>.030)&(hs>.3); yc=y2[fr&(abs(z2)<.006)].min(); u=ayar.get('uc',.011); G_=np.exp(-(abs(z2)/.0115)**1.6)*np.exp(-(np.clip(y2-yc,0,1)/.0085)**1.5)*SS(.034,.056,x2)*hs; R[:,1]-=u*G_; R[:,0]+=ayar.get('ucx',.0035)*G_; R[:,2]*=1-.25*G_
    # 4) bas buyur ve biraz iner
    s=ayar.get('buyut',1.05); c=np.array([.004,.800,.0015]); W=np.maximum(SS(.0,.7,hw),0); bz=np.zeros(n); bz[J[(L==2)].ravel()]=1; ynk=SS(.795,.835,R[:,1])*bz; W=np.where(hw>.5,1,np.maximum(W,ynk*bz)); W=np.clip(W,0,1)
    R=R+W[:,None]*((R-c)*(s-1)+np.array([0,-ayar.get('in_',.006),0]))
    P2=R[k]; T=np.zeros((n,3)); f=np.cross(R[J[:,1]]-R[J[:,0]],R[J[:,2]]-R[J[:,0]]); [np.add.at(T,J[:,i],f) for i in range(3)]; T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-12
    # yuz normali: burun, kulak ve dudak disinda yumusar
    nw=basv*(1-np.exp(-(z0_/.010)**2)*(y0_>.855)*.8)*(1-np.clip(dud,0,1))*(~kulak)*.6
    for i in range(6): T+=nw[:,None]*(D@T-T)
    T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-12
    oy=np.linalg.norm(P2-P0,axis=1)>1e-6; N2=np.where(oy[:,None],T[k],m['N']); N2[J[24030:].ravel()*0+I[24030:].ravel()]=m['N'][I[24030:].ravel()]
    return P2,N2,dict(k=k,w=w[k],hw=hw[k],W=W[k])
if __name__=='__main__':
    import pickle
    from PIL import Image
    m=yukle('fatih','D:/oyun_gecici/yedek_gece28/FATIH/kadro_fatih.glb'); L=pickle.load(open('atlas.pkl','rb'))[4]; tx=np.asarray(doku(m)); P0,I=m['P'],m['I']
    ay={a.split('=')[0]:float(a.split('=')[1]) for a in sys.argv[1:]}; ay['tur']=int(ay.get('tur',30)); P2,N2,bi=yontem(m,L,ay); print('min y bas',P2[bi['hw']>.5][:,1].min(),P2.max(0))
    def bak(P,N,az,el=0):
        t,e=np.radians(az),np.radians(el); f=np.array([np.cos(t)*np.cos(e),np.sin(e),np.sin(t)*np.cos(e)]); r=np.array([np.sin(t),0,-np.cos(t)]); u=np.cross(f,r); u*=np.sign(u[1]); R=np.array([r,u,f]); c=R@np.array([.015,.865,0]); B=560
        a,tid,bar=cizdoku(P,I,m['UV'],tx,R,c[:2],.095,B,isik=False); o=tid>=0; n=(N[I[tid[o]]]*bar[o][...,None]).sum(1); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
        def isik(yon): yon=np.array(yon)/np.linalg.norm(yon); return np.clip(n@yon,0,1)
        g=.25+.55*isik([.6,.6,.5])+.2*isik([.5,.2,-.8]); k=np.full((B,B,3),45,'u1'); k[o]=(np.clip(g,0,1)*235)[:,None]; return np.vstack([k,a])
    for ad,(P,N) in (('once',(P0,m['N'])),('sonra',(P2,N2))): Image.fromarray(np.hstack([bak(P,N,a,e) for a,e in ((0,0),(40,0),(90,0),(-60,0))])).save('C:/oyun/kare/gece28/FATIH/z_sekil_%s.jpg'%ad,quality=88)
