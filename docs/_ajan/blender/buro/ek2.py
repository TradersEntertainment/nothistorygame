# ek2.py — büronun ikinci turu, 2: masa üstü (pnömatik istasyon, bankacı lambası, daktilo, evrak sepeti, büyüteç, sümen)
from ek import *
AL = dz("a9853a",0.5,0.05); KECE = kum("7a2226"); CX, CZ = -0.62, 4.66      # istasyonun yeri: Form Z-1 ile kurucu çerçevesinin arasına düşer
def duz_gor(w,h,p,mat,r=(0,0,0),kiv=0.0,n=1,ters=False,kutu_=None):
    """görüntülü düz (hafif kıvrık) yaprak: xy düzleminde, yüz +z; kutu_: görüntü bölgesi (u0,v0,u1,v1; v aşağı)"""
    nx = max(1,n); ny = max(1,n); k = kutu_ or (0,0,1,1); vs = [[(w*(i/nx-0.5),h*(0.5-j/ny),kiv*((abs(2*i/nx-1)*abs(2*j/ny-1))**2.2+0.25*abs(2*j/ny-1)**3)) for i in range(nx+1)] for j in range(ny+1)]
    with ic(p,r): return izgara(vs,mat,"yaprak",uv=True,ters=True,don=lambda u,v: (k[0]+(k[2]-k[0])*u,1-(k[1]+(k[3]-k[1])*v)))
def kagit_(w,h,p,ry,img,kiv=0.0018,rol=0): return duz_gor(w,h,p,gor(img,img,0.90),(-90,ry,rol),kiv,6)
def kemer(w,h,ust,n=10):
    """kemerli kapı dış hattı (saat yönü tersine, tabandan başlar)"""
    a = w/2; P = [(-a+w*i/n,0) for i in range(n)]+[(a,(h-ust)*i/n) for i in range(n)]+[(a*math.cos(math.pi*i/(3*n)),h-ust+ust*math.sin(math.pi*i/(3*n))) for i in range(3*n)]+[(-a,(h-ust)*(1-i/n)) for i in range(n)]; return P
def kapsul_(r_=0.53,ky=0.913):
    """pirinç uçlu posta kapsülü; y ekseninde"""
    k = lambda pr: [(a*r_,b*ky) for a,b in pr]; torna(k([(0,-0.115),(0.034,-0.115),(0.046,-0.110),(0.053,-0.100),(0.053,-0.085),(0.046,-0.080),(0.046,-0.068)]),(0,0,0),PIR,n=36); torna(k([(0.046,0.068),(0.046,0.080),(0.053,0.085),(0.053,0.100),(0.046,0.110),(0.034,0.115),(0,0.115)]),(0,0,0),PIR,n=36); torna(k([(0.045,-0.070),(0.0465,-0.066),(0.0465,0.066),(0.045,0.070)]),(0,0,0),q2._bir("kapcam",lambda m: m.son(m.kar(m.ara(m.gur(m.loc,14.,2),0.3,0.7),q2.hx("c9b98c"),q2.hx("e6dab4")),0.22,0.)),n=36); [torna(k([(0.050,q-0.010),(0.0565,q-0.007),(0.0565,q+0.007),(0.050,q+0.010)]),(0,0,0),KECE,n=36) for q in (-0.092,0.092)]; [boru([(math.cos(a)*0.0375,-0.062,math.sin(a)*0.0375),(math.cos(a)*0.0375,0.062,math.sin(a)*0.0375)],0.0022,PIR,6,False) for a in (0.5,2.07,3.64,5.21)]
def tup_cam():
    """gözetleme camı: kaburgalar arasında altı pencere; koyu şişe yeşili, kenarda kalınlık, çapraz iki parıltı"""
    def f(m):
        d = m.ayir(m.attr("resuv").outputs["Vector"]); f_ = m.mat('FRACT',m.mat('ADD',m.mat('MULTIPLY',d[0],6.),0.5)); e = m.mat('ABSOLUTE',m.mat('SUBTRACT',f_,0.5)); a = m.kar(m.ara(e,0.10,0.46),q2.hx("6f9c8b"),q2.hx("1c3a33"))
        a = m.kar(m.ara(d[1],0.0,0.35,0.55,0.),a,q2.hx("22443b")); s_ = m.mat('FRACT',m.mat('MULTIPLY',m.mat('SUBTRACT',d[1],m.mat('MULTIPLY',f_,0.20)),2.0)); b1 = m.mat('MULTIPLY',m.ara(s_,0.52,0.535),m.ara(s_,0.62,0.635,1.,0.)); b2 = m.mat('MULTIPLY',m.ara(s_,0.665,0.675),m.ara(s_,0.69,0.70,1.,0.))
        k = m.mat('MULTIPLY',m.mat('MAXIMUM',b1,b2),m.ara(e,0.36,0.42,1.,0.)); a = m.kar(m.mat('MULTIPLY',k,0.72),a,q2.hx("eef6ea")); return m.son(a,0.12,0.,bevel=0.)
    return q2._bir("tupcam2",f)
