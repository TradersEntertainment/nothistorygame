# atolye.py — Hikmet'in garajı, ikinci tur (GARAJ2). sahne.py'nin parçalarını kullanır; kabuk, kepenk, ayna, tezgâh, raflar, köşeler yeni.
#   Gruplar: zemin duvar duvar_sag duvar_on tavan | kepenk (7 dilim) altcita | esya_sol esya_sag makine panel | afis levha ic | halka0..2 kol
import sys; sys.path[0:0] = ['/root/is/blender/garaj']
from sahne import *
import malz2 as y2, json
from malz2 import kalas, bez, dok, cam2, sac, beton2, pegboard
MESE = kalas("9a6a3e",0.52,1.0,1.0,0.65,iz=True); CAMAG = kalas("b98a56",0.62,0.8,1.0,0.25); KOYUT = kalas("5e3d25",0.60,0.8,0.7,0.4); CEVIZ = z.ahsap("5a3520",0.42); KNP = z.kagit("e8dfc6")
ET = json.load(open("/root/is/blender/garaj/baski/etiket.json")) if __import__("os").path.exists("/root/is/blender/garaj/baski/etiket.json") else {}
RUV = (0.,0.,1.,1.)
def resuv(o, f):
    me = o.data; a = me.attributes.new("resuv",'FLOAT_VECTOR','POINT'); a.data.foreach_set("vector",[c for v in me.vertices for c in (*f(v.co),0.)]); return o
def yaprak(w, h, p, mat, r=(0,0,0), uv=RUV, kv=0., kose=0., n=1, sil=None, dalga=0., tohum=1, ad="yaprak"):
    """kâğıt: xy düzleminde, +z'ye bakar. kv: alt kenar öne kıvrım (m), kose: sağ alt köşe kalkması, sil: silindire sarma yarıçapı"""
    n = max(n, 10 if (kv or kose or sil or dalga) else 1); bm = bmesh.new(); V = []; q = random.Random(tohum); f1,f2 = q.uniform(0,9),q.uniform(0,9)
    for j in range(n+1):
        for i in range(n+1):
            u,v = i/n,j/n; x,y = w*(u-.5),h*(v-.5); zz = kv*(1-v)**2.5+kose*max(0,(u*0.6+(1-v)-1.05)/0.55)**2+dalga*(math.sin(u*5+f1)*math.cos(v*4+f2))
            if sil: a = x/sil; V.append(bm.verts.new((math.sin(a)*(sil+zz),y,math.cos(a)*(sil+zz)-sil)))
            else: V.append(bm.verts.new((x,y,zz)))
    for j in range(n):
        for i in range(n): k = j*(n+1)+i; bm.faces.new((V[k],V[k+1],V[k+n+2],V[k+n+1]))
    L = [(i/n,j/n) for j in range(n+1) for i in range(n+1)]; o = ekle(bm,mat,p,r,eksen=0,ad=ad); me = o.data; a = me.attributes.new("resuv",'FLOAT_VECTOR','POINT'); a.data.foreach_set("vector",[c for (u,v) in L for c in (uv[0]+(uv[2]-uv[0])*u,uv[1]+(uv[3]-uv[1])*v,0.)]); return o
def et(ad, w, p, r=(0,0,0), sil=None, kv=0., puruz=0.75, h=None, **k):
    """etiket.png'den bir parça"""
    a = ET[ad]; hh = h or w*(a[3]-a[1])/(a[2]-a[0]); return yaprak(w,hh,p,dok("etiket"+str(puruz),"etiket",puruz,0.0001),r,a,kv,sil=sil,ad="et_"+ad,**k)
def et_disk(ad, rr, p, r=(0,0,0), puruz=0.75, n=56):
    """etiket.png'den yuvarlak baskı (kadran yüzü): xy düzleminde, +z'ye bakar"""
    a = ET[ad]; bm = bmesh.new(); V = [bm.verts.new((0,0,0))]+[bm.verts.new((math.cos(TAU*i/n)*rr,math.sin(TAU*i/n)*rr,0)) for i in range(n)]; [bm.faces.new((V[0],V[1+i],V[1+(i+1)%n])) for i in range(n)]
    return resuv(ekle(bm,dok("etiket"+str(puruz),"etiket",puruz,0.0001),p,r,eksen=0,ad="et_disk_"+ad),lambda c: (a[0]+(a[2]-a[0])*(c.x/rr*.5+.5),a[1]+(a[3]-a[1])*(c.y/rr*.5+.5)))
def cevir(prof, p, mat, r=(0,0,0), n=40): return torna(prof,p,mat,r,n)
def kapali_boru(nok, rr, mat, n=8): return boru(nok,rr,mat,n,kapali=True)
def kutu_acik(s, p, mat, r=(0,0,0), kal=0.014):
    """üstü açık sandık/çekmece"""
    with ic(p,r):
        x,y,q = s; kutu((x,y,kal),(0,y/2,q/2-kal/2),mat,pah=0.002); kutu((x,y,kal),(0,y/2,-q/2+kal/2),mat,pah=0.002); [kutu((kal,y,q-2*kal),(sx*(x/2-kal/2),y/2,0),mat,pah=0.002) for sx in (-1,1)]; kutu((x-2*kal,kal,q-2*kal),(0,kal/2,0),mat,pah=0.001)
# ================================================================== KABUK
def oda():
    du = y2.duvar2(); tv = y2.tavan2()
    grup("zemin"); kutu((W,0.2,D+0.3),(0,-0.1,0.15),y2.zemin2(),pah=0)
    grup("duvar"); kutu((W,H,0.2),(0,H/2,-D/2-0.1),du,pah=0); kutu((0.2,H,D),(-W/2-0.1,H/2,0),du,pah=0)
    SP = z.duz("3b352d",0.55); kutu((W,0.10,0.022),(0,0.05,-D/2+0.011),SP,pah=0.005,eksen=0); kutu((0.022,0.10,D),(-W/2+0.011,0.05,0),SP,pah=0.005,eksen=2)
    grup("duvar_sag"); kutu((0.2,H,D),(W/2+0.1,H/2,0),du,pah=0); kutu((0.022,0.10,D),(W/2-0.011,0.05,0),SP,pah=0.005,eksen=2)
    grup("tavan"); kutu((W,0.2,D+0.3),(0,H+0.1,0.15),tv,pah=0)
    for x in (-2.0,2.0):       # kirişler: duvara girer, dibinde ince sıva köşesi
        kutu((0.27,0.20,D+0.1),(x,H-0.09,0),tv,pah=0.014,eksen=2)
        for s in (-1,1): levha([(0,0),(0.030,0),(0.010,-0.010),(0,-0.030)],D+0.06,(x+s*0.134,H+0.001,0),tv,(0,0 if s > 0 else 180,0),pah=0)
    # duvar–tavan birleşimi: sıva pervazı dört yanda (kirişlerin altından geçmez, onlara oturur)
    KP = [(0,0),(0.055,0),(0.052,-0.012),(0.030,-0.022),(0.018,-0.040),(0.012,-0.058),(0,-0.060)]
    for p,r,u in (((0,H,-D/2),(0,0,0),W),((-W/2,H,0),(0,90,0),D),((W/2,H,0),(0,-90,0),D),((0,H,D/2),(0,180,0),W)):
        with ic(p,r): levha(KP,u,(0,0,0),tv,(0,-90,0),pah=0)
def on_duvar():
    """kepenkli duvar: 4,5×2,5 açıklık, betonarme söve ve lento, sarma kutusu, U raylar, zincirli makara. Yerel z odaya bakar; yerel x = -dünya x"""
    grup("duvar_on"); du = y2.duvar2(); BT = beton2(); KS = sac("8b8f86",0.42,0.4); RAY = z.boyali("646b6a",0.52,0.75,alt="7f8686"); SP = z.duz("3b352d",0.55); SR = z.boyali("c8941f",0.45,1.3)
    with ic((0,0,D/2),(0,180,0)):
        for s in (-1,1): kutu((1.75,H,0.2),(s*3.125,H/2,-0.1),du,pah=0); kutu((1.478,0.10,0.022),(s*3.261,0.05,0.011),SP,pah=0.005,eksen=0)
        kutu((4.5,H-2.5,0.2),(0,2.5+(H-2.5)/2,-0.1),du,pah=0)
        for s in (-1,1):
            kutu((0.255,2.80,0.10),(s*2.395,1.40,0.05),BT,pah=0.012,seg=3,eksen=1)               # söve
            # köşe demiri (sarı–siyah boya, aşınmış) 1,25 m'ye kadar
            kutu((0.045,1.25,0.004),(s*2.290,0.63,0.103),z.serit(),pah=0.001,eksen=1); kutu((0.004,1.25,0.040),(s*2.2665,0.63,0.082),z.serit(),pah=0.001,eksen=1); [vida((s*2.290,q,0.105),CEL,0.008,(90,0,0)) for q in (0.12,0.63,1.16)]
            # U ray: dilim uçları içinde biter
            kutu((0.120,2.46,0.0045),(s*2.196,1.23,0.0545),RAY,pah=0.001,eksen=1); kutu((0.006,2.46,0.056),(s*2.2585,1.23,0.028),RAY,pah=0.001,eksen=1); boru([(s*2.134,0.0,0.0545),(s*2.134,2.46,0.0545)],0.0042,RAY,8,False); kutu((0.010,2.44,0.008),(s*2.141,1.23,0.046),KAUCUK,pah=0.002,eksen=1)
            for i in range(6): vida((s*2.215,0.22+i*0.42,0.0567),CEL,0.011,(90,0,0))
            # kepengin çalıştığı yarığın iki yanında fırça fitil: kepenk açıkken kanalın içi tepeden tırnağa simsiyah bir yarık görünüyordu
            FF = z.duz("6d675c",0.95,ol=(420.),kab=0.0012); kutu((0.012,2.44,0.026),(s*2.124,1.22,0.0135),FF,pah=0.001,eksen=1); kutu((0.012,2.44,0.022),(s*2.124,1.22,0.0395),FF,pah=0.001,eksen=1)
            # sövenin içini kaplayan çelik sac: kepenk açıkken ray ile sokağın cephesi arasında ışıksız siyah şerit kalıyordu
            kutu((0.010,2.44,0.232),(s*2.1115,1.22,-0.113),RAY,pah=0.002,eksen=1); [vida((s*2.1062,0.30+i*0.55,-0.130),CEL,0.010,(0,0,90*s)) for i in range(3)]
            levha([(-.055,0),(.055,0),(.075,.05),(.055,.10),(-.055,.10),(-.075,.05)],0.006,(s*2.200,0.0,0.060),RAY,pah=0.001)
        kutu((5.10,0.17,0.075),(0,2.885,0.0375),BT,pah=0.012,seg=3,eksen=0)                       # lento
        # sarma kutusu: pahlı sac, ek yerleri, perçin, bakım kapağı, yan kapaklar
        KP = [(0.0,2.800),(0.330,2.800),(0.345,2.785),(0.345,2.545),(0.255,2.440),(0.062,2.440),(0.062,2.452),(0.250,2.452),(0.333,2.550),(0.333,2.788),(0.0,2.788)]
        levha(KP,4.60,(0,0,0),KS,(0,-90,0),pah=0.0)
        for q in (-2.30,2.30): levha([(0,2.425),(0.260,2.425),(0.362,2.545),(0.362,2.815),(0,2.815)],0.016,(q,0,0),RAY,(0,-90,0),pah=0.003); [vida((q+(0.009 if q > 0 else -0.009),y_,zz),CEL,0.010,(0,0,-90 if q > 0 else 90)) for y_,zz in ((2.47,0.05),(2.76,0.05),(2.76,0.30),(2.56,0.30))]
        for q in (-1.15,0.,1.15):
            levha([(0,2.804),(0.332,2.804),(0.349,2.787),(0.349,2.543),(0.257,2.436),(0.20,2.436),(0.20,2.4395),(0.2555,2.4395),(0.3455,2.5445),(0.3455,2.7855),(0.3305,2.8005),(0,2.8005)],0.044,(q,0,0),KS,(0,-90,0),pah=0.0)
            for d_ in (-0.014,0.014): [kure(0.0055,(q+d_,y_,0.349),CEL,s=(1,1,0.6),n=8) for y_ in (2.57,2.63,2.70,2.76)]
        with ic((0.58,2.665,0.3465)): et("kutu_ad",0.34,(0,0,0.0036),kv=0.); kutu((0.46,0.16,0.006),(0,0,0),KS,pah=0.002); [vida((a*0.205,b*0.060,0.004),CEL,0.008,(90,0,0)) for a in (-1,1) for b in (-1,1)]
        torna([(0.0,-0.03),(0.060,-0.03),(0.066,-0.02),(0.066,0.0),(0.050,0.006),(0.030,0.006),(0.030,0.040),(0.0,0.042)],(-2.315,2.665,0.175),CEL,(0,0,90),30)
        # zincirli makara ve asma zincir (dünya x = +2,62... yerel -; oyuncunun sağında kalan yan: yerel +2,66)
        KSN = z.boyali("8a9296",0.46,0.7)
        with ic((2.585,2.665,0.175),(0,0,90)): torna([(0.022,-0.016),(0.096,-0.018),(0.104,-0.022),(0.128,-0.018),(0.129,-0.012),(0.110,0.0),(0.129,0.012),(0.128,0.018),(0.104,0.022),(0.096,0.018),(0.022,0.016)],(0,0,0),KSN,n=56,kapali=True); torna([(0,-0.030),(0.030,-0.030),(0.034,-0.026),(0.034,0.026),(0.030,0.030),(0,0.030)],(0,0,0),KSN,n=30); silindir(0.018,0.31,(0,0.135,0),CEL); [boru([(math.cos(t)*0.024,0,math.sin(t)*0.024),(math.cos(t)*0.100,0,math.sin(t)*0.100)],0.012,KSN,10,False) for t in (0,1.257,2.513,3.77,5.027)]
        ZN = z.metal("8c8f92",0.30,ok=0.25)
        def bakla(p, yn, eg=0.):
            with ic(p,(0,90 if yn else 0,eg)): boru([(math.cos(t)*0.0110,math.sin(t)*0.0110+(0.0098 if math.sin(t) > 0 else -0.0098),0) for t in [TAU*k/12 for k in range(12)]],0.0041,ZN,8,adim=1,kapali=True)
        def bakla_e(p, d_, yn):      # dipte kıvrılan baklalar: ekseni zincirin yönünde
            q_ = Vector((0,1,0)).rotation_difference(d_.normalized()).to_matrix().to_4x4(); EBEVEYN.append(EBEVEYN[-1] @ T(tuple(p)) @ q_)
            try: bakla((0,0,0),yn)
            finally: EBEVEYN.pop()
        for sg,alt in ((-1,1.0),(1,1.0)):
            N_ = int((2.66-alt)/0.0345)
            for i in range(N_): bakla((2.585,2.66-i*0.0345,0.175+sg*0.118-(sg*0.020*(i/N_)**2)),i%2)
        yu = 2.66-(N_-0.5)*0.0345; ig = [Vector((2.585,yu-0.105*math.sin(math.pi*t),0.175-0.0985+0.197*t)) for t in [k/200 for k in range(201)]]; uz = [0.]      # dip: iki kolu birleştiren ilmek, baklalar eşit yay aralığında
        for A_,B_ in zip(ig,ig[1:]): uz.append(uz[-1]+(B_-A_).length)
        nb = round(uz[-1]/0.0345); nokta = lambda s: ig[min(range(201),key=lambda i: abs(uz[i]-s))]
        for i in range(nb): A_,B_ = nokta(uz[-1]*i/nb),nokta(uz[-1]*(i+1)/nb); bakla_e((A_+B_)/2,B_-A_,(N_+i)%2)
        # duvarda zincir kancası, düğme kutusu, elle yazılmış uyarı
        with ic((2.70,1.32,0.0)): kutu((0.05,0.11,0.006),(0,0,0.003),CEL,pah=0.002); boru([(0,0.02,0.006),(0,0.015,0.045),(0,0.045,0.060)],0.006,CEL,10); boru([(0,-0.02,0.006),(0,-0.015,0.045),(0,-0.045,0.060)],0.006,CEL,10)
        with ic((2.86,1.36,0.0)):
            kutu((0.095,0.175,0.050),(0,0,0.025),z.duz("d8d2c0",0.35),pah=0.010,seg=3); [torna([(0.021,0),(0.021,0.004),(0.0165,0.006),(0.0165,0.016),(0.012,0.020),(0,0.020)],(0,q,0.050),mt,(90,0,0),24) for q,mt in ((0.045,z.duz("2a7a44",0.3)),(-0.012,z.duz("b8261f",0.3)))]; kutu((0.018,0.030,0.010),(0,-0.062,0.052),KARA,pah=0.003); boru([(0,0.087,0.025),(0,0.6,0.022),(0.0,1.45,0.022),(0.0,1.84,0.022)],0.0095,z.duz("8d887c",0.6),10); [kutu((0.040,0.014,0.024),(0,q,0.013),z.duz("8d887c",0.6),pah=0.003) for q in (0.35,0.95,1.55)]
        et("kepenk",0.26,(3.10,1.375,0.004),(0,0,-2.5),kv=0.012); [kutu((0.055,0.022,0.0012),(3.10+a*0.115,1.462+a*-0.005,0.0055),z.duz("b98a3c",0.22,gur=0.18),(0,0,a*38),0) for a in (-1,1)]
def kepenk():
    """yedi dilim (Kanat0…6): 34,5 cm'lik takımda dört kavisli lama; uçları U rayın içinde. Kök: dilimin ortası"""
    grup("kepenk"); mt = sac("9aa396",0.42,cita=True); rn = random.Random(77); h4 = 0.345/4
    pr = [(0.0,-0.004),(0.003,0.003),(0.010,0.0085),(0.024,0.0135),(0.043,0.0150),(0.058,0.0130),(0.069,0.0080),(0.0745,0.0020),(0.0785,-0.0045),(0.0835,-0.0070),(0.0925,-0.0085)]      # son uç üstteki lamanın arkasına biner (ışık sızmaz)
    cr = lambda a,b,c,d,t: 0.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3); q_ = [pr[0]]+pr+[pr[-1]]      # kavis üç kat sık (normal sapması ≤ 5°)
    pr = [tuple(cr(q_[i-1][e],q_[i][e],q_[i+1][e],q_[i+2][e],t/3) for e in (0,1)) for i in range(1,len(q_)-2) for t in range(3)]+[pr[-1]]
    for k in range(7):
        with ic((0,0.25+k*0.345,D/2-0.02),(0,180,0)):
            for j in range(4):
                y0 = -0.1725+j*h4; bm = bmesh.new(); nx = 22; ez = rn.uniform(-1,1); V = []
                for (dy,dz) in pr:
                    # hafif eğrilik ve birkaç göçük: lama cetvel gibi durmasın
                    s_ = []
                    for i in range(nx+1):
                        x = -2.215+4.43*i/nx; g = noise.noise(Vector((x*1.6+k*3.1,(y0+dy)*5+k*7,1.7)))*0.0022
                        if k in (0,1): g -= 0.030*math.exp(-((x-0.62)**2)/0.05-((y0+dy+k*0.345-0.20)**2)/0.012)
                        if k == 2: g -= 0.026*math.exp(-((x+1.15)**2)/0.05-((y0+dy)**2)/0.010)
                        s_.append(bm.verts.new((x,y0+dy,dz+g+0.0005*ez)))
                    V.append(s_)
                for a,b in zip(V,V[1:]):
                    for i in range(nx): bm.faces.new((a[i],a[i+1],b[i+1],b[i]))
                o = ekle(bm,mt,eksen=0,ad=f"kanat{k}")
                if k == 2 and j == 3:      # onarım yaması: başka sacdan kesilmiş, iki lamayı kapatan perçinli levha; altından pas akmış
                    rs_ = RND.getstate(); YM = sac("7f8a90",0.50); yx,yy = -1.02,y0-0.004
                    with ic((yx,yy,0.0185),(0,0,-1.6)): o1 = levha([(-0.205,-0.112),(0.200,-0.112),(0.214,-0.098),(0.214,0.100),(0.202,0.112),(-0.214,0.112),(-0.214,-0.100)],0.0030,(0,0,0),YM,pah=0.0010); pl_ = [torna([(0.0085,0),(0.0080,0.0025),(0.0045,0.0045),(0,0.0048)],(px_,py_,0.0016),z.metal("a4a9ab",0.42),(90,0,0),12) for px_ in (-0.190,-0.063,0.063,0.190) for py_ in (-0.092,0.092)]
                    for o_ in [o1]+pl_: o_.name = "kanat2"
                    RND.setstate(rs_)
                if k == 4 and j > 0:      # delikli üç lama: yuvarlak uçlu havalandırma yarıkları, arkasında sokak lambası (gölgelendiricideki yarik_iz aynı ölçüyü kullanır)
                    rs_ = RND.getstate(); ot = lambda w,h,n=7: [(s*(w/2-h/2)+s*math.cos(-math.pi/2+math.pi*i/(n-1))*h/2, s*math.sin(-math.pi/2+math.pi*i/(n-1))*h/2) for s in (1,-1) for i in range(n)]
                    for i in range(-10,11 if j == 2 else 10):
                        x = (i+(0. if j == 2 else 0.5))*0.2; yq = y0+0.0431; g_ = noise.noise(Vector((x*1.6+k*3.1,yq*5+k*7,1.7)))*0.0022
                        ton = z.isikli("ff8a34",(2.2,3.0,3.6)[min(2,int(rn.random()*3))],"ffc890"); o1 = levha(ot(0.110,0.028),0.006,(x,yq,0.0135+g_),ton,pah=0.0)
                        with ic((x,yq,0.0165+g_)): o2 = boru([(a,b,0) for a,b in ot(0.114,0.032)],0.0030,z.metal("6c7472",0.5,ok=0.35),6,yumusat=False,kapali=True)
                        o1.name = o2.name = "kanat4"
                    RND.setstate(rs_)      # sonraki parçaların doku kaymaları değişmesin
