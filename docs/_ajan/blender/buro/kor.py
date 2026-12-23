# kor.py — koridor, bekleme salonu, çay ocağı, kostüm deposu (Bureau yerel koordinatları: koridor z 0 → −84, x −2..2). Odanın dili: ceviz, petrol lambri, raporlu duvar kâğıdı, pirinç.
#   Malzeme adı "kütüphane|renk|pürüz": kor_derle.py aynı kütüphane karesini tek yüzeyde toplar, renk ve pürüz köşe rengine yazılır.
import sys; sys.path[0:0] = ["/root/is/blender/buro","/root/is/blender/yatak","/root/is/blender/sokak","/root/is/blender/garaj"]
import ofis as O; O.HATA = 0.0011
from ofis import *
from ek import izgara
import bmalz as q2, os
from mathutils import Vector, noise
_M = {}
def mal(k, h="ffffff", pz=None):
    ad = f"{k}|{h}|{pz if pz is not None else ''}"
    if ad not in _M: _M[ad] = bpy.data.materials.new(ad)
    return _M[ad]
CE = mal("ahsap","5c3520"); CK = mal("ahsap","452718"); ME = mal("ahsap","8a5c36"); PE = mal("petrol"); PI = mal("metal","c09544",0.30); PE_ = mal("metal","8f6e34",0.42); CL = mal("metal","9a9fa4",0.32); KO = mal("metal","b06a3c",0.28); SV = mal("siva","d8c9a2"); TV = mal("siva","cfc3a2"); AL = mal("boya","d2c39c",0.7); DV = mal("duvar"); KA = mal("karo"); PA = mal("parke"); YO = mal("yolluk"); SI = mal("boya","171412",0.5); KG = mal("boya","e6dcc0",0.85); DE = mal("deri","6a2a20"); DEK = mal("deri","4a1c16"); CM = mal("boya","0b3f29",0.12)
isik_ = lambda h, g: mal("isik",h,g)
W2 = 2.0; HK = 3.4; KAG = 2.50; COR = 84.0
OPW = [(-4.2,-8.6),(-15.3,-18.7),(-27.3,-31.2),(-33.0,-35.0)]; OPE = [(-2.2,-7.0),(-10.5,-17.5),(-19.0,-23.4),(-25.0,-28.5),(-29.2,-31.2),(-36.5,-55.5)]
KAPI = [(1,-8.5,"e8c070"),(-1,-12.25,"ffe090"),(-1,-25.5,"f0e8d8"),(-1,-38.0,"9a7ad8"),(-1,-42.5,"7a9a6a"),(-1,-47.0,"ff6a2a"),(-1,-51.5,"e8b878"),(-1,-56.0,"5ab0e8"),(1,-58.5,"c8883a"),(-1,-60.5,"8ad860"),(1,-63.0,"b0a090"),(-1,-65.0,"cc4a4a"),(1,-67.5,"6a8ac8"),(-1,-69.5,"f0d890"),(1,-72.0,"9a9aa0"),(-1,-74.0,"e8e0c0"),(1,-76.5,"d8e8ff"),(-1,-78.5,"e83a8a"),(1,-81.0,"6ad0ff"),(-1,-82.0,"ff40d0")]
# ---------------------------------------------------------------- takım
def K(s, p, mat, r=(0,0,0), pah=0.006, seg=1, **k): return kutu(s, p, mat, r, pah=pah, seg=seg, **k)
def cit(yol, u, p, r, mat):
    """profil (dışa, yukarı) boyunca uzatılmış çıta; x ekseninde, yüz +z"""
    with ic(p,r): return keskin(levha([(-a,b) for a,b in yol] if False else yol,u,(0,0,0),mat,(0,-90,0),pah=0.0),28)
def gomme(w, h, hal, mat, p=(0,0,0), r=(0,0,0), eksen=None):
    """iç içe dikdörtgen halkalar [(içeri, z)]: oturtma ayna, tabla, çerçeve (yüz +z)"""
    bm = bmesh.new(); R_ = [[bm.verts.new((sx*(w/2-i),sy*(h/2-i),zz)) for sx,sy in ((-1,-1),(1,-1),(1,1),(-1,1))] for i,zz in hal]
    for a,b in zip(R_,R_[1:]): [bm.faces.new((a[k],a[(k+1)%4],b[(k+1)%4],b[k])) for k in range(4)]
    bm.faces.new(R_[-1]); return keskin(ekle(bm,mat,p,r,eksen=(0 if w >= h else 1) if eksen is None else eksen,ad="gomme"),20)