def istasyon():
    grup("esya"); PB = q2.met("b8964c",0.46,0.25); EM = emaye("2c5a47",0.28,0.5); IC = dz("cdbf98",0.55,0.05,0.6); Hh = H-0.820
    with ic((CX,0.820,CZ),(0,180,0)):      # yerel +z oyuncuya bakar, +x ekranda sağ
        kutu((0.292,0.012,0.212),(0,0.006,0),CEVK,pah=0.005,seg=3); kutu((0.276,0.026,0.196),(0,0.021,0),CEV,pah=0.009,seg=4); y0 = 0.034; dis = kemer(0.236,0.340,0.112); ic_ = kemer(0.128,0.232,0.062); N = len(dis); d2 = 0.086; oy = 0.016
        def h(P,z_,sx=1.,sy=1.,dy=0.): return [(a*sx,y0+dy+b*sy,z_) for a,b in P]
        izgara([h(dis,-d2,0.955,0.982),h(dis,-d2+0.003,0.982,0.993),h(dis,-d2+0.009),h(dis,d2-0.010),h(dis,d2-0.003,0.985,0.994),h(dis,d2,0.955,0.982,0.001),h(ic_,d2,1.06,1.03,oy-0.003),h(ic_,d2-0.003,1.,1.,oy)],EM,"govde",kap=True,ters=False,eksen=1)
        izgara([h(ic_,d2-0.003,1.,1.,oy),h(ic_,-d2+0.020,1.,1.,oy)],IC,"oda",kap=True,ters=False,eksen=1)
        for P,z_,s_ in ((ic_,-d2+0.020,1),(dis,-d2,-1)):
            bm = bmesh.new(); q = h(P,z_,1. if s_ > 0 else 0.955,1. if s_ > 0 else 0.982,oy if s_ > 0 else 0.); f = [bm.verts.new(v) for v in q]; bm.faces.new(f if s_ > 0 else f[::-1]); ekle(bm,IC if s_ > 0 else EM,duz=True,eksen=1,ad="arka")
        # iç: yay + tabla; kapak çerçevesi, orta kayıt, menteşe, mandal
        sarmal(0.026,0.0028,0.030,3,(0,y0+oy+0.014,0),CELK,n=6,bol=18); boru([(a*1.055,y0+oy+0.002+b*1.022,d2+0.004) for a,b in ic_],0.0072,PIR,10,False,1,True); boru([(-0.064,y0+oy+0.150,d2+0.003),(0.064,y0+oy+0.150,d2+0.003)],0.0042,PIR,8,False)
        for q in (0.045,0.135): silindir(0.0068,0.030,(-0.0745,y0+oy+q,d2+0.006),PIRE,n=18); kutu((0.030,0.022,0.005),(-0.090,y0+oy+q,d2+0.002),PIRE,pah=0.0018); [vida((-0.098,y0+oy+q+e,d2+0.0045),PIR,0.0030,(90,0,0)) for e in (-0.006,0.006)]
        with ic((0.079,y0+oy+0.098,d2+0.004)): torna([(0,0),(0.012,0),(0.012,0.005),(0.006,0.008),(0.006,0.016),(0,0.016)],(0,0,0),PIR,(90,0,0),n=22); boru([(0.0,0.012,0.016),(0.0,-0.030,0.018)],0.0045,PIR,10,False); kure(0.0072,(0.0,-0.033,0.018),PIR,n=16)
        kutu((0.140,0.034,0.006),(0,y0+0.283,d2+0.002),PIR,pah=0.0025,seg=3); duz_gor(0.128,0.0265,(0,y0+0.283,d2+0.0054),gor("p_kapsul","p_kapsul",0.55)); [vida((s*0.0665,y0+0.283,d2+0.005),PIRE,0.0026,(90,0,0)) for s in (-1,1)]
        duz_gor(0.150,0.0205,(0,0.0215,0.0985),gor("p_hava","p_hava",0.5))
        for s in (-1,1): [boru([(s*0.119,y0+0.045+i*0.017,-0.030),(s*0.1205,y0+0.045+i*0.017,0.030)],0.0030,PIRE,6,False) for i in range(5)]      # yan hava yarıkları
        # boyun, camlı gözetleme bölümü (iç yüzü görünen silindir: kapsül önünden geçer), kafes
        torna([(0.108,y0+0.318),(0.104,y0+0.330),(0.082,y0+0.342),(0.062,y0+0.352),(0.054,y0+0.362),(0.056,y0+0.366),(0.056,y0+0.384),(0.048,y0+0.390),(0.037,y0+0.390)],(0,0,0),PIR,n=44); g0, g1 = y0+0.388, y0+0.640; cm = tup_cam(); n = 40; izgara([[(math.sin(TAU*i/n)*0.0365,y,math.cos(TAU*i/n)*0.0365) for i in range(n+1)] for y in (g0,g1)],cm,"cam",uv=True,ters=False,eksen=1)
        for i in range(6): a = TAU*(i+0.5)/6; boru([(math.sin(a)*0.0400,g0-0.004,math.cos(a)*0.0400),(math.sin(a)*0.0400,g1+0.004,math.cos(a)*0.0400)],0.0024,PIR,8,False)
        torna([(0.0362,-0.005),(0.0435,-0.005),(0.0450,0),(0.0435,0.005),(0.0362,0.005)],(0,(g0+g1)/2,0),PIR,n=36,kapali=True)
        # hat: camdan çıkar, geniş yayla geriye duvara kırılır, FORM Z-1 ile kurucu çerçevesinin arasından tavana çıkar (r 3,1 cm)
        w_ = lambda x,y,z_: (CX-x,y-0.820,CZ-z_); RB = 0.0275; XD = -0.930; ZD = D-0.078
        kn = [w_(*q) for q in ((CX,0.820+g1-0.004,CZ),(CX,1.545,CZ),(-0.628,1.655,4.690),(-0.646,1.780,4.780),(-0.675,1.905,4.930),(-0.712,2.020,5.110),(-0.756,2.125,5.320),(-0.803,2.220,5.530),(-0.848,2.306,5.700),(-0.888,2.392,5.825),(-0.916,2.490,5.898),(XD,2.610,ZD),(XD,2.740,ZD),(XD,H-0.004,ZD))]; boru(kn,RB,PB,24,True,5)
        def flans(p,yon,k=1.):
            v = Vector(yon).normalized(); q = Vector((0,1,0)).rotation_difference(v).to_matrix().to_4x4(); EBEVEYN.append(EBEVEYN[-1]@T(p)@q)
            torna([(RB-0.001,-0.018),(RB+0.005,-0.016),(RB+0.005,-0.008),((RB+0.019)*k,-0.006),((RB+0.021)*k,-0.002),((RB+0.021)*k,0.002),((RB+0.019)*k,0.006),(RB+0.005,0.008),(RB+0.005,0.016),(RB-0.001,0.018)],(0,0,0),PIR,n=40); [vida((math.cos(TAU*i/6)*(RB+0.0125)*k,0.006,math.sin(TAU*i/6)*(RB+0.0125)*k),PIRE,0.0040) for i in range(6)]; EBEVEYN.pop()
        flans((0,g1+0.010,0),(0,1,0),1.02); flans(kn[5],Vector(kn[6])-Vector(kn[4])); flans(kn[8],Vector(kn[9])-Vector(kn[7])); flans(kn[12],(0,1,0))
        # duvar kelepçesi ve tavan rozeti
        with ic(w_(XD,2.860,D),(0,0,0)): torna([(0,0),(0.040,0),(0.042,0.005),(0.030,0.010),(0.012,0.014),(0.012,0.050),(0,0.050)],(0,0,0),PIRE,(90,0,0),n=30)
        torna([(RB-0.001,-0.010),(RB+0.007,-0.009),(RB+0.007,0.009),(RB-0.001,0.010)],w_(XD,2.860,ZD),PIRE,n=32); torna([(RB-0.002,-0.030),(RB+0.006,-0.026),(RB+0.018,-0.014),(0.070,-0.008),(0.072,0),(0,0)],w_(XD,H,ZD),PIR,n=40)
        # basınç göstergesi: gövdenin omzundan dirsekli boruyla
        boru([(0.100,y0+0.268,0.012),(0.142,y0+0.276,0.014),(0.158,y0+0.300,0.016),(0.160,y0+0.332,0.018)],0.0078,PIR,12); silindir(0.0125,0.014,(0.112,y0+0.269,0.012),PIRE,(0,0,90),6,pah=0.002); silindir(0.0125,0.014,(0.160,y0+0.330,0.018),PIRE,(0,0,0),6,pah=0.002)
        with ic((0.160,y0+0.394,0.022),(-8,-10,0)):
            torna([(0,-0.022),(0.046,-0.022),(0.056,-0.016),(0.058,0.004),(0.058,0.012),(0.053,0.015),(0.049,0.011),(0.0485,0.006)],(0,0,0),PIR,(90,0,0),n=48); duz_gor(0.0975,0.0975,(0,0,0.0068),gor("gosterge","gosterge",0.32)) if False else None; bm = bmesh.new(); c = bm.verts.new((0,0,0.0068)); hal = [bm.verts.new((math.cos(TAU*i/40)*0.0490,math.sin(TAU*i/40)*0.0490,0.0068)) for i in range(40)]; [bm.faces.new((c,hal[i],hal[(i+1)%40])) for i in range(40)]; resuv(ekle(bm,gor("gosterge","gosterge",0.32),duz=True,eksen=0,ad="kadran"),lambda v: (v[0]/0.100+0.5,v[1]/0.100+0.5))
            with ic((0,0,0.0085),(0,0,38)): levha([(-0.0018,-0.012),(0.0018,-0.012),(0.0010,0.036),(-0.0010,0.036)],0.0010,(0,0,0),dz("a01c20",0.4),pah=0); torna([(0,0),(0.0050,0),(0.0045,0.003),(0,0.004)],(0,0,0),PIR,(90,0,0),n=18)
    # kolun yuvası (kolun kendisi ayrı parça)
    with ic((-0.92,0.820,4.66)): torna([(0,0),(0.050,0),(0.053,0.004),(0.050,0.012),(0.042,0.018),(0.040,0.026),(0.034,0.030),(0,0.030)],(0,0,0),CEVK,n=40); kutu((0.018,0.004,0.056),(0,0.031,0),PIR,pah=0.001); [vida((s*0.022,0.030,q),PIRE,0.0036) for s in (-1,1) for q in (-0.018,0.018)]; [levha([(-0.022,0.0),(0.022,0.0),(0.018,0.020),(0.008,0.032),(-0.008,0.032),(-0.018,0.020)],0.004,(s*0.013,0.030,0),PIR,(0,90,0),pah=0.001) for s in (-1,1)]
    # kapsül yuvası: iki yanaklı ceviz beşik, yatık kapsül
    with ic((-0.965,0.820,4.425),(0,4,0)):
        kutu((0.236,0.013,0.118),(0,0.0065,0),CEVK,pah=0.005,seg=3); yr = 0.0445
        for s in (-1,1): pr = [(-0.050,0.0),(0.050,0.0),(0.050,0.034),(0.046,0.040)]+[(0.0275*math.cos(q),0.0450-0.0275*math.sin(q)) for q in [0.40+(math.pi-0.80)*i/14 for i in range(15)]]+[(-0.046,0.040),(-0.050,0.034)]; levha(pr,0.016,(s*0.072,0.012,0),CEV,(0,90,0),pah=0.003)
        with ic((0.0,0.0575,0),(0,0,90)): kapsul_()
