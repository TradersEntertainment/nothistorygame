# esya_saat.py: fr_saat = 1815 cep saati (altin kasa, beyaz mine kadran, Romen rakamlari, mavilenmis ibreler, ortadaki kareye takilan ayar anahtari).
#   blender -b -P esya_saat.py -- <fr_saat.npz>     Kadran +Z'ye bakar, 12 rakami +Y'de, koken kadran ortasi. Dugumler: Govde, Akrep, Yelkovan, Anahtar (hepsi kendi Z'sinde doner)
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
cik=sys.argv[sys.argv.index('--')+1:]
m=Model('fr_saat'); mm=.001
m.torna([(-9.0*mm,0),(-9.0*mm,14*mm),(-7.6*mm,20.5*mm),(-4.5*mm,25.0*mm),(-1.5*mm,26.4*mm),(1.0*mm,26.4*mm),(2.4*mm,25.6*mm),(3.0*mm,24.4*mm),(2.2*mm,23.6*mm),(.35*mm,23.5*mm)],'altin',n=48,uc=(False,False),aci=32)
m.torna([(.30*mm,23.7*mm),(.45*mm,14*mm),(.60*mm,0)],'mine',n=48,uc=(False,False),aci=70,yog=1.6)
def yan(L,z0,z1):      # ince kabartma cizgiler tek agda: (x0,y0,x1,y1,en)
    V=[];F=[]
    for x0,y0,x1,y1,en in L:
        a=A_([x0,y0],float); b=A_([x1,y1],float); d=bir(b-a); n=A_([-d[1],d[0]])*en/2; k=len(V)
        for z in (z0,z1): V+= [(*(a-n),z),(*(b-n),z),(*(b+n),z),(*(a+n),z)]
        F+=[tuple(k+i for i in f) for f in ((3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7))]
    return V,F
HARF={'I':([(0,-1,0,1,.9)],1.85),'V':([(-1.05,1,0,-1,.9),(1.05,1,0,-1,.38)],3.0),'X':([(-1.05,1,1.05,-1,.9),(1.05,1,-1.05,-1,.38)],3.0)}
L=[]
for i,r in enumerate(('XII','I','II','III','IIII','V','VI','VII','VIII','IX','X','XI')):
    t=math.radians(90-30*i); u=np.array([math.cos(t),math.sin(t)]); s=np.array([u[1],-u[0]]); en=sum(HARF[c][1] for c in r); x=-en/2
    for c in r:
        w=HARF[c][1]
        for x0,y0,x1,y1,k in HARF[c][0]:
            p=lambda X,Y: (s*(x+w/2+X)*.86+u*(17.6+Y*2.35))*mm
            L.append((*p(x0,y0),*p(x1,y1),k*.85*mm))
        x+=w
for i in range(60):
    t=math.radians(6*i); u=np.array([math.cos(t),math.sin(t)]); L.append((*(u*21.0*mm),*(u*(22.3 if i%5 else 22.6)*mm),(.28 if i%5 else .75)*mm))
V,F=yan(L,.38*mm,.72*mm); m.ekle(V,F,'delik',yog=.8)
# sap, kurma basi ve askı halkasi
m.torna([(25.6*mm,3.0*mm),(27.5*mm,2.4*mm),(29.5*mm,2.5*mm),(30.2*mm,3.6*mm),(32.6*mm,3.8*mm),(33.6*mm,2.8*mm),(34.0*mm,0)],'altin',merkez=(0,0,-1.5*mm),eksen=(0,1,0),ust=(0,0,1),n=16,aci=35)
m.halka((0,36.2*mm,-1.5*mm),(0,0,1),6.6*mm,1.05*mm,'altin',n=28,m=8)
# ibreler: "Breguet" bicimi, ucundan once delikli ay
def ibre(ad,uz,ay,z,kal):
    m.dugum(ad,(0,0,z)); m.torna([(z-.12*mm,1.7*mm),(z+.18*mm,1.7*mm),(z+.18*mm,0)],'mavi_celik',n=16,uc=(True,False))
    m.levha([(-kal/2,-3.6*mm),(kal/2,-3.6*mm),(kal*.32,uz*ay-1.2*mm),(-kal*.32,uz*ay-1.2*mm)],.22*mm,'mavi_celik',merkez=(0,0,z),e1=(1,0,0),e2=(0,1,0))
    m.halka((0,uz*ay,z),(0,0,1),1.35*mm,.33*mm,'mavi_celik',n=18,m=6)
    m.levha([(-.42*mm,uz*ay+1.2*mm),(.42*mm,uz*ay+1.2*mm),(0,uz)],.22*mm,'mavi_celik',merkez=(0,0,z),e1=(1,0,0),e2=(0,1,0))
ibre('Akrep',13.4*mm,.70,1.05*mm,1.15*mm); ibre('Yelkovan',20.6*mm,.80,1.65*mm,.95*mm)
# anahtar: kovani ortadaki kareye gecer, ucunda parmakla cevrilen yassi kulp
m.dugum('Anahtar',(0,0,2.0*mm)); m.torna([(1.9*mm,1.25*mm),(2.2*mm,1.9*mm),(9.0*mm,1.7*mm),(10.0*mm,2.5*mm),(11.2*mm,2.5*mm),(12.2*mm,1.5*mm),(17.0*mm,1.35*mm)],'pirinc',n=14,aci=35)
m.loft([np.c_[c[:,0]*a,c[:,1]*b,np.full(16,z)] for z,a,b,c in ((16.2*mm,1.6*mm,1.2*mm,superkesit(16,2.6)),(18.5*mm,5.4*mm,1.25*mm,superkesit(16,3)),(22.0*mm,7.6*mm,1.2*mm,superkesit(16,3)),(26.5*mm,7.2*mm,1.15*mm,superkesit(16,3)),(29.4*mm,4.4*mm,1.0*mm,superkesit(16,3)),(30.2*mm,1.6*mm,.6*mm,superkesit(16,2.4)))],'pirinc',aci=40)
m.bitir(cik[0],(1024,1024),kenar=.0004,yakin=.003,uzak=.012)