def yuz(w, h, p, r, mat, bol=2.6):
    """düz yüz (+z), en çok `bol` metrelik parçalara bölünmüş: ışık atlasında uzun ada kalmasın"""
    n = max(1,math.ceil(w/bol-0.05)); m = max(1,math.ceil(h/bol-0.05)); bm = bmesh.new(); V = [[bm.verts.new((-w/2+w*i/n,-h/2+h*j/m,0)) for i in range(n+1)] for j in range(m+1)]
    [bm.faces.new((V[j][i],V[j][i+1],V[j+1][i+1],V[j+1][i])) for j in range(m) for i in range(n)]; return ekle(bm,mat,p,r,duz=True,eksen=0,ad="yuz")
_gd = {}
def gor(ad, pz=0.8): return mal("gor",ad,pz)
def resim_(w, h, p, r, img, pz=0.8, kiv=0.0, n=1):
    """görüntülü yaprak (+z)"""
    from ek2 import duz_gor; return duz_gor(w,h,p,gor(img,pz),r,kiv,n)
def cerc(w, h, mat, k=0.045, d=0.026, p=(0,0,0), r=(0,0,0)):
    """gönyeli resim çerçevesi (dış ölçü w x h, yüz +z)"""
    return gomme_ac(w,h,[(0,0),(0,d*0.75),(0.006,d),(k*0.35,d),(k*0.50,d*0.62),(k*0.78,d*0.70),(k,d*0.30)],mat,p,r)
def gomme_ac(w, h, hal, mat, p=(0,0,0), r=(0,0,0)):
    """gomme'nin ortası açık olanı"""
    bm = bmesh.new(); R_ = [[bm.verts.new((sx*(w/2-i),sy*(h/2-i),zz)) for sx,sy in ((-1,-1),(1,-1),(1,1),(-1,1))] for i,zz in hal]
    for a,b in zip(R_,R_[1:]): [bm.faces.new((a[k],a[(k+1)%4],b[(k+1)%4],b[k])) for k in range(4)]
    return keskin(ekle(bm,mat,p,r,eksen=0 if w >= h else 1,ad="cerc"),20)
SUP2 = [(0,0),(0.030,0),(0.030,0.112),(0.024,0.128),(0.014,0.136),(0.012,0.150),(0,0.150)]
UST2 = [(0,0),(0.016,0.004),(0.026,0.018),(0.044,0.028),(0.048,0.044),(0.040,0.062),(0,0.064)]
RES = [(0,0),(0.012,0.0),(0.024,0.014),(0.024,0.030),(0.012,0.046),(0,0.046)]
KRN = [(0,0),(0,-0.118),(0.014,-0.116),(0.020,-0.092),(0.042,-0.060),(0.074,-0.036),(0.082,-0.018),(0.098,-0.014),(0.098,0)]
def lam(u):
    """lambri: süpürgelik, oturtma aynalar, küpeşte (x boyunca u, yüz +z)"""
    cit(SUP2,u,(0,0,0.004),(0,0,0),CK); cit(UST2,u,(0,0.980,0.004),(0,0,0),CE); n = max(1,round(u/0.72)); g = u/n
    for i in range(n): gomme(g,0.850,[(0,0.024),(0.050,0.024),(0.054,0.021),(0.064,0.009),(0.100,0.009),(0.118,0.0190)],PE,(-u/2+(i+0.5)*g,0.565,0),eksen=1)
def duv(p, ry, u, H=HK, kapla=None, lamb=True, bas=0.98):
    """duvar parçası: lambri + kâğıt + resim çıtası + sıva + alçı korniş"""
    with ic(p,(0,ry,0)):
        if lamb: lam(u)
        b = bas if lamb else 0.0; yuz(u,KAG-b,(0,(KAG+b)/2,0),(0,0,0),kapla or DV); yuz(u,H-KAG,(0,(H+KAG)/2,0),(0,0,0),SV); cit(RES,u,(0,KAG,0),(0,0,0),CE); cit(KRN,u,(0,H,0),(0,0,0),AL)