def lamba_():
    """bankacı lambası: dışı zümrüt, içi opal cam; kenarı kalın, uçları koyu, ampulün önü açık"""
    grup("esya"); XL = -0.27
    with ic((XL,0.820,4.60)):
        torna([(0,0),(0.074,0),(0.079,0.005),(0.077,0.011),(0.066,0.016),(0.050,0.019),(0.034,0.026),(0.020,0.036),(0.012,0.052),(0,0.054)],(0,0,0),PIR,n=52); torna([(0.0075,0.044),(0.0075,0.110),(0.012,0.118),(0.014,0.126),(0.012,0.134),(0.0075,0.142),(0.007,0.242),(0.011,0.250),(0.012,0.258),(0.008,0.266),(0,0.268)],(0,0,0),PIR,n=28); y0 = 0.262
        [boru([(0,0.252,0),(s*0.050,0.256,-0.001),(s*0.100,y0+0.020,0),(s*0.128,y0+0.010,0)],0.0042,PIR,10) for s in (-1,1)]
        nb, nx = 22, 34
        def ab(L_,dz_,dy,yy): 
            vs = []
            for i in range(nx+1):
                u = math.sin((2*i/nx-1)*math.pi/2); k = max(0.,1-abs(u)**4.2)**(1/2.4); vs.append([(u*L_,yy+dy*math.sin(math.pi*j/nb)**0.80*k,dz_*math.cos(math.pi*j/nb)*(0.62+0.38*k)) for j in range(nb+1)])
            return vs
        U = lambda u,v: (2*u-1,2*v-1)
        def cm(m):
            d = m.ayir(m.attr("resuv").outputs["Vector"]); u = m.mat('ABSOLUTE',d[1]); v = m.mat('ABSOLUTE',d[0]); s = m.mat('MULTIPLY',m.mat('MULTIPLY',m.ara(u,0.0,0.50,0.30,1.),m.ara(u,0.55,0.99,1.,0.0)),m.ara(v,0.05,0.80,1.,0.0)); s = m.mat('POWER',s,1.35); g = m.gur(m.loc,5.,2); return m.son(m.kar(m.ara(g,0.3,0.7),q2.hx("0f5a38"),q2.hx("177048")),0.12,0.,isik=m.kar(s,(0.0006,0.0022,0.0010),(0.046,0.098,0.026)))
        izgara(ab(0.136,0.071,0.070,y0),q2._bir("zumrut",cm),"abajur",uv=True,ters=True,don=U,eksen=0)
        op = q2._bir("opal",lambda m: (lambda d: m.son(q2.hx("efe6cc"),0.35,0.,isik=m.kar(m.ara(m.mat('ABSOLUTE',d[1]),0.1,0.95,1.,0.),(0.03,0.022,0.011),(0.26,0.19,0.09))))(m.ayir(m.attr("resuv").outputs["Vector"]))); izgara(ab(0.131,0.0665,0.0655,y0),op,"opal",uv=True,ters=False,don=U,eksen=0)
        d_, i_ = ab(0.136,0.071,0.070,y0), ab(0.131,0.0665,0.0655,y0); kn = q2._bir("camkenar",lambda m: m.son(q2.hx("9fd0ae"),0.15,0.,isik=(0.004,0.011,0.005)))
        for j in (0,nb): izgara([[r[j] for r in d_],[(r[j][0],r[j][1]-0.0012,r[j][2]) for r in i_]],kn,"kenar",ters=j != 0,eksen=0)
        silindir(0.0125,0.150,(0,y0+0.030,0),isil("ffd9a0",1.0,"fff0d0"),(0,0,90),18); [silindir(0.0135,0.022,(s*0.086,y0+0.030,0),PIR,(0,0,90),18) for s in (-1,1)]
        for i in range(9): kure(0.0030,(0.040+0.0004*math.sin(i),y0-0.010-i*0.0105,0.046),PIR,n=8)
        torna([(0,0.010),(0.004,0.009),(0.0062,0.002),(0.0048,-0.006),(0,-0.008)],(0.040,y0-0.114,0.046),PIR,n=14)
