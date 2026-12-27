# esya_ordu.py: 1815 topcu mevzisinin ufak esyasi: fr_gulle (12 librelik demir gulle, koken ortada), fr_yigin (gulle yigini, ahsap cerceve ustunde), fr_kartus (bez barut kesesi, eksen Z, agzi +Z),
#   fr_masa (sefer masasi, ustunde harita; tabla ustu y .757), fr_bayrak (uc renkli bayrak, 2,7 m sirik, koken dipte, kumas +X'e).
#   blender -b -P esya_ordu.py -- <gulle.npz> <yigin.npz> <kartus.npz> <masa.npz> <bayrak.npz>
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
cik={os.path.basename(p)[:-4]:p for p in sys.argv[sys.argv.index('--')+1:]}; R=.0588
def kure(m,c,r,n=14,k=7,mal='demir_gulle',eksen=(0,1,0),**q):
    a=np.linspace(0,np.pi,k+1); m.torna([(-r*math.cos(t),r*math.sin(t) if 0<i<k else 0) for i,t in enumerate(a)],mal,merkez=c,eksen=eksen,n=n,aci=180,**q)
def yan(L,z,kal,ex,ey,ez,o):      # yatik duzlemde ince cizgiler: (x0,y0,x1,y1,en)
    V=[];F=[]; ex,ey,ez,o=map(A_,(ex,ey,ez,o))
    for x0,y0,x1,y1,en in L:
        a=A_([x0,y0],float); b=A_([x1,y1],float); d=bir(b-a); n=A_([-d[1],d[0]])*en/2; a=a-d*en*.4; b=b+d*en*.4; k=len(V)
        for h in (z,z+kal): V+=[o+ex*p[0]+ey*p[1]+ez*h for p in (a-n,b-n,b+n,a+n)]
        F+=[tuple(k+i for i in f) for f in ((3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7))]
    return V,F
if 'fr_gulle' in cik:
    m=Model('fr_gulle'); kure(m,(0,0,0),R,24,12); m.bitir(cik['fr_gulle'],(512,512),kenar=.002,yakin=.02,uzak=.1)
if 'fr_yigin' in cik:
    m=Model('fr_yigin'); d=2*R*1.004; h=d/math.sqrt(2); rg=np.random.default_rng(4)
    for s in (1,-1): m.kutu((d*4+.10,.05,.05),'mese',(0,.025,s*(d*2+.022)),pah=.005); m.kutu((.05,.048,d*4-.006),'mese',(s*(d*2+.022),.024,0),pah=.005)
    for k in range(4):
        n=4-k
        for i in range(n):
            for j in range(n): e=rg.normal(size=3); kure(m,((i-(n-1)/2)*d,R+.004+k*h,(j-(n-1)/2)*d),R,12,6,eksen=bir(e),yog=.7)
    m.bitir(cik['fr_yigin'],(1024,1024),kenar=.003,yakin=.04,uzak=.2)
if 'fr_kartus' in cik:
    m=Model('fr_kartus'); n=18; a=np.linspace(0,2*np.pi,n,endpoint=False); K=[]
    for z,r,b in ((-.150,.030,0),(-.148,.046,.03),(-.135,.0545,.04),(-.06,.0565,.03),(.02,.0560,.03),(.085,.0545,.05),(.112,.040,.10),(.124,.019,.16),(.134,.017,.16),(.150,.030,.22),(.166,.036,.26),(.164,.028,.24),(.150,.012,.1)):
        q=r*(1+b*np.cos(6*a+z*40)*.6+b*.4*np.cos(9*a)); K.append(np.stack([np.cos(a)*q,np.sin(a)*q,np.full(n,z)],1))
    m.loft(K,'torba_bezi',aci=180); m.halka((0,0,.128),(0,0,1),.0195,.0032,'ip',n=16,m=6); m.halka((0,0,.133),(0,0,1),.0190,.0030,'ip',n=16,m=6)
    m.boru(egri([(.019,.004,.130),(.032,-.004,.122),(.040,-.012,.100),(.043,-.012,.075)],10),.0028,'ip',n=6)
    m.bitir(cik['fr_kartus'],(512,512),kenar=.003,yakin=.02,uzak=.12)