def dolu(za, zb, ac):
    out, c = [], za
    for a,b in sorted(ac,reverse=True):
        if a < c-0.01: out.append((c,a))
        c = min(c,b)
    if c > zb+0.01: out.append((c,zb))
    return out
def konsol_(p, r, d=0.15, y=0.20, en=0.09, m=None):
    """S kıvrımlı küçük konsol (+z'ye taşar, üstü y=0)"""
    pr = [(0,0),(d,0),(d,-0.020)]+[(d*(1-0.86*(t**1.25))+0.022*math.sin(t*TAU*0.96),-0.020-(y-0.030)*t) for t in [i/8 for i in range(1,9)]]+[(0,-y)]
    with ic(p,r): keskin(levha([(-a,b) for a,b in pr][::-1],en,(0,0,0),m or CE,(0,90,0),pah=0.0,eksen=1),35)
def agiz(s, za, zb, h=2.82, konsol=True, ust=True):
    """oda ağzı: ceviz yanak, pilastr, baş taban ve korniş; üstü sıva alın"""
    u = za-zb; zc = (za+zb)/2; X = s*W2
    with ic((X,0,zc),(0,-s*90,0)):
        if ust: yuz(u,HK-h-0.10,(0,(HK+h+0.10)/2,0),(0,0,0),SV); cit(KRN,u,(0,HK,0),(0,0,0),AL)
        for q in (-1,1):
            x = q*(u/2)
            K((0.022,h,0.225),(x-q*0.011,h/2,-0.102),CE,pah=0); gomme(0.17,h-0.62,[(0,0.0),(0.030,0.0),(0.038,-0.008),(0.058,-0.008)],CE,(x-q*0.0225,0.28+(h-0.62)/2+0.06,-0.102),(0,-q*90,0))
            gomme(0.150,h-0.44,[(0,-0.004),(0,0.030),(0.004,0.034),(0.030,0.034),(0.036,0.024),(0.052,0.024),(0.058,0.030)],CE,(x+q*0.053,0.24+(h-0.44)/2,0))
            K((0.172,0.240,0.050),(x+q*0.053,0.120,0.020),CK,pah=0.006); K((0.172,0.055,0.050),(x+q*0.053,h-0.170,0.020),CE,pah=0.012); K((0.160,0.145,0.036),(x+q*0.053,h-0.072,0.014),CE,pah=0.004); torna([(0,0),(0.036,0),(0.040,0.006),(0.030,0.012),(0.018,0.009),(0,0.013)],(x+q*0.053,h-0.072,0.032),PI,(90,0,0),n=14)
        cit([(0,0),(0.036,0),(0.036,0.050),(0.044,0.058),(0.044,0.072),(0.060,0.086),(0.066,0.106),(0,0.106)],u+0.276,(0,h,0),(0,0,0),CE); K((u,0.022,0.225),(0,h-0.011,-0.102),CE,pah=0)
        if konsol: [konsol_((q*(u/2-0.022),h-0.022,-0.10),(0,-q*90,0),0.17,0.24,0.10) for q in (-1,1)]
def pirinc_levha(w, h, p, r, zemin="1f4a44", k=0.016):
    """emaye tabela: pirinç pervaz, dört vida (yazı oyundaki Label3D)"""
    with ic(p,r):
        gomme(w,h,[(0,0),(0,0.012),(0.003,0.016),(k*0.7,0.016),(k,0.010),(k+0.002,0.009)],PI); yuz(w-2*k,h-2*k,(0,0,0.0098),(0,0,0),mal("boya",zemin,0.30),9); gomme_ac(w-2*k-0.030,h-2*k-0.030,[(0,0.0099),(0,0.0116),(0.007,0.0116),(0.007,0.0099)],mal("boya","c9a64e",0.4)); [torna([(0,0),(0.0075,0),(0.006,0.004),(0,0.005)],(a*(w/2-k-0.030),b*(h/2-k-0.030),0.0100),PI,(90,0,0),n=8) for a in (-1,1) for b in (-1,1)]