def daktilo2(p):
    """1930'lar masa daktilosu; tuşlar +z'ye (koltuğa), yazılı yüz koltuğa"""
    G = emaye("7a2a2a",0.27,0.9); GK = emaye("5a1d20",0.32,0.6)
    with ic(p):
        pr = [(-0.160,0.012),(0.158,0.012),(0.176,0.020),(0.182,0.032),(0.176,0.043),(0.120,0.062),(0.064,0.084),(0.052,0.092),(0.046,0.108),(0.040,0.122),(0.026,0.132),(-0.030,0.136),(-0.100,0.134),(-0.134,0.126),(-0.156,0.108),(-0.168,0.082),(-0.172,0.052),(-0.169,0.024)]
        levha([(-a,b) for a,b in pr][::-1],0.340,(0,0,0),G,(0,90,0),pah=0.006,eksen=0); pk = [(a*1.015,b*1.03+0.001) for a,b in pr]
        for s in (-1,1): levha([(-a,b) for a,b in pk][::-1],0.020,(s*0.178,0,0),G,(0,90,0),pah=0.007,eksen=1); [torna([(0,0),(0.017,0),(0.019,0.008),(0.011,0.015),(0,0.015)],(s*0.155,0,b),q2.dz("2a2826",0.8),n=20) for b in (-0.135,0.140)]; boru([(s*0.1885,b,a) for a,b in ((-0.150,0.036),(-0.146,0.088),(-0.122,0.112),(-0.030,0.116),(0.022,0.108),(0.036,0.080),(0.140,0.040),(0.150,0.030),(0.130,0.026),(-0.130,0.026))],0.0013,AL,6,True,4,True)
        # arka yüz (oyuncuya bakan): marka levhası ve soluk yarıkları
        with ic((0,0.060,-0.1715),(0,180,0)):
            kutu((0.158,0.042,0.004),(0,0,0.0),PIR,pah=0.0015,seg=2); duz_gor(0.150,0.0355,(0,0,0.0024),gor("p_marka","p_marka",0.35)); [kutu((0.0055,0.046,0.006),(s*(0.094+i*0.0125),0,-0.0010),q2.dz("1c0e0e",0.7),pah=0.002) for s in (-1,1) for i in range(5)]; [kutu((0.0045,0.046,0.007),(s*(0.1002+i*0.0125),0,0.0008),G,pah=0.002) for s in (-1,1) for i in range(5)]
        # tuş kuyusu ve tuşlar
        tz = gor("tus","tus",0.30)
        for r_ in range(4):
            for c in range(11):
                x_ = -0.148+c*0.0280+(3-r_)*0.0040; zz = 0.074+r_*0.0275; yy = 0.106-r_*0.0128; boru([(x_,yy-0.030,zz-0.010),(x_,yy-0.003,zz)],0.0019,CELK,6,False); torna([(0,-0.0025),(0.0095,-0.0025),(0.0112,0.0002),(0.0106,0.0030),(0.0092,0.0036)],(x_,yy,zz),CELK,(12,0,0),n=18)
                with ic((x_,yy,zz),(12,0,0)): bm = bmesh.new(); m0 = bm.verts.new((0,0.0036,0)); hl = [bm.verts.new((math.cos(-TAU*i/16)*0.0094,0.0034,math.sin(-TAU*i/16)*0.0094)) for i in range(16)]; [bm.faces.new((m0,hl[i],hl[(i+1)%16])) for i in range(16)]; resuv(ekle(bm,tz,duz=True,eksen=0,ad="tus"),lambda v,c=c,r_=r_: ((c+0.5+v[0]/0.0205)/11,1-(r_+0.5+v[2]/0.0205)/4))
        kutu((0.170,0.008,0.014),(0.0,0.052,0.181),CEVK,(10,0,0),pah=0.0035,seg=3)
        # yazı kolları, şerit makaraları
        torna([(0.030,0.0),(0.062,0.010),(0.066,0.016),(0.030,0.008)],(0,0.128,0.005),CELK,n=40,kapali=True); [boru([(math.cos(q)*0.030,0.133,0.005+math.sin(q)*0.030),(math.cos(q)*0.061,0.145,0.005+math.sin(q)*0.050)],0.0013,CELK,5,False) for q in [math.pi*(0.08+0.84*i/22) for i in range(23)]]
        for s in (-1,1): torna([(0,0),(0.037,0),(0.0385,0.005),(0.036,0.010),(0.013,0.012),(0.010,0.018),(0,0.018)],(s*0.105,0.134,-0.036),GK,n=36); simit(0.027,0.0018,(s*0.105,0.1455,-0.036),AL,n=30,m=6)
        boru([(-0.075,0.146,-0.040),(-0.02,0.156,-0.086),(0.02,0.156,-0.086),(0.075,0.146,-0.040)],0.0022,q2.dz("7a1c22",0.7),6)
        # şaryo
        yk, zk = 0.172, -0.128; silindir(0.0215,0.400,(0,yk,zk),q2.dz("2b2928",0.62),(0,0,90),32); [silindir(0.0245,0.006,(s*0.203,yk,zk),CELK,(0,0,90),30) for s in (-1,1)]; [torna([(0,0),(0.022,0),(0.0245,0.004),(0.0245,0.018),(0.021,0.024),(0,0.027)],(s*0.212,yk,zk),q2.dz("2e2220",0.30),(0,0,-90*s),n=30) for s in (-1,1)]; kutu((0.424,0.016,0.034),(0,yk-0.028,zk-0.014),G,pah=0.005,seg=3); [levha([(-0.036,-0.032),(0.040,-0.032),(0.040,0.006),(0.024,0.026),(-0.010,0.030),(-0.036,0.014)],0.012,(s*0.194,yk,zk),G,(0,90,0),pah=0.004) for s in (-1,1)]
        boru([(-0.205,yk+0.016,zk+0.020),(-0.232,yk+0.034,zk+0.056),(-0.248,yk+0.040,zk+0.108)],0.0046,CELK,10); torna([(0,0),(0.0075,0.002),(0.009,0.010),(0.006,0.018),(0,0.020)],(-0.249,yk+0.040,zk+0.104),q2.dz("2e2220",0.3),(80,0,0),n=16); boru([(-0.160,yk+0.026,zk+0.013),(0.160,yk+0.026,zk+0.013)],0.0030,CELK,8,False); [silindir(0.0065,0.015,(q,yk+0.026,zk+0.014),q2.dz("2b2928",0.6),(0,0,90),14) for q in (-0.09,0.0,0.09)]; [boru([(s*0.160,yk+0.026,zk+0.013),(s*0.190,yk+0.006,zk-0.006)],0.0026,CELK,6,False) for s in (-1,1)]
        # kâğıt: silindirden yükselir; +z yüzü yazılı, -z yüzü boş; altta kâğıt tablası
        def P(u,t,o): return ((u-0.5)*0.208,yk+0.010+0.224*t,zk-0.0225-0.010*math.sin(t*1.5)-0.026*t*t+0.0025*math.sin(u*3.1)*t+o)
        n, m = 6, 14; izgara([[P(i/n,1-j/m,0.0004) for i in range(n+1)] for j in range(m+1)],gor("kagit3","kagit3",0.90),"kagit",uv=True,ters=True,don=lambda u,v: (u,1-v*0.76)); izgara([[P(i/n,1-j/m,-0.0004) for i in range(n+1)] for j in range(m+1)],gor("kagit3a","kagit3a",0.90),"kagit",uv=True,ters=False,don=lambda u,v: (u,1-v*0.76))
        levha([(-0.115,0),(0.115,0),(0.115,0.052),(0.100,0.066),(-0.100,0.066),(-0.115,0.052)],0.0025,(0,yk+0.004,zk-0.037),G,(-10,0,0),pah=0.001)
