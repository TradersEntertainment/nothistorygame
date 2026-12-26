# esya_top.py: Fransiz 12 librelik sahra topu (Gribeauval, 1815). Namlu +Z, ust +Y; koken: dingil altinda yer; metre.
#   blender -b -P esya_top.py -- <top.npz>
# Dugumler: Govde (kundak), TekerSol (+X) / TekerSag (-X) (pivot dingil, X ekseninde doner), Namlu (pivot muylu, X ekseninde kalkar; vida altinda kalir)
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
cik=sys.argv[sys.argv.index('--')+1:]
R_T=.765; DY=R_T; IZ=.765           # teker yaricapi, dingil yuksekligi, tekerin orta duzleminin x'i (iz 1,53 m)
MU=(0,1.055,.055)                   # muylu
m=Model('fr_top_12lik'); m.bol=1.6; m.camur=['Govde|yer|.0|.58|.78','TekerSol|teker|.34|.86|.80','TekerSag|teker|.34|.86|.80']
sx=lambda P,s:[(s*x,y,z) for x,y,z in P]
# --- kundak yanaklari: onde yuksek, arkaya inen, geriye dogru acilan iki kalin kalas
ust=[(.46,.985),(.44,1.03),(.14,1.055),(.125,1.050),(.10,1.012),(.055,.995),(.010,1.012),(-.015,1.050),(-.03,1.055),(-.20,1.035),(-.42,.975),(-.80,.800),(-1.30,.560),(-1.80,.345),(-2.12,.235),(-2.27,.190),(-2.345,.120)]
altc=[(-2.335,.045),(-2.27,.012),(-2.16,.006),(-2.02,.030),(-1.78,.110),(-1.30,.305),(-.85,.505),(-.52,.640),(-.30,.700),(-.12,.705),(.16,.705),(.40,.725),(.455,.775)]
ic=lambda z:np.interp(z,[-2.35,-.3,.46],[.205,.165,.150])         # yanagin ic yuzunun x'i
def yanak(s,P=ust+altc,k=.098):
    C=np.array(P,float); n=len(C); V=[]
    for q in (0,1): V+=[(s*(ic(z)+q*k),y,z) for z,y in C]
    F=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(a,(a+1)%n,n+(a+1)%n,n+a) for a in range(n)]; m.ekle(V,F,'boyali_yesil',pah=.009,seg=1,aci=35)
for s in (1,-1): yanak(s)
# --- ara kalaslar (entretoise)
def ara(z,y,bz,by,aci=0.):
    a=math.radians(aci); R=np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]); m.kutu((2*ic(z)+.012,by,bz),'boyali_yesil',(0,y,z),R=R,pah=.006)
ara(.34,.83,.13,.15); ara(-.40,.83,.12,.13,-20); ara(-1.05,.555,.10,.14,-25)
m.loft([np.array([[x,y,z] for x,y in ((-w,b),(w,b),(w,t),(-w,t))]) for z,w,b,t in ((-1.84,.198,.125,.250),(-2.05,.203,.040,.215),(-2.16,.205,.020,.200),(-2.29,.200,.022,.160))],'boyali_yesil',pah=.008,uv=False)       # kuyruk kalasi (lunet)
m.halka((0,.200,-2.13),(0,1,.12),.048,.011,'demir',n=12,m=4); m.torna([(0,.040),(.002,0)],'delik',merkez=(0,.196,-2.13),eksen=(0,1,.12),n=14)
# --- demirler: ust serit (muylu yatagi), kapak, civatalar, kancalar, halkalar
def seritci(P,s,en=.062,kal=.0045,dx=.049):       # yanak ustunde demir serit
    m.boru([(s*(ic(z)+dx),y+.0008,z) for z,y in P],(en/2,kal),'demir',n=4,us=8,ust=(0,1,.01),aci=40)