def tutamak(p, r, m=None):
    with ic(p,r): torna([(0,0),(0.034,0),(0.036,0.004),(0.030,0.007),(0.012,0.010),(0.011,0.030),(0.024,0.040),(0.030,0.054),(0.026,0.068),(0.012,0.076),(0,0.077)],(0,0,0),m or PI,(90,0,0),n=16)
def kapi(s, zz, renk):
    """yıl kapısı: profilli pervaz, 45° açık aynalı ceviz kanat, üstünde çağının ışığıyla yanan buzlu cam, girintide ceviz kaide"""
    X = s*W2; col = renk
    with ic((X,0,zz),(0,-s*90,0)):      # yüz koridora (+z), x: s=1 için +z dünyası
        for q in (-1,1): K((0.024,2.32,0.225),(q*0.512,1.16,-0.102),CE,pah=0); gomme(0.110,2.12,[(0,-0.004),(0,0.026),(0.004,0.030),(0.026,0.030),(0.034,0.020),(0.050,0.020)],CE,(q*0.562,1.26,0)); K((0.128,0.20,0.042),(q*0.562,0.10,0.017),CK,pah=0.005)
        K((1.0,0.024,0.225),(0,2.320,-0.102),CE,pah=0); cit([(0,0),(0.030,0),(0.030,0.070),(0.040,0.080),(0.040,0.094),(0.056,0.108),(0.060,0.126),(0,0.126)],1.27,(0,2.32,0),(0,0,0),CE); yuz(1.04+0.12,KAG-2.44,(0,(KAG+2.44)/2,0),(0,0,0),DV); yuz(1.16,HK-KAG,(0,(HK+KAG)/2,0),(0,0,0),SV); cit(RES,1.16,(0,KAG,0),(0,0,0),CE); cit(KRN,1.16,(0,HK,0),(0,0,0),AL); K((1.0,0.012,0.235),(0,0.006,-0.10),PE_,pah=0.003)
        # girinti: çağın renginde boyalı yan ve tavan, ceviz kaide, pirinç tabla
        dc = lambda k: "%02x%02x%02x" % tuple(int(int(col[i:i+2],16)*k) for i in (0,2,4)); KU = mal("boya",dc(0.42),0.7)
        for q in (-1,1): yuz(0.80,2.34,(q*0.520,1.17,-0.60),(0,-q*90,0),KU,9)
        yuz(1.04,0.80,(0,2.34,-0.60),(90,0,0),KU,9); yuz(1.04,0.80,(0,0.012,-0.60),(-90,0,0),mal("ahsap","4a2c1a"),9)
        K((0.90,0.100,0.54),(0,0.050,-0.62),CK,pah=0.008); K((0.84,0.56,0.48),(0,0.38,-0.62),CE,pah=0.004); gomme(0.76,0.46,[(0,0.0),(0.004,0.010),(0.022,0.010),(0.030,0.002),(0.060,0.002),(0.076,0.012)],CE,(0,0.38,-0.379)); K((0.92,0.036,0.56),(0,0.678,-0.62),CE,pah=0.010); K((0.94,0.030,0.58),(0,0.725-0.015,-0.62),PI,pah=0.005)
    # kanat: menteşe koridor yüzünde, z+0,5 (bureau.gd _door: hinge)
    with ic((s*(W2-0.05),0,zz+0.5),(0,s*45,0)):
        with ic((0,0,-0.5),(0,-s*90,0)):      # yüz: koridora bakan +z
            kal = 0.022
            for y_ in (1,-1):
                with ic((0,0,0),(0,0 if y_ > 0 else 180,0)):
                    gomme(0.96,0.88,[(0,kal),(0.110,kal),(0.116,kal-0.003),(0.128,kal-0.013),(0.160,kal-0.013),(0.180,kal-0.003)],CE,(0,0.485,0),eksen=1); gomme_ac(0.96,1.255,[(0,kal),(0.145,kal),(0.151,kal+0.007),(0.164,kal+0.007),(0.172,kal-0.010)],CE,(0,1.5525,0))
                    yuz(0.62,0.92,(0,1.5525,0.007),(0,0,0),isik_(col,0.42 if y_ > 0 else 0.6),9); cit([(0,0),(0.007,0.0),(0.007,0.012),(0,0.012)],0.62,(0,1.36,0.008),(0,0,0),CE); tutamak((0.415,1.02,kal),(0,0,0)); gomme(0.050,0.170,[(0,0),(0.003,0.004)],PI,(0.415,0.99,kal))
                    gomme(0.84,0.150,[(0,0),(0.003,0.0035)],PE_,(0,0.120,kal))
            for a,b,c,d in ((0.96,0.006,0.0,2.178),(0.96,0.006,0.0,0.045)): K((a,b,2*kal),(c,d,0),CK,pah=0)
            for q in (-1,1): K((0.006,2.135,2*kal),(q*0.479,1.112,0),CK,pah=0)
            [silindir(0.010,0.11,(-0.486 if s > 0 else 0.486,yy,-0.018),PI,n=10,pah=0.003) for yy in (0.30,1.15,1.95)]