def tel(nok, mat, rr=0.0024, kapali=False): return boru(nok,rr,mat,7,False,1,kapali)
def sepet():
    """iki katlı tel evrak sepeti; kâğıt telin içinde boşlukla durur"""
    grup("esya"); TE = q2.met("a07c3c",0.42); w, d, k = 0.132, 0.176, 0.026
    def halka(y,a=w,b=d): return [(-a+k*0.4,y,-b),(a-k*0.4,y,-b),(a,y,-b+k*0.4),(a,y,b-k*0.4),(a-k*0.4,y,b),(-a+k*0.4,y,b),(-a,y,b-k*0.4),(-a,y,-b+k*0.4)]
    with ic((-0.885,0.820,3.985),(0,5,0)):
        rn = random.Random(5)
        for yy in (0.016,0.104):
            tel(halka(yy),TE,0.0028,True); tel(halka(yy+0.046),TE,0.0028,True); [tel([(-w+0.019+i*0.0188,yy+0.044,-d),(-w+0.019+i*0.0188,yy,-d),(-w+0.019+i*0.0188,yy,d),(-w+0.019+i*0.0188,yy+0.044,d)],TE,0.0017) for i in range(13)]; [tel([(-w,yy+0.045,q),(-w,yy,q),(w,yy,q),(w,yy+0.045,q)],TE,0.0021) for q in (-0.10,0.0,0.10)]
            n_ = 5 if yy < 0.05 else 3
            for i in range(n_): kutu((0.210,0.0030,0.297),(rn.uniform(-.005,.005),yy+0.0045+i*0.0034,rn.uniform(-.005,.005)),q2.dz(rn.choice(("e2d6b8","d9cba6","e8dfc6")),0.9,0.04,0.7),(0,rn.uniform(-1.6,1.6),0),pah=0.0004,seg=1)
            kagit_(0.210,0.297,(0.001,yy+0.0045+n_*0.0034-0.0012,-0.001),180+(1.5 if yy > 0.05 else -1.2),"kagit1" if yy > 0.05 else "kagit2",0.0022)
        for a in (-1,1):
            for b in (-1,1): tel([(a*w,0.004,b*(d-0.02)),(a*w,0.158,b*(d-0.02))],TE,0.0032); kure(0.0058,(a*w,0.0055,b*(d-0.02)),TE,n=12); kure(0.0052,(a*w,0.160,b*(d-0.02)),TE,n=12)
        with ic((0,0.128,-d-0.002),(0,180,0)): kutu((0.078,0.026,0.003),(0,0,0),PIRE,pah=0.001); duz_gor(0.070,0.0205,(0,0,0.0018),gor("p_gelen","p_gelen",0.6))