for s in (1,-1):
    seritci(egri([(.435,1.034),(.30,1.045),(.150,1.057),(.128,1.052),(.103,1.014),(.055,.996),(.007,1.014),(-.018,1.052),(-.04,1.057),(-.20,1.0365),(-.405,.9805)],15),s)
    seritci([(-2.02,.268),(-2.14,.231),(-2.27,.193),(-2.348,.120),(-2.343,.045),(-2.27,.008),(-2.15,.001)],s,en=.080)
    m.boru(egri([(s*(ic(0)+.049),1.062,.150),(s*(ic(0)+.049),1.070,.118),(s*(ic(0)+.049),1.112,.085),(s*(ic(0)+.049),1.116,.030),(s*(ic(0)+.049),1.072,-.008),(s*(ic(0)+.049),1.062,-.040)],10),(.030,.0045),'demir',n=4,us=8,ust=(0,1,.01),aci=40)   # muylu kapagi
    for z in (.142,-.034): m.torna([(-.02,.010),(.012,.010),(.013,.017),(.026,.017),(.030,.010),(.030,0)],'demir',merkez=(s*(ic(0)+.049),1.062,z),eksen=(0,1,0),n=6,aci=20)
    dis=lambda z:s*(ic(z)+.098)
    for z,y in ((.36,.92),(.30,.78),(-.40,.86),(-.42,.74),(-1.05,.60),(-1.07,.50),(-1.93,.225),(-2.10,.120),(-.12,.93),(.20,.93)): m.torna([(-.002,.022),(.004,.022),(.005,.013),(.016,.011),(.016,0)],'demir',merkez=(dis(z),y,z),eksen=(s,0,0),n=6,aci=25)
    for z0,y0,z1,y1 in ((-.62,.90,-.80,.52),(-1.52,.475,-1.60,.185)):        # yanagi saran dik demir baglar
        P=[(dis(z0)+s*.002,y0-.005,z0),(dis((z0+z1)/2)+s*.002,(y0+y1)/2,(z0+z1)/2),(dis(z1)+s*.002,y1+.02,z1)]; m.boru(P,(.022,.004),'demir',n=4,us=8,ust=(s,0,0),aci=40)
    # cekme halkasi ve kancasi
    m.torna([(0,.026),(.010,.024),(.012,.012),(.045,.011)],'demir',merkez=(dis(.40),.86,.40),eksen=(s,0,0),n=10,aci=30); m.boru(egri([(dis(.40)+s*.045,.86,.40),(dis(.40)+s*.062,.848,.412),(dis(.40)+s*.060,.815,.43),(dis(.40)+s*.050,.800,.462),(dis(.40)+s*.050,.822,.486)],7),np.linspace(.011,.006,7),'demir',n=5)
    m.torna([(-.004,.018),(.010,.014),(.020,.008)],'demir',merkez=(dis(-1.70),.300,-1.70),eksen=(s,0,0),n=8); m.halka((dis(-1.70)+s*.024,.250,-1.70),(1,0,.35*s),.044,.0075,'demir',n=12,m=4)
    # nisan levyesi halkalari (kuyrukta)
    m.halka((s*.105,.262,-1.98),(.2*s,.45,1),.042,.0085,'demir',n=12,m=4); m.torna([(-.02,.016),(.010,.013)],'demir',merkez=(s*.105,.222,-1.985),eksen=(0,1,.35),n=8)
# --- dingil: ahsap govde + demir uclar
m.kutu((1.02,.150,.170),'boyali_yesil',(0,DY-.012,0),pah=.012); m.kutu((.36,.10,.15),'boyali_yesil',(0,DY+.03,0),pah=.01)
for s in (1,-1):
    m.torna([(.50,.050),(.545,.052),(.560,.046),(.95,.034),(.985,.033),(.985,0)],'demir',merkez=(0,DY,0),eksen=(s,0,0),n=14,aci=40)
    for x in (.40,.485): m.boru([(s*x,DY+.0655,.080),(s*x,DY+.058,.0872),(s*x,DY-.082,.0872),(s*x,DY-.0895,.080),(s*x,DY-.0895,-.080),(s*x,DY-.082,-.0872),(s*x,DY+.058,-.0872),(s*x,DY+.0655,-.080)],(.018,.0035),'demir',n=4,us=8,ust=(1,0,0),kapali=True,aci=40)