def sarkit_k(zz, yan=True, y=2.80, x=0.0, boy=None, H=HK, r_=0.150, renk="ffd9a0", g=2.3):
    """pirinç boyunlu opal küre"""
    with ic((x,0,zz)):
        torna([(0,H),(0.070,H),(0.074,H-0.010),(0.056,H-0.022),(0.030,H-0.030),(0.012,H-0.050),(0,H-0.050)],(0,0,0),PI,n=20); boru([(0,H-0.045,0),(0,y+r_*0.86+0.05,0)],0.0075,PI,8,False); torna([(0,y+r_*0.80+0.085),(0.016,y+r_*0.80+0.085),(0.030,y+r_*0.80+0.066),(0.062,y+r_*0.80+0.040),(0.074,y+r_*0.80+0.016),(0.072,y+r_*0.80-0.008),(0.062,y+r_*0.80-0.012),(0,y+r_*0.80-0.012)],(0,0,0),PI,n=22)
        m = isik_(renk,g) if yan else mal("boya","cfc8b4",0.25); pr = [(math.sin(math.pi*(0.17+0.83*i/9))*r_*(1.0 if i < 9 else 0),y+math.cos(math.pi*(0.17+0.83*i/9))*r_*0.94) for i in range(10)][::-1]; torna(pr,(0,0,0),m,n=20); torna([(0.0,y-r_*0.94-0.016),(0.010,y-r_*0.94-0.012),(0.013,y-r_*0.94+0.001),(0,y-r_*0.94+0.004)],(0,0,0),PI,n=10)
def aplik(s, zz, y=1.86, renk="ffc678"):
    with ic((s*W2,y,zz),(0,-s*90,0)):
        torna([(0,0),(0.052,0),(0.055,0.006),(0.046,0.013),(0.020,0.018),(0,0.020)],(0,0,0),PI,(90,0,0),n=18); boru([(0,0,0.012),(0,-0.030,0.070),(0,-0.012,0.118),(0,0.040,0.128)],0.009,PI,8); torna([(0,0),(0.030,0.002),(0.036,0.014),(0.020,0.026),(0,0.026)],(0,0.040,0.128),PI,n=16); torna([(0.030,0.0),(0.054,0.030),(0.072,0.085),(0.082,0.140),(0.079,0.140),(0.068,0.085),(0.050,0.032),(0.026,0.004)],(0,0.062,0.128),isik_(renk,1.15),n=20)