def altcita():
    """alt çıta: kalın profil, lastik fitil ve takozlar, ortada kol + kilit, kapalıda yere değer (kök y 0). Açıkta 1,60 yukarıda"""
    grup("altcita"); AL = z.boyali("868d8a",0.46,1.5,alt="b4b9b9"); KO = z.boyali("2b2e30",0.42,1.0)
    with ic((0,0,D/2-0.02),(0,180,0)):
        levha([(-0.012,0.082),(0.022,0.082),(0.030,0.074),(0.030,0.058),(0.024,0.052),(0.024,0.040),(0.030,0.034),(0.030,0.020),(0.024,0.014),(-0.012,0.014)],4.425,(0,0,0),AL,(0,-90,0),pah=0.0015)
        levha([(-0.010,0.016),(0.020,0.016),(0.026,0.010),(0.024,0.001),(-0.006,0.001),(-0.012,0.008)],4.42,(0,0,0),KAUCUK,(0,-90,0),pah=0.001)
        for q in (-1.95,-0.95,0.95,1.95):       # lastik takoz + cıvata
            kutu((0.13,0.060,0.034),(q,0.031,0.036),KAUCUK,pah=0.008,seg=3); [vida((q+a,0.036,0.053),CEL,0.009,(90,0,0)) for a in (-0.038,0.038)]
        for q in (-1.45,-0.45,0.45,1.45): vida((q,0.066,0.030),CEL,0.009,(90,0,0))
        # orta kol: plaka, bükme demir, kilit kasası, asma kilit
        with ic((0,0.155,0.018)):
            kutu((0.34,0.135,0.010),(0,0,0.004),KO,pah=0.004); [vida((a*0.150,b*0.048,0.009),CEL,0.009,(90,0,0)) for a in (-1,1) for b in (-1,1)]
            boru([(-0.085,0.012,0.006),(-0.085,0.012,0.040),(-0.070,0.012,0.058),(0.0,0.012,0.062),(0.070,0.012,0.058),(0.085,0.012,0.040),(0.085,0.012,0.006)],0.0085,KRM,14); torna([(0.0125,-0.055),(0.0140,-0.050),(0.0140,0.050),(0.0125,0.055)],(0,0.012,0.0615),KAUCUK,(0,0,90),18)
            torna([(0,0),(0.022,0),(0.024,0.004),(0.024,0.008),(0.018,0.013),(0,0.013)],(0,-0.042,0.009),PIR,(90,0,0),28); kutu((0.003,0.014,0.003),(0,-0.042,0.0225),KARA,pah=0)
        with ic((0.36,0.050,0.034)):
            boru([(0,0.030,-0.010),(0,0.030,0.012),(0,0.012,0.016),(0,-0.004,0.012),(0,-0.004,-0.010)],0.005,CEL,10); boru([(-0.016,-0.020,0.012),(-0.016,0.006,0.012),(0,0.020,0.012),(0.016,0.006,0.012),(0.016,-0.020,0.012)],0.0045,KRM,10); kutu((0.052,0.044,0.020),(0,-0.040+0.018,0.012),PIR,pah=0.005,seg=3) if False else kutu((0.052,0.034,0.020),(0,-0.030,0.012),PIR,pah=0.005,seg=3)
def ayna():
    """boy aynası çerçevesi: oymalı ceviz, tepesi taçlı, çiviye asılı kordon (cam kodda: x 3,87, y 1,15, z 1,9, 0,66×1,70)"""
    grup("ayna")
    with ic((4.0,1.15,1.9),(0,-90,0)):
        ch = CEVIZ; kutu((0.70,1.74,0.016),(0,0,0.112),z.duz("2a1c12",0.8),pah=0.002)
        PRF = [(0.0,0.0),(0.070,0.0),(0.074,0.020),(0.070,0.060),(0.060,0.090),(0.074,0.112),(0.074,0.128),(0.060,0.146),(0.040,0.140),(0.026,0.150),(0.010,0.146),(-0.004,0.134),(-0.006,0.122),(0.0,0.118)]
        for s in (-1,1):       # yan ve üst/alt pervaz: kademeli profil (x dışarı, z öne)
            levha([(s*(0.330+a),b) for a,b in PRF][::s],1.86,(0,0,0),ch,(90,0,0),pah=0.0); levha([(b,s*(0.850+a)) for a,b in PRF][::-s],0.82,(0,0,0),ch,(0,-90,0),pah=0.0)
        for sx in (-1,1):      # köşe rozetleri
            for sy in (-1,1): torna([(0.050,0.0),(0.050,0.012),(0.040,0.020),(0.030,0.014),(0.020,0.022),(0.010,0.026),(0,0.027)],(sx*0.366,sy*0.886,0.140),ch,(90,0,0),28); [kure(0.0085,(sx*0.366+math.cos(t)*0.036,sy*0.886+math.sin(t)*0.036,0.157),PIR,n=10) for t in [TAU*k/8 for k in range(8)]]
        TC = [(-0.33,0),(0.33,0),(0.31,0.035),(0.25,0.040),(0.20,0.070),(0.13,0.075),(0.10,0.115),(0.05,0.125),(0.0,0.165),(-0.05,0.125),(-0.10,0.115),(-0.13,0.075),(-0.20,0.070),(-0.25,0.040),(-0.31,0.035)]
        levha(TC,0.034,(0,0.918,0.105),ch,pah=0.007); torna([(0.034,0),(0.034,0.008),(0.024,0.016),(0.012,0.012),(0,0.020)],(0,0.985,0.120),PIR,(90,0,0),30); [boru([(s*0.050,0.985,0.124),(s*0.11,0.985,0.126),(s*0.16,0.962,0.124),(s*0.205,0.968,0.124),(s*0.20,0.985,0.124)],0.0055,ch,10) for s in (-1,1)]
        # çivi ve kordon
        with ic((0,1.235,0)): torna([(0.004,0),(0.004,0.050),(0.011,0.052),(0.012,0.057),(0,0.059)],(0,0,0),CEL,(82,0,0),14)
        for s in (-1,1): boru([(0,1.241,0.040),(s*0.10,1.155,0.050),(s*0.215,1.02,0.070),(s*0.26,0.955,0.085)],0.0042,z.duz("7a5a34",0.9),8); simit(0.011,0.0022,(s*0.262,0.948,0.088),PIR,(90,0,0),16,6)
# ================================================================== SOL: tezgâh, takım panosu, mantar pano
def tezgah():
    grup("esya_sol"); rn = random.Random(21)
    # beş geniş kalas (üst 0,90), 4 mm aralık; uçlar kaçık
    X = -3.994; 
    for i,w in enumerate((0.176,0.198,0.170,0.205,0.186)):
        kutu((w-0.004,0.066,3.80+rn.uniform(-0.03,0.03)),(X+w/2,0.867,rn.uniform(-0.012,0.012)),MESE,(0,0,rn.uniform(-0.25,0.25)),0.006,seg=3,eksen=2); X += w
        for zz in (-1.70,0.,1.70): [vida((X-w*q,0.8995,zz+rn.uniform(-.01,.01)),z.metal("8c857a",0.5,ok=0.2),0.0062) for q in (0.3,0.7)]
    for zz in (-1.76,0,1.76):
        for x in (-3.90,-3.14): kutu((0.088,0.832,0.088),(x,0.416,zz),KOYUT,pah=0.008,seg=3)
        kutu((0.68,0.085,0.045),(-3.52,0.785,zz),KOYUT,pah=0.004); kutu((0.68,0.075,0.045),(-3.52,0.20,zz),KOYUT,pah=0.004); [vida((-3.094,y,zz+d_),CEL,0.012,(0,0,-90)) for y,d_ in ((0.79,0.018),(0.77,-0.018),(0.20,0.))]
    kutu((0.036,0.115,3.44),(-3.930,0.775,0),KOYUT,pah=0.004)
    # ön kayıt: iki çekmece yuvası arasında dolu; çekmeceler çerçevenin içinde 3–4 mm aralıkla
    ON = -3.118
    def yuva(zc, w, acik_):
        """çekmece kasası ve çekmece: w çekmece ön yüz eni"""
        h_ = 0.130; ya = 0.688
        for s in (-1,1): kutu((0.030,h_+0.052,0.034),(ON,ya,zc+s*(w/2+0.004+0.017)),KOYUT,pah=0.003,eksen=1); kutu((0.56,0.016,0.018),(ON-0.29,ya-0.040,zc+s*(w/2-0.012)),CAMAG,pah=0.002)
        kutu((0.030,0.024,w+0.008),(ON,ya+h_/2+0.004+0.012,zc),KOYUT,pah=0.003,eksen=2); kutu((0.030,0.024,w+0.008),(ON,ya-h_/2-0.004-0.012,zc),KOYUT,pah=0.003,eksen=2)
        x = ON+0.004+acik_; kutu((0.022,h_,w),(x,ya,zc),MESE,pah=0.004,seg=3,eksen=2); kutu((0.004,h_-0.040,w-0.045),(x+0.0115,ya,zc),MESE,pah=0.0015,eksen=2)
        with ic((x-0.265,ya-0.052,zc)): [kutu((0.51,0.090,0.012),(0,0.045,s*(w/2-0.030)),CAMAG,pah=0.001) for s in (-1,1)]; kutu((0.50,0.006,w-0.08),(0,0.010,0),CAMAG,pah=0)
        for q in (-0.13,0.13) if w > 0.7 else (0.,):      # pirinç kâse kulp
            with ic((x+0.0135,ya+0.006,zc+q),(0,90,0)): torna([(0.0,0.026),(0.014,0.023),(0.025,0.014),(0.029,0.002),(0.0285,0.0),(0.024,0.012),(0.013,0.020),(0,0.023)],(0,0.003,0),PIR,(90,0,0),26); kutu((0.072,0.036,0.003),(0,0.006,0.0),PIR,pah=0.001); [vida((a*0.031,0.016,0.0015),PIR,0.0038,(90,0,0)) for a in (-1,1)]
    yuva(-1.12,0.66,0.0); yuva(1.02,0.80,0.055); yuva(-0.398,0.628,0.0); yuva(0.313,0.458,0.018)
    kutu((0.034,0.060,3.44),(ON-0.001,0.806,0),KOYUT,pah=0.004,eksen=2)      # tablanın altına bitişik kuşak: çekmece yuvaları ona bağlı
    # açık çekmeceden taşan tel ve tornavida
    with ic((-3.13,0.735,1.02)): boru([(-0.05,-0.02,-0.18),(0.012,0.028,-0.14),(0.052,0.032,-0.05),(0.030,0.020,0.03),(-0.04,-0.01,0.05)],0.0035,z.duz("b82a22",0.4),7); boru([(-0.06,-0.02,-0.05),(0.004,0.022,0.02),(0.040,0.026,0.10),(-0.03,-0.02,0.16)],0.0032,z.duz("d8b030",0.4),7)
    # alt raf: üç geniş tahta
    for i in range(3): kutu((0.246,0.026,3.62),(-3.77+i*0.252,0.252,rn.uniform(-.01,.01)),KOYUT,(0,0,rn.uniform(-0.5,0.5)),0.004,eksen=2)
    mengene(); alt_raf(rn); ust_ufak(rn)
def mengene():
    """tezgâh mengenesi: arkada örslü sabit çene, önde hareketli çene, aralarında bakır boru; kızak, vida ve bilyeli kol ayrı ayrı okunur"""
    with ic((-3.20,0.90,1.745),(0,20,0)):
        torna([(0.090,0),(0.092,0.003),(0.092,0.014),(0.088,0.018),(0.056,0.020),(0.050,0.028),(0.048,0.058),(0,0.058)],(0,0,-0.045),PETROL,n=44); [torna([(0,0),(0.0115,0),(0.0115,0.006),(0.009,0.008),(0,0.008)],(math.cos(t)*0.073,0.018,-0.045+math.sin(t)*0.073),CEL,n=6) for t in (0.75,2.39,3.89,5.53)]
        levha([(-.012,.052),(-.012,.152),(-.050,.152),(-.060,.126),(-.150,.122),(-.166,.108),(-.160,.092),(-.110,.080),(-.095,.052)],0.104,(0,0,0),PETROL,(0,-90,0),pah=0.006)      # sabit çene + örs
        levha([(.034,.060),(.034,.152),(.066,.152),(.086,.120),(.104,.112),(.108,.060)][::-1],0.104,(0,0,0),PETROL,(0,-90,0),pah=0.006)      # hareketli çene
        kutu((0.044,0.034,0.215),(0,0.076,0.010),z.metal("9aa0a4",0.40),pah=0.005,seg=3)
        for q in (-0.0085,0.0305): kutu((0.112,0.034,0.009),(0,0.137,q),z.metal("b4b8ba",0.36),pah=0.002); [vida((a*0.040,0.137,q+(0.0045 if q > 0 else -0.0045)),CEL,0.006,(90 if q > 0 else -90,0,0)) for a in (-1,1)]
        boru([(0.018,0.092,0.0110),(0.018,0.232,0.0110)],0.0150,y2.halka("d08a5a",0.40,0.35),24,False); torna([(0.0115,0),(0.0150,0),(0.0150,0.0015),(0.0115,0.0015)],(0.018,0.2322,0.0110),y2.halka("e8b088",0.36,0.35),n=24,kapali=True); torna([(0,0),(0.0115,0)],(0.018,0.2326,0.0110),z.duz("0c0c0d",0.9),n=20)
        silindir(0.0135,0.12,(0,0.086,0.150),CEL,(90,0,0),24); [simit(0.0135,0.0018,(0,0.086,0.114+i*0.009),CEL,(90,0,0),24,6) for i in range(9)]; torna([(0,0),(0.019,0),(0.022,0.004),(0.022,0.028),(0.019,0.032),(0,0.032)],(0,0.086,0.196),CEL,(90,0,0),30)
        with ic((0,0.086,0.212),(0,0,68)): silindir(0.0080,0.215,(0.018,0,0),z.metal("aeb3b6",0.34),(0,0,90),18); [kure(0.0135,(0.018+a*0.109,0,0),z.metal("aeb3b6",0.34),n=20) for a in (-1,1)]
def ortu(w, h, p, mat, yuk, r=(0,0,0), nx=40, ny=26, uv=(0,0,1,1), ad="ortu"):
    """yere serili dokuma: üst yüz yuk(x,y) yüksekliğinde, kenarı yere iner (xy düzleminde kurulur, y yukarı bakar)"""
    bm = bmesh.new(); V = [[bm.verts.new((w*(i/nx-.5),yuk(w*(i/nx-.5),h*(j/ny-.5)),-h*(j/ny-.5))) for i in range(nx+1)] for j in range(ny+1)]; U = {v:(i/nx,j/ny) for j,s in enumerate(V) for i,v in enumerate(s)}
    [bm.faces.new((V[j][i],V[j][i+1],V[j+1][i+1],V[j+1][i])) for j in range(ny) for i in range(nx)]
    kn = [V[0][i] for i in range(nx+1)]+[V[j][nx] for j in range(1,ny+1)]+[V[ny][i] for i in range(nx-1,-1,-1)]+[V[j][0] for j in range(ny-1,0,-1)]; al = []
    for v in kn: q = bm.verts.new((v.co.x*1.001,max(0.0004,v.co.y-0.0042),v.co.z*1.001)); U[q] = U[v]; al.append(q)      # ince kenar: yere kadar inen etek kilimi tahta levha gösteriyordu
    [bm.faces.new((kn[i],al[i],al[(i+1)%len(kn)],kn[(i+1)%len(kn)])) for i in range(len(kn))]; bm.verts.index_update(); L = [U[v] for v in bm.verts]
    o = ekle(bm,mat,p,r,eksen=0,ad=ad); a = o.data.attributes.new("resuv",'FLOAT_VECTOR','POINT'); a.data.foreach_set("vector",[c for u,v in L for c in (uv[0]+(uv[2]-uv[0])*u,uv[1]+(uv[3]-uv[1])*v,0.)]); return o
