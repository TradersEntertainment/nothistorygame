from fyuz import *
from fyuz import teller as TELLER
def tuy(s,C,hazir=None):
    p,n=s.p,s.n; x,y=p[:,0],p[:,1]; z,az,sg=s.z,s.az,s.sg; D=ImageDraw.Draw(s.im); rng=np.random.default_rng(11); teller=(lambda *a,**k:None) if hazir else TELLER
    TH=abs(s.th)
    # yuzeyde (theta,y) -> |z|, x aramak icin kaba tablo
    # --- cene hatti: theta -> y (dis kenar). onde sivri sakal ucu ~.814, yanda kulak alti ~.855
    on=lambda f:f*0
    from scipy.interpolate import PchipInterpolator as PI
    # sakal bandinin ust ve alt siniri (|theta| rad): 0 on orta, 1.0 cene kosesi, 1.45 kulak onu
    ust=PI([0,.10,.20,.30,.45,.70,1.0,1.2,1.35,1.6],[.8335,.8332,.8325,.8335,.8355,.8430,.8580,.8740,.8880,.905]); alt=PI([0,.10,.20,.30,.45,.70,1.0,1.2,1.35,1.6],[.808,.8105,.8150,.8180,.8200,.8240,.8330,.8480,.866,.882])
    yog=PI([0,.12,.25,.45,.70,1.0,1.2,1.35,1.5],[1,1,.86,.52,.33,.31,.38,.60,.82])
    s.ust,s.alt=ust,alt
    def bant(t,yy,p1=.0070,p2=.0034): a=np.abs(t); return SS(-p2,p2,yy-alt(a))*SS(-p1,p1,ust(a)-yy)*(a<1.62)
    bo=1-SS(.012,.004,y-.812+0*x)*0-SS(.050,.040,x-.10*np.clip(TH-.35,0,1)*-1)*(TH<.9)*SS(.832,.822,y); bo=np.clip(bo,0,1); s.bo=bo
    # alt ton: kil dibi golgesi
    dip=bant(s.th,y,.0100,.0046)*yog(np.clip(TH,0,1.5))*SS(-.02,.005,x)*bo; C=KAR(C,(112,78,60),np.clip(dip*.74*(1+.35*gurultu(p,900,7)),0,1))
    def ornek(n):
        t=(rng.random(n*6)*2-1)*1.55; yy=.800+rng.random(n*6)*.11; k=rng.random(n*6)<bant(t,yy)*yog(np.clip(abs(t),0,1.5)); return t[k][:n],yy[k][:n]
    def yon(t,yy):
        a=abs(t); q=np.interp(a,[0,.2,.45,.8,1.1,1.5],[-1.57,-1.35,-1.05,-.95,-1.10,-1.35]); return np.where(t>0,-np.cos(q),np.cos(q)),np.sin(q)
    teller(s,D,rng,ornek,yon,.0036,.00022,6800,renk=np.array([78,54,41],'f4'),alfa=(150,85))
    # cene ucu: sik
    def ornek2(n): t=rng.normal(0,.12,n); yy=.8335-rng.random(n)*.022; return t,yy
    teller(s,D,rng,ornek2,yon,.0070,.00030,1500,renk=np.array([58,40,30],'f4'),alfa=(190,120))
    # dudak alti (soul patch)
    def ornek3(n): return rng.normal(0,.030,n),AGY-.0072-rng.random(n)*.0065
    teller(s,D,rng,ornek3,lambda t,yy:(t*0,t*0-1),.0040,.00026,170)
    # biyik: ince, orta bosluklu, uclari dudak kosesini asar
    def biy(t): a=abs(t); return np.interp(a,[0,.03,.10,.17,.205,.235],[.8535,.8540,.8530,.8495,.8465,.8430]),np.interp(a,[0,.03,.10,.17,.205,.235],[.0006,.0014,.0021,.0017,.0012,.0006])
    by,bh=biy(s.th); d=np.exp(-((y-by)/(bh*1.05+1e-5))**2)*(TH<.25)*SS(.05,.06,x); C=KAR(C,(92,62,48),np.clip(d*.60,0,1))
    def ornek4(n):
        t=(rng.random(n)*2-1)*.225; c,h=biy(t); return t,c+rng.normal(0,.55,n)*h
    teller(s,D,rng,ornek4,lambda t,yy:(np.sign(t)*np.cos(.42+2.2*abs(t)),-np.sin(.42+2.2*abs(t))),.0036,.00024,900,oyn=.10,renk=np.array([56,38,29],'f4'),alfa=(205,130))
    # favori + sakak saci: sarigin altindan kulak onune
    # ense: sarigin altindan incelen kisa sac
    sb=lambda a:np.interp(a,[1.15,1.35,1.62,1.9,2.3,2.8,3.15],[.915,.905,.900,.885,.8680,.8650,.8640]); eb=lambda a:np.interp(a,[1.15,1.35,1.62,1.9,2.3,2.8,3.15],[.905,.880,.880,.872,.8530,.8500,.8490])
    kul=G(np.hypot((x-.010)/.016,(y-.876)/.020),1)*(az>.040)
    ens=SS(-.004,.006,y-eb(TH))*(TH>1.15)*(1-SS(.040,.044,az)*SS(-.012,-.004,x)*SS(.030,.022,x)*SS(.900,.892,y)); C=KAR(C,(66,45,34),np.clip(ens*.86*(1+.25*gurultu(p,700,9)),0,1))
    def ornek5(n):
        t=(1.15+rng.random(n*3)*2.0)*np.sign(rng.random(n*3)-.5); yy=.838+rng.random(n*3)*.085; k=rng.random(n*3)<SS(-.0055,.004,yy-eb(abs(t))); return t[k][:n],yy[k][:n]
    s2=Image.new('RGBA',s.im.size,(0,0,0,0)); D2=ImageDraw.Draw(s2); teller(s,D2,rng,ornek5,lambda t,yy:(-np.sign(t)*.12*np.ones_like(t),-np.ones_like(t)),.0055,.00026,9000,alfa=(190,110))
    if hazir: s2=hazir.s2
    else: s.s2=s2
    c,a=s.al(s2); a=a*(1-SS(.040,.044,az)*SS(-.012,-.004,x)*SS(.032,.024,x)*SS(.900,.892,y)); C=C*(1-a)[:,None]+c*a[:,None]
    # kas: ince, kavisli; koseden dik, ortada yatik
    Kz=np.array([.0068,.0110,.0160,.0215,.0265,.0310,.0335]); Ky=np.array([.8905,.8928,.8952,.8975,.8986,.8968,.8950]); Kh=np.array([.0014,.0020,.0021,.0018,.0014,.0009,.0003]); fy,fh=PI(Kz,Ky),PI(Kz,Kh)
    kk=(az>.0062)&(az<.0338)&(x>.03); q=np.clip(az,Kz[0],Kz[-1]); d=np.where(kk,np.exp(-(abs(y-fy(q))/(fh(q)*1.15))**2.4),0)*SS(.0062,.0085,az)*SS(.0338,.0315,az); C=KAR(C,(70,46,34),np.clip(d*.72,0,1))
    t_=s.th[kk]; 
    def ornek6(n):
        # |z| uzerinden sec, theta'yi yuzeyden bul
        zz=Kz[0]+(Kz[-1]-Kz[0])*rng.random(n)**.95; yy=fy(zz)+rng.normal(0,.50,n)*fh(zz); from scipy.spatial import cKDTree
        i=np.nonzero(kk)[0][::7]; T=cKDTree(np.c_[az[i],y[i]]); j=T.query(np.c_[zz,yy])[1]; sgn=np.sign(rng.random(n)-.5); return TH[i][j]*sgn,yy
    def yon6(t,yy):
        zq=np.interp(abs(t),[.06,.45],[Kz[0],Kz[-1]]); e=np.interp(abs(t),[.08,.16,.26,.36,.45],[1.25,.75,.35,-.10,-.45]); return np.sign(t)*np.cos(e),np.sin(e)
    teller(s,D,rng,ornek6,yon6,.0032,.00023,2100,oyn=.09,kiv=.12,renk=np.array([54,37,28],'f4'),alfa=(205,130))
    if hazir: s.im=hazir.im
    c,a=s.al(s.im); a=a*SS(-.02,.0,x)*bo
    a*=1-0*a; C=C*(1-a)[:,None]+c*a[:,None]
    return C