def hat(x, y, za, zb, dirsek):
    """boru postası: pirinç boru, bilezikler, tavan askıları; dirsekler çan ağızlı"""
    boru([(x,y,za-(za-zb)*i/ max(1,round((za-zb)/5))) for i in range(max(1,round((za-zb)/5))+1)],0.066,mal("metal","a8823c",0.30),12,False)
    n = int((za-zb)/2.5)
    for i in range(n):
        zz = za-1.25-2.5*i; torna([(0.064,-0.055),(0.078,-0.050),(0.078,-0.030),(0.072,-0.024),(0.072,0.024),(0.078,0.030),(0.078,0.050),(0.064,0.055)],(x,y,zz),PE_,(90,0,0),n=14)
        if i%2 == 0: boru([(x,y+0.07,zz),(x,HK-0.004,zz)],0.007,PE_,6,False); torna([(0,0),(0.026,0),(0.022,-0.010),(0,-0.012)],(x,HK,zz),PE_,n=10)
    for zz in dirsek:
        torna([(0.064,-0.11),(0.086,-0.105),(0.086,0.105),(0.064,0.11)],(x,y,zz),PI,(90,0,0),n=16); torna([(0.066,0.0),(0.066,-0.46),(0.076,-0.470),(0.076,-0.500),(0.068,-0.510),(0.070,-0.60),(0.088,-0.665),(0.112,-0.690),(0.116,-0.700),(0.108,-0.700),(0.080,-0.672),(0.060,-0.60),(0.058,-0.52)],(x,y,zz),PI,n=18)
def saksi_(p, k=1.0, tur="palmiye"):
    with ic(p):
        torna([(0,0),(0.150*k,0),(0.162*k,0.016),(0.200*k,0.290*k),(0.222*k,0.300*k),(0.224*k,0.340*k),(0.200*k,0.344*k),(0.190*k,0.310*k),(0,0.300*k)],(0,0,0),mal("boya","2f5b57",0.22),n=22); torna([(0.166*k,0.10*k),(0.174*k,0.105*k),(0.176*k,0.125*k),(0.170*k,0.130*k)],(0,0,0),PI,n=22); yp = mal("boya","42693a",0.42); yp2 = mal("boya","5c8248",0.42); rn = random.Random(3)
        if tur == "palmiye":
            for i in range(9):
                a = i*2.4+0.3; h_ = (0.62+0.42*rn.random())*k; ey = (0.26+0.20*rn.random())*k; sp = [(math.cos(a)*(0.03+ey*t**1.7),0.31*k+h_*math.sin(t*1.75)/math.sin(1.45)*0.92,math.sin(a)*(0.03+ey*t**1.7)) for t in [j/7 for j in range(8)]]; boru(sp,0.0065*k,mal("boya","5f6a34",0.5),5,False)
                for j in range(2,8):
                    p0 = Vector(sp[j]); t_ = (Vector(sp[min(7,j+1)])-Vector(sp[j-1])).normalized(); yn = t_.cross(Vector((0,1,0))).normalized()
                    for q in (-1,1):
                        L_ = (0.26-0.020*j)*k; u = (yn*q*0.86+t_*0.55).normalized(); w_ = u.cross(Vector((0,1,0))).normalized()*0.017*k; bm = bmesh.new(); s_ = [p0+u*L_*t-Vector((0,0.10*k*t*t,0)) for t in (0,0.35,0.7,1.0)]; V = [(bm.verts.new(c-w_*e),bm.verts.new(c+Vector((0,-0.006,0))),bm.verts.new(c+w_*e)) for c,e in zip(s_,(0.4,1.0,0.8,0.05))]
                        for A,B in zip(V,V[1:]): bm.faces.new((A[0],A[1],B[1],B[0])); bm.faces.new((A[1],A[2],B[2],B[1]))
                        yy = ekle(bm,yp if (i+j)%3 else yp2,eksen=0,ad="yap"); yy.modifiers.new("k",'SOLIDIFY').thickness = 0.003
        else:      # kauçuk: gövde + iri oval yaprak
            boru([(0,0.30*k,0),(0.02,0.62*k,0.01),(-0.01,1.02*k,0),(0.01,1.28*k,0)],0.014*k,mal("ahsap","5a4028"),8)
            for i in range(20):
                a = i*2.4; y0 = (0.44+0.045*i)*k; eg = 0.9-0.03*i; L_ = (0.24-0.004*i)*k; d = Vector((math.cos(a)*math.cos(eg*0.5),math.sin(eg*0.5)*0.75,math.sin(a)*math.cos(eg*0.5))).normalized(); yn = d.cross(Vector((0,1,0))).normalized(); c0 = Vector((0,y0,0)); bm = bmesh.new(); V = []
                for t in (0.0,0.12,0.30,0.52,0.74,0.92,1.0): c = c0+d*(0.05*k+L_*t)-Vector((0,0.07*k*t*t,0)); w_ = 0.062*k*(math.sin(math.pi*min(1,t*0.94+0.03))**0.75)+0.002; V.append((bm.verts.new(c-yn*w_+Vector((0,0.012*k,0))),bm.verts.new(c),bm.verts.new(c+yn*w_+Vector((0,0.012*k,0)))))
                for A,B in zip(V,V[1:]): bm.faces.new((A[0],A[1],B[1],B[0])); bm.faces.new((A[1],A[2],B[2],B[1]))
                yy = ekle(bm,yp if i%3 else yp2,eksen=0,ad="yap"); yy.modifiers.new("k",'SOLIDIFY').thickness = 0.004*k
