from fyuz import *; from desen import *
def kalan(s,C,d):
    p,n,a=s.p,s.n,s.a; x,y,z=p.T; P=s.P; h,sa,v,lum=d['h'],d['sa'],d['v'],d['lum']; g_=d['g_']; m=s.m
    K={a_:m['bag'][m['adlar'].index(a_)][:3,3] for a_ in m['adlar']}; s.kol=np.zeros(len(p),bool)
    # --- kollar: eksen boyunca t, cevresinde fi
    for yan in 'LR':
        A_,B_,D_=K[yan+'_Upperarm'],K[yan+'_Forearm'],K[yan+'_Hand']; sg=1 if yan=='R' else -1
        def kon(Q):
            t=[];fi=[];R=[]
            for a0,b0,t0 in ((A_,B_,0),(B_,D_,np.linalg.norm(B_-A_))):
                e=(b0-a0); L=np.linalg.norm(e); e=e/L; q=Q-a0; tt=q@e; ust=np.array([0,1.,0]); ust=ust-ust@e*e; ust/=np.linalg.norm(ust); on=np.cross(ust,e)*sg; w=q-tt[:,None]*e; t.append(tt+t0); fi.append(np.arctan2(w@on,w@ust)); R.append(np.linalg.norm(w,axis=1)); s._w=w if not t[1:] else np.where((t[0]>np.linalg.norm(B_-A_))[:,None],w,s._w)
            L1=np.linalg.norm(B_-A_); ik=t[0]>L1; return np.where(ik,np.maximum(t[1],L1),t[0]),np.where(ik,fi[1],fi[0]),np.where(ik,R[1],R[0])
        t,fi,R=kon(p); dk=(s._w*n).sum(1)/np.maximum(R,1e-6); tv,fv,Rv=kon(P); us=np.array([(yan+'_') in a_ and any(k in a_ for k in('Upperarm','Forearm','Hand','Thumb','Index','Middle','Ring','Pinky')) for a_ in m['adlar']]); kw=(m['W']*us[m['J']]).sum(1); w=s.f(kw[:,None])[:,0]
        sec=(kw[s.I].mean(1)>.5)&(s.L!=8)&(s.L!=2); T0,T1=-.05,.40; W,H=720,900; t_,zz=s.acilim(sec,fv,tv,Rv,-np.pi,np.pi,T0,T1,W,H); zm=ND.maximum_filter(np.where(t_>=0,zz,-9),3); X=np.clip(((fi+np.pi)/(2*np.pi)*W).astype(int),0,W-1); Y=np.clip(((T1-t)/(T1-T0)*H).astype(int),0,H-1); dis=R>zm[Y,X]-.005
        st=np.linspace(T1,T0,H); uc=np.array([st[np.nonzero(t_[:,i]>=0)[0].min()] if (t_[:,i]>=0).any() else np.nan for i in range(W)]); uc=np.where(np.isnan(uc),np.nanmedian(uc),uc); uc=ND.gaussian_filter1d(ND.median_filter(uc,25,mode='wrap'),5,mode='wrap'); ue=np.interp(fi,np.linspace(-np.pi,np.pi,W),uc); print(yan,'kol ucu',uc[::120].round(3),'yaricap',np.median(zz[t_>=0]).round(3))
        el=(s.lab==8)&(sa<.62)&(v>.45)&(h<40); kk=(w>.5)&dis&~s.fur&~el&(R>.022)&(t<ue+.012); rm=np.where(t_>=0,zz,np.nan); rk=np.nanmedian(rm); rm=ND.gaussian_filter(np.where(np.isnan(rm),rk,rm),(12,6),mode=('nearest','wrap')); dt=2*np.pi/W; dr=np.clip((np.roll(rm,-1,1)-np.roll(rm,1,1))/(2*dt),-.05,.05); ds=np.sqrt(rm**2+dr**2)*dt; h2=W//2; Sm=np.zeros_like(ds); Sm[:,h2:]=np.cumsum(ds[:,h2:],1); Sm[:,:h2]=-np.cumsum(ds[:,:h2][:,::-1],1)[:,::-1]; Sm=np.hstack([ND.gaussian_filter(Sm[:,:h2],(40,1),mode='nearest'),ND.gaussian_filter(Sm[:,h2:],(40,1),mode='nearest')]); U_=Sm[Y,X]+((fi+np.pi)/(2*np.pi)*W-X-.5)*ds[Y,X]; T=d['kaftan_kumas'](U_,t+.012,.0600,.0700,dk); hb=.0110; T2=d['bant'](fi*.045,t-(ue-hb),hb,2*np.pi*.045/8); q=SM(2*hb+.0005,2*hb,ue-t); T=T*(1-q)[:,None]+T2*q[:,None]; C=np.where(kk[:,None],T*g_,C); s.kol|=kk
    # --- sarik: fildisi, yalniz kivrim golgesi eskiden; iki yan esit aydinlik
    L_=lum/255; P2=s.P2; from scipy.spatial import cKDTree
    def duz(sec,rad,ornek=6000):
        """yerel ortalama aydinliga bol"""
        i=np.nonzero(sec)[0]; r=np.random.default_rng(1); j=r.choice(i,min(ornek,len(i)),replace=False); T=cKDTree(p[j]); o=np.ones(len(i)); q=T.query(p[i],k=48,distance_upper_bound=rad*2.5); w=np.exp(-(q[0]/rad)**2); w[~np.isfinite(q[0])]=0; ix=np.minimum(q[1],len(j)-1); return i,(w*L_[j][ix]).sum(1)/np.maximum(w.sum(1),1e-6)
    kirm=((h<22)|(h>335))&(sa>.45); ks=((s.lab==0)|(s.lab==1))&(y>.90); kw_=np.where(ks,SM(.38,.62,sa)*((h<11)|(h>330))*np.maximum(SM(.928,.940,y),SM(.02,.0,x)),0); C0=C.copy()
    sar=(s.lab==0)|(s.lab==1); i,ort=duz(sar,.030); q=np.clip(L_[i]/np.maximum(ort,.2),.35,1.25); koy=SM(.42,.60,sa[i]); q=np.where(koy>.02,np.maximum(q,.62)*(1-koy)+koy*.66,q); k=np.clip(1-(1-a[i])*.55,0,1); f=np.clip(.90*q**1.05*(.70+.30*k),0,1.04); dok=1+.018*gurultu(p[i]*[1,3,1],1500,51,2)
    C[i]=np.array([243,234,214],'f4')*np.stack([f**.90*dok,f**1.0*dok,f**1.12*dok],1)
    Cs=C.copy(); kav=ks&(kw_>.01); i,ort=duz(kav,.030); q=np.clip(L_[i]/np.maximum(ort,.05),.45,1.5); C[i]=np.array([122,22,30],'f4')*(np.clip(q,.62,1.28)*np.clip(1-(1-a[i])*.7,0,1))[:,None]
    w=np.where(ks,kw_,0)[:,None]; C=np.where(sar[:,None],Cs*(1-w)+C*w,C)
    # --- kurk: iki yan esit, tel ayrintisi
    i,ort=duz(s.fur,.040); q=np.clip(L_[i]/np.maximum(ort,.08),.4,1.7); tl=gurultu(p[i]*[1,.22,1],520,61,3)*.5+gurultu(p[i]*[1,.25,1],1500,62,2)*.5; uc=np.clip(tl,0,1); f=q**1.0*(1+.30*tl)*np.clip(1-(1-a[i])*.75,.25,1); C[i]=np.array([116,74,47],'f4')*f[:,None]+np.array([60,46,34],'f4')*(uc*.5*np.clip(1-(1-a[i]),0,1))[:,None]
    # --- eller: yuzle ayni ten
    et=(s.lab==8)&~s.kol&(h<40)&(sa>.2)&(sa<.70)&(v>.38); i,ort=duz(et,.05); q=np.clip(L_[i]/np.maximum(ort,.2),.45,1.25); k=np.clip(1-(1-a[i])*.6,0,1); C[i]=np.array([198,141,106],'f4')*np.stack([(q*k)**.85,(q*k)**1.08,(q*k)**1.18],1)
    # --- cizme: koyu kahve deri, eski ayrinti
    ci=(s.lab==9)&(y<.24)&(sa<.55); C[ci]=C[ci]*np.array([1.10,.98,.86])
    return C