def mercek_():
    """bombeli cam: altındaki pusulanın iri görüntüsü (d/mercek.png), kenarda kararma ve pencere parıltısı"""
    n = 48; pr = [(0.0,0.0142),(0.010,0.0139),(0.022,0.0127),(0.033,0.0101),(0.0400,0.0062),(0.0408,0.0040)]; bm = bmesh.new(); c = bm.verts.new((0,pr[0][1],0)); hl = [[bm.verts.new((math.cos(TAU*i/n)*r,y,math.sin(TAU*i/n)*r)) for i in range(n)] for r,y in pr[1:]]; [bm.faces.new((c,hl[0][(i+1)%n],hl[0][i])) for i in range(n)]; [bm.faces.new((a[i],a[(i+1)%n],b[(i+1)%n],b[i])) for a,b in zip(hl,hl[1:]) for i in range(n)]
    q = math.radians(32-0); cs,sn = math.cos(q),math.sin(q); f = lambda v: (0.5-(v[0]*cs+v[2]*sn)/0.0830,0.5+(-v[0]*sn+v[2]*cs)/0.0830); resuv(ekle(bm,gor("mercek","mercek",0.06),eksen=0,ad="mercek"),f)
def hokka_cam():
    """kesme cam hokka: altta mürekkep, üstte açık cam, omuzda ışık çizgisi"""
    def f(m):
        y = m.ayir(m.dunya)[2]; a = m.kar(m.ara(y,0.8620,0.8632),q2.hx("16263f"),q2.hx("9cc0c6")); a = m.kar(m.mat('MULTIPLY',m.ara(y,0.8605,0.8620),m.ara(y,0.8632,0.8645,1.,0.)),a,q2.hx("5f86a8")); a = m.kar(m.mat('MULTIPLY',m.kenar(0.0025,0.02,0.20),0.75),a,q2.hx("dcecec")); a = m.kar(m.ara(y,0.834,0.841,0.8,0.),a,q2.hx("3f6a92")); return m.son(a,0.10,0.,bevel=0.0012)
    return q2._bir("hokkacam",f)