def sandalye(p, ry, otur=None):
    """bükme ahşap sandalye, hasır yerine deri oturak (sırtı −z, yüzü +z)"""
    with ic(p,(0,ry,0)):
        for q in (-1,1): boru([(q*0.190,0.004,0.185),(q*0.178,0.24,0.178),(q*0.172,0.44,0.172)],0.0150,CK,7); boru([(q*0.186,0.004,-0.215),(q*0.170,0.44,-0.172),(q*0.176,0.70,-0.205),(q*0.150,0.86,-0.235)],0.0155,CK,7)
        boru([(-0.150,0.86,-0.235),(-0.08,0.905,-0.246),(0.08,0.905,-0.246),(0.150,0.86,-0.235)],0.0165,CK,7); boru([(-0.105,0.46,-0.180),(-0.112,0.68,-0.206),(0,0.80,-0.226),(0.112,0.68,-0.206),(0.105,0.46,-0.180)],0.0105,CK,6); torna([(0,0.440),(0.200,0.440),(0.212,0.452),(0.212,0.472),(0.200,0.482),(0,0.482)],(0,0,0),CK,n=20); torna([(0,0.516),(0.10,0.512),(0.165,0.500),(0.186,0.486),(0.186,0.478),(0,0.478)],(0,0,0),otur or DE,n=20)
        for yy,rr in ((0.20,0.183),): [boru([(q*rr,yy,-0.19),(q*rr,yy,0.178)],0.0085,CK,6,False) for q in (-1,1)]; boru([(-rr,yy+0.03,0.178),(rr,yy+0.03,0.178)],0.0085,CK,6,False)
def minder_(sx, sz, T, p, mat, r=(0,0,0), n=8, dug=0):
    """yumuşak minder: üstü bombeli, kenarı yuvarlak, istenirse düğmeli"""
    bm = bmesh.new(); m = max(3,int(n*sz/sx)); V = []
    f = lambda a: max(0.,1-abs(a)**5)**(1/2.6)
    for j in range(m+1):
        s_ = []
        for i in range(n+1): a = math.sin((2*i/n-1)*math.pi/2); b = math.sin((2*j/m-1)*math.pi/2); y = T*f(a)*f(b); y -= sum(0.35*T*math.exp(-(((a-c)*sx/2)**2+(b*sz/2)**2)/0.0016) for c in [(-1+2*(q+0.5)/dug) for q in range(dug)]) if dug else 0; s_.append(bm.verts.new((a*sx/2,y,b*sz/2)))
        V.append(s_)
    for A,B in zip(V,V[1:]): [bm.faces.new((A[i],B[i],B[i+1],A[i+1])) for i in range(n)]
    return ekle(bm,mat,p,r,eksen=0,ad="minder")
