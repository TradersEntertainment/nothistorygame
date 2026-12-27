from fyuz import *; from desen import *; from scipy.interpolate import PchipInterpolator as PI
def yumuklu(a,s): return ND.gaussian_filter1d(ND.median_filter(a,size=int(s*2)|1,mode='nearest'),s,mode='nearest')
class Govde:
    def __init__(s):
        m=s.m=yukle('fatih','D:/oyun_gecici/yedek_gece28/FATIH/kadro_fatih.glb'); s.tx=np.asarray(doku(m)).astype('f4'); s.I=I=m['I']; s.T,s.uv,_,_,s.L,g,s.yog=pickle.load(open('atlas.pkl','rb')); s.P2,s.N2,s.bi,s.ao,_=pickle.load(open('sekil.pkl','rb')); P=s.P=m['P']
        if not os.path.exists('harita1.npz'):
            A=Atlas.__new__(Atlas); A.T=s.T; A.W,A.H=2048,4096; t,b,_=A.harita(1,5); np.savez('harita1.npz',t=t,b=b)
        z=np.load('harita1.npz'); t,b=z['t'],z['b']; s.o=o=(t>=0)&(s.L[np.maximum(t,0)]!=2); s.t=t[o]; ix=I[s.t]; bb=b[o][...,None]; f=s.f=lambda V:(V[ix]*bb).sum(1).astype('f4')
        s.p=f(P); n=f(m['N']); s.n=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-6); s.a=np.clip(f(s.ao[:,None])[:,0],0,1); u=np.clip(f(m['UV'])*2048-.5,0,2046.99); s.eski=np.stack([ND.map_coordinates(s.tx[...,c],[u[:,1],u[:,0]],order=1) for c in range(3)],1); s.lab=s.L[s.t]
        s.kolw=np.clip(f(sum(agirlik(m,a) for a in m['adlar'] if any(k in a for k in ('Upperarm','Forearm','Hand','Thumb','Index','Middle','Ring','Pinky')))[:,None])[:,0],0,1)
        e1=P[I]; fn=np.cross(e1[:,1]-e1[:,0],e1[:,2]-e1[:,0]); s.fn=fn/(np.linalg.norm(fn,axis=1,keepdims=True)+1e-12); s.r=np.hypot(s.p[:,0],s.p[:,2]); s.th=np.arctan2(s.p[:,2],s.p[:,0])
        s.kolv=sum(agirlik(m,a) for a in m['adlar'] if any(k in a for k in ('Upperarm','Forearm','Hand','Thumb','Index','Middle','Ring','Pinky')))
    def acilim(s,sec,U,V,Z,u0,u1,v0,v1,W,H):
        """(U,V) duzleminde en buyuk Z: (z, ucgen)"""
        I=s.I[sec]; k=np.ptp(U[I],axis=1)<(u1-u0)*.5; I=I[k]; no=np.nonzero(sec)[0][k]; Q=np.c_[(U-u0)/(u1-u0)*2-1,(V-v0)/(v1-v0)*2-1,Z]; B=max(W,H); _,t,b,z=cizdoku(Q*[W/B,H/B,1],I,np.zeros((len(U),2)),np.zeros((2,2,3)),np.eye(3),(0,0),1,B,isik=False,zdon=True)
        x0,y0=(B-W)//2,(B-H)//2; t=t[y0:y0+H,x0:x0+W]; z=z[y0:y0+H,x0:x0+W]; return np.where(t>=0,no[np.maximum(t,0)],-1),z
AL=np.array([172,52,22],'f4'); ALTIN=np.array([222,178,92],'f4'); ALTIN_K=np.array([120,78,30],'f4'); KREM=np.array([240,216,168],'f4'); ZEM=np.array([70,22,18],'f4'); YESIL=np.array([20,88,56],'f4'); YES_A=np.array([44,120,78],'f4')
def altin(sd,pk,tel,kab=None):
    """sdf -> (renk, pay): sirma: kenari koyu, ici tel tel"""
    w=SM(pk,-pk,sd); ic=SM(0,-3.2*pk,sd); c=ALTIN_K*(1-ic)[:,None]+ALTIN*ic[:,None]; c=c*(1+.10*tel)[:,None]
    if kab is not None: c=c*(1+kab)[:,None]
    return c,w
