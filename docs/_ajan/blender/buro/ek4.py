# ek4.py — büronun üçüncü turu: batı duvarının önü (arşiv rafı, döküm kalorifer, çöp sepeti), tablo lambaları, kapsül makinesinin arkası
# Mobilya duvardan en çok 24 cm çıkar: oyuncunun gövdesi (30 cm) zaten oraya giremez, yürüme alanı ve çarpışma değişmez.
from ek3 import *
from mathutils import noise
def bolge2(i,n=16): return (i/n+0.0015,0.0,(i+1)/n-0.0015,1.0)
def kum_saati(p, ry=0, k=1.0):
    CM = q2._bir("saatcam",lambda m: m.son(m.kar(m.ara(m.ayir(m.attr("resuv").outputs["Vector"])[0],0.18,0.30),q2.hx("9fb8ac"),m.kar(m.ara(m.ayir(m.attr("resuv").outputs["Vector"])[0],0.44,0.60),q2.hx("e6eee2"),q2.hx("8aa79b"))),0.10,0.)); KU = q2.dz("c79a4e",0.9,0.06)
    with ic(p,(0,ry,0)):
        for y in (0.0,0.236*k): torna([(0,y),(0.066*k,y),(0.070*k,y+0.004),(0.070*k,y+0.012),(0.062*k,y+0.018),(0.050*k,y+0.020),(0,y+0.020)],(0,0,0),CEV,n=44)
        for i in range(3): a = TAU*i/3+0.5; torna([(0.0,0.018),(0.0075,0.018),(0.0085,0.040),(0.0050,0.060),(0.0046,0.115),(0.0082,0.128),(0.0046,0.141),(0.0050,0.196),(0.0085,0.216),(0.0075,0.238),(0,0.238)],(math.cos(a)*0.055*k,0,math.sin(a)*0.055*k),CEV,n=16)
        pr = [(0.012,0.020),(0.034,0.026),(0.043,0.048),(0.042,0.074),(0.030,0.100),(0.011,0.120),(0.0052,0.128),(0.011,0.136),(0.030,0.156),(0.042,0.182),(0.043,0.208),(0.034,0.230),(0.012,0.236)]; n = 32
        izgara([[(math.cos(-TAU*i/n)*r*k,y,math.sin(-TAU*i/n)*r*k) for i in range(n+1)] for r,y in pr if y <= 0.128],CM,"cam",uv=True,ters=False,eksen=1); izgara([[(math.cos(-TAU*i/n)*r*k,y,math.sin(-TAU*i/n)*r*k) for i in range(n+1)] for r,y in pr if y >= 0.128],CM,"cam",uv=True,ters=False,eksen=1)
        torna([(0,0.060),(0.018,0.052),(0.0437,0.046),(0.0436,0.030),(0.034,0.0245)],(0,0,0),KU,n=32); simit(0.0070*k,0.0026,(0,0.128,0),PIR,n=20,m=6)