def bank(p, ry, L=1.8, n=3):
    """bekleme bankı: ceviz gövde, deri minder ve sırt, pirinç ayak bileziği; sırtı −z, oturan +z'ye bakar"""
    with ic(p,(0,ry,0)):
        for q in (-1,1):
            keskin(levha([(-0.30,0.0),(-0.24,0.0),(-0.235,0.34),(0.215,0.34),(0.235,0.0),(0.285,0.0),(0.270,0.395),(0.250,0.42),(0.262,0.58),(0.280,0.60),(0.276,0.632),(0.10,0.640),(-0.19,0.632),(-0.245,0.86),(-0.30,0.95),(-0.335,0.95),(-0.292,0.60),(-0.285,0.40)][::-1],0.045,(q*(L/2-0.022),0,0),CE,(0,-90,0),pah=0.004),30); K((0.056,0.05,0.060),(q*(L/2-0.022),0.025,0.258),PI,pah=0.004); K((0.056,0.05,0.070),(q*(L/2-0.022),0.025,-0.268),PI,pah=0.004)
        K((L-0.09,0.075,0.030),(0,0.360,0.235),CE,pah=0.006); K((L-0.09,0.060,0.028),(0,0.365,-0.235),CE,pah=0.004); K((L-0.09,0.022,0.47),(0,0.402,0.0),CK,pah=0); w = (L-0.10)/n
        with ic((0,0.70,-0.262),(-12,0,0)): K((L-0.09,0.44,0.022),(0,0.02,-0.012),CE,pah=0.004); cit([(0,0),(0.026,0.0),(0.034,0.014),(0.026,0.030),(0,0.030)],L-0.09,(0,0.236,-0.022),(0,0,0),CE)
        for i in range(n):
            x = -L/2+0.05+w*(i+0.5); minder_(w-0.012,0.455,0.062,(x,0.412,0.010),DE,dug=2)
            with ic((x,0.715,-0.262),(-12,0,0)): minder_(w-0.012,0.40,0.046,(0,0.0,0.002),DE,(90,0,0),dug=2)
def daktilo_k(p, ry, govde="2f4a44"):
    """küçük daktilo: dökme gövde, dört sıra tuş, silindir, kâğıt (yazan +z yanında)"""
    G = mal("boya",govde,0.30); T_ = mal("boya","e2d9bd",0.35)
    with ic(p,(0,ry,0)):
        pr = [(-0.150,0.010),(0.150,0.010),(0.168,0.022),(0.160,0.040),(0.060,0.076),(0.046,0.108),(0.010,0.124),(-0.110,0.124),(-0.150,0.096),(-0.158,0.040)]; keskin(levha(pr[::-1],0.330,(0,0,0),G,(0,-90,0),pah=0.004),30)
        for r_ in range(4):
            for c in range(10): torna([(0,0),(0.0095,0),(0.0095,0.004),(0,0.005)],(-0.128+c*0.0275+r_*0.003,0.094-r_*0.0125,0.068+r_*0.0245),T_,(12,0,0),n=8)
        K((0.16,0.007,0.013),(0,0.044,0.168),SI,(12,0,0),pah=0.003); silindir(0.020,0.37,(0,0.150,-0.118),SI,(0,0,90),14); [silindir(0.024,0.018,(q*0.194,0.150,-0.118),PI,(0,0,90),14) for q in (-1,1)]; K((0.38,0.014,0.040),(0,0.126,-0.128),G,pah=0.004); boru([(-0.19,0.158,-0.100),(-0.225,0.180,-0.060),(-0.232,0.184,-0.010)],0.005,CL,6)
        izgara([[((u-0.5)*0.200,0.158+0.215*t,-0.134-0.05*t*t+0.004*math.cos(u*5)*t) for u in (0,0.33,0.66,1.0)] for t in (1.0,0.75,0.5,0.25,0.0)],KG,"kagit",ters=True); o = izgara([[((u-0.5)*0.200,0.158+0.215*t,-0.1332-0.05*t*t+0.004*math.cos(u*5)*t) for u in (0,0.33,0.66,1.0)] for t in (1.0,0.75,0.5,0.25,0.0)],gor("kagit3",0.9),"kagit",uv=True,ters=True,don=lambda u,v: (u,1-v*0.8))
def kagit_yigin(p, ry, w=0.21, d=0.297, h=0.05, n=5, t=1, renk=("e8dfc6","dccfa8","e9e2d0","cfd8d4")):
    rn = random.Random(t)
    with ic(p,(0,ry,0)):
        y = 0
        for i in range(n): hh = h/n*rn.uniform(0.6,1.4); K((w*rn.uniform(0.95,1.0),hh,d*rn.uniform(0.96,1.0)),(rn.uniform(-.006,.006),y+hh/2,rn.uniform(-.006,.006)),mal("boya",renk[(i+t)%len(renk)],0.9),(0,rn.uniform(-6,6),0),pah=0.0); y += hh
def vazo(*a): pass
