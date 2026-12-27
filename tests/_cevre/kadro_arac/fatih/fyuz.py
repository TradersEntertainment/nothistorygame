# yuz.py : Fatih'in basi (deri, goz, kas, dudak, biyik, sakal, ense saci) 3B yerden boyanir. Cikti: yuz.npz (atlas pikseli, renk)
import sys; sys.path.insert(0,'C:/oyun/ot/tests/_cevre/kadro_arac')
from kisi_atlas import *; import pickle; from PIL import Image,ImageDraw,ImageFilter
SS=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a+1e-12),0,1)); G=lambda x,s:np.exp(-(x/s)**2)
KAR=lambda a,b,w:a*(1-w[...,None])+np.asarray(b,'f4')*w[...,None]
ZC=.0004; GZ=(.8872,.0190); AGY=.8444; r0=.012     # goz (y, |z|), agiz cizgisi, silindir ekseni x
SAC=np.array([46,31,23],'f4')
def gurultu(p,f,t=0,okt=3):
    """3B deger gurultusu -1..1"""
    r=np.random.default_rng(t); T=r.random((64,64,64)).astype('f4')*2-1; s=0;a=1;n=0
    for o in range(okt): s=s+a*ND.map_coordinates(T,(p*f*2**o).reshape(-1,3).T%64,order=1,mode='grid-wrap').reshape(p.shape[:-1]); n+=a; a*=.55
    return s/n
class Bas:
    def __init__(s,ss=2):
        m=s.m=yukle('fatih','D:/oyun_gecici/yedek_gece28/FATIH/kadro_fatih.glb'); s.tx=np.asarray(doku(m)); s.I=I=m['I']; s.T,s.uv,s.ada,_,s.L,g,_=pickle.load(open('atlas.pkl','rb')); s.P2,s.N2,s.bi,s.ao,_=pickle.load(open('sekil.pkl','rb'))
        sec=s.L==2; A=Atlas.__new__(Atlas); A.T=s.T; A.W,A.H=2048,4096; q=s.T[sec].reshape(-1,2); s.kutu=(max(0,int(q[:,0].min())-8),max(0,int(q[:,1].min())-8),int(q[:,0].max())+8,int(q[:,1].max())+8)
        s.ss=ss; t,b,ic=A.harita(ss,6,sec,s.kutu); s.o=o=t>=0; ix=I[t[o]]; bb=b[o][...,None]; f=lambda V:(V[ix]*bb).sum(1).astype('f4'); s.p=f(s.P2); n=f(s.N2); s.n=n/np.linalg.norm(n,axis=1,keepdims=True); s.a=np.clip(f(s.ao[:,None])[:,0],0,1)
        u=np.clip(f(m['UV'])*2048-.5,0,2046.99); s.eski=np.stack([ND.map_coordinates(s.tx[...,c].astype('f4'),[u[:,1],u[:,0]],order=1) for c in range(3)],1); s.th=np.arctan2(s.p[:,2]-ZC,s.p[:,0]-r0)
    def ince(s):
        """gozenek: doku pikselinde rastgele ince leke (duzenli kafes gurultusu halka halka iz birakiyordu)"""
        q=np.random.default_rng(2).normal(size=s.o.shape).astype('f4'); q=ND.gaussian_filter(q,1.1)*2.6+ND.gaussian_filter(q,3.0)*4.5; return np.clip(q[s.o]*.55,-1.6,1.6)
    def sinir(s):
        """bas parcasinin sinir noktalari ve sinira yakin yabanci ucgenler"""
        k=kaynat(s.P2,1e-5); J=k[s.I]; b=s.L==2; v1=np.zeros(k.max()+1,bool); v1[J[b]]=1; v2=np.zeros_like(v1); v2[J[(~b)&(s.L!=10)]]=1; q=np.zeros((k.max()+1,3)); q[k]=s.P2; from scipy.spatial import cKDTree; s.sn=cKDTree(q[v1&v2]); d=s.sn.query(s.P2[s.I].mean(1))[0]; s.yab=(~b)&(s.L!=10)&(d<.012); return s.yab
    def ikinci(s):
        """ayni boyanin sinirdaki yabanci ucgenlere (tum atlas, ss=1) uygulanacagi kopya"""
        import copy; r=copy.copy(s); z=np.load('harita1.npz'); t,b=z['t'],z['b']; o=(t>=0)&s.yab[np.maximum(t,0)]; r.yer=np.nonzero(o); ix=s.I[t[o]]; bb=b[o][...,None]; f=lambda V:(V[ix]*bb).sum(1).astype('f4'); r.p=f(s.P2); n=f(s.N2); r.n=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-6); r.a=np.clip(f(s.ao[:,None])[:,0],0,1); r.lab=s.L[t[o]]
        u=np.clip(f(s.m['UV'])*2048-.5,0,2046.99); r.eski=np.stack([ND.map_coordinates(s.tx[...,c].astype('f4'),[u[:,1],u[:,0]],order=1) for c in range(3)],1); r.th=np.arctan2(r.p[:,2]-ZC,r.p[:,0]-r0); return r
    def tel(s,W=5600,yo=(.775,.955)):
        s.tw=W; s.yo=yo; s.olc=W/(2*np.pi); s.py=s.olc/.05      # piksel/birim (yaricap ~.05)
        return Image.new('RGBA',(W,int((yo[1]-yo[0])*s.py)),(0,0,0,0))
    def al(s,im):
        """tel tuvalinden dokuya: (renk, alfa)"""
        a=np.asarray(im).astype('f4')/255; pr=a.copy(); pr[...,:3]*=a[...,3:]; pr=np.stack([ND.gaussian_filter(pr[...,c],.75) for c in range(4)],-1); x=(s.th/(2*np.pi)+.5)*s.tw-.5; y=(s.yo[1]-s.p[:,1])*s.py-.5
        q=np.stack([ND.map_coordinates(pr[...,c],[y,x%s.tw],order=1,mode='nearest') for c in range(4)],1); return q[:,:3]/np.maximum(q[:,3:],1e-4)*255,np.clip(q[:,3],0,1)