def kitaplik(p, ry):
    """alçak arşiv rafı: 1,30 x 0,93 x 0,24; defterler, kutular, kartoteks, rulo planlar; üstünde kum saati ve dosyalar"""
    rn = random.Random(23); ACV = q2.ahs("6e4326",0.42)
    with ic(p,(0,ry,0)):
        w,h,d = 1.30,0.90,0.222; [kutu((0.026,h-0.03,d),(s*(w/2-0.013),(h-0.03)/2,d/2),ACV,pah=0.004) for s in (-1,1)]; kutu((w-0.03,h-0.04,0.008),(0,h/2,0.008),CEVK,pah=0); kutu((w+0.034,0.026,d+0.018),(0,h-0.013,d/2+0.006),ACV,pah=0.009,seg=4); kutu((w+0.012,0.020,d+0.006),(0,h-0.036,d/2+0.002),ACV,pah=0.006,seg=3)
        kutu((w,0.075,0.022),(0,0.0375,d-0.012),ACV,pah=0.005,seg=3); kutu((0.024,h-0.11,d-0.012),(0.0,h/2+0.02,d/2-0.002),ACV,pah=0.003); Y0 = (0.086,0.352,0.618)
        for y in Y0: kutu((w-0.05,0.020,d-0.010),(0,y-0.010,d/2-0.002),ACV,pah=0.003)
        [torna([(0,0),(0.016,0),(0.018,0.004),(0.010,0.008),(0,0.009)],(s*(w/2-0.013),h-0.075,d),PIR,(90,0,0),n=18) for s in (-1,1)]
        def defterler(x0,x1,y,hm,yat=None):
            x = x0
            while x < x1-0.022:
                t = rn.choice((0.026,0.031,0.036,0.042,0.050)); hh = hm*rn.uniform(0.80,0.985); i = rn.randrange(16); c = ("5a2220","26443a","6b4a24","2a3a56","7a3024","3a2a22","8a6a3a","20363a","6a2a30","4a5236","2c2a3c","7a5528","5c1c1e","30503f","403022","8a7446")[i]
                if x+t > x1: break
                eg = 0.0
                dd = rn.uniform(0.140,0.168); zz = d-0.020-rn.uniform(0,0.014)
                with ic((x+t/2,y,zz),(0,0,eg)):
                    kutu((t,hh,0.010),(0,hh/2,-0.005),q2.dz(c,0.66,0.08),pah=0.0038,seg=3); [kutu((0.0030,hh,dd),(s*(t/2-0.0015),hh/2,-dd/2-0.004),q2.dz(c,0.66,0.08),pah=0.0008,seg=1) for s in (-1,1)]; kutu((t-0.006,hh-0.010,dd-0.006),(0,hh/2-0.001,-dd/2-0.004),q2.dz("ddd0ae",0.9,0.06),pah=0.0006,seg=1); duz_gor(t-0.0052,hh-0.004,(0,hh/2,0.0003),gor("sirt","sirt",0.55),kutu_=bolge2(i))
                x += t+rn.choice((0.0008,0.0012,0.0020))
            return x
        def arsiv_kutu(x,y,ww,hh,et,h_="9a7a4a"):
            KR = q2.dz(h_,0.86,0.10)
            with ic((x,y,d-0.112),(0,rn.uniform(-1.5,1.5),0)): kutu((ww,hh,0.180),(0,hh/2,0),KR,pah=0.004); kutu((ww+0.006,0.042,0.186),(0,hh-0.019,0),q2.dz("7a5e36",0.86,0.10),pah=0.004); kutu((ww*0.66,hh*0.40,0.0016),(0,hh*0.42,0.0906),q2.dz("ece2c8",0.88),pah=0.0004); duz_gor(ww*0.62,ww*0.62*0.39,(0,hh*0.42,0.0920),gor(et,et,0.86)); torna([(0.0105,0),(0.0135,0.0008),(0.0135,0.0022),(0.0105,0.0026)],(0,hh*0.16,0.0900),PIR,(90,0,0),n=20,kapali=True); torna([(0,0.0004),(0.0108,0.0004)],(0,hh*0.16,0.0902),q2.dz("120d0a",0.9),(90,0,0),n=20)
        xl,xr = -w/2+0.030, w/2-0.030; defterler(xl,-0.016,Y0[2],0.216); arsiv_kutu(0.150,Y0[2],0.250,0.200,"p_kutu1"); arsiv_kutu(0.440,Y0[2],0.250,0.180,"p_kutu2","86704e")
        # orta sağ: kartoteks (2 x 3 göz)
        for i in range(3):
            for j in range(2):
                with ic((0.118+i*0.196,Y0[1]+0.058+j*0.116,d-0.018)): kutu((0.186,0.108,0.014),(0,0,0),MESE,pah=0.004,seg=3); kutu((0.076,0.036,0.003),(0,0.020,0.0080),PIR,pah=0.001); duz_gor(0.066,0.0265,(0,0.020,0.0098),gor("kunye","kunye",0.85),kutu_=bolge(((i+j*3)%3)*341,340+((i+j*3)//3)*170,341,170)); torna([(0,0),(0.0050,0),(0.0050,0.008),(0.0100,0.013),(0.0100,0.018),(0,0.020)],(0,-0.024,0.006),PIR,(90,0,0),n=18)
        kutu((0.590,0.232,0.150),(0.314,Y0[1]+0.116,d/2-0.020),CEVK,pah=0.002)
        defterler(xl,-0.150,Y0[1],0.222)
        # orta solun sonunda yatık üç cilt
        for i,(h_,t) in enumerate((("5a2220",0.038),("2a3a56",0.030),("6b4a24",0.034))): kutu((0.112,t-0.002,0.150),(-0.082,Y0[1]+sum((0.038,0.030,0.034)[:i])+t/2,d/2+0.006-i*0.004),q2.dz(h_,0.66,0.08),(0,rn.uniform(-5,5),0),pah=0.005,seg=3)
        # alt sol: iri kütük defterleri; alt sağ: rulo planlar
        x = xl
        for i,t in enumerate((0.062,0.058,0.064,0.060,0.062,0.058,0.060,0.062)):
            j = (0,8,12,4,0,8,12,4)[i]; c = ("5a2220","6a2a30","5c1c1e","7a3024")[i%4]
            with ic((x+t/2,Y0[0],d-0.018)): kutu((t-0.002,0.226,0.170),(0,0.113,-0.085),q2.dz(c,0.60,0.08),pah=0.006,seg=3); duz_gor(t-0.012,0.212,(0,0.113,0.0004),gor("sirt","sirt",0.55),kutu_=bolge2(j)); [kutu((t+0.0008,0.008,0.012),(0,q,-0.003),AL,pah=0.002) for q in (0.040,0.186)]
            x += t+0.001
        PL = q2.dz("cfc09a",0.90,0.08); RU = [(0.070,0.034),(0.142,0.036),(0.214,0.033),(0.288,0.037),(0.362,0.034),(0.434,0.035),(0.506,0.034),(0.576,0.032),(0.106,0.032),(0.178,0.034),(0.252,0.033),(0.326,0.034),(0.400,0.033),(0.470,0.032)]
        for i,(xx,r_) in enumerate(RU):
            yy = Y0[0]+(r_ if i < 8 else 0.034+0.058); zf = d-0.012-rn.uniform(0,0.020); r_ = min(r_,0.0345); q = PL if i%3 else q2.dz("b7c3c0",0.90,0.08); torna([(r_,-0.170),(r_,0.0),(r_-0.003,0.0006),(r_-0.004,-0.020),(0.010,-0.028)],(xx,yy,zf),q,(90,0,0),n=28); torna([(0.016,-0.010),(0.018,0.0008),(0.0145,0.0008),(0.0135,-0.010)],(xx+0.004,yy-0.004,zf),q,(90,0,0),n=20,kapali=True)
            if i%2: torna([(r_+0.0002,-0.050),(r_+0.0016,-0.049),(r_+0.0016,-0.036),(r_+0.0002,-0.035)],(xx,yy,zf),q2.dz("8c1c20",0.7),(90,0,0),n=28)
        # üstü
        kum_saati((-0.430,h,0.108),20,1.05); [klasor((0.205+0.006*(-1)**i,h+i*0.0305,0.110),r_,h_,bolge(0,680+((i+2)%4)*86,1024,85),0.250,0.170) for i,(h_,r_) in enumerate((("2f4560",-3),("8a6a34",4),("6f2a2a",-2)))]
        with ic((0.200,h+0.0915,0.112),(0,-24,0)): torna([(0,0),(0.036,0),(0.039,0.005),(0.039,0.050),(0.036,0.056),(0.033,0.052),(0.033,0.012),(0,0.012)],(0,0,0),q2.emaye("7a2a26",0.30,0.5),n=34); [boru([(0.012*math.cos(a),0.014,0.012*math.sin(a)),(0.026*math.cos(a),0.120+0.012*(i%3),0.026*math.sin(a))],0.0036,(q2.dz("c79a2e",0.45),q2.dz("8c1c20",0.4),q2.dz("2a3a56",0.4))[i%3],8,False) for i,a in enumerate((0.4,1.6,2.9,4.1,5.3))]
def radyator(p, ry, n=13):
    """döküm kalorifer: n dilim, iki sütunlu; vana ve borular döşemeye iner"""
    DK = q2.emaye("8f8a72",0.46,0.35)
    with ic(p,(0,ry,0)):
        g = 0.056; x0 = -(n-1)*g/2
        for i in range(n):
            x = x0+i*g; boru([(x,0.150,0.030),(x,0.640,0.030),(x,0.688,0.046),(x,0.700,0.080),(x,0.688,0.114),(x,0.640,0.130),(x,0.150,0.130),(x,0.108,0.114),(x,0.096,0.080),(x,0.108,0.046)],0.0205,DK,12,True,3,True); kutu((0.014,0.500,0.080),(x,0.395,0.080),DK,pah=0.003); kutu((0.030,0.026,0.070),(x,0.395,0.080),DK,pah=0.008)
            if i in (0,n-1): [torna([(0,0),(0.020,0),(0.022,0.006),(0.014,0.030),(0.015,0.100),(0,0.100)],(x,0,zz),DK,n=18) for zz in (0.036,0.124)]
        for y in (0.150,0.640): silindir(0.0245,(n-1)*g+0.030,(0,y,0.080),DK,(0,0,90),22)
        xs = -x0+0.060; silindir(0.019,0.040,(xs-0.022,0.150,0.080),PIRE,(0,0,90),6,pah=0.003); boru([(xs-0.010,0.150,0.080),(xs+0.030,0.150,0.080),(xs+0.036,0.140,0.080),(xs+0.036,0.0,0.080)],0.0120,PIRE,14); torna([(0,0),(0.030,0),(0.031,0.004),(0.020,0.009),(0.0125,0.012)],(xs+0.036,0,0.080),PIR,n=26); torna([(0.013,0.150),(0.019,0.154),(0.019,0.184),(0.011,0.190),(0.008,0.204),(0.024,0.208),(0.027,0.216),(0.024,0.226),(0,0.228)],(xs+0.036,0,0.080),q2.dz("8c1c20",0.40),n=26)
        xs = x0-0.060; silindir(0.019,0.040,(xs+0.022,0.150,0.080),PIRE,(0,0,90),6,pah=0.003); boru([(xs+0.010,0.150,0.080),(xs-0.010,0.150,0.080),(xs-0.016,0.140,0.080),(xs-0.016,0.0,0.080)],0.0120,PIRE,14); torna([(0,0),(0.030,0),(0.031,0.004),(0.020,0.009),(0.0125,0.012)],(xs-0.016,0,0.080),PIR,n=26)
def burusuk(p, r_, tohum):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=3,radius=r_)
    for v in bm.verts: q = v.co.normalized(); a = noise.noise(q*2.3+Vector((tohum*3.1,1.,2.))); b = noise.voronoi(q*2.2+Vector((tohum,0.,5.)))[0][0]; v.co = q*r_*(0.80+0.42*b+0.20*a)
    ekle(bm,q2.dz("e2d7b8",0.92,0.05,0.75),p,(tohum*47.,tohum*91.,0),duz=True,eksen=0,ad="burusuk")
def cop_sepeti(p):
    HS = q2._bir("hasir",lambda m: (lambda uv: (lambda k: m.son(m.kar(k,q2.hx("6e4c28"),q2.hx("b98a50")),0.82,0.,k,0.0022,bevel=0.))(m.ara(m.mat('MULTIPLY',m.mat('SINE',m.mat('MULTIPLY',uv[0],TAU*22.)),m.mat('SINE',m.mat('MULTIPLY',uv[1],TAU*7.))),-0.5,0.5)))(m.ayir(m.attr("resuv").outputs["Vector"])))
    with ic(p):
        n = 44; pr = [(0.098,0.006),(0.102,0.050),(0.110,0.130),(0.118,0.210),(0.128,0.290)]; izgara([[(math.cos(-TAU*i/n)*r,y,math.sin(-TAU*i/n)*r) for i in range(n+1)] for r,y in pr],HS,"sepet",uv=True,eksen=1); izgara([[(math.cos(-TAU*i/n)*(r-0.006),y,math.sin(-TAU*i/n)*(r-0.006)) for i in range(n+1)] for r,y in pr],HS,"sepet",uv=True,ters=True,eksen=1)
        halat([(math.cos(TAU*i/12)*0.127,0.294,math.sin(TAU*i/12)*0.127) for i in range(12)],0.0100,q2.dz("9a7040",0.8),2,26.,6,4,True); simit(0.100,0.0085,(0,0.0085,0),q2.dz("7a5630",0.8),n=40,m=8); torna([(0,0.200),(0.112,0.200)],(0,0,0),q2.dz("2a1c10",0.9),n=30)
        [burusuk((a,b,c),r_,i+1) for i,(a,b,c,r_) in enumerate(((-0.040,0.232,0.030,0.050),(0.050,0.236,-0.020,0.046),(0.004,0.262,-0.052,0.042),(0.010,0.276,0.040,0.044)))]
def tablo_lambasi(p, ry, w=0.36, g=0.26):
    """çerçevenin üstünden sarkan pirinç müze lambası; ışığı isik.py'de"""
    with ic(p,(0,ry,0)):
        torna([(0,0),(0.034,0),(0.036,0.005),(0.026,0.010),(0.014,0.016),(0,0.016)],(0,0,0),PIR,(90,0,0),n=30); [boru([(s*0.004,0,0.010),(s*0.030,0.040,0.050),(s*0.075,0.058,0.110),(s*0.090,0.040,0.158)],0.0052,PIR,10) for s in (-1,1)]
        n = 12; ri = 0.031; f = lambda r,x: [(x,0.020+math.sin(q)*r,0.165+math.cos(q)*r) for q in [math.radians(-8+216*i/n) for i in range(n+1)]]; izgara([f(ri,-w/2),f(ri,w/2)],PIR,"tl",ters=True,eksen=0); izgara([f(ri-0.003,-w/2),f(ri-0.003,w/2)],q2._bir(f"tlic{g}",lambda m: m.son((0.02,0.015,0.008),0.8,0.,isik=(0.200*g/0.42,0.125*g/0.42,0.050*g/0.42))),"tlic",ters=False,eksen=0); izgara([[(-w/2,b,c) for _,b,c in f(ri,0)],[(-w/2,b,c) for _,b,c in f(ri-0.003,0)]],PIR,"tlk",eksen=0)
        for s in (-1,1): levha([(-math.cos(q)*ri,math.sin(q)*ri) for q in [math.radians(-8+216*i/n) for i in range(n+1)]],0.004,(s*w/2,0.020,0.165),PIR,(0,90,0),pah=0.001,eksen=1); kure(0.006,(s*(w/2+0.004),0.020,0.165),PIR,n=12)
        silindir(0.0095,w-0.050,(0,0.018,0.163),isil("ffb868",g,"ffdca0"),(0,0,90),14)
def istasyon_arka():
    """kapsül makinesinin arkası: perçinli bakım kapağı, levhalar, bakır hava borusu; göstergenin arka kapağı"""
    grup("esya"); BK_ = q2.met("a8623a",0.34); EM2 = emaye("356a55",0.36,0.8); y0 = 0.034
    with ic((CX,0.820,CZ),(0,180,0)):
        with ic((-0.012,y0+0.112,-0.0862),(0,180,0)):
            kutu((0.160,0.172,0.006),(0,0,0.001),EM2,pah=0.0028,seg=3); kutu((0.126,0.136,0.006),(0,-0.002,0.004),EM2,pah=0.0035,seg=3); [vida((a,b,0.0042),PIR,0.0052,(90,0,0)) for a,b in ((-0.071,-0.077),(0,-0.077),(0.071,-0.077),(-0.071,0),(0.071,0),(-0.071,0.077),(0,0.077),(0.071,0.077))]
            kutu((0.134,0.0415,0.003),(0,0.042,0.0082),PIR,pah=0.001); duz_gor(0.128,0.0352,(0,0.042,0.0102),gor("p_bakim","p_bakim",0.55)); boru([(-0.081,-0.087,0.0035),(0.081,-0.087,0.0035),(0.081,0.087,0.0035),(-0.081,0.087,0.0035)],0.0026,PIR,8,False,1,True); boru([(-0.034,-0.006,0.006),(-0.034,-0.006,0.024),(0.034,-0.006,0.024),(0.034,-0.006,0.006)],0.0044,PIR,10); [torna([(0,0),(0.0095,0),(0.0095,0.003),(0,0.004)],(s*0.034,-0.006,0.006),PIR,(90,0,0),n=16) for s in (-1,1)]
            for i in range(4): kutu((0.084,0.0052,0.003),(0,-0.030-i*0.0105,0.0066),q2.dz("0d1512",0.8),pah=0.0008); kutu((0.088,0.0040,0.008),(0,-0.0262-i*0.0105,0.0085),EM2,(24,0,0),pah=0.0014)
        with ic((-0.006,y0+0.236,-0.0862),(0,180,0)): kutu((0.150,0.0385,0.003),(0,0,0.001),PIR,pah=0.001); duz_gor(0.140,0.0328,(0,0,0.0028),gor("p_basinc","p_basinc",0.5)); [vida((s*0.0715,0,0.0026),PIRE,0.0026,(90,0,0)) for s in (-1,1)]
        # sırt sacının kenar perçinleri (kemer boyunca)
        ke_ = kemer(0.236*0.955-0.020,0.340*0.982-0.012,0.100); uz = [0.]; [uz.append(uz[-1]+math.hypot(b[0]-a[0],b[1]-a[1])) for a,b in zip(ke_,ke_[1:])]
        for i in range(19):
            t_ = uz[-1]*(i+0.5)/19; j = max(k for k in range(len(uz)-1) if uz[k] <= t_); o_ = (t_-uz[j])/max(1e-6,uz[j+1]-uz[j]); a_,b_ = [ke_[j][q]+(ke_[j+1][q]-ke_[j][q])*o_ for q in (0,1)]
            if b_ > 0.012: torna([(0,0),(0.0042,0),(0.0040,0.0016),(0.0024,0.0028),(0,0.0032)],(a_,y0+0.004+b_,-0.0860),PIR,(-90,0,0),n=12)
        # bakır hava borusu: tabandan boyna
        boru([(0.092,y0-0.004,-0.092),(0.092,y0+0.120,-0.096),(0.092,y0+0.240,-0.096),(0.084,y0+0.300,-0.090),(0.066,y0+0.340,-0.066),(0.050,y0+0.356,-0.046)],0.0066,BK_,12); [(kutu((0.030,0.009,0.004),(0.092,y0+q,-0.0885),PIRE,pah=0.001), simit(0.0072,0.0024,(0.092,y0+q,-0.0958),PIRE,n=18,m=6)) for q in (0.060,0.190)]; silindir(0.0115,0.016,(0.092,y0+0.004,-0.092),PIR,(0,0,0),6,pah=0.002)
def bati_onu():
    grup("duvar"); xb = -W/2+0.030
    kitaplik((xb,0,1.080),90); radyator((xb,0,2.520),90); cop_sepeti((-2.832,0,3.560)); [burusuk((a,0.034,b),0.038,t) for a,b,t in ((-2.745,3.330,7),)]
    grup("esya"); tablo_lambasi((-W/2+0.004,2.215,1.0),90,0.42,0.46); tablo_lambasi((-1.87,2.330,0.004),0,0.46); tablo_lambasi((0,2.515,D-0.004),180,0.44); tablo_lambasi((-1.50,2.515,D-0.004),180,0.40); tablo_lambasi((-W/2+0.004,2.115,3.815),90,0.42)

def ayakkabi(p, ry, mat, boy=0.285, s=1, taban="1c1512", cizme=0.0):
    """gerçek kalıp: topuk, bel, tarak, burun; saya ağzı koyu, köseleli taban, topuk bloğu, bağcık"""
    TB = q2.dz(taban,0.6,0.06); IC = q2.dz("120d0a",0.9,0.03); n = 16
    hw = lambda t: (0.030+0.006*math.sin(min(1,t*4)*1.57))*(1-0.10*math.exp(-((t-0.42)/0.12)**2))+0.013*math.exp(-((t-0.72)/0.17)**2) if t < 0.80 else (0.030+0.006+0.013*math.exp(-((t-0.72)/0.17)**2))*math.sqrt(max(0.0,1-((t-0.80)/0.203)**2))
    ox = lambda t: s*(0.010*math.sin(t*2.6)-0.004)
    ust = lambda t: (0.066+0.020*math.exp(-((t-0.36)/0.13)**2)+cizme*(t < 0.44)) if t < 0.38 else 0.034+(0.052)*math.exp(-((t-0.36)/0.20)**2)+0.004*math.exp(-((t-0.86)/0.08)**2)
    with ic(p,(0,ry,0)):
        vs = []
        for j in range(18):
            t = 0.004+0.992*(j/17); w_ = max(0.004,hw(t)); u = ust(t)*(1 if t < 0.88 else math.sqrt(max(0.02,1-((t-0.88)/0.125)**2))); sr = []
            for i in range(n+1):
                a = math.pi*(i/n); c,q = math.cos(a),math.sin(a); sr.append((ox(t)+w_*math.copysign(abs(c)**0.72,c)*(1-0.22*q*(t < 0.45)),0.016+u*q**0.80,(t-0.5)*boy))
            vs.append(sr)
        izgara(vs,mat,"saya",ters=False)
        dis = [(ox(t)+hw(t)+0.004,(t-0.5)*boy) for t in [0.0+k/12 for k in range(13)]]+[(ox(t)-hw(t)-0.004,(t-0.5)*boy) for t in [1-k/12 for k in range(13)]]
        with ic((0,0.010,0),(90,0,0)): levha([(x,z_) for x,z_ in dis],0.011,(0,0,0),TB,pah=0.003)
        kutu((0.062,0.012,0.066),(ox(0.1),0.006,-0.385*boy),TB,pah=0.004,seg=3)
        ag = [(ox(0.24)+0.0215*math.cos(TAU*i/20),ust(0.22)+0.0145+0.010*math.sin(TAU*i/20)*1.0,-0.245*boy+0.058*math.sin(TAU*i/20)) for i in range(21)]; boru(ag,0.0036,mat,6,adim=1); bm = bmesh.new(); V = [bm.verts.new((x*0.98,y-0.0012,z_)) for x,y,z_ in ag[:-1]]; bm.faces.new(V[::-1]); ekle(bm,IC,eksen=0,ad="ic")
        for k in range(4): t = 0.47+k*0.045; y = 0.016+ust(t); boru([(ox(t)-0.013,y-0.0035,(t-0.5)*boy),(ox(t),y+0.0018,(t-0.5)*boy+0.002),(ox(t)+0.013,y-0.0035,(t-0.5)*boy)],0.0016,IC,5,adim=3)
def terlik(p, ry, s=1):
    KE = q2.kum("7a2a2c",per=0.03); TB = q2.dz("2a1d14",0.7); KY = q2.kum("c9b48a")
    with ic(p,(0,ry,0)):
        dis = lambda k: [(s*(0.006*math.sin(TAU*i/36*1.0))+math.cos(TAU*i/36)*(0.044+0.006*math.sin(TAU*i/36))*k,math.sin(TAU*i/36)*0.136*k) for i in range(36)]
        with ic((0,0.007,0),(90,0,0)): levha(dis(1.0),0.013,(0,0,0),TB,pah=0.004)
        with ic((0,0.0155,0),(90,0,0)): levha(dis(0.955),0.007,(0,0,0),KY,pah=0.003)
        vs = []
        for j in range(17):
            t = j/16; z_ = 0.004+t*0.128; w_ = 0.049*math.sqrt(max(0.012,1-((z_)/0.1375)**2))+0.001; h_ = (0.050-0.016*t)*math.sqrt(max(0.03,1-(max(0,t-0.55)/0.46)**2)); vs.append([(s*0.004+math.cos(math.pi*i/18)*w_,0.014+h_*math.sin(math.pi*i/18)**0.8+0.0016*math.sin(z_*170)*math.sin(math.pi*i/18),z_) for i in range(19)])
        izgara(vs,KE,"terlik",ters=False); boru([(a,b+0.0006,c) for a,b,c in vs[0]],0.0040,q2.kum("b48a3a"),8)
        ic_ = [(a*0.93,0.014+(b-0.014)*0.86,c+0.0035) for a,b,c in vs[0]]; bm = bmesh.new(); V = [bm.verts.new(x) for x in ic_]; bm.faces.new(V); ekle(bm,q2.dz("1a0e0c",0.9),eksen=0,ad="ic")
def ip(noks, r_=0.0022): boru(noks,r_,q2.kum("b99a62"),7)
def balya(p, ry, n=15, w=0.300, d=0.205, tohum=5, renk=("d9cfae","cfc29c","e2d9bd","c9b98f"), gazete=True):
    """sicimle çapraz bağlanmış gazete / dosya yığını; yapraklar kaçık, kenarları kıvrık"""
    rn = random.Random(tohum); y = 0.0
    with ic(p,(0,ry,0)):
        for i in range(n):
            h_ = rn.uniform(0.0085,0.0125) if gazete else rn.uniform(0.016,0.030); c = q2.dz(rn.choice(renk),0.92,0.06,0.6); a,b,q = rn.uniform(-0.004,0.004),rn.uniform(-0.004,0.004),rn.uniform(-1.6,1.6)
            if gazete: kutu((w,h_,d),(a,y+h_/2,b),c,(0,q,0),pah=0.0036,seg=3); kutu((w-0.006,0.0009,d-0.004),(a+0.002,y+h_*0.5,b+0.0030),q2.dz("8f8466",0.95),(0,q,0),pah=0,seg=1)
            else: kutu((w,0.0030,d),(a,y+0.0015,b),z.karton(rn.choice(("c9a45a","b98f48","d0ae68","a8895a","9fae8a","b8785a"))),(0,q,0),pah=0.001,seg=1); kutu((w-0.014,h_-0.006,d-0.012),(a,y+h_/2,b-0.002),c,(0,q,0),pah=0.0014,seg=1); kutu((w,0.0030,d),(a,y+h_-0.0015,b),z.karton(rn.choice(("c9a45a","b98f48","d0ae68","a8895a","9fae8a","b8785a"))),(0,q,0),pah=0.001,seg=1)
            y += h_
        if gazete:
            YZ = q2.dz("3a352c",0.95,0.05); BA = q2.dz("26221c",0.95,0.05); kutu((0.226,0.0006,0.026),(0,y+0.0002,-0.066),BA,pah=0,seg=1); [kutu((0.060,0.0005,0.0030),(-0.083+k*0.083,y+0.0002,-0.036+0.0085*m),YZ,pah=0,seg=1) for k in range(3) for m in range(14) if not (k == 1 and m < 7)]; kutu((0.064,0.0006,0.054),(0,y+0.0002,-0.013),q2.dz("6f6654",0.95,0.25),pah=0,seg=1)
        e = 0.0026
        ip([(-0.035,0.002,d/2+e),(-0.035,y+e,d/2+e),(-0.035,y+e,0),(-0.035,y+e,-d/2-e),(-0.035,0.002,-d/2-e)]); ip([(-w/2-e,0.002,0.010),(-w/2-e,y+e,0.010),(0,y+e,0.010),(w/2+e,y+e,0.010),(w/2+e,0.002,0.010)]); kure(0.0062,(-0.035,y+e+0.002,0.010),q2.kum("b99a62"),n=12)
        for sg in (-1,1): ip([(-0.035,y+e+0.003,0.010),(-0.035+sg*0.022,y+0.013,0.010+0.014),(-0.035+sg*0.040,y+0.006,0.010+0.006),(-0.035+sg*0.026,y+0.004,0.010-0.010),(-0.035,y+e+0.003,0.010)],0.0019)
    return y
def ayakkabilik(p, ry):
    AC = q2.ahs("6e4326",0.42); w,h,d = 0.66,0.37,0.215
    with ic(p,(0,ry,0)):
        for s in (-1,1):
            [kutu((0.030,h-0.020,0.030),(s*(w/2-0.015),(h-0.020)/2,zz),AC,pah=0.004) for zz in (0.022,d-0.015)]; [kutu((0.018,0.026,d-0.05),(s*(w/2-0.015),yy,d/2+0.004),AC,pah=0.003) for yy in (0.075,0.215,h-0.040)]
        kutu((w+0.020,0.024,d+0.012),(0,h-0.012,d/2+0.003),AC,pah=0.008,seg=4)
        for yy in (0.092,0.232): [kutu((w-0.03,0.010,0.026),(0,yy,0.030+k*0.039),AC,(0,0,0),pah=0.003) for k in range(5)]
        KD = q2.dri("7a4020",0.30); KS = q2.dri("2a211c",0.26); LA = q2.dri("5a2620",0.34)
        for x,m,yy,tb in ((-0.170,KD,0.097,"2a1a10"),(0.130,KS,0.097,"120e0c"),(-0.02,LA,0.237,"14181a")): [ayakkabi((x+q*0.046,yy,0.112),0+q*2.0,m,0.235,s=q,taban=tb) for q in (-1,1)]
        # üst: cila kutusu, fırça, katlı bez
        torna([(0,0),(0.036,0),(0.038,0.003),(0.038,0.018),(0.036,0.021),(0,0.022)],(-0.235,h,0.105),q2.emaye("7a2420",0.35,0.1),n=36); torna([(0,0),(0.030,0),(0.030,0.0006),(0,0.0008)],(-0.235,h+0.0221,0.105),LEV if "LEV" in globals() else PIR,n=30)
        with ic((-0.125,h,0.115),(0,24,0)): kutu((0.125,0.022,0.044),(0,0.031,0),AC,pah=0.009,seg=4); [torna([(0.0052,0),(0.0062,0.020)],(-0.052+k*0.013,0.001,-0.013+m*0.013),q2.dz("2a2018",0.95),n=7) for k in range(9) for m in range(3)]
    return h
def vantilator(p, ry, H_=0.80):
    """ayaklı vantilatör (1950'ler): döküm taban, krom kol, koyu yeşil gövde, dört kanat, tel kafes"""
    EM = q2.emaye("cdbf98",0.34,0.30); KO = q2.dz("171614",0.5)
    with ic(p,(0,ry,0)):
        torna([(0,0),(0.118,0),(0.124,0.004),(0.124,0.012),(0.112,0.020),(0.070,0.030),(0.034,0.046),(0.022,0.066),(0.018,0.070),(0,0.070)],(0,0,0),EM,n=60); torna([(0,0.066),(0.0115,0.066),(0.0115,H_-0.34),(0.017,H_-0.335),(0.017,H_-0.300),(0.0092,H_-0.294),(0.0092,H_-0.05),(0,H_-0.05)],(0,0,0),CELK,n=24); torna([(0,0),(0.010,0.001),(0.014,0.008),(0.014,0.014),(0.004,0.018),(0.004,0.030)],(0.017,H_-0.318,0),KO,(0,0,-90),n=18)
        with ic((0,H_,0),(-12,0,0)):
            kutu((0.030,0.060,0.034),(0,-0.040,-0.004),EM,pah=0.008,seg=3)
            torna([(0,-0.078),(0.030,-0.076),(0.044,-0.062),(0.049,-0.036),(0.049,0.010),(0.044,0.022),(0.020,0.027),(0.0075,0.029),(0.0075,0.060),(0,0.060)],(0,0,0),EM,(90,0,0),n=44); [torna([(0.0495,-0.046+k*0.012),(0.0510,-0.043+k*0.012),(0.0495,-0.040+k*0.012)],(0,0,0),PIR if k == 1 else EM,(90,0,0),n=44) for k in range(3)]
            BL = q2.met("b48a3c",0.36)
            for b in range(4):
                a0 = TAU*b/4+0.3; vs = []
                for j in range(9):
                    t = j/8; r = 0.020+0.128*t; gen = 0.30+0.62*math.sin(min(1,t*1.25)*math.pi*0.62)*(1 if t < 0.85 else math.sqrt(max(0.05,1-((t-0.85)/0.16)**2))); vs.append([(math.cos(a0+gen*(i/8-0.5)-0.18*t)*r,math.sin(a0+gen*(i/8-0.5)-0.18*t)*r,0.052+(i/8-0.5)*0.034*(0.4+0.6*t)+0.004*math.sin(i/8*math.pi)) for i in range(9)])
                izgara(vs,BL,"kanat",ters=False); izgara([[(x,y,z_-0.0016) for x,y,z_ in sr] for sr in vs],BL,"kanat",ters=True)
            torna([(0,0.040),(0.024,0.040),(0.026,0.046),(0.024,0.060),(0.012,0.070),(0,0.071)],(0,0,0),PIR,(90,0,0),n=32)
            R_ = 0.166; [simit(R_ if k == 0 else rr_,0.0040 if k == 0 else 0.0021,(0,0,zz),CELK,(90,0,0),n=56,m=7) for k,rr_,zz in ((0,0,0.050),(1,0.118,0.092),(2,0.118,0.014))]
            for i in range(24):
                a = TAU*i/24; c,q = math.cos(a),math.sin(a); boru([(c*0.030,q*0.030,0.101),(c*0.075,q*0.075,0.100),(c*0.118,q*0.118,0.092),(c*0.152,q*0.152,0.074),(c*R_,q*R_,0.050),(c*0.152,q*0.152,0.030),(c*0.118,q*0.118,0.014),(c*0.052,q*0.052,0.000)],0.0014,CELK,5,adim=3)
            torna([(0,0.100),(0.031,0.100),(0.033,0.103),(0.030,0.107),(0,0.109)],(0,0,0),PIRE,(90,0,0),n=36)
def rulo_sandigi(p, ry):
    """çıtalı sandıkta rulo haritalar ve bir T cetveli: takvimin altı"""
    AC = q2.ahs("8a5c36",0.52); AK = q2.ahs("6e4326",0.50); w,h,d = 0.44,0.335,0.225; rn = random.Random(31)
    with ic(p,(0,ry,0)):
        kutu((w-0.02,0.016,d-0.02),(0,0.022,d/2),AC,pah=0.003); [kutu((0.030,h,0.024),(s*(w/2-0.018),h/2,zz),AK,pah=0.004) for s in (-1,1) for zz in (0.022,d-0.022)]
        for k in range(3): y = 0.066+k*0.104; [kutu((w,0.082,0.012),(0,y,zz),AC,(0,0,rn.uniform(-0.5,0.5)),pah=0.004) for zz in (0.006,d-0.006)]; [kutu((0.012,0.082,d-0.02),(s*(w/2-0.006),y,d/2),AC,pah=0.004) for s in (-1,1)]
        [vida((s*(w/2-0.018),0.066+k*0.104,d),PIRE,0.0045,(90,0,0)) for s in (-1,1) for k in range(3)]; kutu((0.150,0.050,0.003),(0,0.170,d+0.0015),q2.dz("ece2c8",0.88),pah=0.0008); [kutu((0.110-0.03*i,0.0045,0.0006),(0,0.180-i*0.013,d+0.0033),q2.dz("4a3f34",0.9),pah=0,seg=1) for i in range(3)]
        for i,(x,zz,r_,L,c) in enumerate(((-0.150,0.070,0.030,0.62,"d8c9a2"),(-0.078,0.120,0.034,0.74,"cbbb92"),(-0.012,0.066,0.028,0.56,"b7c3c0"),(0.055,0.128,0.031,0.68,"e0d3b0"),(0.128,0.080,0.034,0.60,"cfc09a"),(-0.150,0.150,0.024,0.52,"c9b48a"),(0.150,0.152,0.022,0.50,"d8c9a2"))):
            q = q2.dz(c,0.90,0.08); eg = (rn.uniform(-6,3),0,rn.uniform(-7,7))
            with ic((x,0.034,zz),eg): torna([(r_,0),(r_,L),(r_-0.003,L+0.0006),(r_-0.004,L-0.030),(0.009,L-0.040)],(0,0,0),q,n=26); torna([(0.013,L-0.018),(0.016,L-0.002),(0.0125,L-0.002),(0.0110,L-0.018)],(0.003,0,0.002),q,n=16,kapali=True); torna([(r_+0.0002,L*0.70),(r_+0.0018,L*0.70+0.001),(r_+0.0018,L*0.70+0.013),(r_+0.0002,L*0.70+0.014)],(0,0,0),q2.dz(("8c1c20","2a3a56","3a5a44")[i%3],0.7),n=26)
        with ic((0.095,0.034,0.150),(-5,20,-9)): kutu((0.032,0.78,0.005),(0,0.39,0),MESE,pah=0.0012); kutu((0.210,0.036,0.011),(0,0.785,0),CEVK,pah=0.003)
def yerde():
    """ek 4 madde 7: kapının solu (ayakkabılık, dosya yığını, vantilatör) ve sedirin önü (terlik, gazete balyası). Hepsi duvara ya da sedire bitişik"""
    grup("yer"); D = 0.030      # ayakkabılar ve sicim az üçgenli: oyuncu yanlarına ancak 1,2 m yukarıdan bakar
    rulo_sandigi((-W/2+0.030,0,4.560),90); vantilator((-2.565,0,0.200),34); h = ayakkabilik((-1.390,0,D),0); balya((-1.205,h,0.130),-4,4,0.250,0.175,9,gazete=False)
    balya((-1.960,0,0.150),3,16,0.310,0.215,11,gazete=False); balya((-1.950,0.0,0.150),-7,0,0.1,0.1) if False else None
    terlik((2.335,0,2.560),-84,1); terlik((2.345,0,2.665),-97,-1); balya((2.325,0,3.555),86,13,0.300,0.200,5)