# --- yukseklik vidasi: pirinc yuva, demir vida, dort kollu bas
m.kutu((2*ic(-.62)+.01,.075,.110),'boyali_yesil',(0,.775,-.60),R=np.array([[1,0,0],[0,.93,.36],[0,-.36,.93]]),pah=.006)
m.torna([(-.05,.026),(.045,.030),(.05,.024)],'pirinc',merkez=(0,.785,-.605),eksen=(0,1,.12),n=12); m.torna([(-.20,.0165),(.150,.0165),(.152,.024),(.166,.024),(.172,0)],'celik',merkez=(0,.785,-.605),eksen=(0,1,.12),n=10)
for a in range(4): t=math.radians(45+90*a); m.boru([(0,.655,-.622),(.085*math.cos(t),.652,-.622+.085*math.sin(t)),(.105*math.cos(t),.652,-.622+.105*math.sin(t))],[.0085,.0085,.0125],'demir',n=6)
# --- muhimmat sandigi (kuyrugun ustunde, iki yanagin arasinda)
c=(0,.735,-1.03); e=math.radians(-24.5); Rk=np.array([[1,0,0],[0,math.cos(e),-math.sin(e)],[0,math.sin(e),math.cos(e)]]); kv=lambda x,y,z:tuple(np.array(c)+Rk@np.array([x,y,z]))
m.kutu((.42,.20,.50),'boyali_yesil',kv(0,-.02,0),R=Rk,pah=.006); K=[]
for z in (-.275,.275): K.append(np.array([kv(x,y,z) for x,y in ((-.232,.080),(.232,.080),(.232,.100),(.12,.150),(0,.166),(-.12,.150),(-.232,.100))]))
m.loft(K,'boyali_yesil',pah=.004,seg=1,uv=False)
for x in (-.13,.13): m.boru([kv(x,-.105,.257),kv(x,.082,.257),kv(x,.082,.281),kv(x,.098,.283),kv(x,.150,.279),kv(x,.150,-.279),kv(x,.098,-.283),kv(x,.082,-.281),kv(x,.082,-.257),kv(x,-.105,-.257)],(.017,.003),'demir',n=4,us=8,ust=(1,0,0),aci=30)
for s in (1,-1): m.boru(egri([kv(s*.214,-.01,-.10),kv(s*.245,-.030,-.085),kv(s*.250,-.050,0),kv(s*.245,-.030,.085),kv(s*.214,-.01,.10)],8),.0075,'demir',n=5)
m.kutu((.03,.075,.012),'demir',kv(0,.055,.262),R=Rk,pah=.003); 
# --- tekerler: 14 parmak, 7 ispit, demir cember, egik parmak (ecuanteur)
def teker(s):
    x0=s*IZ; X=lambda dx:x0+s*dx
    m.torna([(-.205,.088),(-.200,.112),(-.165,.118),(-.110,.130),(-.055,.156),(.0,.160),(.052,.154),(.100,.126),(.150,.112),(.188,.100),(.192,.078),(.192,.040)],'boyali_yesil',merkez=(x0,DY,0),eksen=(s,0,0),n=16,aci=35)
    gob=lambda q:float(np.interp(q,[-.205,-.200,-.165,-.110,-.055,0,.052,.100,.150,.188,.192],[.088,.112,.118,.130,.156,.160,.154,.126,.112,.100,.078]))      # gobegin o yerdeki yaricapi: cember tam oturur
    for a,b in ((-.198,-.168),(-.112,-.082),(.068,.098),(.153,.184)): m.loft([np.array([[X(q),DY+rr*math.cos(t),rr*math.sin(t)] for t in np.linspace(0,2*np.pi,16,endpoint=False)]) for q,rr in ((a,gob(a)-.006),(a,gob(a)+.0045),(b,gob(b)+.0045),(b,gob(b)-.006))],'demir',uc=(False,False),aci=35)
    m.torna([(.188,.060),(.205,.058),(.215,.046),(.218,0)],'demir',merkez=(x0,DY,0),eksen=(s,0,0),n=10,aci=35); m.boru([(X(.212),DY+.075,.0),(X(.212),DY-.070,.0)],[.010,.007],'demir',n=4)      # dingil basi ve pimi
    for i in range(14):
        t=2*math.pi*(i+.5)/14; d=np.array([0,math.cos(t),math.sin(t)]); y=np.array([s,0,0]); q=np.cross(d,y); K=[]
        for r,dx,e,b in ((.130,-.018,.036,.026),(.33,-.004,.0300,.0195),(.52,.006,.0275,.0180),(.672,.014,.0310,.0215)):
            c=superkesit(6,2.4,math.pi/6); K.append(np.array([x0,DY,0])+d*r+y*dx+c[:,:1]*y*e+c[:,1:]*q*b)
        m.loft(K,'boyali_yesil',uc=(False,False),aci=50)
    def cember(prof,mal,n=48,ek=0.,pay=0.): m.loft([np.array([[X(dx+.014),DY+r*math.cos(t),r*math.sin(t)] for dx,r in prof]) for t in np.r_[np.linspace(0,2*np.pi,n,endpoint=False),2*np.pi]],mal,uc=(False,False),aci=35)
    cember([(-.036,.662),(-.040,.670),(-.040,.749),(.040,.749),(.040,.670),(.036,.662)],'boyali_yesil'); cember([(-.0385,.749),(-.0385,R_T-.003),(-.034,R_T),(.034,R_T),(.0385,R_T-.003),(.0385,.749)],'demir')
    for i in range(7):      # ispit ekleri: demir kenet ve sira civi
        t=2*math.pi*i/7; d=np.array([0,math.cos(t),math.sin(t)]); q=np.array([0,-math.sin(t),math.cos(t)])
        m.boru([np.array([X(.014+.041),DY,0])+d*.706-q*.05,np.array([X(.014+.043),DY,0])+d*.7085,np.array([X(.014+.041),DY,0])+d*.706+q*.05],(.014,.003),'demir',n=4,us=8,ust=(s,0,0))
        for w in (-.13,.13):
            u=t+w; m.torna([(-.003,.011),(.004,.008),(.006,0)],'demir',merkez=np.array([X(.014+w*.12),DY+(R_T-.001)*math.cos(u),(R_T-.001)*math.sin(u)]),eksen=(0,math.cos(u),math.sin(u)),n=5,aci=60)