def kilim():
    """tezgâhın önünde eski kilim: hafif buruşuk, iki ucu saçaklı, 7 mm (çarpışması yok)"""
    grup("esya_sol"); q = random.Random(12)
    def yuk(x,y): s = x*0.94+y*0.34; return 0.0040+0.008*math.exp(-((s-0.30)/0.030)**2)*max(0.,min(1.,(y+0.10)/0.30))+0.005*math.exp(-((s+0.52)/0.024)**2)*max(0.,min(1.,(0.05-y)/0.25))+0.0012*math.sin(x*9+1)*math.sin(y*11)+0.0075*max(0.,math.sin(x*8.5+0.9*(1 if y > 0 else -1)))**2*max(0.,(abs(y)-0.24)/0.17)**1.5+1.7*max(0.,(x-0.68)*0.72+(-y-0.41)*0.69+0.165)**2      # kenarları dalgalı, bir köşesi kalkmış
    with ic((-2.20,0,0.60),(0,97,0)):
        ortu(1.36,0.82,(0,0,0),dok("kilim","kilim",0.94,0.0010),yuk,nx=90,ny=40,ad="kilim"); SC = z.duz("a3947a",0.95,kir=0.5)
        for s in (-1,1):
            for i in range(45):
                y = -0.400+i*0.0181; dm = (i//3)*3*0.0181-0.400+0.0181; u = q.uniform(.034,.058); e = (dm-y)*0.55+q.gauss(0,.0055); yk = yuk(s*0.68,y); b_ = q.gauss(0,.006)      # üçer üçer düğümlü, dağınık püskül
                boru([(s*0.674,yk-0.0010,y),(s*(0.680+u*.35),max(0.0034,yk*0.62),y+e*0.7),(s*(0.680+u*.7),0.0034+0.0015*(i%3),y+e+b_*0.5),(s*(0.680+u),0.0030,y+e+b_)],0.0033,SC,6,True,3)
def yer_anahtari():
    """tavanın yanında yerde yatan açık ağızlı anahtar"""
    with ic((1.475,0.0068,1.10),(-90,0,0)):
        with ic((0,0,0),(0,0,-62)): anahtar((0,0,0),(0,0,0),0.215)
def eldiven(p, r, h):
    """deri iş eldiveni: parmakları aşağıda, manşetinden asılı"""
    E_ = [(-.044,.075),(.044,.075),(.040,.034),(.046,-.006),(.066,-.026),(.079,-.054),(.076,-.068),(.064,-.070),(.054,-.054),(.045,-.046),(.043,-.104),(.037,-.115),(.028,-.113),(.0245,-.104),(.0235,-.062),(.0205,-.062),(.0195,-.122),(.013,-.133),(.004,-.131),(.0005,-.120),(-.0005,-.060),(-.0035,-.060),(-.0045,-.118),(-.010,-.129),(-.019,-.127),(-.0225,-.116),(-.0230,-.058),(-.0260,-.058),(-.0275,-.098),(-.033,-.108),(-.041,-.105),(-.045,-.094),(-.047,-.010),(-.041,.034)]
    with ic(p,r):
        levha(E_[::-1],0.024,(0,0,0),z.duz(h,0.82,gur=0.10,kir=0.55,kab=0.0012),pah=0.0045); kutu((0.092,0.040,0.028),(0,0.060,0),bez("7a2f22"),pah=0.008,seg=3)
        [boru([(x,0.030,0.0135),(x*0.9,-0.040,0.0140)],0.0011,z.duz("4a3018",0.8),5,False) for x in (-0.022,0.0,0.022)]
def ampul(p, r=(0,0,0), k=1.0, renk="dcd8ca"):
    """buzlu ampul: pirinç duy, armut cam. y boyunca, duy aşağıda"""
    with ic(p,r):
        torna([(0,0),(0.0055*k,0),(0.0065*k,0.003*k),(0.0120*k,0.005*k)]+[((0.0132 if i%2 else 0.0118)*k,(0.007+i*0.0024)*k) for i in range(9)]+[(0.0135*k,0.0295*k),(0.0135*k,0.0325*k)],(0,0,0),PIR,n=28)
        torna([(0.0130*k,0.0315*k),(0.0142*k,0.0380*k),(0.0205*k,0.0520*k),(0.0275*k,0.0660*k),(0.0300*k,0.0790*k),(0.0275*k,0.0920*k),(0.0200*k,0.1020*k),(0.0100*k,0.1072*k),(0,0.1085*k)],(0,0,0),z.duz(renk,0.10,gur=0.03,kir=0.08,kab=0.),n=36)
def kavanoz(p, h=0.105, rr=0.044, ic_renk="8a8578", kap=PIR, etk=None, cev=0., etw=0.062, yon=-90):
    """etiketli kavanoz; yon: etiketin baktığı yön (derece)"""
    with ic(p,(0,cev,0)):
        torna([(0,0),(rr*0.90,0),(rr,0.006),(rr,h*0.80),(rr*0.84,h*0.93),(rr*0.84,h),(0,h)],(0,0,0),cam2("b8cfc4",ic_renk),n=30); torna([(0,h+0.020),(rr*0.84,h+0.019),(rr*0.92,h+0.014),(rr*0.92,h-0.004),(rr*0.86,h-0.005)],(0,0,0),kap,n=30); [simit(rr*0.925,0.0011,(0,h+0.001+q*0.004,0),kap,n=30,m=5) for q in range(3)]
        if etk:
            a = math.radians(yon-cev)
            with ic((0,h*0.42,0),(0,90+yon-cev if False else yon+90-cev-0,0)): et("kav_"+etk,etw,(0,0,rr+0.0006),sil=rr+0.0006)
def teneke(p, ad, rr=0.082, h=0.175, cev=0., kapak=True, damla=None, kulp=True):
    with ic(p,(0,cev,0)):
        torna([(0,0),(rr,0),(rr+0.004,0.006),(rr,0.013),(rr,h-0.013),(rr+0.005,h-0.007),(rr+0.005,h),(rr-0.006,h),(rr-0.008,h-0.008),(rr-0.022,h-0.008),(rr-0.024,h),(0,h+0.001)],(0,0,0),CEL,n=40)
        a = ET[ad]; L = TAU*(rr+0.0006); hh = h*0.74; bm = bmesh.new(); n = 40; V = [[bm.verts.new((math.sin(TAU*i/n)*(rr+0.0007),h*0.13+hh*j,math.cos(TAU*i/n)*(rr+0.0007))) for i in range(n+1)] for j in (0,1)]
        for i in range(n): bm.faces.new((V[0][i],V[0][i+1],V[1][i+1],V[1][i]))
        o = ekle(bm,dok("etiket0.45","etiket",0.45,0.0001),eksen=0,ad="ten"); me = o.data; at = me.attributes.new("resuv",'FLOAT_VECTOR','POINT'); q = []
        for j in (0,1):
            for i in range(n+1): u = ((i/n*2.0+0.5)%1.0) if 0 < i < n else 0.5; q += [a[0]+(a[2]-a[0])*(abs(((i/n*2.0+0.5)%2.0)-1.0) if False else u),a[1]+(a[3]-a[1])*j,0.]
        at.data.foreach_set("vector",q)
        if kulp: boru([(-rr-0.004,h*0.86,0),(-rr-0.016,h*0.70,rr*0.5),(0,h*0.50,rr*1.22),(rr+0.016,h*0.70,rr*0.5),(rr+0.004,h*0.86,0)],0.0020,CEL,6); [torna([(0.010,0),(0.010,0.003),(0,0.005)],(s*(rr+0.001),h*0.86,0),CEL,(0,0,-s*90),12) for s in (-1,1)]
        if damla: boru([(rr*0.7,h+0.001,rr*0.45),(rr*0.92,h-0.004,rr*0.52),(rr*0.90,h*0.62,rr*0.50)],0.0065,z.duz(damla,0.30),8); torna([(0,0.0025),(rr*0.62,0.0022),(rr*0.70,0.0)],(0,h,0),z.duz(damla,0.28),n=30)
def yumak(p, renk, R0=0.105, kat=6, rr=0.0085, r=(0,0,0), tohum=3):
    """kablo kangalı: kat kat, düzensiz, bağı var"""
    q = random.Random(tohum)
    with ic(p,r):
        for k in range(kat):
            a0 = q.uniform(0,6); nk = [(math.cos(t)*(R0-0.006*(k%3)+0.004*math.sin(t*2+a0)),0.009+k*0.0125+0.004*math.sin(t*3+a0),math.sin(t)*(R0-0.006*(k%3)+0.004*math.cos(t*2+a0))) for t in [TAU*i/18 for i in range(18)]]; boru(nk,rr,z.duz(renk,0.42),8,adim=3,kapali=True)
        for a in (0.4,2.7): c_,s_ = math.cos(a)*R0*0.96,math.sin(a)*R0*0.96; hy = kat*0.0125; boru([(c_*1.16,hy/2,s_*1.16),(c_*1.05,hy+0.012,s_*1.05),(c_*0.88,hy+0.010,s_*0.88),(c_*0.80,hy/2,s_*0.80),(c_*0.90,0.0,s_*0.90)],0.0035,z.duz("d8d0bc",0.7),6,kapali=True)
        boru([(R0,0.012,0),(R0*1.25,0.010,0.03),(R0*1.45,0.009,-0.01)],rr,z.duz(renk,0.42),8)
def sarkan_kablo(y, zz, c):
    """raf önündeki çengele asılı kablo: tek parça, düzensiz beş sarım; sarımlar çengelde üst üste biner, dipte dağılır; ucu fişiyle sarkar"""
    q = random.Random(int(abs(zz)*1000)); mt = z.duz(c,0.42); KN = z.duz("a9adb0",0.36)
    kutu((0.007,0.052,0.024),(3.3985,y+0.026,zz),KN,pah=0.002); [vida((3.3945,y+0.026+a*0.016,zz),CEL,0.005,(0,0,90)) for a in (-1,1)]
    boru([(3.394,y+0.020,zz),(3.392,y-0.006,zz),(3.386,y-0.022,zz),(3.370,y-0.028,zz),(3.353,y-0.020,zz),(3.348,y-0.002,zz)],0.0046,KN,12)
    R_ = [q.uniform(0.084,0.128) for _ in range(6)]; W_ = [q.uniform(0.54,0.80) for _ in range(6)]; E_ = [q.uniform(-0.012,0.012) for _ in range(6)]; nk = []
    for i in range(5*18+4):
        t = TAU*i/18; k = int(i//18); u = (i%18)/18; u = u*u*(3-2*u); a = min(k,5); b = min(k+1,5); r_ = R_[a]*(1-u)+R_[b]*u; w_ = W_[a]*(1-u)+W_[b]*u; e_ = E_[a]*(1-u)+E_[b]*u; al = 0.5-0.5*math.cos(t)      # al: 0 çengelde, 1 dipte
        nk.append((3.362+0.0050*((k+u)%5)+0.010*al*math.sin(k*2.1+t),y-0.0185+0.0035*(k%2)-r_*2*al*(0.96+0.04*math.sin(t*2+k)),zz+math.sin(t)*r_*w_*(1-0.42*max(0,math.cos(t)))+e_*al))
    s_ = nk[-1]; nk += [(s_[0]-0.006,s_[1]-0.045,s_[2]+0.016),(s_[0]-0.008,s_[1]-0.100,s_[2]+0.010),(s_[0]-0.004,s_[1]-0.150,s_[2]+0.016)]
    boru(nk,0.0052,mt,9,adim=3); e = nk[-1]
    with ic(e,(0,0,180)): torna([(0,-0.006),(0.0062,-0.004),(0.0070,0.006),(0.0135,0.014),(0.0145,0.034),(0.0120,0.040),(0,0.040)],(0,0,0),z.duz("202124",0.55),n=22); [silindir(0.0022,0.018,(0,0.048,a*0.0062),KN,n=10) for a in (-1,1)]
def alt_raf(rn):
    Y = 0.265
    with ic((-3.50,Y,-1.15),(0,82,0)):       # kırmızı takım çantası
        levha([(-0.105,0),(0.105,0),(0.108,0.155),(-0.108,0.155)],0.46,(0,0,0),KIRMIZI,(0,-90,0),pah=0.008); levha([(-0.110,0.158),(0.110,0.158),(0.108,0.178),(0.052,0.215),(-0.052,0.215),(-0.108,0.178)],0.468,(0,0,0),KIRMIZI,(0,-90,0),pah=0.007); boru([(-0.10,0.212,0),(-0.095,0.252,0),(0.095,0.252,0),(0.10,0.212,0)],0.009,KRM,12); [kutu((0.030,0.012,0.022),(a*0.10,0.216,0),KRM,pah=0.003) for a in (-1,1)]
        for x in (-0.14,0.14): kutu((0.034,0.050,0.006),(x,0.156,0.112),KRM,pah=0.002); boru([(x-0.012,0.170,0.115),(x-0.012,0.145,0.121),(x+0.012,0.145,0.121),(x+0.012,0.170,0.115)],0.0026,KRM,8)
        [kutu((0.40,0.010,0.004),(0,0.045+q*0.045,0.1075),KIRMIZI,pah=0.002) for q in (0,1)]
    teneke((-3.64,Y,-0.40),"boya0",cev=60,damla="1f5a63"); teneke((-3.42,Y,-0.30),"boya2",cev=100); teneke((-3.62,Y,-0.16),"boya1",cev=75); teneke((-3.63,Y+0.176,-0.30),"boya2",cev=84,kulp=False)
    with ic((-3.40,Y,-0.10),(90,0,20)): silindir(0.012,0.14,(0,0.05,-0.012),KYA,(0,0,90),14); kutu((0.06,0.05,0.016),(0.095,0.05,-0.012),z.duz("b8b2a2",0.4),pah=0.002); [kutu((0.034,0.007,0.013),(0.140,0.028+q*0.0088,-0.012),z.duz("2a2420",0.9),pah=0.002) for q in range(6)]
    yumak((-3.42,Y,0.42),"1c1d20",0.125,8,0.0095,tohum=5); yumak((-3.44,Y+0.102,0.42),"b83a22",0.100,4,0.0085,(0,40,2),tohum=8)
    # tahta sandık: içinde boru, çubuk, kumaş
    with ic((-3.56,Y,0.93),(0,92,0)):
        for s in (-1,1): [kutu((0.44,0.062,0.012),(0,0.035+q*0.072,s*0.135),CAMAG,pah=0.003) for q in range(3)]; [kutu((0.012,0.062,0.258),(s*0.214,0.035+q*0.072,0),CAMAG,pah=0.003) for q in range(3)]; [kutu((0.034,0.215,0.012),(s*0.195,0.108,t*0.147),CAMAG,pah=0.003) for t in (-1,1)]
        kutu((0.42,0.010,0.258),(0,0.012,0),CAMAG,pah=0); 
        for i in range(9): x,zz = rn.uniform(-.17,.17),rn.uniform(-.09,.09); boru([(x,0.02,zz),(x+rn.uniform(-.05,.05),rn.uniform(.24,.34),zz+rn.uniform(-.04,.04))],rn.uniform(.007,.014),[BAK,GRI,CEL,KYA,DEM][i%5],10,False)
        et("koli_boru",0.15,(0.0,0.108,0.1495),h=0.056)
    for i,(e,c,k_) in enumerate((("VİDA","8f8a80",PIR),("SOMUN","a5916a",KIRMIZI),("PUL","9aa0a4",CEL),("YAY","70706c",PETROL),("BİLYE","b8bcc0",PIR),("RONDELA","8a7a58",CEL),("FİŞ","d8d0bc",KIRMIZI))):
        kavanoz((-3.70+0.105*(i%3)+0.03*(i//3%2),Y,1.26+0.112*(i//3)+0.02*(i%2)),0.105,0.045,c,k_,e,rn.uniform(-14,14),yon=90)
    # rulo muşamba ve eski gazeteler
    with ic((-3.86,Y+0.055,-0.1),(90,0,0)): torna([(0.030,-0.55),(0.052,-0.55),(0.054,-0.54),(0.054,0.54),(0.052,0.55),(0.030,0.55)],(0,0,0),bez("6a7058"),n=30); [simit(0.056,0.003,(0,q,0),z.duz("7a5a34",0.9),n=28,m=6) for q in (-0.3,0.3)]
    for i in range(6): kutu((0.24,0.011,0.30),(-3.52,Y+0.006+i*0.0115,-0.68+0),z.duz(["cfc6ae","bdb399","d8d0ba"][i%3],0.9),(0,rn.uniform(-7,7),0),0.002)
def ust_ufak(rn):
    """tezgâh üstü: oyun eşyaları x -3,4, z -1,45 / -0,75 / 0 / 0,75 / 1,45: çevreleri boş. Lambanın altında çalışma öbeği"""
    Y = 0.9005
    # kalem–fırça kutuları (duvar dibi)
    for zz,mt,rnk in ((-1.63,KREM,0),(1.18,PETROL,1)):
        with ic((-3.86,Y,zz)):
            torna([(0,0),(0.042,0),(0.044,0.004),(0.044,0.10),(0.040,0.10),(0.040,0.006),(0,0.006)],(0,0,0),mt,n=30)
            for k in range(7): x,q = rn.uniform(-.02,.02),rn.uniform(-.02,.02); L = rn.uniform(.15,.21); boru([(x,0.01,q),(x*2.6,L,q*2.6)],[0.0045,0.004,0.006][k%3],[KYA,CEL,KIRMIZI,z.duz("d8b030",0.4),z.duz("2a5a8a",0.4)][k%5],8,False); (torna([(0.004,0),(0.010,0.008),(0.011,0.03),(0.004,0.045),(0,0.046)],(x*2.6,L-0.004,q*2.6),z.duz("8a6a3a",0.9),n=14) if k%3 == 0 else None)
    # ---- açık devre: ahşap tabla üstünde lambalı radyo şasisi (z 0,36)
    with ic((-3.50,Y,0.365),(0,84,0)):
        kutu((0.30,0.014,0.20),(0,0.007,0),CAMAG,pah=0.003); kutu((0.24,0.034,0.135),(0,0.031,-0.012),z.metal("9a9c98",0.36),pah=0.004)
        for i,x in enumerate((-0.085,-0.030,0.025)):      # radyo lambaları: hafif kor
            torna([(0,0.048),(0.013,0.048),(0.013,0.056),(0.0115,0.058)],(x,0,-0.030),BAKALIT,n=20); torna([(0.0115,0.056),(0.0145,0.066),(0.0145,0.092),(0.010,0.104),(0.004,0.108),(0,0.113)],(x,0,-0.030),z.cam("6e5a3a"),n=22); torna([(0.0148,0.071),(0.0149,0.072),(0.0149,0.078),(0.0148,0.079)],(x,0,-0.030),z.isikli("ff9a3c",3.0,"ffd0a0"),n=22)
        with ic((0.082,0.048,-0.028)): kutu((0.052,0.046,0.044),(0,0.023,0),KARA,pah=0.004); [kutu((0.056,0.005,0.048),(0,q,0),DEM,pah=0.001) for q in (0.006,0.040)]; torna([(0.017,-0.024),(0.023,-0.024),(0.023,0.024),(0.017,0.024)],(0,0.023,0),BAK,(90,0,0),24,kapali=True)
        rk = ["b82a22","2a5a8a","d8b030","2f7a44","e6dfc9","1c1d20"]
        for i in range(13):     # dirençler ve teller
            x,q = -0.105+i*0.0175,0.052+0.006*(i%2); torna([(0,-0.009),(0.0030,-0.009),(0.0036,-0.007),(0.0028,-0.003),(0.0028,0.003),(0.0036,0.007),(0.0030,0.009),(0,0.009)],(x,0.030+0.006*(i%3),q+0.012),z.duz(["b08a5a","6a3a2a","3a5a6a"][i%3],0.4),(0,0,90 if i%2 else 70),12)
            boru([(x,0.030,q+0.006),(x+rn.uniform(-.02,.02),0.058+rn.uniform(0,.02),0.030),(x+rn.uniform(-.05,.05),0.049,-0.010+rn.uniform(-.02,.02))],0.0014,z.duz(rk[i%6],0.4),6)
        for i in range(4): boru([(-0.10+i*0.055,0.016,0.075),(-0.12+i*0.07,0.030,0.11),(-0.16+i*0.09,0.006,0.135+0.01*i),(-0.18+i*0.12,0.0035,0.165)],0.0019,z.duz(rk[(i*2+1)%6],0.4),6)
    # havya + altlık (yaylı), lehim makarası
    with ic((-3.32,Y,0.215),(0,152,0)):
        kutu((0.115,0.012,0.080),(0,0.006,0),KARA,pah=0.004); kutu((0.050,0.010,0.046),(-0.028,0.016,0),z.duz("c8a13a",0.95,ol=200.),pah=0.003); sarmal(0.0155,0.0016,0.085,9,(0.030,0.058,0),KRM,6,16)
        with ic((0.030,0.060,0),(0,0,-8)): torna([(0,-0.050),(0.0022,-0.048),(0.0036,-0.034),(0.0036,0.030),(0.0085,0.034),(0.0105,0.042),(0.0125,0.060),(0.0130,0.125),(0.0095,0.150),(0.0045,0.154),(0,0.155)],(0,0,0),KRM,n=18); torna([(0.0128,0.050),(0.0142,0.052),(0.0145,0.090),(0.0130,0.122),(0.0098,0.147)],(0,0,0),z.duz("b8301f",0.35),n=20); pass
    boru([(-3.366,1.112,0.190),(-3.378,1.152,0.190),(-3.430,1.168,0.186),(-3.530,1.075,0.182),(-3.640,0.945,0.180),(-3.740,0.9045,0.182),(-3.860,0.9045,0.186),(-3.925,0.930,0.186),(-3.950,1.000,0.180)],0.0035,KAUCUK,8)
    with ic((-3.998,1.030,0.180),(0,90,0)): kutu((0.086,0.086,0.012),(0,0,0.006),PORSELEN,pah=0.004,seg=3); torna([(0.030,0),(0.030,0.004),(0.022,0.004),(0.020,-0.004),(0,-0.004)],(0,0,0.012),PORSELEN,(90,0,0),28); torna([(0,0),(0.019,0.001),(0.020,0.020),(0.013,0.036),(0,0.037)],(0,0,0.013),KAUCUK,(90,0,0),24)
    with ic((-3.215,Y,0.415),(0,20,0)): [torna([(0.004,q),(0.021,q),(0.021,q+0.0025),(0.004,q+0.0025)],(0,0,0),z.duz("2a5a8a",0.4),n=26) for q in (0.,0.026)]; torna([(0.013+0.0008*(i%2),0.003+i*0.0016) for i in range(15)],(0,0,0),z.metal("b8bcc0",0.28),n=26); boru([(0.013,0.014,0),(0.030,0.012,0.012),(0.050,0.002,0.004),(0.062,0.0018,-0.018)],0.0009,z.metal("b8bcc0",0.28),5)
    # büyüteç: mafsallı kol, halka
    with ic((-3.82,Y,0.17)):
        torna([(0,0),(0.052,0),(0.054,0.006),(0.050,0.016),(0.014,0.022),(0.010,0.030),(0,0.030)],(0,0,0),YESIL,n=36); boru([(0,0.02,0),(0.012,0.20,0.004)],0.0055,KRM,10,False); kure(0.011,(0.012,0.205,0.004),PIR,n=14); boru([(0.012,0.205,0.004),(0.150,0.290,0.075)],0.0050,KRM,10,False); kure(0.011,(0.150,0.290,0.075),PIR,n=14)
        with ic((0.215,0.262,0.115),(24,10,-14)): torna([(0.056,-0.007),(0.064,-0.007),(0.066,0.0),(0.064,0.007),(0.056,0.007)],(0,0,0),KARA,n=44,kapali=True); torna([(0,0.004),(0.03,0.0032),(0.057,0.0)],(0,0,0),z.duz("93aeb0",0.03,gur=0.03,kir=0.,kab=0.),n=40)
        boru([(0.150,0.290,0.075),(0.176,0.284,0.090)],0.0045,KRM,10,False)
    # eskiz, defter, kurşun kalem, vidalar, pense
    et("pizza",0.408,(-2.80,0.0446,-0.429),(-90,18,0),puruz=0.8)
    et("eskiz",0.300,(-3.235,Y+0.0016,-0.335),(-90,0,0) if False else (-90,78,0),dalga=0.0010,puruz=0.85); et("defter",0.150,(-3.62,Y+0.0125,-0.40),(-90,64,0),puruz=0.85,kv=0.006); 
    with ic((-3.62,Y,-0.40),(0,64,0)): kutu((0.156,0.011,0.192),(0,0.0055,0),z.duz("3a2a22",0.5),pah=0.003); [simit(0.0055,0.0011,(-0.074+0.0,0.012,-0.085+i*0.0145),KRM,(90,0,0),12,5) for i in range(13)]
    boru([(-3.29,Y+0.0052,-0.28),(-3.18,Y+0.0052,-0.395)],0.0040,z.duz("d8a020",0.35),6,False); torna([(0.0040,0),(0.0012,0.014),(0,0.016)],(-3.18,Y+0.0052,-0.395),z.duz("d8b88a",0.8),(90,136,0),8)
    for i in range(16):
        x,q = -3.18+rn.uniform(-.09,.06),0.60+rn.uniform(-.07,.045) 
        with ic((x,Y+0.0042,q),(90,rn.uniform(0,360),0)): torna([(0,-0.012),(0.0018,-0.010),(0.0018,0.0),(0.0042,0.001),(0.0042,0.0035),(0.0024,0.0048),(0,0.0048)],(0,0,0),[CEL,PIR][i%3 == 0],n=10)
    for i in range(5): torna([(0.0035,0),(0.0075,0),(0.0075,0.0014),(0.0035,0.0014)],(-3.20+rn.uniform(-.09,.05),Y,0.56+rn.uniform(-.06,.05)),CEL,n=18,kapali=True)
    pense((-3.27,Y+0.006,0.545),(90,0,62),0.80)
    # çay: ince belli, tabak, kaşık (oyuncuya yakın)
    cay((-3.175,Y,-0.115)); 
    # küçük çekmeceli dolap (duvar dibi, sağ): etiketli 4×3
    with ic((-3.845,Y,-1.13),(0,90,0)):
        kutu((0.34,0.245,0.150),(0,0.1225,0),PETROL,pah=0.004)
        ad = ["VİDA","SOMUN","PUL","RONDELA","KLEMENS","YAY","LEHİM","DİRENÇ","CIVATA","BİLYE","PABUÇ","FİŞ"]
        for i in range(12):
            x,y = -0.1225+0.0817*(i%4),0.045+0.076*(i//4); a = 0.022 if i in (2,9) else 0.; kutu((0.076,0.070,0.012),(x,y,0.077+a),KREM,pah=0.003); et("kav_"+ad[i],0.050,(x,y+0.010,0.0834+a)); torna([(0.005,0),(0.004,0.006),(0.007,0.010),(0,0.012)],(x,y-0.020,0.083+a),PIR,(90,0,0),14)
            if a: kutu((0.070,0.060,0.03),(x,y,0.066),KREM,pah=0.001)
    # duvar dibi: yağdanlık, bez, çuval ipi makarası, eski çalar saat
    with ic((-3.80,Y,-0.52)): torna([(0,0),(0.046,0),(0.048,0.006),(0.044,0.050),(0.020,0.078),(0.012,0.084),(0.012,0.092),(0,0.092)],(0,0,0),z.boyali("2c5b44",0.35,1.0),n=30); boru([(0,0.09,0),(0.006,0.13,0.0),(0.05,0.19,0.01),(0.085,0.215,0.015)],0.0035,PIR,10); boru([(-0.012,0.085,0),(-0.055,0.075,0),(-0.058,0.03,0),(-0.046,0.012,0)],0.0035,PIR,8)
    with ic((-3.83,Y,0.98),(0,76,0)):
        torna([(0,-0.030),(0.052,-0.030),(0.058,-0.024),(0.058,0.024),(0.052,0.030),(0.049,0.026),(0.049,0.024)],(0,0.068,0),KIRMIZI,(90,0,0),40); torna([(0,0.0245),(0.049,0.0245)],(0,0.068,0),z.duz("efe6cc",0.35,gur=0.04,kir=0.1),(90,0,0),36); [kutu((0.0022,0.007,0.0012),(math.sin(TAU*i/12)*0.041,0.068+math.cos(TAU*i/12)*0.041,0.0252),KARA,(0,0,-30*i),0) for i in range(12)]; kutu((0.0030,0.030,0.0012),(-0.008,0.078,0.0256),KARA,(0,0,40),0); kutu((0.0022,0.038,0.0012),(0.013,0.080,0.0260),KARA,(0,0,-52),0)
        for s in (-1,1): kure(0.021,(s*0.030,0.137,0),PIR,s=(1,0.75,1),n=22); boru([(s*0.030,0.118,0),(s*0.026,0.135,0)],0.003,CEL,8,False); boru([(s*0.034,0.018,0),(s*0.044,0.0,0.004)],0.005,PIR,10,False)
        boru([(-0.020,0.148,0),(-0.012,0.166,0),(0.012,0.166,0),(0.020,0.148,0)],0.003,CEL,8); boru([(0,0.128,0),(0,0.150,0)],0.0025,CEL,8,False)
def cay(p, k=1.22):
    """ince belli bardak: çay ağızdan iki santim aşağıda, üstünde boş cam halkası; kırmızı benekli porselen tabak, kaşık"""
    CY,CK,AG = z.duz("a8380e",0.06,gur=0.10,kir=0.,kab=0.),z.duz("5e1706",0.05,gur=0.05,kir=0.,kab=0.),z.duz("d9b48c",0.05,gur=0.02,kir=0.,kab=0.)
    with ic(p):
        torna([(a*k,b*k) for a,b in ((0,0.003),(0.026,0.003),(0.040,0.007),(0.0500,0.0125),(0.0508,0.0142),(0.0495,0.0148),(0.039,0.0100),(0.026,0.0065),(0,0.0065))],(0,0,0),PORSELEN,n=44); torna([(a*k,b*k) for a,b in ((0.0425,0.0117),(0.0470,0.0139),(0.0472,0.0146),(0.0423,0.0124))],(0,0,0),z.duz("b3251c",0.2,gur=0.03,kir=0.1),n=44)
        BR = [(0,0.0075),(0.0150,0.0075),(0.0185,0.0095),(0.0200,0.0150),(0.0190,0.0240),(0.0165,0.0360),(0.0162,0.0420),(0.0180,0.0530),(0.0207,0.0640),(0.0220,0.0740),(0.0227,0.0830)]
        torna([(a*k,b*k) for a,b in BR],(0,0,0),CY,n=36); torna([(0,0.0824*k),(0.0219*k,0.0824*k)],(0,0,0),CK,n=32)      # çay bir parmak pay bırakılıp ağzına kadar dolu
        torna([(a*k,b*k) for a,b in ((0.0227,0.0828),(0.0231,0.0880),(0.0228,0.0896),(0.0220,0.0890),(0.0217,0.0826))],(0,0,0),AG,n=36)
        for t_,w_ in ((0.55,0.0016),(1.05,0.0008),(2.9,0.0010)): boru([(math.cos(t_)*(a+0.0004)*k,b*k,math.sin(t_)*(a+0.0004)*k) for a,b in BR[3:]],w_*k,z.duz("f0b98a",0.08,gur=0.,kir=0.,kab=0.),6)      # camın dik parıltısı
        boru([(0.034*k,0.0125*k,0.016*k),(0.050*k,0.0168*k,0.028*k),(0.082*k,0.0060*k,0.046*k)],0.0015*k,KRM,8); kure(0.0072*k,(0.031*k,0.0122*k,0.0142*k),KRM,s=(1.4,0.35,1),n=14); [kutu((0.0115*k,0.0095*k,0.0115*k),(q*k,0.0145*k,w*k),z.duz("f2eee2",0.7,gur=0.03,kir=0.1),(0,e,0),0.0012) for q,w,e in ((-0.031,0.014,20),(-0.027,0.0275,65))]
def pense(p, r, k=1.):
    with ic(p,r):
        for s in (-1,1):
            levha([(s*a*k,b*k) for a,b in ((0.0,-0.004),(0.013,-0.006),(0.015,0.010),(0.010,0.030),(0.006,0.052),(0.0012,0.054),(0.001,0.012))][::s],0.009*k,(0,0,0),CEL,pah=0.0012*k); boru([(s*0.008*k,-0.004*k,0),(s*0.017*k,-0.030*k,0),(s*0.021*k,-0.070*k,0),(s*0.013*k,-0.112*k,0)],0.0062*k,z.duz("c8541c",0.35),10)
        torna([(0,-0.007*k),(0.009*k,-0.006*k),(0.009*k,0.006*k),(0,0.007*k)],(0,0.002*k,0),CEL,(90,0,0),20)
def anahtar(p, r, L):
    """kombine anahtar (y boyunca, ağzı yukarıda)"""
    k = L/0.20
    with ic(p,r):
        levha([(-.0055*k,-.075*k),(.0055*k,-.075*k),(.0050*k,.070*k),(-.0050*k,.070*k)],0.0045*k,(0,0,0),KRM,pah=0.0014*k); levha([(-.006*k,.066*k),(.006*k,.066*k),(.0155*k,.080*k),(.0165*k,.094*k),(.0115*k,.108*k),(.0068*k,.104*k),(.0072*k,.088*k),(0,.083*k),(-.0072*k,.088*k),(-.0068*k,.104*k),(-.0115*k,.108*k),(-.0165*k,.094*k),(-.0155*k,.080*k)],0.0060*k,(0,0,0),KRM,pah=0.001*k); torna([(0.0078*k,-0.0035*k),(0.0142*k,-0.0035*k),(0.0148*k,0),(0.0142*k,0.0035*k),(0.0078*k,0.0035*k)],(0,-.086*k,0),KRM,(90,0,0),26,kapali=True)
def tornavida(p, r, renk, L=0.20, yil=False):
    with ic(p,r): torna([(0,L*0.50),(0.009,L*0.50),(0.0135,L*0.46),(0.0125,L*0.34),(0.0140,L*0.20),(0.0125,L*0.06),(0.0070,L*0.02),(0.0055,0)],(0,0,0),z.duz(renk,0.28,ol=30.),n=20); torna([(0.0034,0.004),(0.0034,-L*0.46),(0.0022,-L*0.50),(0,-L*0.50)],(0,0,0),KRM,n=12); [boru([(math.cos(t)*0.0126,L*0.08,math.sin(t)*0.0126),(math.cos(t)*0.0130,L*0.42,math.sin(t)*0.0130)],0.0016,z.duz("1c1d20",0.4),5,False) for t in (0.4,1.65,2.9,4.2,5.4)]
def takim_panosu():
    """delikli sunta, takımların boyalı silueti, kancalar. Eski alet panosunun yerine; mantar panonun altında (y 1,08–2,16)"""
    grup("esya_sol"); SI = z.duz("80603a",0.85,gur=0.05,kir=0.3)      # sunta renginin koyusu: açık siluet aletin çevresinde kesik kâğıt payı gibi duruyordu
    with ic((-3.990,1.615,-0.02),(0,90,0)):
        wP,hP = 1.94,1.00; kutu((wP,hP,0.012),(0,0,0.012),pegboard(),pah=0.001,eksen=0)
        for s in (-1,1): kutu((wP+0.07,0.042,0.026),(0,s*(hP/2+0.012),0.016),KOYUT,pah=0.005,eksen=0); kutu((0.042,hP-0.018,0.026),(s*(wP/2+0.013),0,0.016),KOYUT,pah=0.005,eksen=1)
        [vida((a*(wP/2+0.012),b*(hP/2+0.012),0.029),CEL,0.007,(90,0,0)) for a in (-1,1) for b in (-1,1)]
        Z0 = 0.0185; ZT = 0.036
        def kanca(x,y): boru([(x,y+0.012,Z0),(x,y,Z0+0.003),(x,y-0.004,Z0+0.026),(x,y+0.008,Z0+0.034)],0.0022,KRM,7)
        def siluet(n_, p, one=0.): levha(n_,0.0006,(p[0],p[1],Z0+0.0003-one),SI,pah=0)      # one: ic'in z'si (yoksa siluet aletin ÖNÜNE düşer)
        # --- soldan sağa (yerel x = -z): çekiç, tornavidalar, anahtarlar, pense, testere, matkap, gönye, işkence, şerit metre
        with ic((-0.82,0.10,ZT)):      # çekiç
            siluet([(-.075,.150),(.082,.150),(.082,.214),(.020,.214),(.020,.140),(.024,-.170),(-.018,-.170),(-.014,.140),(-.075,.170)],(0,0),ZT); torna([(0,-0.158),(0.013,-0.158),(0.0165,-0.150),(0.0155,-0.05),(0.0115,0.06),(0.0105,0.19),(0,0.19)],(0,0,0),CAMAG,n=22,eksen=1); torna([(0,-0.030),(0.0185,-0.030),(0.0205,-0.026),(0.0205,-0.012),(0.0145,-0.006),(0.0145,0.030),(0.016,0.034)],(0.046,0.180,0),CEL,(0,0,90),26); levha([(-.030,-.016),(.018,-.015),(.018,.015),(-.030,.012),(-.058,-.004),(-.074,-.024),(-.071,-.030),(-.052,-.017)],0.024,(0,0.180,0),CEL,pah=0.004); kanca(-0.022,0.150-0.0)
        for i,(c,L) in enumerate((("c23a28",0.25),("d8a020",0.22),("2a6a8a",0.20),("2f7a44",0.17),("c23a28",0.15))):
            x = -0.665+i*0.052; tornavida((x,0.300-L*0.05,ZT+0.004),(0,0,0),c,L); 
        kutu((0.27,0.016,0.034),(-0.561,0.300,Z0+0.017),CAMAG,pah=0.003)
        for i in range(7): L = 0.250-i*0.021; x = -0.655+i*0.045; anahtar((x,0.045-(0.250-L)*0.45,ZT-0.008),(0,0,0),L); kanca(x,0.045-(0.250-L)*0.45+L*0.40)
        kutu((0.33,0.012,0.010),(-0.52,-0.110,Z0+0.006),CAMAG,pah=0.002)
        for i,(cx,k) in enumerate(((-0.255,1.35),(-0.145,1.10))): siluet([(a*k,b*k) for a,b in ((-.030,-.118),(-.028,.0),(-.010,.060),(.010,.060),(.028,.0),(.030,-.118))],(cx,0.335)); pense((cx,0.335,ZT-0.004),(0,0,0),k); kanca(cx,0.335+0.004)
        # el testeresi
        with ic((0.235,0.330,ZT-0.012),(0,0,-6)):
            siluet([(-.268,-.024),(.150,-.092),(.222,-.090),(.244,-.050),(.234,.010),(.244,.060),(.205,.078),(.170,.062),(-.262,.034)],(0,0),ZT-0.012); levha([(-.255,-.012)]+[(-.255+j*0.0105,-.0125-(j*0.0105)*0.118-(0.0055 if j%2 else 0)) for j in range(1,40)]+[(.165,.050),(-.250,.022)],0.0012,(0,0,0.004),z.metal("b4b8ba",0.26),pah=0); levha([(.120,-.066),(.150,-.082),(.215,-.078),(.232,-.052),(.222,.020),(.232,.058),(.205,.066),(.180,.050),(.135,.056),(.124,.020)],0.020,(0,0,0.004),CAMAG,pah=0.005); levha([(.158,-.050),(.190,-.052),(.198,-.036),(.194,.018),(.180,.030),(.162,.022)],0.0215,(0,0,0.004),KARA,pah=0.001); [vida((a,b,0.0145),PIR,0.006,(90,0,0)) for a,b in ((.145,-.055),(.150,.038),(.140,-.010))]
        kanca(0.05,0.352); kanca(0.36,0.340)
        # kollu el matkabı
        with ic((0.62,0.255,ZT+0.012),(0,0,0)):
            siluet([(-.012,-.196),(.012,-.196),(.022,-.075),(.052,-.030),(.056,.012),(.040,.048),(.028,.110),(.028,.206),(-.028,.206),(-.028,.110),(-.040,.048),(-.056,.012),(-.052,-.030),(-.022,-.075)],(0,0),ZT+0.012) ; torna([(0,-0.190),(0.0022,-0.188),(0.0022,-0.125),(0.010,-0.120),(0.014,-0.100),(0.014,-0.078),(0.008,-0.070),(0.007,0.095),(0.013,0.105),(0.019,0.135),(0.020,0.175),(0.014,0.195),(0,0.198)],(0,0,0),CEL,n=26); torna([(0.013,0.106),(0.0192,0.136),(0.0202,0.176),(0.0142,0.196),(0,0.1985)],(0,0,0),CAMAG,n=26)
            torna([(0.008,-0.005),(0.040,-0.005),(0.048,-0.003),(0.050,0.0),(0.048,0.003),(0.040,0.005),(0.008,0.005)],(0.0,0.0,0.020),z.boyali("a8211f",0.32,0.8),(90,0,0),40,kapali=True); [kutu((0.0035,0.0075,0.009),(math.cos(TAU*j/36)*0.050,math.sin(TAU*j/36)*0.050,0.020),CEL,(0,0,10*j),0.0006,1) for j in range(36)]; torna([(0,-0.008),(0.013,-0.007),(0.015,0.008),(0,0.009)],(0,-0.052,0.010),PIR,n=18); boru([(0,0,0.026),(0.030,0.034,0.032),(0.052,0.058,0.034)],0.0045,KRM,10); torna([(0,0),(0.0095,0.002),(0.0110,0.022),(0.0085,0.036),(0,0.037)],(0.052,0.058,0.034),CAMAG,(90,0,0),18); kanca(0,0.10)
        # gönye
        with ic((0.845,0.300,ZT-0.012)): levha([(-.070,.150),(-.045,.150),(-.045,-.115),(.085,-.115),(.085,-.140),(-.070,-.140)],0.0020,(0,0,0),z.metal("b4b8ba",0.26),pah=0); kutu((0.030,0.155,0.016),(-0.060,0.078,0),CAMAG,pah=0.003); [kutu((0.0007,0.006 if j%5 else 0.011,0.0004),(-.040+j*0.0060,-.120,0.0012),KARA,pah=0) for j in range(20)]; kanca(-0.055,0.145)
        # işkence (C), rulo tel, şerit metre, ip yumağı: alt sıra
        with ic((0.00,-0.02,ZT)): levha([(-.055,.080),(.050,.080),(.058,.070),(.058,.055),(.040,.050),(-.030,.050),(-.034,.040),(-.034,-.060),(-.028,-.070),(.022,-.070),(.022,-.092),(-.050,-.092),(-.060,-.080),(-.062,.070)],0.018,(0,0,0),z.boyali("26539a",0.35,0.8),pah=0.004); silindir(0.0065,0.16,(0.044,-0.005+0.028+0.03,0),CEL,(0,0,0),14) if False else None; torna([(0,-0.045),(0.012,-0.045),(0.012,-0.038),(0.0060,-0.036),(0.0060,0.075),(0,0.075)],(0.044-0.032,-0.115+0.02,0),CEL,(180,0,0) if False else (0,0,0),14); boru([(-0.018,-0.158,0),(0.042,-0.158,0)],0.0035,KRM,8,False)
        kanca(0.0,0.052)
        for i,(x,mt) in enumerate(((0.165,BAK),(0.295,z.duz("b82a22",0.4)),(0.425,z.duz("2a5a8a",0.4)))):
            with ic((x,0.020,Z0+0.026),(90,0,0)): [torna([(0.010,q),(0.050,q),(0.050,q+0.003),(0.010,q+0.003)],(0,0,0),CAMAG if i else KARA,n=34) for q in (-0.018,0.016)]; torna([(0.036+0.0012*(j%2),-0.015+j*0.0024) for j in range(14)],(0,0,0),mt,n=34); torna([(0,0.028),(0.008,0.026),(0.008,0.0),(0,0)],(0,0,0),CEL,n=14)
        with ic((0.575,-0.050,Z0+0.022)): torna([(0,-0.016),(0.036,-0.016),(0.040,-0.011),(0.040,0.011),(0.036,0.016),(0,0.016)],(0,0,0),SARI,(90,0,0),36); torna([(0,0),(0.020,0),(0.018,0.003),(0,0.004)],(0,0,0.0165),KARA,(90,0,0),26); kutu((0.0025,0.10,0.014),(0.039,-0.055,0),z.duz("e8d890",0.4),pah=0); kutu((0.004,0.006,0.016),(0.036,-0.107,0),CEL,pah=0)
        kanca(0.575,0.0)
        # raf: küçük boyalar, yapıştırıcı
        kutu((0.62,0.016,0.090),(0.62,-0.345,Z0+0.045),CAMAG,pah=0.003,eksen=0); [levha([(0,0),(0.075,0),(0.070,-0.012),(0.012,-0.060),(0,-0.062)],0.012,(q,-0.353,Z0),CAMAG,(0,-90,0),pah=0.002) for q in (0.38,0.86)]
        for i,(x,c,h_) in enumerate(((0.36,"b82a22",0.075),(0.43,"d8a020",0.075),(0.50,"2a5a8a",0.075),(0.58,"e6dfc9",0.095),(0.67,"2f7a44",0.065),(0.755,"8a5a2a",0.085),(0.845,"1c1d20",0.075))):
            with ic((x,-0.337,Z0+0.044)): rr = 0.028 if i%2 == 0 else 0.024; torna([(0,0),(rr,0),(rr+0.001,0.003),(rr,h_*0.80),(rr*0.72,h_*0.92),(rr*0.72,h_),(0,h_)],(0,0,0),z.duz(c,0.35),n=26); torna([(rr*0.80,h_*0.90),(rr*0.80,h_*1.12),(rr*0.70,h_*1.15),(0,h_*1.15)],(0,0,0),[CEL,KARA][i%2],n=22)
        # sol alt: kemer, eğeler
        for i in range(4): L = 0.20-0.02*i; x = -0.86+i*0.038; torna([(0,-L*0.5),(0.0055,-L*0.5),(0.0065,0.0),(0.0030,0.010),(0,0.010)],(x,-0.255,ZT-0.008),z.metal("6a6c6c",0.55),n=6); torna([(0,0),(0.010,0.004),(0.0125,0.030),(0.0105,0.070),(0,0.076)],(x,-0.250,ZT-0.008),CAMAG,n=18); kanca(x,-0.215)
        eldiven((-0.585,-0.295,Z0+0.014),(0,0,-5),"b8894a"); eldiven((-0.520,-0.302,Z0+0.040),(-4,180,-7),"c2935a"); kanca(-0.555,-0.222)
def mantar_pano():
    """mantar pano: çerçeve, iğneler, ipler esya_sol'da; kâğıtlar afis grubunda (yazı dokuda)"""
    grup("esya_sol")
    with ic((-3.990,2.62,0),(0,90,0)):
        kutu((2.72,0.64,0.016),(0,0,0.008),y2.mantar2(),pah=0.002)
        for y in (-0.338,0.338): kutu((2.80,0.046,0.032),(0,y,0.014),CAMAG,pah=0.007,seg=3,eksen=0)
        for x in (-1.378,1.378): kutu((0.046,0.632,0.032),(x,0,0.014),CAMAG,pah=0.007,seg=3,eksen=1)
        [vida((a*1.378,b*0.338,0.030),PIR,0.007,(90,0,0)) for a in (-1,1) for b in (-1,1)]
    # (not no, x, y, genişlik, açı): kenardan taşmaz
    N = [(4,-1.200,0.015,0.250,-3),(0,-0.905,0.165,0.275,4),(5,-0.890,-0.140,0.300,-5),(1,-0.520,0.020,0.420,2),(3,-0.170,0.165,0.240,-6),(9,-0.165,-0.145,0.255,5),(6,0.205,0.135,0.430,-2),(7,0.115,-0.185,0.250,4),(2,0.425,-0.170,0.305,-3),(8,0.660,0.110,0.300,3)]
    oran = {0:360/420,1:560/640,2:330/460,3:330/340,4:500/380,5:340/440,6:360/560,7:250/330,8:430/420,9:300/330}; ig = {}
    with ic((-3.990,2.62,0),(0,90,0)):
        for k,(n_,x,y,w,a) in enumerate(N):
            if not w: continue
            h = w*oran[n_]; grup("afis"); yaprak(w,h,(x,y,0.0185+0.0016*(k%4)),dok("not%d"%n_,"not%d"%n_,0.85),(0,0,a),kv=0.010+0.006*(k%3),kose=0.018*(k%2),n=10,dalga=0.0012,tohum=k)
            grup("esya_sol"); q = (x-math.sin(math.radians(a))*(h*0.5-0.010),y+math.cos(math.radians(a))*(h*0.5-0.010),0.020+0.0016*(k%4)); ig[n_] = q; igne(q,k)
        # sağ yarı: kartpostal, gazete kesiği, takas makbuzu, kablo numunesi
        grup("afis"); et_ = [("dergi1",0.935,0.060,0.205,-4),("dergi0",1.205,0.030,0.215,3)]
        for ad,x,y,w,a in et_: et(ad,w,(x,y,0.0195),(0,0,a),kv=0.010)
        grup("esya_sol"); igne((0.944,0.183,0.021),3); igne((1.198,0.160,0.021),5)
        ip = z.duz("a81820",0.7)
        ara = (0.462,0.296,0.020); igne(ara,1)      # ip kâğıtların ÜST kenarından geçer: yazıların üstünden geçmesin
        yol_ = [ig[0],ig[1],ig[3],ig[6],ara,ig[8]]
        for a,b in zip(yol_,yol_[1:]): A,B = Vector(a)+Vector((0,0,.012)),Vector(b)+Vector((0,0,.012)); o = (A+B)/2; o.y -= 0.005; boru([A,o,B],0.0018,ip,6)
    GN = z.duz("b08a52",0.42,gur=0.16)
    with ic((-3.990,1.90,1.50),(0,90,0)):
        torna([(0,0),(0.0035,0),(0.0035,0.026),(0.009,0.028),(0.009,0.031),(0,0.032)],(0,0,0),CEL,(90,0,0),14)
        with ic((0,0,0),(0,0,2.0)): kutu((0.046,0.74,0.005),(0,-0.345,0.0055),GN,pah=0.0015,eksen=1); kutu((0.30,0.044,0.010),(0,-0.722,0.0085),CAMAG,pah=0.003,eksen=0); [vida((a*0.012,-0.722,0.0138),PIR,0.0045,(90,0,0)) for a in (-1,1)]
    with ic((-3.990,1.80,1.235),(0,90,0)):      # 30–60 gönye, kendi çivisinde
        torna([(0,0),(0.0035,0),(0.0035,0.020),(0.009,0.022),(0.009,0.025),(0,0.026)],(-0.070,-0.140,0),CEL,(90,0,0),14); GS = z.duz("c79a3e",0.22,gur=0.12)
        for P_ in ([(-0.100,-0.340),(0.100,-0.340),(0.037,-0.304),(-0.064,-0.304)],[(0.100,-0.340),(-0.100,0.0),(-0.064,-0.132),(0.037,-0.304)],[(-0.100,0.0),(-0.100,-0.340),(-0.064,-0.304),(-0.064,-0.132)]): levha(P_,0.004,(0,0,0.006),GS,pah=0.0008)
def igne(q, k): torna([(0,0),(0.0035,0.0),(0.004,0.008),(0.0085,0.012),(0.0085,0.017),(0,0.020)],q,z.duz(["b81e22","1e58a8","d8a020"][k%3],0.2,ol=20.),(90,0,0),16)
def afisler():
    """basılı büyük yüzeyler: patent afişi, 1977 takvimi"""
    grup("afis")
    yaprak(0.85,0.625,(2.6,1.9,-2.992),dok("patent","patent",0.8,0.0003),dalga=0.0022,kose=0.035,n=16,tohum=3)
    with ic((-3.990,1.735,2.2),(0,90,0)):
        yaprak(0.46,0.66,(0,0,0.0075),dok("takvim","takvim",0.7,0.0002),kv=0.020,kose=0.022,n=16,dalga=0.0008,tohum=2)
    grup("esya_sol")
    with ic((-3.990,1.735,2.2),(0,90,0)):      # alttaki yapraklar, sarmal cilt, çivi
        kutu((0.462,0.655,0.005),(0,-0.001,0.0028),KNP,pah=0.001); kutu((0.47,0.034,0.008),(0,0.330,0.006),z.duz("6e1a1a",0.5),pah=0.002)
        for i in range(17): simit(0.0095,0.0013,(-0.208+i*0.026,0.336,0.0075),KRM,(0,90,0),14,5)
        torna([(0.003,0),(0.003,0.022),(0.008,0.024),(0.008,0.028),(0,0.029)],(0,0.382,0),CEL,(84,0,0),12); boru([(-0.05,0.345,0.012),(0,0.386,0.018),(0.05,0.345,0.012)],0.0018,z.duz("7a5a34",0.9),6)
    BN = z.duz("b98a3c",0.20,gur=0.18)      # patentin köşelerinde koli bandı
    for sx,sy,a in ((-1,1,42),(1,1,-40),(-1,-1,-44)): yaprak(0.125,0.048,(2.6+sx*0.410,1.9+sy*0.300,-2.9875),BN,(0,0,a),dalga=0.0006)
def cerceve_ic():
    """boş çerçevenin içi: bilerek boş (fotoğrafın izi, dört köşebent, pirinç plaka). frame_inner'ın çocuğu: gizli sonda onunla kaybolur"""
    grup("ic")
    yaprak(0.735,0.535,(0,0,0.0),dok("cerceve","cerceve",0.62,0.0002),dalga=0.0006,n=8)
    k = 0.74/1184; a,b,c,e = 212*k-0.37,0.27-150*k,0.37-212*k,196*k-0.27; KB_ = z.duz("2b211a",0.55)
    for x,y,r_ in ((a,b,0),(c,b,-90),(c,e,180),(a,e,90)):
        with ic((x,y,0.0018),(0,0,r_)): levha([(-0.004,0.004),(0.050,0.004),(-0.004,-0.050)],0.0022,(0,0,0),KB_,pah=0.0006); boru([(0.044,-0.001,0.0015),(-0.0005,-0.0445,0.0015)],0.0009,PIR,5,False)
    with ic((0,-0.222,0.0035)): kutu((0.128,0.0335,0.004),(0,0,0),PIR,pah=0.0014); yaprak(0.120,0.0290,(0,0,0.00215),dok("plaka","plaka",0.30,0.0002,0.85)); [vida((s*0.0580,0,0.0021),PIR,0.0024,(90,0,0)) for s in (-1,1)]
def levha_():
    """yüksek gerilim levhası: sarı emaye, iki kelepçeyle bobine bağlı (makinenin yerel çerçevesi; Zamanator düğümünün çocuğu)"""
    grup("levha")
    with ic((1.385,1.665,-0.3)):
        yaprak(0.320,0.2275,(0,0,0.1725),dok("levha","levha",0.20,0.0002,eski=0.3)); kutu((0.322,0.2295,0.004),(0,0,0.1700),z.boyali("4a3a20",0.5,0.8),pah=0.0015)
        for y in (0.072,-0.072):
            torna([(0.1500,-0.011),(0.1520,-0.011),(0.1520,0.011),(0.1500,0.011)],(0,y,0),CEL,n=40,kapali=True); [torna([(0,0),(0.0080,0),(0.0080,0.004),(0.0055,0.0065),(0,0.007)],(s*0.146,y*1.30,0.1728),CEL,(90,0,0),16) for s in (-1,1)]
            kutu((0.040,0.018,0.020),(0,y,0.160),CEL,pah=0.003)
# ================================================================== lambalar
LP = (-3.20,2.06,-0.36)       # tezgâh lambası (oyuncu karesinde abajur ve ampul bütün görünür)
def lambalar():
    grup("esya_sol"); EM = z.boyali("2f7a55",0.22,0.8); IC_ = z.isikli("ffcf8e",2.6,"fff0d8"); EB = z.duz("e8e2d0",0.30)
    with ic((0,H-0.06,0.3)):       # floresan armatürü (tüp kodda: y 3,08): eğimli reflektör, uç kapaklar, duylar
        levha([(-0.135,-0.052),(-0.128,-0.058),(-0.060,-0.012),(0.060,-0.012),(0.128,-0.058),(0.135,-0.052),(0.066,0.004),(0.060,0.048),(-0.060,0.048),(-0.066,0.004)],1.76,(0,0,0),EB,(0,-90,0),pah=0.0)
        for s in (-1,1): levha([(-0.140,-0.060),(0.140,-0.060),(0.070,0.004),(0.064,0.052),(-0.064,0.052),(-0.070,0.004)],0.010,(s*0.884,0,0),EB,(0,-90,0),pah=0.002); torna([(0,0),(0.018,0),(0.019,0.004),(0.019,0.020),(0,0.022)],(s*0.852,-0.060,0),PORSELEN,(0,0,s*90),20); kutu((0.020,0.060,0.024),(s*0.864,-0.040,0),PORSELEN,pah=0.004)
        for s in (-0.55,0.55): boru([(s,0.045,0),(s,0.062,0)],0.008,CEL,10,False)
    with ic(LP):
        torna([(0.030,0.132),(0.036,0.104),(0.062,0.088),(0.122,0.042),(0.178,-0.040),(0.190,-0.086),(0.194,-0.090),(0.192,-0.095),(0.184,-0.093)],(0,0,0),EM,n=56)
        torna([(0.184,-0.093),(0.180,-0.082),(0.170,-0.040),(0.116,0.032),(0.056,0.076),(0.030,0.088),(0.0,0.090)],(0,0,0),IC_,n=56,icten=True)
        torna([(0,0.176),(0.016,0.172),(0.026,0.150),(0.032,0.146),(0.032,0.112),(0.027,0.108)],(0,0,0),PIR,n=26); torna([(0.021,0.090),(0.021,-0.019),(0.024,-0.021)],(0,0,0),PIR,n=22)
        torna([(0.013,0.050),(0.016,0.036),(0.033,0.008),(0.0385,-0.014),(0.034,-0.036),(0.020,-0.051),(0,-0.055)],(0,-0.065,0),z.isikli("ffe0ac",22.,"fff4e0"),n=26)
        nk = []; 
        for s in (0,math.pi): boru([(math.cos(t*22+s)*0.0045,0.165+t,math.sin(t*22+s)*0.0045) for t in [i*0.022 for i in range(int((H-LP[1]-0.175)/0.022)+1)]],0.0042,z.duz("5a3a22",0.85),6,False)
        torna([(0,H-LP[1]),(0.046,H-LP[1]),(0.044,H-LP[1]-0.012),(0.020,H-LP[1]-0.030),(0.008,H-LP[1]-0.034),(0,H-LP[1]-0.034)],(0,0,0),PIR,n=30)
    # raf üstünde emaye aplik: ağzı ampulün ışığını aşağı toplar (kafesli armatür karşıdan ışımayan düz bir disk gibi okunuyordu)
    grup("esya_sag")
    with ic((4.0,2.490,0.80),(0,-90,0)): aplik(0.95,1.08,uzun=True,yan=-0.35)
def aplik(kol, k=1.0, renk="2f7a55", uzun=False, yan=0.):
    """duvar apliği: flanş, kuğu boynu boru, emaye huni, içinde görünen ampul. Yerel: duvar z=0, ağız düzlemi y=0, ampulün ekseni z=kol"""
    EM = z.boyali(renk,0.22,0.8); IC_ = z.isikli("ffcf8e",3.4,"fff0d8"); KL = z.duz("2b2f33",0.36,gur=0.10,kir=0.25); T_ = 0.118*k
    FY = 0.030 if uzun else T_+0.050      # uzun kol: flanş ağız düzleminin altında (alttan bakınca görünür), boru yukarı kıvrılıp rafın önüne uzanır
    torna([(0,0),(0.050,0),(0.052,0.004),(0.050,0.010),(0.022,0.014),(0.018,0.022),(0,0.022)],(0,FY,0),KL,(90,0,0),36); [vida((math.cos(a)*0.036,FY+math.sin(a)*0.036,0.0105),CEL,0.0055,(90,0,0)) for a in (0.52,2.62,4.71)]
    boru([(0,FY,0.015),(0,FY+0.004,0.055),(yan*0.03,FY+0.030,0.110),(yan*0.11,0.130,0.19),(yan*0.24,0.220,0.30),(yan*0.42,0.262,0.44),(yan*0.93,0.235,kol-0.055),(yan,T_+0.030,kol)] if uzun else [(0,T_+0.050,0.015),(0,T_+0.056,kol*0.35),(0,T_+0.098,kol*0.62),(0,T_+0.108,kol*0.84),(0,T_+0.074,kol*0.985),(0,T_+0.030,kol)],0.0085,KL,14)
    with ic((yan,0,kol)):
        torna([(p*k,q*k) for p,q in [(0.016,0.142),(0.026,0.138),(0.028,0.112),(0.040,0.104),(0.082,0.072),(0.116,0.022),(0.1225,0.006)]],(0,0,0),EM,n=52); torna([(p*k,q*k) for p,q in [(0.1220,0.0065),(0.1262,0.0060),(0.1285,0.0025),(0.1280,-0.0020),(0.1240,-0.0042),(0.1185,-0.0010)]],(0,0,0),z.duz("23282a",0.55,gur=0.05),n=52)
        torna([(p*k,q*k) for p,q in [(0.119,-0.001),(0.115,0.012),(0.104,0.034),(0.074,0.066),(0.036,0.092),(0,0.096)]],(0,0,0),IC_,n=52,icten=True)
        torna([(0.018,0.092*k),(0.018,0.074*k),(0.015,0.072*k)],(0,0,0),PIR,n=22)
        torna([(0.012,0.078),(0.015,0.070),(0.028,0.052),(0.032,0.038),(0.028,0.024),(0.016,0.0145),(0,0.012)],(0,0.004,0),z.isikli("ffe0ac",22.,"fff4e0"),n=26)
# ================================================================== SAĞ: raflar
def koli(s, p, a, ad=None, h="b0834f", bant=True, acik_=False, etw=0.26, ekay=0., ey=0.46):
    """karton koli: hafif şişkin yan, kapak ağzı, bant, el deliği, ezik köşe. p = tabanın ortası"""
    q = random.Random(int(p[0]*1000+p[2]*777+p[1]*31)); kr = z.karton(h)
    with ic(p,(0,a,0)):
        bm = bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.subdivide_edges(bm,edges=bm.edges[:],cuts=5,use_grid_fill=True)
        for v in bm.verts:
            x,y,zz = v.co; b = (1-(2*x)**2)*(1-(2*y)**2)*0.010*(1 if abs(zz) > 0.49 else 0); b2 = (1-(2*zz)**2)*(1-(2*y)**2)*0.010*(1 if abs(x) > 0.49 else 0); t_ = -(1-(2*x)**2)*(1-(2*zz)**2)*0.012*(1 if y > 0.49 else 0)
            v.co = Vector((x*s[0]+math.copysign(b2,x),(y+.5)*s[1]+t_,zz*s[2]+math.copysign(b,zz)))+Vector((q.uniform(-1,1),q.uniform(-.4,.4),q.uniform(-1,1)))*0.0010
            if y > 0.49 and x > 0.49 and zz > 0.49: v.co += Vector((-0.022,-0.026,-0.018))      # ezik köşe
            if y < -0.49 and x < -0.49 and zz > 0.49: v.co += Vector((0.010,0.,-0.012))
        _p = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(50)]; bmesh.ops.bevel(bm,geom=_p,offset=0.004,segments=2,profile=0.6,affect='EDGES'); ekle(bm,kr,eksen=1,ad="koli")
        for sz in (-1,1): kutu((s[0]*0.985,0.0035,s[2]*0.488),(0,s[1]+0.0022,sz*s[2]*0.248),kr,(sz*0.5,0,0),0.0012,eksen=2)      # kapaklar çökük üst yüzün üstünde: içinden geçince arakesit damar gibi okunuyordu
        if bant: BN = z.duz("8f6230",0.17,gur=0.06); kutu((s[0]*1.0,0.0016,0.058),(0,s[1]+0.0058,q.uniform(-.006,.006)),BN,(0,q.uniform(-1,1),0),0); [kutu((0.0016,0.085,0.058),(sx*(s[0]/2+0.0075),s[1]-0.0360,0),BN,(0,0,sx*2),0) for sx in (-1,1)]
        for sx in (-1,1): levha([(math.cos(t)*0.012+math.copysign(0.030,math.cos(t)),math.sin(t)*0.012) for t in [TAU*(k+.5)/12 for k in range(12)]],0.0016,(sx*(s[0]/2+0.0095),s[1]*0.70,0),z.duz("1a120b",0.9),(0,90,0),0)
        if ad: et(ad,min(etw,s[0]*0.7),(ekay,s[1]*ey,s[2]/2+0.0131),(0,0,q.uniform(-1.5,1.5)),puruz=0.85)
def koli_acik(s, p, a, ad=None, h="b0834f", etw=0.26, ey=0.46, egik=(-38,24,46,30), icerik="rulo"):
    """ağzı açık koli: ince duvar, dört kapak (egik: arka, ön, sol, sağ; artı = dışa sarkar), sökülmüş bant, içinden taşan eşya"""
    q = random.Random(int(p[0]*100+p[2]*77)); kr = z.karton(h); ic_ = z.karton("7d5a34"); BN = z.duz("8f6230",0.17,gur=0.06); X,Y_,Z_ = s
    with ic(p,(0,a,0)):
        kutu_acik(s,(0,0,0),kr,kal=0.007); kutu((X-0.020,0.004,Z_-0.020),(0,0.020,0),ic_,pah=0)
        for sz,e in ((-1,egik[0]),(1,egik[1])):
            with ic((0,Y_-0.002,sz*(Z_/2-0.002)),(sz*e,q.uniform(-1.5,1.5),0)): kutu((X*0.985,0.0050,Z_*0.47),(0,0,sz*Z_*0.235),kr,pah=0.0015,eksen=2)
        for sx,e in ((-1,egik[2]),(1,egik[3])):
            with ic((sx*(X/2-0.002),Y_-0.004,0),(0,q.uniform(-1.5,1.5),-sx*e)): kutu((Z_*0.44,0.0050,Z_*0.96),(sx*Z_*0.22,0,0),kr,pah=0.0015,eksen=0)
        with ic((0.0,Y_-0.002,Z_/2-0.002),(egik[1],0,0)): kutu((0.056,0.0014,Z_*0.40),(0.012,0.0034,Z_*0.23),BN,(0,3,0),0)      # sökülmüş bant kapağın üstünde
        if not ad: kutu((0.056,Y_*0.30,0.0014),(0.004,Y_*0.17,Z_/2+0.0008),BN,pah=0)
        for sx in (-1,1): levha([(math.cos(t)*0.012+math.copysign(0.030,math.cos(t)),math.sin(t)*0.012) for t in [TAU*(k+.5)/12 for k in range(12)]],0.0016,(sx*(X/2+0.0006),Y_*0.66,0),z.duz("1a120b",0.9),(0,90,0),0)
        if ad: et(ad,min(etw,X*0.7),(0,Y_*ey,Z_/2+0.0014),(0,0,q.uniform(-1.5,1.5)),puruz=0.85)
        if icerik == "rulo":      # ozalit ruloları
            for x,zz,l_,ex,ez,c in ((-0.085,0.030,0.31,-7,8,"d8dfe2"),(-0.020,-0.045,0.35,4,-6,"b9cdd8"),(0.050,0.020,0.29,-3,-14,"e2dac2"),(0.105,-0.050,0.33,8,-18,"d8dfe2")):
                with ic((x,0.022,zz),(ex,0,ez)): torna([(0.0150,0.0),(0.0235,0.0),(0.0235,l_),(0.0215,l_+0.0005),(0.0150,l_-0.001),(0.0150,l_-0.10)],(0,0,0),z.duz(c,0.85,kir=0.3),n=22); torna([(0.0240,l_*0.80),(0.0248,l_*0.80),(0.0248,l_*0.80+0.008),(0.0240,l_*0.80+0.008)],(0,0,0),z.duz("a83020",0.6),n=22,kapali=True)
        else:      # kablo yumağı, iki fiş
            for k,(c,r0,y) in enumerate((("d86a1c",0.085,0.100),("2a2c30",0.075,0.122),("cfc8b4",0.080,0.138),("2a2c30",0.066,0.152))):
                f = q.uniform(0,6); boru([((r0*1.15+0.010*math.sin(3*t+f))*math.cos(t),y+0.013*math.sin(2*t+f),(r0*0.92+0.008*math.cos(2*t+f))*math.sin(t)) for t in [TAU*i/26 for i in range(26)]],0.0068,z.duz(c,0.42),8,adim=2,kapali=True)
            for c,P_ in (("cfc8b4",[(0.05,0.14,0.05),(0.10,0.185,0.08),(0.128,0.178,0.120),(0.130,0.135,0.146),(0.129,0.112,0.150)]),("2a2c30",[(-0.05,0.14,0.02),(-0.10,0.19,0.06),(-0.085,0.180,0.132),(-0.080,0.135,0.150)])):
                boru(P_,0.0062,z.duz(c,0.42),8); silindir(0.017,0.030,P_[-1],z.duz(c,0.38),n=18)
def dergi_yigin(p, n, tohum, etk=("dergi0","dergi1","dergi2","dergi3")):
    q = random.Random(tohum); y = 0.
    with ic(p):
        for i in range(n):
            h_ = q.uniform(0.008,0.020); a = q.uniform(-14,14); r_ = ["d8cba8","c8bfa8","b8412f","3c6a7a","d0a848","e0d8c4"][q.randrange(6)]; kutu((0.205,h_,0.275),(q.uniform(-.012,.012),y+h_/2,q.uniform(-.012,.012)),z.duz("d8cfb8",0.9,ol=220.),(0,a,0),0.0015); kutu((0.2075,0.0014,0.2775),(0,y+h_,0),z.duz(r_,0.5),(0,a,0),0); y += h_+0.0012
        et(etk[tohum%4],0.200,(0,y+0.0006,0),(-90,q.uniform(-18,18)-90,0),h=0.262)
    return y
def raflar2():
    grup("esya_sag"); rn = random.Random(5); RT = kalas("8a5c36",0.58,0.9,0.8,0.55); Z0,Z1 = -1.70,1.32; zc,zu = (Z0+Z1)/2,Z1-Z0; DK = z.boyali("4a5056",0.50,0.22)
    for y in (0.86,1.46,2.06):
        for i in range(3): kutu((0.196,0.036,zu+rn.uniform(-.02,.02)),(3.49+i*0.2,y+0.007,zc),RT,(0,0,rn.uniform(-.4,.4)),0.005,seg=3,eksen=2)
        kutu((0.022,0.050,zu),(3.994,y+0.004,zc),RT,pah=0.003,eksen=2)      # duvarla tahta arasındaki yarık: alttaki duvara kopuk ışık lekesi sızıyordu
        for zz in (-1.64,-0.12,1.26): kutu((0.60,0.040,0.034),(3.69,y-0.031,zz),DK,pah=0.004)
    for zz,t in ((Z0,1),(Z1,-1)):       # delikli köşebent direkler
        for x,sx in ((3.392,1),(3.985,-1)):
            kutu((0.044,2.30,0.005),(x+sx*0.0,1.15,zz),DK,pah=0.0015,eksen=1); kutu((0.005,2.30,0.044),(x-sx*0.0195,1.15,zz+t*0.0195),DK,pah=0.0015,eksen=1)
            for y in (0.84,1.44,2.04): [vida((x+d_,y,zz-t*0.0035),CEL,0.010,(-90 if t > 0 else 90,0,0)) for d_ in (-0.009,0.012)]
            torna([(0,0),(0.030,0),(0.032,0.004),(0.030,0.012),(0,0.014)],(x,0,zz+t*0.01),KAUCUK,n=18)
            for j in range(26): torna([(0,0),(0.0045,0)],(x+0.004,0.16+j*0.080,zz-t*0.0030),z.duz("0c0c0d",0.9),(-90 if t > 0 else 90,0,0),8)
    for a,b in (((3.975,0.86,Z0),(3.975,2.06,Z1)),((3.975,2.06,Z0),(3.975,0.86,Z1))): boru([a,b],0.006,DK,8,False)
    U = 2.087; O = 1.487; A = 0.887
    tv(U); radyo(U); osiloskop(U)
    # ---- ÜST RAF
    koli((0.30,0.21,0.30),(3.74,U,-1.52),-84,"koli_lamba",etw=0.22); koli((0.26,0.15,0.24),(3.76,U+0.212,-1.50),-97,None,"9c7444")
    gaz_lambasi((3.60,U,1.17)); koli((0.24,0.17,0.24),(3.82,U,1.16),-90,None,"a27a4a")
    with ic((3.505,U,-0.545)): kutu_acik((0.150,0.040,0.255),(0,0,0),z.karton("a8784a"),kal=0.006); [ampul((0.058*s_,0.037,q),(0,0,90*s_),0.98) for q,s_ in ((-0.078,1),(-0.002,-1),(0.075,1))]
    kitap_sirasi((3.72,U,0.355),4,23,-90,0.9); yumak((3.60,U,0.44),"2a5a8a",0.080,4,0.0065,tohum=9)
    # ---- ORTA RAF (telefon çubuğu yeri x 3,6 z 0: ±0,16 boş)
    kitap_sirasi((3.76,O,-1.60),10,7,-90,1.0)
    koli((0.40,0.22,0.36),(3.75,O,-0.72),-88,"koli_bobin","a8743e"); koli((0.36,0.17,0.30),(3.77,O+0.222,-0.70),-80,"koli_evrak","a27a4a",etw=0.24);       # (küçük koli kalktı: telefon çubuğunun başı ona giriyordu)
    dergi_yigin((3.50,O,-1.02),5,2); vantilator((3.70,O,0.33))
    for k,(zk,mt) in enumerate(((0.62,BAK),(0.80,z.duz("8a2018",0.35)),(0.98,BAK))): bobin_makara((3.72,O,zk),mt,rn)
    bobin_makara((3.76,O+0.152,0.71),z.duz("2a5a8a",0.35),rn); [kavanoz((3.50+0.02*(i%2),O,0.54+i*0.100),0.095,0.041,["8f8a80","b08a4a","9aa0a4","6a6a68","c06a35"][i],[PIR,KIRMIZI,CEL,PETROL,PIR][i],["VİDA","SOMUN","PUL","YAY","PİM"][i],rn.uniform(-12,12),etw=0.074,yon=180-(i-2)*2) for i in range(5)]
    lamba_test((3.72,O,1.185))
    # ---- ALT RAF (z -1,2 / -0,4 / 0,4 / 1,2 önleri boş)
    dergi_yigin((3.60,A,-1.555),7,1); koli((0.36,0.24,0.26),(3.84,A,-1.18),-90,"koli_kablo","c09a68",etw=0.20,ekay=0.020,ey=0.62); 
    yumak((3.56,A,-0.955),"1c1d20",0.105,5,0.0085,tohum=12);
    koli((0.34,0.20,0.24),(3.84,A,-0.70),-92,"koli_saat","9c7444",etw=0.22,ekay=0.015); trafo((3.86,A,-0.36)); sokuk_devre((3.60,A,-0.045)); [kavanoz((3.90,A,-0.15+i*0.10),0.12,0.045,["70706c","8a7a58","b8bcc0"][i],[KIRMIZI,CEL,PIR][i],["CIVATA","PABUÇ","BİLYE"][i],rn.uniform(-10,10),etw=0.068,yon=180) for i in range(3)]
    koli((0.36,0.26,0.26),(3.84,A,0.32),-90,"koli_atma","8f6538",etw=0.19,ekay=-0.060,ey=0.58); olcu_aleti((3.60,A,0.77)); teneke((3.86,A,0.65),"yag",0.075,0.20,-95,kulp=False); teneke((3.85,A,0.82),"gres",0.070,0.13,-85,kulp=False); teneke((3.86,A+0.132,0.82),"boya1",0.066,0.13,-100,kulp=False)
    koli((0.38,0.22,0.24),(3.85,A,1.105),-90,"koli_ucmaz","a87e50",etw=0.185,ekay=-0.070); dergi_yigin((3.85,A+0.224,1.11),4,3)
    # raf önünden sarkanlar: kancalarda kablo, bez, uzatma
    for y,zz,c in ((0.845,-0.235,"b82a22"),(1.445,-1.30,"1c1d20"),(1.445,0.18,"d8a020")):
        sarkan_kablo(y,zz,c)
    with ic((3.384,0.862,1.005),(0,-90,0)): bezparca(0.24,0.30,bez("b84a3a","e6dcc6",0.030))
    # ---- RAF ALTI
    koli((0.42,0.34,0.38),(3.68,0,-0.98),-80,"koli_soba","96683a"); koli_acik((0.36,0.24,0.32),(3.70,0.345,-1.00),-95,None,"c4a478",egik=(-52,38,30,56)); dergi_yigin((3.62,0,-1.46),12,0); aku((3.62,0,-0.46)); jenerator((3.64,0,0.20)); bidon((3.66,0,0.74),YESIL); bidon((3.70,0,0.96),KIRMIZI,0.85); sandik((3.66,0,1.24))
def tv(U):
    KS = z.ahsap("5d3b22",0.42)
    with ic((3.70,U,-1.0),(0,-86,0)):
        kutu((0.54,0.40,0.34),(0,0.212,-0.02),z.ahsap("4a2f1c",0.48),pah=0.022,seg=4); [kutu((0.010,0.352,0.292),(sx*0.2725,0.212,-0.02),z.ahsap("4a2f1c",0.48),pah=0.004,eksen=1) for sx in (-1,1)]; kutu((0.36,0.31,0.03),(-0.065,0.217,0.158),KREM,pah=0.02,seg=3); torna([(0,-0.10),(0.10,-0.10),(0.13,-0.03),(0.15,0.0),(0,0)],(0,0.22,-0.19),KARA,(90,0,0),30)
        bm = bmesh.new(); n = 12; vs = [[bm.verts.new((0.30*(i/n-.5),0.245*(j/n-.5),0.022*(1-((i/n-.5)*2)**2)*(1-((j/n-.5)*2)**2))) for i in range(n+1)] for j in range(n+1)]
        for j in range(n):
            for i in range(n): bm.faces.new((vs[j][i],vs[j][i+1],vs[j+1][i+1],vs[j+1][i]))
        ekle(bm,z.duz("2a3a36",0.24,gur=0.06,kir=0.,kab=0.),(-0.065,0.217,0.174))
        for s,p in (((0.33,0.012,0.010),(-0.065,0.345,0.175)),((0.33,0.012,0.010),(-0.065,0.089,0.175)),((0.012,0.262,0.010),(-0.226,0.217,0.175)),((0.012,0.262,0.010),(0.096,0.217,0.175))): kutu(s,p,PIR,pah=0.003)
        kutu((0.115,0.31,0.012),(0.195,0.217,0.159),z.metal("b0a890",0.3),pah=0.004); et("kav_LEHİM",0.001,(0,0.2,0)) if False else None
        for y in (0.317,0.237): torna([(0.026,0),(0.026,0.004),(0.021,0.006),(0.019,0.022),(0.015,0.026),(0,0.026)],(0.195,y,0.165),BAKALIT,(90,0,0),28); kutu((0.004,0.018,0.004),(0.195,y+0.010,0.191),PIR,pah=0.001)
        for i in range(8): kutu((0.085,0.0045,0.007),(0.195,0.085+i*0.0125,0.167),KARA,pah=0.001)
        for x in (-0.20,0.20): [torna([(0.014,0.016),(0.010,-0.002),(0,-0.002)],(x,0.002,q),KS,n=14) for q in (-0.13,0.09)]
        torna([(0.045,0),(0.045,0.01),(0.02,0.025),(0,0.028)],(0.08,0.412,-0.05),BAKALIT,n=26)
        for s in (-1,1): silindir(0.0046,0.42,(0.08+s*0.10,0.60,-0.05),KRM,(0,0,-s*28),10); kure(0.0095,(0.08+s*0.199,0.785,-0.05),KRM,n=12)
        # dantel örtü: ön yüze üçgen sarkar
        bm = bmesh.new(); n = 16; V = {}
        # (televizyonun üstündeki dantel uzaktan yırtık kâğıt gibi okunuyordu: kalktı)
def radyo(U):
    AH = z.ahsap("9a6236",0.30)
    with ic((3.70,U,0.82),(0,-93,0)):
        kutu((0.50,0.235,0.22),(0,0.128,0),AH,pah=0.034,seg=5); [torna([(0,0),(0.016,0),(0.012,0.012),(0,0.012)],(x,0,q),KAUCUK,n=14) for x in (-0.19,0.19) for q in (-0.07,0.07)]
        kutu((0.225,0.160,0.008),(-0.108,0.130,0.107),z.duz("a08656",0.95,ol=420.,kab=0.0016),pah=0.004); [kutu((0.222,0.0035,0.006),(-0.108,0.066+q*0.0213,0.113),PIR,pah=0.001) for q in range(7)]
        kutu((0.200,0.078,0.010),(0.118,0.162,0.108),PIR,pah=0.004); kutu((0.186,0.064,0.006),(0.118,0.162,0.1125),z.isikli("ffca78",1.5,"f0dca8"),pah=0.002); [kutu((0.0012,0.010 if k%4 else 0.018,0.001),(0.036+k*0.0082,0.176,0.1162),z.duz("2a1a10",0.6),pah=0) for k in range(21)]; [kutu((0.160,0.0010,0.001),(0.118,q,0.1162),z.duz("2a1a10",0.6),pah=0) for q in (0.166,0.151)]; kutu((0.0026,0.056,0.002),(0.092,0.162,0.1172),KIRMIZI,pah=0)
        for x in (0.050,0.118,0.186): torna([(0.020,0),(0.020,0.004),(0.0165,0.007),(0.0160,0.020),(0.012,0.023),(0,0.023)],(x,0.080,0.108),z.duz("e6dcc0",0.25),(90,0,0),28)
        et("radyo",0.075,(0.118,0.213,0.1105)) if "radyo" in ET else None
def osiloskop(U):
    with ic((3.73,U,0.05),(0,-90,0)):
        kutu((0.44,0.29,0.34),(0,0.153,-0.01),GRI,pah=0.014,seg=3); kutu((0.36,0.012,0.032),(0,0.256,0.172),KARA,pah=0.003); kutu((0.36,0.012,0.032),(0,0.030,0.172),KARA,pah=0.003); [kutu((0.012,0.226,0.032),(x,0.143,0.172),KARA,pah=0.003) for x in (-0.170,0.170)]
        for x in (-0.197,0.197):
            for i,y in enumerate((0.07,0.13,0.19,0.25)): torna([(0.014,0),(0.014,0.004),(0.011,0.006),(0.010,0.016),(0,0.017)],(x,y,0.160),[BAKALIT,KIRMIZI,BAKALIT,PORSELEN][i],(90,0,0),22); kutu((0.0020,0.010,0.002),(x,y+0.004,0.1775),PORSELEN,pah=0)
        boru([(-0.12,0.296,-0.10),(-0.12,0.34,-0.05),(0.12,0.34,-0.05),(0.12,0.296,-0.10)],0.008,KRM,10); [torna([(0,0),(0.014,0),(0.012,-0.010),(0,-0.010)],(x,0.009,q),KAUCUK,n=14) for x in (-0.17,0.17) for q in (-0.14,0.12)]
        boru([(-0.197,0.07,0.178),(-0.200,0.05,0.22),(-0.235,0.012,0.225),(-0.30,0.006,0.16),(-0.36,0.006,0.17)],0.0035,KAUCUK,7)
def kitap_sirasi(p, n, tohum, a=-90, k=1.0):
    """sırtı oyuncuya dönük kitaplar; son ikisi yana yaslanmış; üstte yatan bir tane"""
    q = random.Random(tohum); x = 0.
    with ic(p,(0,a,0)):
        for i in range(n):
            w,h_,d_ = q.uniform(.020,.048)*k,q.uniform(.185,.265)*k,q.uniform(.13,.17)*k; c = ["6a2a22","2a4a5c","4c5a34","8a6a34","3a2f4c","8a4a28","1f3a34","b0a078"][q.randrange(8)]; e = 0. if i < n-2 else 13.+4*(i-n+2)
            sn = math.sin(math.radians(e))
            with ic((x+w/2+sn*h_*0.5,h_/2*math.cos(math.radians(e))+w/2*sn,q.uniform(-.008,.008)),(0,0,-e) if False else (0,0,e*1.0*(-1))):
                kutu((w,h_,d_),(0,0,0),z.duz(c,0.5,ol=160.),pah=0.0035,seg=3,eksen=1); kutu((w-0.007,h_-0.008,d_-0.006),(0,0.0022,-0.0045),z.duz("d8cba8",0.9,ol=300.),pah=0); [kutu((w*0.98,0.0030,0.0016),(0,h_*t,d_/2+0.0002),PIR,pah=0.0006) for t in (0.34,0.30,-0.36)]; kutu((w*0.74,h_*0.20,0.0012),(0,h_*0.12,d_/2+0.0003),z.duz("e2d6b4",0.8) if q.random() < .5 else z.duz("1a1512",0.6),pah=0)
            x += w+0.0025+(0.016 if i == n-3 else 0)
def bobin_makara(p, mt, rn):
    with ic(p,(0,rn.uniform(0,90),0)):
        for y in (0.0,0.134): torna([(0.012,y),(0.084,y),(0.087,y+0.003),(0.087,y+0.013),(0.084,y+0.016),(0.012,y+0.016)],(0,0,0),CAMAG,n=40,kapali=True)
        torna([(0.060+0.0022*(i%2)+0.006*math.sin(i*0.33),0.016+i*0.00285) for i in range(42)],(0,0,0),mt,n=40); torna([(0.012,0.0),(0.012,0.150)],(0,0,0),KARA,n=14); boru([(0.062,0.09,0),(0.075,0.075,0.03),(0.092,0.02,0.045),(0.110,0.002,0.03)],0.0016,mt,6)
def gaz_lambasi(p):
    with ic(p):
        torna([(0,0),(0.060,0),(0.064,0.005),(0.064,0.040),(0.056,0.056),(0.030,0.068),(0.028,0.080),(0,0.080)],(0,0,0),z.boyali("8a2a20",0.32,1.0),n=36); torna([(0.030,0.078),(0.036,0.084),(0.036,0.094),(0.028,0.098)],(0,0,0),PIR,n=28); torna([(0.026,0.098),(0.042,0.125),(0.047,0.155),(0.040,0.190),(0.026,0.212),(0.024,0.222)],(0,0,0),z.cam("c4d0c8"),n=32); torna([(0.0255,0.220),(0.044,0.222),(0.046,0.230),(0.030,0.246),(0.028,0.268),(0.016,0.276),(0,0.278)],(0,0,0),PIR,n=30)
        for s in (-1,1): boru([(s*0.052,0.050,0),(s*0.060,0.10,0),(s*0.060,0.20,0),(s*0.040,0.232,0)],0.0045,PIR,8)
        boru([(-0.058,0.19,0),(-0.075,0.29,0.01),(0,0.355,0.02),(0.075,0.29,0.01),(0.058,0.19,0)],0.0022,CEL,7); torna([(0.004,0),(0.009,0.002),(0.009,0.010),(0,0.012)],(0.036,0.088,0),PIR,(0,0,-90),14)
def vantilator(p):
    """masa vantilatörü: kafes, dört krem boyalı kanat (pirinç kanat makinenin turkuazını fosforlu yeşil yansıtıyordu), dökme taban"""
    with ic(p,(0,-78,0)):
        PT = z.boyali("5a7a6a",0.30,1.0); KB = z.duz("cbbf9c",0.50); torna([(0,0),(0.085,0),(0.090,0.006),(0.084,0.020),(0.040,0.034),(0.020,0.050),(0.018,0.110),(0,0.112)],(0,0,0),PT,n=40)
        with ic((0,0.185,0.0),(-6,0,0)):
            torna([(0,-0.085),(0.030,-0.080),(0.050,-0.060),(0.055,-0.010),(0.048,0.012),(0,0.014)],(0,0,0),PT,(90,0,0),34); boru([(0,-0.075,-0.03),(0,-0.045,-0.03)],0.013,PT,12,False)
            torna([(0,0.010),(0.022,0.012),(0.024,0.040),(0.018,0.050),(0,0.052)],(0,0,0),PIR,(90,0,0),24)
            for k in range(4):
                bm = bmesh.new(); V = []
                for j in range(7):
                    r_ = 0.018+j*0.0165; w = 0.018+0.046*math.sin(math.pi*min(1,(j+1)/7.5)); V.append([bm.verts.new((r_,(i/4-.5)*w*1.5,0.032+(i/4-.5)*w*0.75)) for i in range(5)])
                for a_,b_ in zip(V,V[1:]):
                    for i in range(4): bm.faces.new((a_[i],b_[i],b_[i+1],a_[i+1]))
                o = ekle(bm,KB,r=(0,0,90*k+20),ad="kanatcik"); md = o.modifiers.new("k",'SOLIDIFY'); md.thickness = 0.002
            for r_,q in ((0.140,0.030),(0.140,0.006),(0.092,0.066),(0.046,0.072)): simit(r_,0.0028,(0,0,q),KRM,(90,0,0),44,6)
            for k in range(18): a_ = TAU*k/18; c_,s_ = math.cos(a_),math.sin(a_); boru([(c_*0.048,s_*0.048,-0.020),(c_*0.12,s_*0.12,-0.018),(c_*0.140,s_*0.140,0.006),(c_*0.138,s_*0.138,0.034),(c_*0.092,s_*0.092,0.066),(c_*0.020,s_*0.020,0.074)],0.0014,KRM,5,adim=3)
            torna([(0,0.074),(0.022,0.074),(0.020,0.079),(0,0.081)],(0,0,0),KIRMIZI,(90,0,0),24)
def lamba_test(p):
    with ic(p,(0,-90,0)):
        kutu((0.17,0.085,0.15),(0,0.0425,0),PETROL,pah=0.008,seg=3); [torna([(0.013,0),(0.013,0.010),(0.010,0.013),(0,0.013)],(-0.045+0.045*i,0.085,0.0),BAKALIT,n=20) for i in range(3)]; ampul((-0.045,0.088,0.0),k=0.86); ampul((0.045,0.088,0.0),k=0.70,renk="c9bf9c"); torna([(0.021,0),(0.023,0.003),(0.023,0.010),(0.020,0.012),(0.020,0.008),(0,0.008)],(-0.035,0.045,0.075),PIR,(90,0,0),26); torna([(0,0.0085),(0.019,0.0085)],(-0.035,0.045,0.075),z.duz("efe6cc",0.4),(90,0,0),22); kutu((0.0016,0.014,0.001),(-0.032,0.049,0.0845),KIRMIZI,(0,0,-24),0); torna([(0.012,0),(0.012,0.012),(0,0.013)],(0.035,0.045,0.075),BAKALIT,(90,0,0),20)
def trafo(p):
    with ic(p,(0,-84,0)):
        for i in range(9): kutu((0.150,0.125,0.0075),(0,0.0725,-0.036+i*0.009),z.metal("6a6660",0.5,ok=0.7),pah=0.0008)
        kutu((0.060,0.088,0.118),(0,0.0725,0),z.duz("7a3a22",0.35),pah=0.010,seg=3); [kutu((0.062,0.010,0.121),(0,q,0),z.duz("d8c89a",0.6),pah=0.002) for q in (0.045,0.100)]; [kutu((0.170,0.012,0.016),(0,0.006,q),DEM,pah=0.002) for q in (-0.036,0.036)]; [vida((a*0.066,b,0.041),CEL,0.007,(90,0,0)) for a in (-1,1) for b in (0.022,0.124)]
        [torna([(0.006,0),(0.006,0.008),(0.003,0.010),(0.003,0.018),(0,0.018)],(-0.045+0.03*i,0.135,0.03),PIR,n=12) for i in range(4)]; boru([(-0.045,0.150,0.03),(-0.06,0.17,0.07),(-0.05,0.02,0.10),(0.02,0.005,0.12)],0.0032,z.duz("b82a22",0.4),7); boru([(0.045,0.150,0.03),(0.07,0.16,0.07),(0.06,0.02,0.10),(0.10,0.005,0.13)],0.0032,z.duz("1c1d20",0.4),7)
def sokuk_devre(p):
    """sökülmüş radyo şasisi: önde alçak durur"""
    rn = random.Random(11)
    with ic(p,(0,-80,0)):
        kutu((0.24,0.030,0.13),(0,0.015,0),z.metal("9a9c98",0.40,ok=0.3),pah=0.003); [torna([(0.013,0),(0.013,0.008),(0.0145,0.018),(0.0145,0.044),(0.006,0.056),(0,0.058)],(x,0.030,q),z.cam(c),n=20) for x,q,c in ((-0.085,-0.03,"7a6a4c"),(-0.045,-0.03,"5a5a54"),(0.03,-0.035,"7a6a4c"))]; kutu((0.045,0.040,0.038),(0.083,0.050,-0.02),KARA,pah=0.003); torna([(0.016,-0.021),(0.022,-0.021),(0.022,0.021),(0.016,0.021)],(0.083,0.050,-0.02),BAK,(90,0,0),22,kapali=True); torna([(0,0),(0.014,0),(0.015,0.002),(0.015,0.040),(0.013,0.042),(0,0.042)],(-0.005,0.030,0.03),z.metal("b8bcc0",0.25),n=22)
        for i in range(9): x = -0.10+i*0.024; boru([(x,0.030,0.045),(x+rn.uniform(-.02,.02),0.050+rn.uniform(0,.02),0.030),(x+rn.uniform(-.03,.03),0.031,0.0)],0.0014,z.duz(["b82a22","2a5a8a","d8b030","2f7a44","e6dfc9"][i%5],0.4),5)
        for x in (-0.06,0.0,0.06): torna([(0.004,0),(0.004,0.030),(0.009,0.031),(0.009,0.044),(0,0.045)],(x,0.016,0.065),BAKALIT,(90,0,0),16)
def olcu_aleti(p):
    """bakalit avometre: kadran, seçici düğme, uçlar"""
    with ic(p,(0,-82,0)):
        with ic((0,0.090,0),(-14,0,0)):
            kutu((0.125,0.180,0.070),(0,0,0),BAKALIT,pah=0.010,seg=3); kutu((0.105,0.074,0.006),(0,0.044,0.034),z.duz("efe6cc",0.35,gur=0.04,kir=0.2),pah=0.003); [kutu((0.0012,0.007,0.001),(math.sin(a)*0.050,0.014+math.cos(a)*0.050,0.0375),KARA,(0,0,-math.degrees(a)),0) for a in [math.radians(-50+10*i) for i in range(11)]]; kutu((0.0012,0.050,0.001),(-0.011,0.036,0.0380),KIRMIZI,(0,0,24),0)
            torna([(0.026,0),(0.026,0.006),(0.018,0.008),(0.017,0.018),(0,0.019)],(0,-0.030,0.035),KARA,(90,0,0),30); kutu((0.004,0.026,0.004),(0,-0.026,0.054),PORSELEN,(0,0,-30),0.001); [torna([(0.006,0),(0.006,0.004),(0.003,0.004),(0,0.001)],(x,-0.074,0.035),PIR,(90,0,0),14) for x in (-0.035,0.035)]
        boru([(-0.035,0.018,0.052),(-0.06,0.006,0.10),(-0.13,0.004,0.08),(-0.11,0.004,0.0)],0.0028,z.duz("b82a22",0.4),7); boru([(0.035,0.018,0.052),(0.03,0.006,0.10),(-0.05,0.004,0.12),(-0.12,0.004,0.11)],0.0028,z.duz("1c1d20",0.4),7)
def bezparca(w, h, mt):
    """kancadan/kenardan sarkan buruşuk bez (yerel z önde)"""
    bm = bmesh.new(); nx,ny = 30,40; V = [[None]*(nx+1) for _ in range(ny+1)]; ust = 0.115; R_ = 0.012; yay_ = R_*math.pi/2; L_ = ust+yay_+h; S_L = []
    for j in range(ny+1):
        s_ = L_*j/ny
        for i in range(nx+1):
            u = i/nx-.5; dal = math.sin(u*19+1.3); ince = math.sin(u*41+s_*8)
            if s_ < ust: k = s_/ust; y,q,nk = 0.0285+0.0022*(1+math.sin(u*23+s_*50))*(0.3+k), -0.110+s_, 0.
            elif s_ < ust+yay_: a = (s_-ust)/R_; k = 1.; y,q,nk = 0.0165+R_*math.cos(a)+0.003*(1+dal), 0.005+R_*math.sin(a), a/(math.pi/2)
            else: k = (s_-ust-yay_)/h; y,q,nk = 0.0165-(s_-ust-yay_)-0.018*k*u*u*4+0.010*math.sin(u*9)*k, 0.018, 1.
            v = max(0.,(s_-ust-yay_)/h); q += nk*(0.013*(1+dal)*(0.30+v)+0.006*(1+ince)*v); V[j][i] = bm.verts.new((u*w*(1-0.10*v)+0.004*math.sin(s_*30)*v,y,q)); S_L.append((u*w,-s_,0.))
    for j in range(ny):
        for i in range(nx): bm.faces.new((V[j][i],V[j+1][i],V[j+1][i+1],V[j][i+1]))
    o = ekle(bm,mt,eksen=0,ad="bezp"); o.data.attributes["loc"].data.foreach_set("vector",[c+3.7 for t in S_L for c in t]); md = o.modifiers.new("k",'SOLIDIFY'); md.thickness = 0.003; return      # çizgi bez boyunca kesintisiz
    bm = bmesh.new(); V = [[bm.verts.new((u*w*1.0,0.004+0.0015*math.sin(u*30),-q*0.12+0.006)) for u in [i/12-.5 for i in range(13)]] for q in (0,0.5,1)]
    for a,b in zip(V,V[1:]):
        for i in range(12): bm.faces.new((a[i],a[i+1],b[i+1],b[i]))
    o = ekle(bm,mt,(0,0.024,0),eksen=0,ad="bezu")
    for q in o.data.attributes["loc"].data: x,y,zz = q.vector; q.vector = (x,zz,y)      # çizgi deseni (loc.y) rafın üstünde de bezin boyunca sürsün
    md = o.modifiers.new("k",'SOLIDIFY'); md.thickness = 0.003
def aku(p):
    with ic(p,(0,-84,0)):
        SY = z.duz("34373b",0.35); kutu((0.30,0.180,0.172),(0,0.092,0),SY,pah=0.008,seg=3); [kutu((0.006,0.150,0.176),(q,0.092,0),SY,pah=0.002) for q in (-0.143,-0.128,0.128,0.143)]; kutu((0.306,0.028,0.180),(0,0.196,0),z.duz("8a1f1a",0.35),pah=0.006,seg=3); [torna([(0.013,0),(0.013,0.006),(0.010,0.009),(0,0.009)],(-0.10+i*0.04,0.210,-0.02),z.duz("d8b030",0.35),n=16) for i in range(6)]; et("aku",0.222,(0,0.098,0.0868))
        for x in (-0.115,0.115):
            silindir(0.010,0.022,(x,0.220,0.050),z.metal("9a9890",0.5),n=18); kutu((0.034,0.016,0.040),(x,0.228,0.054),PIR,pah=0.004); boru([(x,0.230,0.07),(x*1.15,0.27,0.12),(x*1.4,0.12,0.22),(x*1.7,0.012,0.24),(x*2.6,0.010,0.21)],0.0075,z.duz("a81c18" if x > 0 else "18191b",0.42),10)
        boru([(-0.09,0.208,-0.05),(-0.08,0.262,-0.03),(0.08,0.262,-0.03),(0.09,0.208,-0.05)],0.007,SY,10)
        for x in (-0.115,0.115):
            MS = z.duz("a81c18" if x > 0 else "18191b",0.42); CM = z.metal("b0a890",0.35)
            with ic((x*2.6,0.012,0.21),(0,90 if x > 0 else -90,0)):      # yerel +z ileri: iki çene, plastik sap
                for s in (-1,1):
                    with ic((0,s*0.002,0.0),(-s*7,0,0)): levha([(0.0,0.0),(0.0,0.014),(0.030,0.016),(0.058,0.010),(0.075,0.0)]+[(0.072-0.004*k,0.0 if k%2 else 0.0035) for k in range(9)] if s > 0 else [(0.0,0.0),(0.0,-0.010),(0.030,-0.011),(0.058,-0.008),(0.075,0.0)],0.016,(0,0,0),CM,(0,-90,0),pah=0.0015); levha([(-0.062,s*0.022),(-0.060,s*0.030),(-0.010,s*0.017),(0.004,s*0.015),(0.004,s*0.004),(-0.012,s*0.006)],0.020,(0,0,0),MS,(0,-90,0),pah=0.004)
                torna([(0,-0.011),(0.0045,-0.011),(0.0045,0.011),(0,0.011)],(0,0,0),CEL,(0,0,90),12)
def jenerator(p):
    with ic(p,(0,-90,0)):
        kutu((0.34,0.040,0.40),(0,0.022,0),DEM,pah=0.006); torna([(0,-0.20),(0.120,-0.20),(0.150,-0.185),(0.168,-0.150),(0.170,0.150),(0.150,0.185),(0.120,0.20),(0,0.20)],(0,0.205,0),YESIL,(90,0,0),48); [torna([(0.168,0),(0.180,0.002),(0.180,0.010),(0.168,0.012)],(0,0.205,0.135-i*0.028),YESIL,(90,0,0),48) for i in range(10)]
        [levha([(-0.05,0),(0.05,0),(0.03,0.06),(-0.03,0.06)],0.05,(s*0.10,0.040,q),YESIL,pah=0.004) for s in (-1,1) for q in (-0.12,0.12)]; torna([(0,0),(0.030,0),(0.030,0.020),(0.016,0.022),(0.016,0.075),(0,0.076)],(0,0.205,0.20),CEL,(90,0,0),26); torna([(0.016,0.030),(0.050,0.030),(0.054,0.034),(0.044,0.042),(0.054,0.050),(0.050,0.054),(0.016,0.054)],(0,0.205,0.20),CEL,(90,0,0),34,kapali=True); [vida((math.cos(a)*0.125,0.205+math.sin(a)*0.125,0.192),CEL,0.010,(90,0,0)) for a in [TAU*k/6 for k in range(6)]]
        kutu((0.13,0.075,0.12),(0,0.405,0),KARA,pah=0.008,seg=3); kutu((0.10,0.045,0.002),(0,0.405,0.061),PIR,pah=0.001); boru([(0.0,0.20,0),(0.0,0.20,0)],0.001,KARA,4,False) if False else None; boru([(0.055,0.405,0.02),(0.13,0.40,0.05),(0.20,0.20,0.12),(0.22,0.02,0.20),(0.18,0.010,0.32)],0.010,KAUCUK,9)
def bidon(p, mt, k=1.0):
    """yakıt bidonu: baskılı yan, üç kulp"""
    with ic(p,(0,-86,0)):
        kutu((0.165*k,0.36*k,0.33*k),(0,0.185*k,0),mt,pah=0.028*k,seg=4); 
        for s in (-1,1):
            for a in (45,-45): kutu((0.010*k,0.034*k,0.29*k),(s*0.0800*k,0.185*k,0),mt,(a,0,0),0.0045,3)      # geniş, basık çapraz: dar oluk ve halka uzaktan siyah karalama okunuyordu
        for s in (-1,0,1): boru([(s*0.045*k,0.360*k,-0.11*k),(s*0.045*k,0.415*k,-0.09*k),(s*0.045*k,0.415*k,0.03*k),(s*0.045*k,0.360*k,0.05*k)],0.010*k,mt,10)
        torna([(0.026*k,0),(0.026*k,0.030*k),(0.032*k,0.032*k),(0.032*k,0.052*k),(0,0.055*k)],(0,0.355*k,0.120*k),CEL,(24,0,0),24)
def sandik(p):
    """meyve sandığı: içinde hurda"""
    rn = random.Random(3)
    with ic(p,(0,-90,0)):
        for s in (-1,1): [kutu((0.40,0.070,0.011),(0,0.040+q*0.080,s*0.150),CAMAG,(0,0,rn.uniform(-.8,.8)),0.003) for q in range(3)]; [kutu((0.011,0.070,0.290),(s*0.195,0.040+q*0.080,0),CAMAG,pah=0.003) for q in range(3)]; [kutu((0.034,0.250,0.030),(s*0.172,0.126,t*0.128),CAMAG,pah=0.003) for t in (-1,1)]
        kutu((0.38,0.010,0.28),(0,0.010,0),CAMAG,pah=0)
        for i in range(12): boru([(rn.uniform(-.15,.15),0.05,rn.uniform(-.10,.10)),(rn.uniform(-.16,.16),rn.uniform(.22,.36),rn.uniform(-.11,.11))],rn.uniform(.006,.016),[CEL,GRI,BAK,KYA,DEM,PIR][i%6],12,False)
        torna([(0.050,-0.012),(0.066,-0.012),(0.074,-0.006),(0.074,0.006),(0.066,0.012),(0.050,0.012)],(0.05,0.235,0.03),CEL,(70,20,0),36,kapali=True); [kutu((0.014,0.022,0.012),(0.05+0,0.235,0.03),CEL,pah=0) for _ in ()]; et("koli_hurda",0.17,(-0.075,0.12,0.1565),h=0.048)
def on_kutular():
    """kepengin yanındaki koliler (çarpışma kutuları: 2,9/2,3 ve 2,95/2,28)"""
    grup("esya_sag"); koli((0.58,0.445,0.48),(2.9,0.,2.3),192,"koli_kis","b08250",etw=0.34) ; koli((0.48,0.345,0.43),(2.95,0.450,2.28),172,"koli_yazlik","bf9a6a",etw=0.36); koli_acik((0.30,0.17,0.26),(2.98,0.801,2.27),194,"koli_fis","c09a68",etw=0.21,ey=0.34,egik=(-60,14,34,20),icerik="kablo")
# ================================================================== KEPENK YANLARI (duvar_on grubu, ön duvar düzleminde)
def on_kose():
    grup("duvar_on"); MD = z.metal("a8acae",0.32,ok=0.25)
    with ic((0,0,D/2),(0,180,0)):       # yerel x = -dünya x
        # --- sol taraf (oyuncunun arkasına dönünce sağı): el arabası, iki parçalı merdiven, hortum, süpürge–kürek
        with ic((3.02,0,0.205),(-6.6,0,0)):
            TM = z.boyali("9a3a22",0.40,1.2)
            for s in (-1,1): boru([(s*0.185,0.035,0.0),(s*0.185,0.95,0.0),(s*0.180,1.08,0.03),(s*0.165,1.145,0.10),(s*0.150,1.155,0.125)],0.0135,TM,12); silindir(0.0165,0.10,(s*0.158,1.150,0.112),KAUCUK,(62,0,0),16)
            for y in (0.22,0.46,0.70,0.94): boru([(-0.185,y,0),(0,y,0.012),(0.185,y,0)],0.0105,TM,10)
            SC = z.boyali("5c646a",0.55,1.2); kutu((0.42,0.010,0.24),(0,0.0005,0.125),SC,(6.6,0,0),0.003,seg=3); kutu((0.42,0.13,0.010),(0,0.072,0.014),SC,pah=0.003,seg=3); [levha([(0,0),(0.085,0),(0,0.085)],0.006,(q*0.150,0.017,0.018),SC,(0,-90,0),pah=0.001) for q in (-1,1)]; [vida((q*0.150,0.105,0.0195),CEL,0.009,(90,0,0)) for q in (-1,0,1)]
            for s in (-1,1):
                torna([(0.035,-0.026),(0.075,-0.030),(0.096,-0.020),(0.100,0.0),(0.096,0.020),(0.075,0.030),(0.035,0.026)],(s*0.235,0.100,-0.005) if False else (s*0.232,0.106,0.0),KAUCUK,(0,0,90),36,kapali=True); torna([(0,-0.022),(0.036,-0.022),(0.062,-0.018),(0.066,-0.010),(0.066,0.010),(0.062,0.018),(0.036,0.022),(0,0.022)],(s*0.232,0.106,0.0),z.boyali("d39a1c",0.4,1.0),(0,0,90),30)
            silindir(0.010,0.53,(0,0.106,0.0),CEL,(0,0,90),12); boru([(-0.185,0.36,0.0),(0,0.30,0.02),(0.185,0.36,0)],0.006,z.duz("c8b890",0.9),7)
        with ic((3.54,0,0.30),(-7.6,0,0)):      # merdiven: duvara dayalı
            AL = z.metal("b4b8b8",0.34,ok=0.1)
            for s in (-1,1): kutu((0.026,2.30,0.062),(s*0.190,1.152,0),AL,pah=0.005,eksen=1); kutu((0.026,1.70,0.058),(s*0.158,1.62,-0.062),AL,pah=0.005,eksen=1); kutu((0.040,0.030,0.080),(s*0.190,0.015,0),KAUCUK,pah=0.006); kutu((0.034,0.050,0.130),(s*0.186,0.80,-0.030),z.duz("b8301f",0.4),pah=0.004)
            for i in range(8): boru([(-0.180,0.22+i*0.27,0),(0.180,0.22+i*0.27,0)],0.0135,AL,12,False)
            for i in range(6): boru([(-0.150,0.90+i*0.27,-0.062),(0.150,0.90+i*0.27,-0.062)],0.0125,AL,12,False)
        with ic((3.02,2.16,0.0)):      # hortum kangalı: duvar askısında
            kutu((0.10,0.15,0.008),(0,0,0.004),z.boyali("4a5058",0.45,1.2),pah=0.003); boru([(0,0.02,0.008),(0,0.02,0.11),(0,0.055,0.13)],0.011,z.boyali("4a5058",0.45,1.2),12); q = random.Random(4); HR = z.duz("4a6b4c",0.52,gur=0.22,kir=0.45)
            for k in range(6): r_ = 0.190+0.007*(k%3)-0.004*k; f1 = q.uniform(0,6); boru([(math.sin(t)*(r_+0.006*math.sin(3*t+f1)),0.028-r_*1.02+math.cos(t)*(r_*1.05),0.030+0.0145*k+0.005*math.sin(2*t+f1)) for t in [TAU*i/20 for i in range(20)]],0.0105,HR,9,adim=3,kapali=True)
            boru([(0.185,-0.15,0.10),(0.200,-0.30,0.085),(0.188,-0.42,0.055),(0.170,-0.50,0.048)],0.0105,HR,9); torna([(0.012,0),(0.016,0.004),(0.016,0.05),(0.009,0.10),(0.007,0.12),(0,0.12)],(0.170,-0.485,0.048),PIR,(188,0,-10),20)
        # süpürge ve kürek köşede
        with ic((3.86,0,0.13),(-5,0,3)):
            silindir(0.0125,1.30,(0,0.82,0),CAMAG,n=14); torna([(0.016,0.0),(0.030,-0.02),(0.034,-0.06),(0.016,-0.065)],(0,0.215,0),z.duz("b8301f",0.4),n=20); sp = z.duz("c8a050",0.9,ol=240.,kab=0.002); bm = bmesh.new()
            levha([(-0.035,0.17),(0.035,0.17),(0.105,0.0),(-0.105,0.0)],0.045,(0,0,0),sp,pah=0.010); [boru([(-0.026+0.0075*i,0.165,0.018),(-0.094+0.027*i,0.004,0.024)],0.0042,sp,5,False) for i in range(8)]; [kutu((0.13+0.05*k,0.004,0.054),(0,0.115-0.035*k,0),z.duz("a82a1c",0.7),pah=0.001) for k in (0,1)]
        with ic((2.40,2.26,0.100)): aplik(0.155,0.80)      # kapı lambası
        # priz ve gece lambası (kepenk köşesinin ikinci ışığı)
        with ic((2.665,0.36,0.0)):
            kutu((0.086,0.086,0.012),(0,0,0.006),PORSELEN,pah=0.004,seg=3); torna([(0.030,0),(0.030,0.004),(0.022,0.004),(0.020,-0.004),(0,-0.004)],(0,0,0.012),PORSELEN,(90,0,0),28)
            kutu((0.050,0.060,0.028),(0,-0.004,0.028),PORSELEN,pah=0.006,seg=3); torna([(0.012,0),(0.024,0.010),(0.032,0.040),(0.026,0.072),(0.010,0.086),(0,0.088)],(0,0.022,0.034),z.isikli("ff9a3c",3.2,"ffc486"),n=26); torna([(0.028,0.0),(0.030,0.004),(0.022,0.012)],(0,0.018,0.034),PIR,n=24)
        # --- sağ taraf: askıda iki kış lastiği, ayakta tente
        LS = LASTIK
        for x,y,a,e in ((-2.93,1.81,10,0),(-3.42,1.345,50,1)):
            with ic((x,y,0.112),(90,0,0)), ic((0,0,0),(0,a,0)): tekerlek(e)
            boru([(x-0.045,y+0.205,0.0),(x-0.045,y+0.175,0.10),(x-0.045,y+0.168,0.225),(x-0.045,y+0.215,0.245)],0.0145,z.duz("6d7478",0.38),14); boru([(x+0.045,y+0.205,0.0),(x+0.045,y+0.175,0.10),(x+0.045,y+0.168,0.225),(x+0.045,y+0.215,0.245)],0.0145,z.duz("6d7478",0.38),14); kutu((0.17,0.05,0.020),(x,y+0.205,0.010),KOYUT,pah=0.004)
        with ic((-3.855,0,0.115),(-3.5,0,0)):
            TB = bez("4a6a5a","d8ceb0",0.075); torna([(0.0,0.02),(0.062,0.02),(0.078,0.05),(0.074,0.55),(0.083,0.95),(0.072,1.35),(0.080,1.72),(0.066,1.78),(0,1.78)],(0,0,0),TB,n=30); silindir(0.022,2.02,(0,1.01,0),CAMAG,n=18); [boru([(math.cos(t)*0.086,y+0.010*math.sin(t*2),math.sin(t)*0.086) for t in [TAU*i/14 for i in range(14)]],0.0055,z.duz("c8b890",0.9),7,adim=3,kapali=True) for y in (0.40,1.05,1.55)]; et("koli_tente",0.16,(0,1.28,0.0795),sil=0.079,h=0.045) if "koli_tente" in ET else None
def LASTIK_(): return y2._bir("lastik3",lambda m: m.son(m.kar(m.mat('MULTIPLY',m.kir(0.03),0.7),m.kar(m.mat('MULTIPLY',m.kenar(0.008),0.30),m.kar(m.ara(m.gur(m.dunya,2.4,3,0.5),0.35,0.70),z.hx("303236"),z.hx("3b3c3f")),z.hx("5a5a5c")),z.hx("141518")),0.86,0.,m.gur(m.dunya,60.,2),0.0003))
LASTIK = LASTIK_()
def tekerlek(jant=1):
    """lastik + sac jant (eksen y): diş blokları, yanak yazısı halkası"""
    torna([(0.200,-0.075),(0.240,-0.090),(0.295,-0.088),(0.322,-0.070),(0.331,-0.035),(0.331,0.035),(0.322,0.070),(0.295,0.088),(0.240,0.090),(0.200,0.075),(0.192,0.06),(0.205,0.0),(0.192,-0.06)],(0,0,0),LASTIK,n=56,kapali=True)
    for i in range(40):
        a = 360*i/40; c_,s_ = math.cos(math.radians(a)),math.sin(math.radians(a))
        for y,e in ((-0.050,18),(0.0,-18),(0.050,18)): kutu((0.013,0.040,0.032),(c_*0.3325,y,s_*0.3325),LASTIK,(0,-a,e),0.002,1)
    for r_ in (0.222,0.282): simit(r_,0.0035,(0,0.0895,0),LASTIK,n=56,m=6)
    if jant: torna([(0.205,0.072),(0.198,0.078),(0.188,0.070),(0.182,0.030),(0.150,0.018),(0.090,0.040),(0.050,0.044),(0.046,0.030),(0,0.030)],(0,0,0),z.boyali("8a8f92",0.35,1.3),n=48); [torna([(0,0.0),(0.010,0.0),(0.009,0.014),(0,0.016)],(math.cos(TAU*k/5)*0.070,0.040,math.sin(TAU*k/5)*0.070),CEL,n=6) for k in range(5)]; [torna([(0,0.0),(0.014,0.0)],(math.cos(TAU*(k+.5)/8)*0.128,0.0275,math.sin(TAU*(k+.5)/8)*0.128),z.duz("0c0c0d",0.9),n=14) for k in range(8)]
def bisiklet2():
    grup("esya_sag"); import sahne as S_
    with ic((0,-0.12,0)): S_.bisiklet()
    KK = z.duz("c8301f",0.35)
    for s in (-.5,.5):       # tavandan iki kalın kırmızı kaplı kanca
        x,y,q = 2.6+s,2.48,2.3; TV_ = H if s > 0 else H-0.19; px = x if s > 0 else x-0.045; kutu((0.115,0.012,0.13),(px,TV_-0.006,q-0.02),CEL,pah=0.003); [vida((px+a*0.040,TV_-0.012,q-0.02+b*0.048),KRM,0.008,(180,0,0)) for a in (-1,1) for b in (-1,1)]
        boru([(x if s > 0 else x-0.02,TV_-0.01,q-0.045),(x,y+0.44,q-0.045),(x,y+0.36,q-0.044)],0.0095,CEL,14); boru([(x,y+0.40,q-0.045),(x,y+0.30,q-0.044),(x,y+0.270,q-0.020),(x,y+0.268,q+0.012),(x,y+0.300,q+0.040),(x,y+0.352,q+0.048)],0.0125,KK,12); kure(0.0135,(x,y+0.352,q+0.048),KK,n=14)
def zemin_ufak():
    """yürüme yolunun dışında kalan yer eşyası: uzatma kablosu, paspas, talaş"""
    grup("duvar_on"); boru([(-2.665,0.34,2.955),(-2.72,0.12,2.93),(-2.80,0.012,2.86),(-3.10,0.010,2.70),(-3.45,0.010,2.60),(-3.72,0.010,2.35),(-3.90,0.014,2.12),(-3.945,0.10,2.045),(-3.945,0.33,2.035),(-3.945,0.405,2.035)],0.006,z.duz("d86a1c",0.4),8)
    with ic((-3.998,0.45,2.035),(0,90,0)): kutu((0.086,0.086,0.012),(0,0,0.006),PORSELEN,pah=0.004,seg=3); torna([(0.030,0),(0.030,0.004),(0.022,0.004),(0.020,-0.004),(0,-0.004)],(0,0,0.012),PORSELEN,(90,0,0),28); torna([(0,0),(0.019,0.001),(0.020,0.020),(0.013,0.036),(0,0.037)],(0,0,0.013),z.duz("d86a1c",0.4),(90,0,0),24); boru([(0,-0.010,0.040),(0,-0.030,0.050),(0,-0.050,0.053)],0.0075,z.duz("d86a1c",0.4),10)
    # sağ sövede emaye levha (geniş beton yüz bomboştu)
    with ic((0,0,D/2),(0,180,0)): et("sigara",0.150,(2.400,1.66,0.1035),(0,0,1.2)); [vida((2.400+q,1.66+w_,0.1045),CEL,0.006,(90,0,0)) for q,w_ in ((-0.064,0.0935),(0.064,0.0965),(-0.060,-0.0965),(0.068,-0.0935))]
    tebesir_kutusu((-0.98,0,1.62),24)
    # yağ tavası ve üstüpü: lekenin üstünde
    grup("esya_sag"); torna([(0,0.004),(0.150,0.004),(0.176,0.050),(0.186,0.052),(0.187,0.056),(0.176,0.056),(0.150,0.009),(0,0.009)],(1.78,0,0.98),z.duz("303234",0.50,gur=0.10,kir=0.35,kab=0.0010),n=64); simit(0.1862,0.0024,(1.78,0.0560,0.98),z.duz("8d9294",0.34),n=64,m=8); torna([(0,0),(0.150,0),(0.1502,-0.002)],(1.78,0.0165,0.98),z.duz("1c130b",0.05,gur=0.0,kir=0.,kab=0.),n=52)      # dökme demir tava, dibinde yağ
    yer_anahtari(); yer_ufak(); yer_kartonu()
def yer_kartonu():
    """kapı lambasının altına serilmiş, açılmış koli: üç panel, arada kat yeri, uzun kenarlarda yarıklı kanatlar; yağ lekeli, üstünde anahtar"""
    KY = y2.karton_yer(); q = random.Random(12)
    with ic((-1.80,0,2.03),(0,32,0)):
        x = -0.55
        for w_,t_ in ((0.42,0.5),(0.27,-0.7),(0.41,0.6)):
            kutu((w_-0.003,0.0050,0.40),(x+w_/2,0.0050,0),KY,(0,0,t_),0.0012,1,eksen=0)
            for sz in (-1,1):
                kd = q.uniform(2.0,7.5)
                with ic((x+w_/2,0.0052,sz*0.2015),(-sz*kd,q.uniform(-1.2,1.2),0)): kutu((w_-0.020,0.0045,0.148),(0,0,sz*0.075),KY,pah=0.0012,seg=1,eksen=0)
            x += w_
        anahtar((0.28,0.0135,0.02),(-90,0,38),0.250)
def yer_ufak():
    """rafın önünde yarım kalmış iş: tornavida, dökülmüş somun ve vidalar, buruşturulmuş not, kablo artıkları (hepsi yere değer, 3 cm'den alçak)"""
    import bmesh; q = random.Random(41); PR = y2.halka("a9aeb2",0.40,0.5); PN = z.metal("b08a3c",0.35)
    with ic((2.38,0.0128,-0.34)): tornavida((0,0,0),(-90,0,52),"c8321f",0.21)
    for x,zz,b_,mt in ((2.565,-0.235,10,PR),(2.640,-0.150,34,PN),(2.500,-0.110,0,PR)):      # üç iri somun; küçük vidalar ve buruşuk kâğıt uzaktan kir ve çokgen okunuyordu
        torna([(0.0065,0.0004),(0.0145,0.0004),(0.0152,0.0016),(0.0152,0.0104),(0.0145,0.0116),(0.0065,0.0116)],(x,0,zz),mt,(0,b_,0),6,kapali=True)
def tebesir_kutusu(p, a):
    """yerdeki çizimin kutusu: kapağı açık karton kutu, üç tebeşir, çizimi silen bez"""
    KR,TB = z.duz("b98f58",0.9,ol=200.),z.duz("e9e4d6",0.95,ol=260.); q = random.Random(9)
    with ic(p,(0,a,0)):
        kutu((0.150,0.004,0.095),(0,0.003,0),KR,pah=0.001); [kutu(s_,p_,KR,pah=0.001) for s_,p_ in (((0.150,0.040,0.003),(0,0.022,0.046)),((0.150,0.040,0.003),(0,0.022,-0.046)),((0.003,0.040,0.095),(0.0735,0.022,0)),((0.003,0.040,0.095),(-0.0735,0.022,0)))]
        kutu((0.150,0.003,0.093),(0,0.040,-0.092),KR,(-12,0,0),0.001)
        for i in range(8): silindir(0.0078,0.078,(-0.057+i*0.0163,0.014+0.010*(i%2),0.002+q.uniform(-.006,.006)),TB if i%3 else z.duz("e2bcae",0.95),(90,q.uniform(-6,6),0),12,0.001)
        for x,zz,b_,l_ in ((0.150,0.055,35,0.062),(0.205,-0.040,-50,0.040),(-0.165,0.090,80,0.071)): silindir(0.0085,l_*1.15,(x,0.0087,zz),TB,(90,b_,0),16,0.002)
def panel2():
    grup("panel"); import sahne as S_; eski = S_.grup; S_.grup = lambda a: None
    try: S_.panel()
    finally: S_.grup = eski
    with ic((1.55,0,-1.0),(0,-35,0)):
        with ic((0,1.235,-0.150),(-10,0,0)): et("pl_hedef",0.215,(0,0.1285,0.0312)) 
        et("pl_kapak",0.36,(0,0.62,0.2375),h=0.046)
        with ic((0,1.035,0.085),(28.9,0,0)): et("pl_guc",0.064,(0.075,0.0068,-0.030),(-90,0,0)); et("pl_faz",0.064,(0.141,0.0068,-0.030),(-90,0,0)); et("pl_devir",0.072,(0.210,0.0068,-0.030),(-90,0,0)); [et("tus%d" % (r_*5+c_),0.0240,(-0.235+c_*0.052,0.02425,-0.065+r_*0.062),(-90,0,0),puruz=0.24) for r_ in range(3) for c_ in range(5)]
def hepsi():
    import sahne as S_
    S_.KAUCUK = z.lastik()
    for f in (oda,on_duvar,kepenk,altcita,ayna): f()
    S_.tesisat(); lambalar(); tezgah(); takim_panosu(); mantar_pano(); afisler(); cerceve_ic(); S_.cerceve_sandalye(); S_.semaver()
    raflar2(); on_kutular(); kilim(); S_.KAUCUK = LASTIK; S_.ufaklar(); S_.KAUCUK = z.lastik(); bisiklet2(); on_kose(); zemin_ufak()
    S_.makine()
    # tabela makinenin değil duvarın eşyası (Zamanatör gidince yerinde kalır, sıcak ampulleri taban ışığında)
    tb = [o for o in GRUP["makine"] if o.matrix_world.translation.z > 2.4 and o.matrix_world.translation.x > 1.85 and o.matrix_world.translation.y > 2.8]; GRUP["makine"] = [o for o in GRUP["makine"] if o not in tb]; GRUP["esya_sag"] += tb; print("TABELA", len(tb))
    levha_(); panel2(); S_.hareketli()
