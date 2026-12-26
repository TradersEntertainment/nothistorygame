# esya_takim.py: 1815 topcu takimi: fr_tokmak (bir ucu koyun postu sunger, obur ucu tokmak), fr_levye (nisan levyesi), fr_kova (deri su kovasi), fr_sandik (muhimmat sandigi, kapagi ayri dugum).
#   blender -b -P esya_takim.py -- <tokmak.npz> <levye.npz> <kova.npz> <sandik.npz>     Eksen: uzun esya +Z (sunger/uc onde), ust +Y; koken: tokmak ve levyede sap ortasi, kova ve sandikta taban ortasi
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
cik=sys.argv[sys.argv.index('--')+1:]
# --- tokmak + sunger, 2,55 m
m=Model('fr_tokmak'); m.bol=.75; z=np.linspace(-1.12,1.05,12); m.boru(np.stack([.004*np.sin(z*3),.003*np.sin(z*2+1),z],1),.0185,'sap',n=10,aci=60)
m.torna([(-1.275,0),(-1.275,.050),(-1.268,.0545),(-1.17,.0555),(-1.155,.050),(-1.135,.030),(-1.10,.0225),(-1.095,.0185)],'mese',n=18,aci=35)
m.torna([(-1.262,.0552),(-1.262,.0572),(-1.247,.0572),(-1.247,.0552)],'demir',n=18,aci=30,uc=(False,False))
K=[]; n=20; a=np.linspace(0,2*np.pi,n,endpoint=False); rg=np.random.default_rng(3); fz=rg.random(8)*6.28
for i,(zz,r) in enumerate(((1.000,.022),(1.010,.040),(1.030,.052),(1.07,.0565),(1.12,.0575),(1.17,.0580),(1.22,.0575),(1.25,.054),(1.268,.042),(1.275,.020))): K.append(np.stack([np.cos(a)*r*(1+.05*np.sin(5*a+fz[0]+i)+.045*np.sin(8*a+fz[1]-i*1.7)),np.sin(a)*r*(1+.05*np.sin(4*a+fz[2]+i*1.3)+.045*np.sin(9*a+fz[3]+i)),np.full(n,zz)+.004*np.sin(6*a+i)],1))
m.loft(K,'koyun_postu',aci=180); m.torna([(1.004,.030),(1.004,.0345),(1.016,.0345),(1.016,.030)],'ip',n=12,uc=(False,False),aci=60)
m.bitir(cik[0],(1024,512),kenar=.003,yakin=.02,uzak=.15)
# --- levye, 1,75 m: dort kose uctan yuvarlak sapa
m=Model('fr_levye'); m.bol=.6; K=[]
for zz,r,us,dy in ((.875,.018,7,.010),(.868,.024,7,.009),(.80,.0285,7,.004),(.55,.0310,6,.0),(.35,.0300,3.4,0),(.15,.0275,2.2,0),(-.30,.0250,2,0),(-.70,.0225,2,0),(-.84,.0225,2,0),(-.862,.0255,2,0),(-.875,.0200,2,0)): c=superkesit(12,us,math.pi/12); K.append(np.c_[c[:,0]*r,c[:,1]*r*(1 if zz<.8 else .62)+dy,np.full(12,zz)])
m.loft(K,'sap',aci=45); m.loft([np.c_[c_[:,0]*(.0295+e),c_[:,1]*(.0295+e),np.full(12,q)] for q,e,c_ in ((.60,.0,superkesit(12,6.5,math.pi/12)),(.60,.0035,superkesit(12,6.5,math.pi/12)),(.635,.0035,superkesit(12,6.5,math.pi/12)),(.635,0,superkesit(12,6.5,math.pi/12)))],'demir',uc=(False,False),aci=30); m.halka((0,.047,.617),(0,0,1),.019,.0045,'demir',n=14,m=6)
m.bitir(cik[1],(1024,512),kenar=.003,yakin=.02,uzak=.15)
# --- deri kova: dikisli, agzi halka, ip kulp; icinde su
m=Model('fr_kova'); n=24; a=np.linspace(0,2*np.pi,n,endpoint=False)
def h(y,r,e=0.): return np.stack([np.cos(a)*(r+e*np.sin(3*a+.6)),np.full(n,y)+e*.4*np.cos(2*a),np.sin(a)*(r*1.0+e*np.cos(2*a))],1)
m.loft([h(.006,.090),h(.0,.098),h(.006,.104,.001),h(.05,.109,.002),h(.13,.1155,.0035),h(.21,.122,.004),h(.262,.127,.004),h(.274,.1305,.004),h(.284,.129,.004),h(.282,.1215,.004),h(.262,.118,.004),h(.20,.1135,.0035)],'deri_kahve',uc=(True,False),aci=50); m.loft([h(.201,.114,.0035),h(.2015,.05,.001),h(.2015,.002)],'su',uc=(False,True),aci=80)
m.boru([(0,.012,-.1075),(0,.09,-.1155),(0,.18,-.123),(0,.262,-.1310)],(.0085,.0028),'deri_siyah',n=8,us=4,ust=(0,0,-1))
for s in (1,-1): m.halka((s*.134,.262,0),(0,0,1),.013,.0032,'demir',n=14,m=6); m.kutu((.006,.040,.034),'deri_siyah',(s*.1300,.240,0),pah=.002,seg=1); m.percin((s*.1335,.231,0),(s,0,0),.0045,'pirinc')
m.boru(egri([(.137,.250,0),(.139,.275,0),(.128,.350,.004),(.080,.425,.010),(0,.452,.012),(-.080,.425,.010),(-.128,.350,.004),(-.139,.275,0),(-.137,.250,0)],24),.0068,'ip',n=7,aci=70)
m.bitir(cik[2],(1024,512),kenar=.004,yakin=.03,uzak=.18)
# --- muhimmat sandigi: govde (ici bolmeli, sabotlu gulleler), kapak ayri dugum (pivot arka mentese)
m=Model('fr_sandik'); m.bol=1.2; W,H,D,t=.92,.40,.46,.024; mal='boyali_yesil'
m.kutu((W,H-.004,t),mal,(0,.032+H/2,D/2-t/2),pah=.004); m.kutu((W,H-.004,t),mal,(0,.032+H/2,-D/2+t/2),pah=.004)
for s in (1,-1): m.kutu((t,H-.006,D-2*t+.004),mal,(s*(W/2-t/2),.032+H/2,0),pah=.003); m.kutu((.060,.040,D+.02),'mese',(s*.30,.020,0),pah=.005)
m.kutu((W-.02,.02,D-.02),'mese',(0,.045,0),pah=.002)
for x in (-.145,.145): m.kutu((.014,H-.07,D-2*t),'mese',(x,.03+H/2-.02,0),pah=.002,seg=1)
for x in (-.36,-.225,-.07,.07,.225,.36):
    for z in (-.115,.0,.115): m.torna([(0,.052),(.16,.0535),(.175,.050)],'torba_bezi',merkez=(x,.056,z),eksen=(0,1,0),n=12,aci=50); m.torna([(.170,.052),(.196,.052),(.196,.046)],'mese',merkez=(x,.056,z),eksen=(0,1,0),n=12,aci=30); m.torna([(.190,.050),(.215,.0575),(.245,.0535),(.268,.034),(.276,0)],'demir_gulle',merkez=(x,.056,z),eksen=(0,1,0),n=12,aci=180)