m.dugum('TekerSol',(IZ,DY,0)); teker(1); m.dugum('TekerSag',(-IZ,DY,0)); teker(-1)
# --- namlu: tunc, bilezikli, yunus kulplu; z muylu merkezinden
m.dugum('Namlu',MU); o=np.array(MU)
pr=[(-1.060,0),(-1.058,.022),(-1.045,.040),(-1.020,.050),(-.995,.046),(-.975,.032),(-.958,.030),(-.945,.045),(-.935,.085),(-.925,.118),(-.910,.150),(-.905,.168),(-.880,.171),(-.875,.166),(-.862,.166),(-.850,.158),(-.835,.156),
    (-.50,.1475),(-.215,.142),(-.205,.148),(-.185,.148),(-.175,.140),(.02,.136),(.10,.133),(.110,.139),(.135,.139),(.145,.128),(.60,.115),(.96,.1045),(.97,.110),(.985,.110),(.995,.103),(1.06,.108),(1.115,.124),(1.150,.133),(1.172,.133),(1.180,.126),(1.180,.0665),(1.172,.0605),(.90,.0605)]
m.torna([(z,r) for z,r in pr],'tunc',merkez=o,n=28,aci=32,yog=1.05); m.torna([(.901,.0600),(.900,0)],'delik',merkez=o,n=14)
for s in (1,-1): m.torna([(.10,.078),(.150,.078),(.152,.0605),(.262,.0605),(.265,.057),(.265,0)],'tunc',merkez=o,eksen=(s,0,0),n=16,aci=35)
for s in (1,-1):       # yunus kulplari
    y=egri([(s*.052,.118,-.155),(s*.058,.160,-.135),(s*.060,.196,-.085),(s*.060,.200,-.020),(s*.058,.170,.035),(s*.052,.118,.055)],16)+o; m.boru(y,[(.016,.018),(.017,.019),(.018,.020),(.0175,.019),(.016,.018),(.0155,.017),(.015,.0165),(.015,.0165),(.015,.0165),(.0155,.017),(.016,.018),(.0175,.020),(.019,.022),(.020,.023),(.019,.021),(.016,.018)],'tunc',n=8,ust=(1,0,0),aci=60)
m.torna([(-.004,.017),(.003,.016),(.004,.0065),(-.010,.006),(-.010,0)],'tunc',merkez=o+[0,.158,-.845],eksen=(0,1,0),n=12,aci=30); m.torna([(0,.0055),(.0005,0)],'delik',merkez=o+[0,.1605,-.845],eksen=(0,1,0),n=8)
m.halka(o+[0,.1455,-.46],(0,1,.03),.052,.0045,'tunc',n=20,m=6,yog=1.2); m.kutu((.012,.010,.030),'tunc',o+[0,.1735,-.892],pah=.002); m.kutu((.012,.014,.026),'tunc',o+[0,.1375,1.160],pah=.002)
if '--say' in sys.argv:      # parca dokumu: hangi parca kac ucgen
    D={}
    for o in m.nes: d=m.dug[o.data.attributes['dug'].data[0].value][0]; k=(d,o.data.materials[0].name if o.data.materials else o.name.split('.')[0]); D[k]=D.get(k,0)+sum(len(p.vertices)-2 for p in o.data.polygons)
    print('NE',sorted(D.items(),key=lambda x:-x[1])[:14],'toplam',sum(D.values())); sys.exit()
m.bitir(cik[0],(2048,2048),kenar=.006,yakin=.06,uzak=.55,ara=4)