def teller(s,D,rng,ornek,yon,boy,kal,n,renk=SAC,oyn=.22,kiv=.25,alfa=(235,150)):
    """D: ImageDraw; ornek(n) -> (theta,y) kokler; yon(theta,y) -> (dt,dy) birim (yay uzunlugunda); boy/kal birim"""
    th,y=ornek(n); d=yon(th,y); ac=np.arctan2(d[1],d[0])+rng.normal(0,oyn,len(th)); L=boy*(.6+.8*rng.random(len(th))); k=rng.normal(0,kiv,len(th)); rr=np.clip(1+rng.normal(0,.28,len(th)),.45,1.9)
    for i in range(len(th)):
        px=(th[i]/(2*np.pi)+.5)*s.tw; py=(s.yo[1]-y[i])*s.py; q=[(px,py)]; A=ac[i]
        for j in range(4): A+=k[i]/4; px+=np.cos(A)*L[i]*s.py/4; py-=np.sin(A)*L[i]*s.py/4; q.append((px,py))
        c=tuple(int(v) for v in np.clip(renk*rr[i]+[6*(rr[i]-1),0,0],0,255)); w=max(1,int(round(kal*s.py*(.7+.6*rng.random())))); D.line(q[:4],fill=c+(alfa[0],),width=w,joint='curve'); D.line(q[3:],fill=c+(alfa[1],),width=max(1,w-1))
def egri(u,ns): return np.interp(u,*zip(*ns))
def yumegri(u,ns):
    from scipy.interpolate import PchipInterpolator
    a=np.array(ns); return PchipInterpolator(a[:,0],a[:,1],extrapolate=True)(u)