if 'fr_masa' in cik:
    m=Model('fr_masa'); W,D,Y,t=1.18,.76,.757,.024; g=D/5
    for i in range(5): m.kutu((W,t,g-.0025),'ceviz',(0,Y-t/2,-D/2+g*(i+.5)),pah=.0025)
    for s in (1,-1):
        m.kutu((.060,.030,D-.06),'ceviz',(s*.44,Y-t-.015,0),pah=.004)
        for q in (1,-1): m.boru([(s*.44+q*.016,.0,q*.31),(s*.44+q*.016,Y-t-.03,-q*.27)],(.017,.024),'ceviz',n=12,us=5,ust=(1,0,0),aci=40)
        m.torna([(-.045,0),(-.045,.012),(-.036,.012),(-.034,.007),(.034,.007),(.036,.012),(.045,.012),(.045,0)],'pirinc',merkez=(s*.44,.36,.018),eksen=(1,0,0),n=12,aci=35)
    m.boru([(-.44,.36,.018),(.44,.36,.018)],.012,'ceviz',n=10)
    # harita: kivrik kenarli kagit, yollar, dere, kivrimlar, birlik taslari
    o=(-.10,Y+.0012,.0); ex,ey,ez=(math.cos(.07),0,-math.sin(.07)),(-math.sin(.07),0,-math.cos(.07)),(0,1,0); nx,ny=22,14; V=[];F=[]; HW,HH=.36,.25
    for kat in (0,1):
        for j in range(ny+1):
            for i in range(nx+1):
                x,y=(i/nx*2-1)*HW,(j/ny*2-1)*HH; kv=.022*max(0,(x/HW-.86)/.14)**2*(1 if y>0 else .4)+.012*max(0,(-x/HW-.90)/.10)**2+.0006*math.sin(x*31)*math.sin(y*27); V.append(A_(o)+A_(ex)*x+A_(ey)*y+A_(ez)*(kv+.0009*kat+.0003))
    q=(nx+1)*(ny+1)
    for j in range(ny):
        for i in range(nx): a=j*(nx+1)+i; F+=[(q+a,q+a+1,q+a+nx+2,q+a+nx+1),(a+nx+1,a+nx+2,a+1,a)]
    for i in range(nx): F+=[(i,i+1,q+i+1,q+i)]; a=ny*(nx+1)+i; F+=[(a+1,a,q+a,q+a+1)]
    for j in range(ny): a=j*(nx+1); F+=[(a+nx+1,a,q+a,q+a+nx+1)]; a+=nx; F+=[(a,a+nx+1,q+a+nx+1,q+a)]
    m.ekle(V,F,'kagit',aci=60,yog=1.6)
    def yol(N,en): P=egri([(*p,0) for p in N],26)[:,:2]; return [(*P[i],*P[i+1],en) for i in range(len(P)-1)]
    L=yol([(.02,-.23),(.0,-.10),(.03,.02),(.01,.12),(.05,.23)],.0042)+yol([(-.30,-.06),(-.16,-.02),(.0,.03),(.14,.0),(.29,.05)],.0030)+yol([(.05,.10),(.16,.13),(.28,.20)],.0026)+[(-.33,-.225,.29,-.225,.0014),(-.33,.225,.29,.225,.0014),(-.33,-.225,-.33,.225,.0014),(.29,-.225,.29,.225,.0014)]
    for c,b in (((-.16,.12),.0),((.17,-.10),.5),((-.20,-.14),1.1),((.12,.17),.3)):
        for r in (.050,.036,.022): L+=[(*(A_(c)+r*A_([math.cos(u+b)*1.5,math.sin(u+b)])),*(A_(c)+r*A_([math.cos(u+b+.42)*1.5,math.sin(u+b+.42)])),.0009) for u in np.arange(0,6.28,.42)]
    V,F=yan(L,.0011,.0007,ex,ey,ez,o); m.ekle(V,F,'murekkep',yog=.6)
    V,F=yan(yol([(-.32,.03),(-.22,.07),(-.10,.05),(.02,.08),(.12,.06),(.28,.12)],.0065),.0011,.0008,ex,ey,ez,o); m.ekle(V,F,'dere',yog=.6)
    ax,az=A_(ex),A_(ey); RR=np.stack([ax,A_(ez),-az],1)
    for i,(x,y) in enumerate(((-.17,-.07),(-.09,-.075),(-.01,-.08),(.09,-.075),(.17,-.065),(-.05,-.15),(.05,-.155))): m.kutu((.042,.012,.015),'boya_mavi',tuple(A_(o)+ax*x+az*y+A_((0,.0085,0))),R=RR,pah=.002)
    for x,y in ((-.17,.125),(-.08,.115),(.03,.125),(.12,.12),(.20,.13)): m.kutu((.042,.012,.015),'boya_kirmizi',tuple(A_(o)+ax*x+az*y+A_((0,.0085,0))),R=RR,pah=.002)
    m.bitir(cik['fr_masa'],(2048,1024),kenar=.003,yakin=.03,uzak=.3,ara=4)
if 'fr_bayrak' in cik:
    m=Model('fr_bayrak'); m.bol=.9; m.boru([(0,z,0) for z in np.linspace(0,2.62,5)],.0165,'sap',n=10,ust=(0,0,1),aci=60)
    m.torna([(2.60,.0175),(2.605,.024),(2.63,.024),(2.64,.014),(2.66,.012),(2.675,.026),(2.70,.022),(2.76,.010),(2.80,0)],'pirinc',eksen=(0,1,0),ust=(0,0,1),n=12,aci=35)
    B,H,NX,NY=.99,.80,30,12
    def P(u,v):      # u 0..1 siriktan uca, v 0..1 alttan uste; uca dogru sarkar, dalgalanir
        x=.016+u*B*(.90-.03*math.sin(v*3)); y=1.77+v*H-.16*u**1.6-.03*u*math.sin(v*4+1); z=(.075*math.sin(u*7.5+v*1.4)+.030*math.sin(u*15-v*3))*min(1,u*3); return A_([x,y,z])
    def Nr(u,v): e=.01; return bir(np.cross(P(min(1,u+e),v)-P(max(0,u-e),v),P(u,min(1,v+e))-P(u,max(0,v-e))))
    for s,mal in enumerate(('kumas_mavi','kumas_beyaz','kumas_kirmizi')):
        V=[];F=[]; n=NX//3
        for kat in (-1,1):
            for j in range(NY+1):
                for i in range(n+1): u,v=(s+i/n)/3,j/NY; V.append(P(u,v)+Nr(u,v)*.0011*kat)
        q=(n+1)*(NY+1); w=n+1
        for j in range(NY):
            for i in range(n): a=j*w+i; F+=[(q+a,q+a+1,q+a+w+1,q+a+w),(a+w,a+w+1,a+1,a)]
        for i in range(n): F+=[(i,i+1,q+i+1,q+i)]; a=NY*w+i; F+=[(a+1,a,q+a,q+a+1)]
        for j in range(NY): a=j*w; F+=[(a+w,a,q+a,q+a+w)]; a+=n; F+=[(a,a+w,q+a+w,q+a)]
        m.ekle(V,F,mal,aci=80)
    m.bitir(cik['fr_bayrak'],(1024,1024),kenar=.003,yakin=.04,uzak=.25)