def masaustu():
    grup("mob"); mz = 4.3; x0,x1,z0,z1 = -0.47,0.69,4.03,4.62; kutu((x1-x0,0.0022,z1-z0),((x0+x1)/2,0.8209,(z0+z1)/2),q2.sumen(x0,x1,z0,z1),pah=0.0008,seg=2,eksen=0); g = 0.016
    for a,b in (((x1-x0-2*g,0.0005,0.0036),((x0+x1)/2,z0+g)),((x1-x0-2*g,0.0005,0.0036),((x0+x1)/2,z1-g)),((0.0036,0.0005,z1-z0-2*g),(x0+g,(z0+z1)/2)),((0.0036,0.0005,z1-z0-2*g),(x1-g,(z0+z1)/2))): kutu(a,(b[0],0.8222,b[1]),AL,pah=0,seg=1)
    istasyon(); from ek4 import istasyon_arka; istasyon_arka(); lamba_(); grup("esya"); daktilo2((0.45,0.8215,4.27)); sepet()
    # ıstampa, form destesi
    with ic((0.80,0.820,3.95),(0,-7,0)):
        BK = q2.sac('3a4450',0.36); kutu((0.156,0.015,0.110),(0,0.0075,0),BK,pah=0.0055,seg=4); kutu((0.132,0.004,0.086),(0,0.0150,0),q2.dz('16181a',0.6),pah=0.0015); kutu((0.122,0.008,0.076),(0,0.0165,0),q2.kum("8a1820"),pah=0.0036,seg=4); [silindir(0.0042,0.034,(q,0.0155,0.0560),CELK,(0,0,90),14) for q in (-0.052,0.0,0.052)]
        with ic((0,0.0160,0.0575),(20,0,0)): kutu((0.156,0.108,0.011),(0,0.056,0.004),BK,pah=0.005,seg=4); duz_gor(0.128,0.075,(0,0.056,-0.0021),gor('p_istampa','p_istampa',0.55),(0,180,0)); kutu((0.036,0.010,0.005),(0,0.112,0.004),CELK,pah=0.002)
    [kutu((0.215,0.0012,0.300),(0.95+dx,0.8208+0.0013*i,4.40+dz_),q2.dz(c,0.9,0.04,0.7),(0,r_,0),pah=0,seg=1) for i,(dx,dz_,r_,c) in enumerate(((0.012,0.006,-5,"d9cba6"),(-0.006,0.010,3,"e2d6b8"),(0.003,-0.004,-1,"e8dfc6")))]; kagit_(0.213,0.300,(0.95,0.8242,4.40),0,"form",0.0010)
    # hokka takımı
    with ic((0.05,0.822,4.665),(0,-4,0)):
        kutu((0.190,0.014,0.092),(0,0.007,0),CEVK,pah=0.005,seg=3); CM = hokka_cam(); [torna([(0,0.014),(0.023,0.014),(0.0265,0.018),(0.0275,0.026),(0.0265,0.040),(0.0215,0.050),(0.0130,0.055),(0.0125,0.058),(0,0.058)],(s*0.052,0,-0.006),CM,(0,22.5,0),n=8) for s in (-1,1)]; [torna([(0.0128,0.055),(0.0158,0.056),(0.0165,0.060),(0.0165,0.067),(0.0145,0.071),(0.0085,0.074),(0.0060,0.080),(0,0.082)],(s*0.052,0,-0.006),PIR,n=24) for s in (-1,1)]; boru([(-0.075,0.0185,0.032),(0.080,0.0185,0.032)],0.0045,q2.dz("6b1c20",0.3),12,False); torna([(0,0),(0.0045,0.0),(0.0014,0.020),(0,0.021)],(0.080,0.0185,0.032),PIR,(0,0,-90),n=12)
    # fincan ve tabak
    with ic((0.10,0.821,3.92),(0,-28,0)):
        PO = q2.dz("e4dcca",0.24,0.03,0.7); KZ = q2.dz("7a2428",0.3); torna([(0,0.0),(0.036,0.0),(0.040,0.003),(0.054,0.008),(0.0675,0.0135),(0.0685,0.0155),(0.066,0.0160),(0.052,0.0110),(0.034,0.0065),(0,0.0060)],(0,0,0),PO,n=52); simit(0.0600,0.0009,(0,0.0140,0),KZ,n=52,m=6); torna([(0,0.0062),(0.020,0.0062),(0.0215,0.010),(0.024,0.016),(0.0335,0.034),(0.0385,0.056),(0.0395,0.063),(0.0385,0.0645),(0.0370,0.063),(0.0355,0.054),(0.0310,0.036),(0.020,0.018),(0,0.016)],(0,0,0),PO,n=48); torna([(0,0.0535),(0.0352,0.0535)],(0,0,0),q2.dz("2a150b",0.16,0.05,0.),n=36); boru([(0.036,0.054,0),(0.054,0.055,0),(0.060,0.040,0),(0.049,0.026,0),(0.030,0.028,0)],0.0034,PO,10); simit(0.0392,0.0010,(0,0.0585,0),KZ,n=48,m=6)
        boru([(-0.050,0.0165,0.030),(-0.010,0.0155,0.052),(0.030,0.0175,0.058)],0.0022,CELK,8); kure(0.0095,(-0.056,0.0170,0.026),CELK,s=(1.35,0.35,0.9),n=16)
    # büyüteç: altındaki pusulanın yazısı camda iki kat iri görünür (okuyan memur koltukta oturmaz, masanın önünde durur)
    with ic((-0.225,0.8206,3.932),(0,0,0)): kutu((0.148,0.0008,0.105),(0,0.0004,0),q2.dz('eadfbe',0.9,0.04,0.7),pah=0,seg=1); duz_gor(0.148,0.105,(0,0.0011,0),gor('not','not',0.90),(-90,180,0),0.0012,6)
    with ic((-0.235,0.8205,3.925),(0,32,0)):
        simit(0.0440,0.0052,(0,0.0062,0),PIR,n=52,m=12); mercek_(); torna([(0,0),(0.0062,0),(0.0062,0.016),(0.0085,0.018),(0.0085,0.024),(0,0.024)],(0.046,0.0066,0),PIR,(0,0,-90),n=20); torna([(0,0),(0.0072,0),(0.0088,0.020),(0.0078,0.060),(0.0098,0.092),(0.0070,0.104),(0,0.106)],(0.068,0.0092,0),CEVK,(0,0,-90),n=22)