def boya(s):
    p,n,a=s.p,s.n,s.a; x,y=p[:,0],p[:,1]; z=p[:,2]-ZC; az=abs(z); sg=np.sign(z); on=SS(.0,.35,n[:,0]); rng=np.random.default_rng(5)
    # 1) deri: buğday ten, genis renk bolgeleri
    C=np.tile(np.array([217,163,126],'f4'),(len(p),1)); boyun=1-SS(.812,.835,y-.0*x+.25*np.clip(.05-x,-.05,.05))
    yanak=G(y-.866,.013)*G(az-.026,.013)*SS(.02,.05,x); C=KAR(C,(214,140,110),yanak*.62)
    burun=G(y-.866,.012)*G(z,.010)*SS(.080,.090,x); C=KAR(C,(212,138,108),burun*.55); C=KAR(C,(226,174,136),SS(.900,.915,y)*SS(.03,.06,x)*.55)
    kulak=SS(.0,-.02,x-.018)*SS(.850,.858,y)*SS(.040,.046,az); C=KAR(C,(208,128,100),kulak*.5); C=KAR(C,(203,146,111),np.clip(boyun,0,1)*.6)
    sak=SS(.004,.03,x)*(1-SS(.846,.862,y+.10*np.clip(az-.012,0,1)*-1))*SS(.814,.826,y); C=KAR(C,(190,140,110),sak*.35)    # tirasli bolge hafif boz
    ga=G(y-(GZ[0]-.0072),.0035)*G(az-GZ[1]+.002,.010); C=KAR(C,(196,136,108),ga*.35)
    mk=gurultu(p,220,1); ince=s.ince(); C*=(1+.022*mk+.020*ince)[:,None]; C[:,0]*=1+.012*gurultu(p,140,3)
    # 2) bicim golgesi: yumusak on-ust isik + kapanma, sicak golge
    l=np.array([.80,.58,0]); l/=np.linalg.norm(l); isik=np.clip(n@l,-.2,1); g=.70+.33*SS(-.1,.97,isik); k=np.clip(1-(1-a)*.88,0,1); go=np.clip(g*(.42+.58*k),0,1.1); C=C*np.stack([go**.80,go**1.12,go**1.25],1)
    ycu=G((y-.853)/.012,1)*G((az-.031)/.008,1)*SS(.01,.04,x); C*=(1-.10*ycu)[:,None]; sk_=G((y-.898)/.016,1)*SS(.034,.044,az)*SS(.0,.03,x); C*=(1-.10*sk_)[:,None]
    par=G((z)/.0042,1)*SS(.866,.874,y)*SS(.898,.886,y)*SS(.08,.086,x)*.10+G((y-.8745)/.0050,1)*G((az-.0275)/.0075,1)*.09+G((y-.909)/.008,1)*G(z/.020,1)*.07+G((y-.8640)/.0030,1)*G(z/.0035,1)*.09; C*=(1+par*on)[:,None]
    C*=np.stack([1-.10*G(gurultu(p,75,21)-.5,.30)*.6,1-.13*G(gurultu(p,75,21)-.5,.30)*.6,1-.13*G(gurultu(p,75,21)-.5,.30)*.6],1)
    yanb=G(az-.0100,.0030)*SS(.866,.876,y)*(1-SS(.880,.889,y))*SS(.06,.075,x); C*=(1-.13*yanb)[:,None]     # burun yani
    # 3) goz: her iki yan ayni, dis kose + yonunde
    oy,oz=GZ; hw=.0088; u=(az-oz)/hw; v=y-oy-.0007*u        # dis kose hafif yukari
    ust=yumegri(np.clip(u,-1.06,1.06),[(-1.06,-.0013),(-1,-.0011),(-.75,.0006),(-.35,.0019),(.05,.0024),(.5,.0020),(.85,.0008),(1.0,-.0002),(1.06,-.0004)])
    alt=yumegri(np.clip(u,-1.06,1.06),[(-1.06,-.0014),(-1,-.0014),(-.8,-.0018),(-.35,-.0025),(.15,-.0028),(.6,-.0022),(.9,-.0009),(1.0,-.0003),(1.06,-.0004)]); on_=SS(.02,.045,x)
    pk=.00022; ic=SS(-pk,pk,ust-v)*SS(-pk,pk,v-alt)*SS(1.03,.99,abs(u))*on_
    # kapak kivrimi ve cukur
    kat=ust+.0021*np.clip(1-.25*abs(u+.1),0,1); C=KAR(C,(120,70,48),G(v-kat,.00055)*SS(1.12,.75,abs(u-.02))*.62*on_); C=KAR(C,(150,95,68),SS(0,.0022,v-ust)*SS(.0080,.0030,v-ust)*SS(1.35,.6,abs(u))*.33*on_)
    C=KAR(C,(168,108,82),G(v-alt+.0014,.0013)*SS(1.1,.7,abs(u))*.30*on_)
    ak=np.tile(np.array([208,197,186],'f4'),(len(p),1)); ak=KAR(ak,(196,150,132),SS(.45,1.0,-u)*.75); ak=KAR(ak,(186,160,142),SS(.45,1.0,u)*.65); ak*=(.60+.40*SS(.0001,.0026,ust-v))[:,None]; ak*=(1-.10*G(v-alt,.0008))[:,None]
    iz,iy=az-oz+.0004,y-oy-.0000; ir=np.hypot(iz,iy); R=.0037; I_=np.tile(np.array([92,56,30],'f4'),(len(p),1)); aci=np.arctan2(iy,iz); isn=.5+.5*np.sin(aci*19+3*np.sin(aci*5)); I_=KAR(I_,(142,92,48),G(ir/R-.62,.24)*(.35+.45*isn)*SS(.35,-.8,iy/R)); I_=KAR(I_,(34,20,13),SS(.74,1.0,ir/R)*.85); I_=KAR(I_,(14,9,8),SS(.46,.38,ir/R)); I_*=(.55+.45*SS(.0001,.0022,ust-v))[:,None]
    ak=KAR(ak,I_,0*ir) if 0 else ak*(1-SS(R+pk,R-pk,ir))[:,None]+I_*SS(R+pk,R-pk,ir)[:,None]
    pz=z-sg*(oz-.0004); ak=KAR(ak,(255,250,240),SS(.00074,.00046,np.hypot(pz-.0011,iy-.0011))*.9); ak=KAR(ak,(200,180,160),SS(.0006,.0002,np.hypot(pz+.0012,iy+.0014))*.35)
    C=C*(1-ic)[:,None]+ak*ic[:,None]
    et=SS(.0010,.0004,np.hypot(az-oz+hw*.96,(y-oy+.0013)*1.2)); C=KAR(C,(190,112,98),et*.8*on_)
    kir=.00042+.00040*SS(-.9,.6,u); C=KAR(C,(24,14,11),SS(kir+.00025,kir-.0001,abs(v-ust-.0002))*SS(1.10,.98,abs(u-.02))*on_*.97)
    C=KAR(C,(104,62,46),G(v-alt+.00015,.00030)*SS(1.02,.8,abs(u))*.60*on_*SS(-1.0,-.2,u)); C=KAR(C,(214,150,132),G(v-alt-.0003,.00022)*SS(.95,.7,abs(u))*.35*on_)
    # 4) burun deligi ve kanat kivrimi
    dl=np.hypot((az-.0056)/.0036,(x-.0868)/.0052)*1; dk=SS(1.0,.55,dl)*SS(-.10,-.45,n[:,1])*G(y-.8625,.006); C=KAR(C,(58,28,22),dk*.92)
    kn=np.hypot((az-.0072)/.0056,(y-.8668)/.0062); C=KAR(C,(140,82,60),G(kn-1,.16)*SS(.0085,.0110,az)*SS(.070,.076,x)*SS(.8705,.8660,y)*.45)
    # 5) dudak
    ag=yumegri(np.clip(az,0,.016),[(0,AGY-.0006),(.003,AGY-.0002),(.006,AGY-.0006),(.010,AGY+.0003),(.0128,AGY-.0001),(.016,AGY-.0003)]); w=.0130
    uh=yumegri(np.clip(az/w,0,1),[(0,.0026),(.18,.0033),(.55,.0024),(1,.0)]); ah=yumegri(np.clip(az/w,0,1),[(0,.0046),(.45,.0040),(.8,.0018),(1,0)]); dv=y-ag; ky=.0005; onu=SS(.055,.065,x)
    ud=SS(-ky,ky,uh-dv)*(dv>=0)*SS(1.02,.95,az/w)*onu; ad=SS(-ky,ky,ah+dv)*(dv<0)*SS(1.02,.95,az/w)*onu; C=C*(1-.0*ud)[:,None]
    ur=np.array([156,88,72],'f4')*(1+.05*ince)[:,None]; ar=np.array([178,108,90],'f4')*(1+.05*ince)[:,None]; ar=ar*(1+.10*G(dv+.0022,.0012)*G(z,.007))[:,None]; ar*=(1-.22*SS(-.0032,-.0046,dv))[:,None]
    C=KAR(C,ur,ud*.80) if 0 else C*(1-ud*.80)[:,None]+ur*(ud*.80)[:,None]; C=C*(1-ad*.80)[:,None]+ar*(ad*.80)[:,None]
    C=KAR(C,(78,36,30),G(dv,.00042)*SS(1.10,.92,az/w)*onu*.90); C=KAR(C,(120,70,55),G(np.hypot((az-w-.0004)/.0016,dv/.0013),1)*onu*.40)
    C*=(1-.20*G(dv+.0070,.0020)*G(z,.0085)*onu)[:,None]; C*=(1-.10*G(z,.0014)*SS(.0048,.0070,dv)*SS(.0150,.0120,dv)*onu)[:,None]
    # 6) tuyler (silindir tuvali): biyik, sakal, favori, ense, kas
    im=s.tel(); D=ImageDraw.Draw(im)
    s.im=im; s.C=C; s.z,s.az,s.sg=z,az,sg; return C
def hsv(c):
    r,g,b=c.T/255.; mx=c.max(1)/255.; mn=c.min(1)/255.; d=np.maximum(mx-mn,1e-4); h=np.where(mx==r,(g-b)/d,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))*60; return h,(mx-mn)/np.maximum(mx,1e-3),mx
if __name__=='__main__':
    import tuy; s=Bas(2); yab=s.sinir(); C=tuy.tuy(s,boya(s)); h,sa,v=hsv(s.eski); d=s.sn.query(s.p)[0]
    H,W=s.o.shape; O=np.zeros((H,W,3),'f4'); O[s.o]=C; O=np.clip(O,0,255).astype('u1')
    np.savez('yuz.npz',O=O,o=s.o,kutu=s.kutu); Image.fromarray(O).resize((W//2,H//2),Image.LANCZOS).save('C:/oyun/kare/gece28/FATIH/z_yuz_doku.jpg',quality=92)