if __name__=='__main__':
    s=Govde(); p,n,a=s.p,s.n,s.a; x,y,z=p.T; th=s.th; r=s.r; h,sa,v=hsv(s.eski); lum=(s.eski@np.array([.3,.59,.11],'f4')); N=len(p); PK=.00030
    C=s.eski.copy(); govdeu=s.kolv[s.I].mean(1)<.5
    # --- dis yuzey haritasi
    P=s.P; thv=np.arctan2(P[:,2],P[:,0]); rv=np.hypot(P[:,0],P[:,2]); W,H=1800,2200; Y0,Y1=.08,.86; sec=govdeu&(s.L!=2)
    t_,zz=s.acilim(sec,thv,P[:,1],rv,-np.pi,np.pi,Y0,Y1,W,H); px=lambda q,yy:(np.clip(((q+np.pi)/(2*np.pi)*W).astype(int),0,W-1),np.clip(((Y1-yy)/(Y1-Y0)*H).astype(int),0,H-1))
    zm=ND.maximum_filter(np.where(t_>=0,zz,-9),3); X_,Y_=px(th,y); zd=zm[Y_,X_]; govde=s.kolw<.5; dis=govde&(r>zd-np.where(np.abs(th)>1.0,.035,.011))&((n[:,0]*x+n[:,2]*z)/np.maximum(r,1e-6)>-.12)
    # on acikligin kenari: yaricap sicramasi, her satirda
    satir=np.linspace(Y1,Y0,H); kol_=np.linspace(-np.pi,np.pi,W); eL=np.full(H,np.nan); eR=np.full(H,np.nan); q=ND.gaussian_filter(np.where(t_>=0,zz,.03),(3,1))
    for i in range(H):
        if not .185<satir[i]<.675: continue
        for ad,(lo,hi) in (('L',(-.80,-.50)),('R',(.48,.86))):
            j=np.nonzero((kol_>lo)&(kol_<hi))[0]; d=np.diff(q[i,j]); k=np.argmin(d) if ad=='L' else np.argmax(d)
            if abs(d[k])>.0012: (eL if ad=='L' else eR)[i]=kol_[j[k]]
    ok=lambda e:np.interp(np.arange(H),np.nonzero(~np.isnan(e))[0],e[~np.isnan(e)]); eL,eR=[yumuklu(ok(e),18) for e in (eL,eR)]; print('on kenar L',eL[[600,1000,1500,1850]].round(3),'R',eR[[600,1000,1500,1850]].round(3))
    yi=np.interp(y,satir[::-1],np.arange(H)[::-1]); L_=np.interp(yi,np.arange(H),eL); R_=np.interp(yi,np.arange(H),eR); on=(th>L_-.004)&(th<R_+.004)
    sr=(satir>.22)&(satir<.60); rk=np.where((t_>=0)&(zz>.06),zz,np.nan)[sr]; rk=np.nanmedian(rk,0); rk=np.where(np.isnan(rk),np.nanmedian(rk),rk); rk=ND.gaussian_filter1d(rk,30,mode='wrap'); dr=np.gradient(rk,kol_); ds=np.sqrt(rk**2+dr**2); S_=np.cumsum(ds)*(kol_[1]-kol_[0]); S_=S_-S_[-1]/2; print('cevre',np.ptp(S_).round(3)); yay=np.interp(th,kol_,S_); yb=np.where(th<0,yay-S_[0],yay-S_[-1])      # yb: arka ortadan yay (0), iki yana
    # yay her satirda ayri: kivrim boyunca kumas uzunlugu
    rm=np.where((t_>=0)&(zz>.060),zz,np.nan); rm=np.where(np.isnan(rm),rk[None,:],rm); rm=ND.gaussian_filter(rm,(10,3),mode=('nearest','wrap')); dt=kol_[1]-kol_[0]; dr=np.clip((np.roll(rm,-1,1)-np.roll(rm,1,1))/(2*dt),-.10,.10); ds=np.sqrt(rm**2+dr**2)*dt; Sm=np.zeros_like(ds); h2=W//2; Sm[:,:h2]=np.cumsum(ds[:,:h2],1); Sm[:,h2:]=-np.cumsum(ds[:,h2:][:,::-1],1)[:,::-1]; Sm=np.hstack([ND.gaussian_filter(Sm[:,:h2],(45,1),mode='nearest'),ND.gaussian_filter(Sm[:,h2:],(45,1),mode='nearest')]); yb=Sm[Y_,X_]+0; fx=(th+np.pi)/(2*np.pi)*W-X_-.5; yb=yb+fx*ds[Y_,X_]
    # etek ucu: kaftan dis yuzeyinin en alt satiri
    kf=(t_>=0)&(zz>.075); alt=np.array([satir[np.nonzero(kf[:,i])[0].max()] if kf[1500:,i].any() else np.nan for i in range(W)]); alt=np.where(np.isnan(alt),np.nanmedian(alt),alt); alt=ND.gaussian_filter1d(ND.median_filter(alt,31,mode='wrap'),6,mode='wrap'); al_=np.interp(th,kol_,alt); print('etek ucu',alt[[100,600,900,1200,1700]].round(3))
    et=(t_>=0)&(satir[:,None]>.165)&(satir[:,None]<.30); jj=np.nonzero((kol_>-.55)&(kol_<.6))[0]; ea=np.array([satir[np.nonzero(et[:,i])[0].max()] for i in jj]); ea=ND.gaussian_filter1d(ND.median_filter(ea,41),10); print('entari ucu',ea[[0,len(ea)//2,-1]].round(3)); ent_alt=np.interp(th,kol_[jj],ea)
    tel=np.sin((x+y*1.0+z)*2*np.pi/.00135)*.55+.45*gurultu(p,900,31,2); dok=gurultu(p*[1,.12,1],1500,33,2); bul=gurultu(p,28,34,3)
    ten=(h>6)&(h<32)&(v>.42)&(sa<.70)&(y>.772)&(y<.84)&(x>.0)&(np.abs(z)<.050)&(s.lab!=8)&(s.lab!=3); ust_=(y>.700)&(np.abs(z)<.088)&govde&(s.lab!=0)&(s.lab!=1)&(s.lab!=8)&(s.lab!=10); yaka=(y>.770)&(x>.012)&(np.abs(z)<.043)&ust_&(s.lab!=3)&((h>33)|ten|(v<.10)|(s.lab==6))
    fur=((s.lab==3)|(ust_&(((h>4)&(h<33)&(sa<.86))|((y>.735)&(h<33)))&(s.lab!=6)&~((h>10)&(sa>.80)&(v>.45)&(y<.735))))&~yaka
    # yaka agzi: boynu saran halkanin ustu duz astar, dis kiyisinda ince sirma (eski dokunun ten/kurk lekeleri burada kaliyordu)
    ye=np.hypot(x/.031,(z-.003)/.041); yast=govde&((s.lab==4)|(s.lab==6)|((s.lab==3)&(n[:,1]>.30)))&(y>.780)&(y<.8185)&(x>.002)&(ye<1.15); yon=govde&((s.lab==4)|(s.lab==6))&(y>.779)&(y<.8035)&(x>.014)&(np.abs(z)<.036)&(ye>=1.15)&(ye<1.64); yaka|=yast|yon; fur&=~(yast|yon)
    # golge carpani (kumaslar): kapanma + eski dokunun buyuk kivrimlari
    k=np.clip(1-(1-a)*.85,0,1); g_=np.stack([k**.75,k**1.05,k**1.10],1); oz=1+.05*bul+.035*dok
    ustisik=(1+.07*np.clip(n[:,1],-.5,1))
    def bas_(T,w): 
        global C; C=C*(1-w)[:,None]+T*w[:,None]
    def kaftan_kumas(U,V,cu,cv,dik):
        """cintemani kumasi: (U,V) birim, karo cu x cv, yarim kaydirma"""
        q=U/cu; w=V/cv; kat=np.floor(w); uu=(q+.5*(kat%2)+.5)%1-.5; vv=w-kat-.5; A,B=cintemani(uu,vv*cv/cu); A*=cu; B*=cu; T=AL*(oz*ustisik)[:,None]; fw=SM(.22,.48,dik); T=T*(.72+.28*SM(.0,.55,dik))[:,None]; c,wg=altin(A,PK*1.2,tel); wg=wg*fw; T=T*(1-wg)[:,None]+c*(ustisik*wg)[:,None]; c,wg=altin(B,PK*1.2,tel); wg=wg*fw; T=T*(1-wg)[:,None]+(c*.35+KREM*.65)*wg[:,None]; return T
    def bant(U,V,yar,lam,zem=ZEM):
        """V: orta cizgiden uzaklik (birim), yar: yari en"""
        vv=V/yar; A=rumi_bant(U/lam,np.clip(vv/.70,-1.6,1.6))*yar*.70; ray=np.abs(np.abs(vv)-.86)*yar-yar*.075; inci=np.hypot(((U/(yar*.42))%1-.5)*yar*.42,(np.abs(vv)-1.0+.0)*yar)*0+9; T=zem*(oz)[:,None]; T=T*(1-.4*SM(.0008,0,np.minimum(A,ray)))[:,None]; c,w=altin(np.minimum(A,ray),PK,tel); T=T*(1-w)[:,None]+c*w[:,None]; dk=SM(.96,.99,np.abs(vv)); return T*(1-.45*dk)[:,None]
    # --- kaftan govdesi
    kaf=govde&~fur&(s.lab!=0)&(s.lab!=1)&(s.lab!=8)&(y<.80)&~on&dis&(r>.062)&(s.lab!=9)&(y>al_-.003); T=kaftan_kumas(yb,y-.108,.0600,.0700,(n[:,0]*x+n[:,2]*z)/np.maximum(r,1e-6))
    enL=np.where(th<0,L_-th,th-R_); bw=.098; onb=SM(bw*2+.004,bw*2,enL)*(np.abs(th)<1.2); T2=bant(y,(enL-bw)*.095,bw*.095,.036); hb=.0135; T3=bant(np.abs(yb)+.010,y-(al_+hb),hb,.046); w3=SM(2*hb+.0005,2*hb,y-al_)*(1-0*onb)
    T=T*(1-w3)[:,None]+T3*w3[:,None]; T=T*(1-onb)[:,None]+T2*onb[:,None]; w=kaf.astype('f4'); kaf&=~(ust_&(y>.735)); w=kaf.astype('f4'); bas_(T*g_,w)
    # --- entari
    ent=govde&~fur&(y>.165)&(y<.830)&(s.lab!=0)&(s.lab!=1)&(((on|((np.abs(th)<.95)&(y>.66))|((np.abs(th)<1.7)&(y>.772)))&dis)|((h>80)&(h<190)&(sa>.3))); ent|=yaka; ent&=~kaf; ent&=~((y<.175)&(s.lab==9))
    zc=z-.0005; cu,cv=.030,.043; lat=ogive(zc/cu+.5,y/cv,.040)*cu; T=YESIL*(oz*ustisik)[:,None]; w=SM(PK*1.6,-PK*1.6,lat); T=T*(1-.55*w)[:,None]+YES_A*(.55*w)[:,None]
    ky=np.floor(y/cv*2); ru=((zc/cu+.5*(ky%2)+.5)%1-.5)*cu; rv_=(y/cv*2-ky-.5)*cv/2; A=rozet(ru,rv_,.0042,6); c,w=altin(A,PK,tel); T=T*(1-w*.82)[:,None]+c*(w*.82)[:,None]
    # palmet dizisi ve etek bandi
    ev=y-ent_alt; hb=.0150; lam=.0225; pu=((zc/lam+.5)%1-.5)*lam; A=palmet(pu,ev-2*hb-.0015,.030); yok=SM(2*hb+.040,2*hb+.034,ev)*(y<.32); T=T*(1-yok)[:,None]+(YESIL*(oz*ustisik)[:,None])*yok[:,None]; c,w=altin(A,PK,tel); w=w*(y<.32); T=T*(1-w)[:,None]+c*w[:,None]
    T2=bant(np.abs(zc)+.0115,ev-hb,hb,.0460,np.array([16,52,36],'f4')); w=SM(2*hb+.0004,2*hb,ev)*(y<.32); T=T*(1-w)[:,None]+T2*w[:,None]
    # on kapama: sirma serit, caprast ve dugme
    ust=(y>.592)&(y<.7785); A=np.abs(zc)-.0030; A=np.where(ust,A,9); dy=.0225; ci=np.round((y-.6085)/dy); cy=.6085+ci*dy; gec=(ci>=0)&(ci<=7); b_=.0225-.0*ci; bar=np.maximum(np.abs(y-cy)-.00125,np.abs(zc)-b_); uc=np.minimum.reduce([daire(np.abs(zc)-b_-.0022,y-cy,.0024),daire(np.abs(zc)-b_,y-cy-.0030,.0019),daire(np.abs(zc)-b_,y-cy+.0030,.0019)]); orta=daire(np.abs(zc)-.0110,y-cy,.0021); A=np.where(gec&ust,np.minimum.reduce([A,bar,uc,orta]),A)
    T=T*(1-.45*SM(.0012,0,A))[:,None]; c,w=altin(A,PK,tel); T=T*(1-w)[:,None]+c*w[:,None]
    dg=np.where(gec&ust,daire(zc,y-cy,.0036),9); c=ALTIN*np.clip(.50+.75*SM(.0045,.0,np.hypot(zc+.0010,y-cy-.0012)),0,1.3)[:,None]; w=SM(PK,-PK,dg); T=T*(1-.5*SM(.0010,0,dg))[:,None]; T=T*(1-w)[:,None]+c*w[:,None]
    # yaka ve kemer
    T2=bant(np.abs(yay)*.8,y-.7905,.0112,.0360); w=SM(.7787,.7793,y); T=T*(1-w)[:,None]+T2*w[:,None]
    w=SM(1.155,1.14,ye)*yast; T=T*(1-w)[:,None]+(ZEM*.80*oz[:,None])*w[:,None]; c,w=altin((np.abs(ye-1.125)-.014)*.036,PK,tel); w=w*yast; T=T*(1-w)[:,None]+c*w[:,None]
    ky0,ky1=.5655,.5905; kv=(y-(ky0+ky1)/2)/((ky1-ky0)/2); pl=.0175; pu=((zc/pl+.5)%1-.5)*pl; A=np.minimum(rozet(pu,y-(ky0+ky1)/2,.0066,8),np.abs(np.abs(pu)-pl/2)-.0006); A=np.where(np.abs(zc)<.0165,np.minimum(rozet(zc*.86,y-(ky0+ky1)/2,.0098,10),np.abs(np.hypot(zc*.80,y-(ky0+ky1)/2)-.0122)-.0009),A); A=np.minimum(A,np.abs(np.abs(kv)-.86)*.0125-.0010)
    T2=np.array([92,54,22],'f4')*(1+.1*tel)[:,None]; c,w=altin(A,PK,tel); T2=T2*(1-w)[:,None]+c*1.05*w[:,None]; w=SM(ky0-.0002,ky0+.0002,y)*SM(ky1+.0002,ky1-.0002,y); T=T*(1-w)[:,None]+T2*w[:,None]
    ent|=govde&~fur&~kaf&(y>ent_alt-.002)&(y<.66)&(th>L_-.10)&(th<R_+.10)&((n[:,0]*x+n[:,2]*z)/np.maximum(r,1e-6)>.05)&(r>.045)&(s.lab!=9)&(s.lab!=8); ic_=np.where(dis,1,.62); bas_(T*g_*ic_[:,None],ent.astype('f4'))
    s.C=C; s.kaf,s.ent,s.fur=kaf,ent,fur
    bc=s.lab==9; cm=[p[bc&(y>.09)&(y<.17)&(z*q>0)][:,[0,2]].mean(0) for q in (1,-1)]; bl=np.minimum(*[np.hypot(x-c[0],z-c[1]) for c in cm]); print('baldir',np.round(cm,3),np.percentile(np.minimum(*[np.hypot(x-c[0],z-c[1]) for c in cm])[bc&(y>.09)&(y<.17)],[50,90,99]).round(3)); baldir=govde&(y<.30)&(bl<.034)&~kaf&~ent&(s.lab!=9)
    ar=~kaf&~ent&~baldir&~fur&(s.lab!=0)&(s.lab!=1)&(s.lab!=9)&(s.lab!=10)&(s.lab!=8); koyu=np.clip(lum/110,.25,1)
    tur=ar&(h<30)&(sa>.70); C=np.where(tur[:,None],AL*(oz*np.clip(koyu,.35,.85))[:,None]*g_,C); sar_=ar&(h>=30)&(h<70)&(sa>.25)&(v>.2); C=np.where(sar_[:,None],np.array([128,92,42],'f4')*(oz*koyu)[:,None]*g_,C); s.C=C
    C=np.where(baldir[:,None],np.array([52,38,30],'f4')*(oz*np.clip(.55+.45*k,0,1))[:,None],C); s.C=C
    import govde2; C=govde2.kalan(s,C,dict(kaftan_kumas=kaftan_kumas,bant=bant,g_=g_,h=h,sa=sa,v=v,lum=lum,tel=tel,oz=oz,ustisik=ustisik,PK=PK,govde=govde,dis=dis,al_=al_,on=on))
    if os.environ.get('BAK'):
        q=govde&(np.abs(th)>2.2)&(y>.2)&(y<.66)&(r>.05); e=q&~kaf&~fur; from collections import Counter; print('arka bosta',e.sum(),q.sum(),Counter(s.lab[e].tolist()),'dr',np.percentile((r-zd)[e],[5,25,50,75,95]).round(4),'nr',np.percentile(((n[:,0]*x+n[:,2]*z)/r)[e],[5,25,50,75,95]).round(2),'on',on[e].mean(),'ent',ent[e].mean())
    O=np.zeros(s.o.shape+(3,),'u1'); O[s.o]=np.clip(C,0,255); np.savez('govde.npz',O=O); print('govde tamam')