for s in (1,-1):
    for zz in (1,-1): m.boru([(s*(W/2+.001),.40,zz*(D/2-.045)),(s*(W/2+.002),.40,zz*(D/2+.0015)),(s*(W/2-.05),.40,zz*(D/2+.002))],(.002,.022),'demir',n=6,us=5,ust=(0,1,0),aci=25); m.boru([(s*(W/2+.001),.075,zz*(D/2-.045)),(s*(W/2+.002),.075,zz*(D/2+.0015)),(s*(W/2-.05),.075,zz*(D/2+.002))],(.002,.022),'demir',n=6,us=5,ust=(0,1,0),aci=25)
    m.boru(egri([(s*(W/2+.004),.300,-.10),(s*(W/2+.030),.282,-.088),(s*(W/2+.040),.250,-.03),(s*(W/2+.040),.250,.03),(s*(W/2+.030),.282,.088),(s*(W/2+.004),.300,.10)],16),.010,'ip',n=8); m.kutu((.022,.040,.260),mal,(s*(W/2+.010),.325,0),pah=.005)
m.boru([(0,.30,D/2+.004),(0,.355,D/2+.006),(0,.372,D/2+.020),(0,.382,D/2+.006)],(.006,.006),'demir',n=8)
m.dugum('Kapak',(0,.43,-D/2)); m.kutu((W+.050,.030,D+.050),mal,(0,.447,.0),pah=.006); m.loft([np.array([[x,y,z] for z,y in ((-.255,.460),(-.250,.468),(-.13,.492),(0,.500),(.13,.492),(.250,.468),(.255,.460))]) for x in (-W/2-.028,W/2+.028)],mal,pah=.003,seg=1,uv=False)
for x in (-.28,.28): m.boru([(x,.30,-D/2-.004),(x,.430,-D/2-.006),(x,.446,-D/2-.029),(x,.4640,-D/2-.030),(x,.4715,-D/2-.018),(x,.4965,-.13),(x,.5045,0),(x,.4965,.13),(x,.4715,D/2+.018),(x,.4640,D/2+.030),(x,.4320,D/2+.029)],(.0225,.0025),'demir',n=6,us=5,ust=(1,0,0) if False else (0,.3,-1),aci=30)
m.boru([(0,.470,D/2+.026),(0,.440,D/2+.029),(0,.40,D/2+.028),(0,.345,D/2+.024)],(.020,.003),'demir',n=6,us=5,ust=(0,0,1),aci=30)
m.bitir(cik[3],(1024,1024),kenar=.005,yakin=.05,uzak=.35,ara=4)
