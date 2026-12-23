# ordugah2.py — F1: döküm yerinin takımları: körük, kütük vinç, döküm çukuru, kalıp dibi toprağı, askı, külçe, kömür, odun, su teknesi.
from ordugah1 import *
from batarya2 import _parca

def koruk():
    """çift kanatlı demirci körüğü; ağzı (0;0,62;0) batıya (-x) bakar, gövde +x'e uzanır (boy 1,75). Kütük ayak, basma sırığı"""
    rng = random.Random(5); od = mese2("73563a",gri=0.45,halka=0.9,ad="krk",eski=0.8,ton=1.3); dr = deri2("5a3a22",ad="krk"); D = demir2(pas=0.6,ad="krk"); k = kabuk2("4f3d2a",soy=0.5,ad="krk",yum=0.4); ip = ip2(ada=0.05,ad="krk")
    boru2([(-0.10,0.62,0),(0.10,0.62,0),(0.34,0.635,0)],lambda t: 0.034+0.030*t,D,10,adim=2); torna2([(0.060,-0.05),(0.085,-0.045),(0.095,0.03),(0.085,0.045),(0.060,0.05)],(0.34,0.635,0),D,(0,0,90),12,aci=40)
    # kanat biçimi: burunda dar, kuyrukta geniş damla
    def kn(t): return 0.10+0.34*math.sin(min(1.,t*1.25)*math.pi/2)**1.2*(1-0.30*max(0.,(t-0.72)/0.28)**2)
    B = 1.32; X0 = 0.40; N = 9
    cv = [(X0+B*i/N,-kn(i/N)) for i in range(N+1)]+[(X0+B*(N-i)/N,kn((N-i)/N)) for i in range(N+1)]
    al = lambda x: 0.575+0.005*math.sin(x*3); ust = lambda x: 0.70+(x-X0)*0.40
    for ad_,fy,kl in (("alt",al,-0.02),("ust",ust,0.02)):
        # her kanat üç kalastan
        bm = bmesh.new(); A = [bm.verts.new((x,fy(x)+kl-0.018,z*1.05)) for x,z in cv]; U = [bm.verts.new((x,fy(x)+kl+0.018,z*1.05)) for x,z in cv]; n = len(cv)
        bm.faces.new(A[::-1]); bm.faces.new(U)
        for i in range(n): j = (i+1)%n; bm.faces.new((A[i],A[j],U[j],U[i]))
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); BMP = 0.006; kit._pah(bm,BMP,1); keskin(ekle(bm,od,ad="kanat"+ad_,eksen=0),40)
    # deri körük: kırma kırma
    K = 9; hal = []
    for q in range(K):
        f = q/(K-1); ic_ = 0.050 if q%2 else -0.018; h = []
        for i,(x,z) in enumerate(cv):
            m_ = math.hypot(x-(X0+B*0.55),z) or 1.; s = 1-ic_/m_*(0.35+0.65*min(1.,abs(z)/0.2)); y0,y1 = al(x)-0.01,ust(x)+0.01
            h.append((X0+B*0.55+(x-(X0+B*0.55))*s+0.006*NS(Vector((i,q,1.))),y0+(y1-y0)*f+0.008*NS(Vector((i*0.9,q*1.1,4.))),z*s))
        hal.append(h)
    loft(hal,dr,ad="deri")
    for fy,kl in ((al,0.),(ust,0.)):      # kenar çivi sırası
        for i in range(1,len(cv)-1): x,z = cv[i]; percin((x,fy(x)+(0.0 if fy is al else 0.0),z*1.055),(90 if z > 0 else -90,0,0),D,0.010,0.007,5)
    # üstte iki kuşak, kuyrukta sap ve halka
    for x in (0.80,1.38): kalas((0.07,0.032,kn((x-X0)/B)*2.0),(x,ust(x)+0.054,0),od,(0,0,math.degrees(math.atan(0.40))),pah=0.006,ham=0.003,tohum=int(x*9))
    kalas((0.36,0.055,0.075),(X0+B+0.12,ust(X0+B+0.1)+0.03,0),od,(0,0,21),pah=0.010,ham=0.003,tohum=7)
    # ayaklar: iki çatal kazık çifti, alt kiriş
    for x in (0.52,1.42):
        for s in (-1,1): w = kn((x-X0)/B)+0.10; boru2([(x+0.02*s,-0.10,s*(w+0.04)),(x,0.35,s*(w+0.01)),(x-0.01,0.78+0.10*(x > 1),s*w)],lambda t: 0.046-0.010*t,k,7,adim=2)
        boru2([(x,0.515,-(kn((x-X0)/B)+0.17)),(x,0.522,0),(x,0.515,kn((x-X0)/B)+0.17)],0.038,k,7,adim=2)
        for s in (-1,1): w = kn((x-X0)/B)+0.10; boru2([(x+math.cos(TAU*i/8)*0.060,0.515+0.03*math.sin(TAU*i/4),s*w+math.sin(TAU*i/8)*0.058) for i in range(8)],0.011,ip,4,kapali=True,yumusat=False)
    # basma sırığı: arkada yüksek direk, üstünde terazi gibi
    boru2([(1.28,-0.15,-0.66),(1.29,1.0,-0.655),(1.27,1.98,-0.64)],lambda t: 0.060-0.014*t,k,8,adim=2)
    boru2([(0.20,1.62,-0.60),(1.10,1.86,-0.555),(2.05,2.05,-0.50)],lambda t: 0.036-0.008*t,k,7,adim=3)
    boru2([(1.92,2.02,-0.505),(1.90,1.75,-0.30),(1.84,1.36,-0.04)],0.010,ip,5,adim=3); boru2([(1.27+math.cos(TAU*i/10)*0.070,1.885+0.02*math.sin(TAU*i/5),-0.60+math.sin(TAU*i/10)*0.085) for i in range(10)],0.013,ip,5,kapali=True,yumusat=False)
def vinc():
    """kütük vinç: dikme (0,0), kol -x yönüne; halat ucu (-1,75; ·; 0). Dibinde taş ve payanda, gövdesinde bocurgat"""
    rng = random.Random(9); k = kabuk2("5b4732",soy=0.9,ad="vin",yum=0.55); od = mese2("6d5237",gri=0.45,halka=1.1,ad="vin",eski=0.9,ton=1.2); D = demir2(pas=0.65,ad="vin",ol=1.4); ip = ip2(ada=0.07,ad="vin"); tas = gulle2("8d8270",0.8,"vt")
    boru2([(0,-0.3,0),(0.02,0.9,0.01),(-0.015,2.2,-0.01),(0,3.62,0)],lambda t: 0.150-0.035*t,k,12,adim=3); torna2([(0.112,0.),(0.07,0.02),(0.,0.026)],(0,3.62,0),od,n=12,aci=60)
    kol = lambda x: 3.06+(-x)*0.155
    kalas((2.55,0.155,0.140),(-0.88,kol(-0.88),0.),od,(0,0,-math.degrees(math.atan(0.155))),pah=0.018,ham=0.008,tohum=5,incel=(1.1,0.95))
    kalas((1.55,0.115,0.105),(-0.585,2.63,0.0),od,(0,0,-46.5),pah=0.014,ham=0.006,tohum=6)
    for a,l in ((25,1.15),(150,1.10),(265,1.15)):      # dip payandaları
        q = math.radians(a); boru2([(math.cos(q)*0.98,-0.06,math.sin(q)*0.98),(math.cos(q)*0.5,0.55,math.sin(q)*0.5),(math.cos(q)*0.12,1.12,math.sin(q)*0.12)],lambda t: 0.060-0.012*t,k,8,adim=1)
    for y in (1.10,2.12,3.04): torna2([(0.128-0.010*y,-0.035),(0.142-0.010*y+0.004,-0.03),(0.142-0.010*y+0.004,0.03),(0.128-0.010*y,0.035)],(0,y,0),D,n=14,aci=40)
    for i in range(9): a = TAU*i/9+rng.uniform(-0.2,0.2); topak((math.cos(a)*rng.uniform(0.24,0.36),0.05,math.sin(a)*rng.uniform(0.24,0.36)),rng.uniform(0.09,0.16),rng,tas,sub=2)
    BT.serit([(0.10,kol(0.)-0.09,0.074),(0.10,kol(0.)+0.10,0.074),(-0.16,kol(-0.16)+0.10,0.074)],0.05,0.007,D,ek=(0,0,1))
    # uçta makara, halat: ağız makarasından bocurgata
    ux = -1.99
    with ic((ux+0.24,kol(ux+0.24)-0.165,0)):
        for s in (-1,1): levha2([(-0.05,0.11),(0.05,0.11),(0.06,-0.05),(0.,-0.11),(-0.06,-0.05)],0.012,(0,0,s*0.045),D,pah=0.003)
        torna2([(0.02,-0.032),(0.085,-0.032),(0.090,-0.022),(0.068,0.),(0.090,0.022),(0.085,0.032),(0.02,0.032)],(0,-0.02,0),od,(90,0,0),16,aci=35); boru2([(0,-0.02,-0.065),(0,-0.02,0.065)],0.014,D,6)
    mx,my = ux+0.24,kol(ux+0.24)-0.185
    boru2([(mx+0.03,my+0.075,0),(-0.9,2.55,0.06),(-0.16,1.22,0.16)],0.0165,ip,6,adim=4)
    # bocurgat
    torna2([(0.0,-0.27),(0.10,-0.27),(0.10,-0.225),(0.072,-0.22),(0.072,0.22),(0.10,0.225),(0.10,0.27),(0.,0.27)],(0.0,1.12,0.235),od,(0,0,90),14,aci=35)
    for i in range(7): boru2([(-0.13+i*0.036+0.010*math.cos(TAU*j/12),1.12+math.sin(TAU*j/12)*0.090,0.235+math.cos(TAU*j/12)*0.090) for j in range(12)],0.0165,ip,5,kapali=True,yumusat=False)
    for s in (-1,1):
        kalas((0.05,0.30,0.05),(s*0.20,1.12,0.13),D,(0,0,0),pah=0.008,ham=0.003,n=1,tohum=8+s)
        for r_ in (0,90): boru2([(s*0.30,1.12-math.cos(math.radians(r_+20))*0.34,0.235-math.sin(math.radians(r_+20))*0.34),(s*0.30,1.12+math.cos(math.radians(r_+20))*0.34,0.235+math.sin(math.radians(r_+20))*0.34)],0.017,k,6)
def vinc_yuk():
    """vincin yükü: kaldırılmış kalıp gömleği; kök makaranın altı (halat yukarı 0…-1,35), gömlek onun altında"""
    sv = siva2("94785a",isli=0.0,ad="gom",sam=1.3); D = demir2(pas=0.7,ad="gom",ol=1.2); ip = ip2(ada=0.07,ad="gom")
    boru2([(0,0.02,0),(0.004,-0.45,0),(0,-0.86,0)],0.0165,ip,6,adim=1)
    boru2([(0,-0.86,0),(0,-0.95,0.006),(0.045,-1.01,0.004),(0.050,-1.09,0),(0,-1.13,0),(-0.045,-1.09,0),(-0.050,-1.045,0)],lambda t: 0.018-0.006*t,D,7,adim=3)
    for s in range(3): a = TAU*s/3+0.4; boru2([(0.,-1.125,0.),(math.cos(a)*0.17,-1.33,math.sin(a)*0.17),(math.cos(a)*0.335,-1.60,math.sin(a)*0.335)],0.0105,ip,5,adim=2); simit_ = [(math.cos(a)*(0.335+0.045*math.cos(TAU*i/9)),-1.635+0.045*math.sin(TAU*i/9),math.sin(a)*(0.335+0.045*math.cos(TAU*i/9))) for i in range(9)]; boru2(simit_,0.010,D,5,kapali=True,yumusat=False)
    dv = lambda t,y,q: q*(1+0.016*math.sin(3*t+y*3)+0.022*NS(Vector((math.cos(t)*1.6,y*2.2,math.sin(t)*1.6))))
    torna2([(0.245,-1.58),(0.30,-1.555),(0.335,-1.60),(0.345,-1.80),(0.362,-2.10),(0.385,-2.36),(0.392,-2.40),(0.36,-2.41),(0.30,-2.38),(0.275,-2.10),(0.262,-1.80)],(0,0,0),sv,n=22,kapali=True,aci=50,dv=dv)
    for y in (-1.72,-1.99,-2.27): q = 0.340+(-1.62-y)*0.062+0.006; torna2([(q-0.012,-0.028),(q+0.006,-0.026),(q+0.006,0.026),(q-0.012,0.028)],(0,y,0),D,n=22,aci=40); kutu((0.06,0.075,0.028),(math.cos(1.0)*(q+0.012),y,math.sin(1.0)*(q+0.012)),D,(0,90-math.degrees(1.0),0),pah=0.006,seg=1); percin((math.cos(1.0)*(q+0.026),y,math.sin(1.0)*(q+0.026)),(0,0,0),D,0.012,0.008,6)
def cukur():
    """döküm çukuru: kök ortası, 1,75 x 1,85; tahta bilezik, dışı set toprak, içinde gömülü iki dev kalıbın demir çemberli başı. Kor ağızlar (±) oyunda"""
    rng = random.Random(21); od = mese2("6a4f34",gri=0.45,camur=0.8,halka=1.0,ad="cuk",eski=0.8,ton=1.3); k = kabuk2("4f3d2a",soy=0.5,ad="cuk",yum=0.4); tp = toprak2("7a6245",ad="cuk"); sv = siva2("8c7050",isli=0.0,ad="cukk",sam=1.2); D = demir2(pas=0.8,ad="cuk",ol=1.2)
    X,Z = 0.86,0.92; H = 0.34
    for s in (-1,1):
        for q in range(2): kalas((2*X+0.22,0.175,0.055),(rng.uniform(-0.04,0.04),0.09+q*0.178,s*Z),od,(rng.uniform(-3,3),0,rng.uniform(-1,1)),pah=0.010,ham=0.006,tohum=30+q+s*3); kalas((0.055,0.175,2*Z+0.05),(s*X,0.09+q*0.178,rng.uniform(-0.03,0.03)),od,(0,0,rng.uniform(-3,3)),pah=0.010,ham=0.006,tohum=40+q+s*3)
        for z in (-0.62,0.05,0.66): boru2([(s*(X+0.075),-0.15,z),(s*(X+0.07),0.45+rng.uniform(-0.04,0.06),z)],lambda t: 0.040-0.008*t,k,7,uc=True)
        for x in (-0.5,0.45): boru2([(x,-0.15,s*(Z+0.075)),(x,0.44+rng.uniform(-0.04,0.06),s*(Z+0.07))],lambda t: 0.040-0.008*t,k,7,uc=True)
    # dıştaki set toprak: 16 dilimli halka, yere iner
    N = 36; h1 = []; pr = [(1.02,0.30),(1.14,0.285),(1.30,0.18),(1.50,0.055),(1.66,-0.03)]
    for r_,y in pr:
        h = []
        for i in range(N): a = TAU*i/N; c,s = math.cos(a),math.sin(a); q = 1/max(abs(c)/(X*1.06),abs(s)/(Z*1.05)); g = NS(Vector((c*2,s*2,r_*2))); h.append((c*q*(1+(r_-1)*0.78)*(1+0.03*g),y*(1+0.45*g)+0.02*NS(Vector((c*6,s*6,r_*5))),s*q*(1+(r_-1)*0.78)*(1+0.03*g)))
        h1.append(h)
    loft(h1,tp,ad="set")
    # içi: çiğnenmiş dolgu toprak
    bm = bmesh.new(); g = []; n = 13
    for i in range(n): g.append([bm.verts.new((-X+0.02+(2*X-0.04)*i/(n-1),0.075+0.035*NS(Vector((i*0.5,j*0.5,3.)))+0.02*NS(Vector((i*1.3,j*1.3,7.))),-Z+0.02+(2*Z-0.04)*j/(n-1))) for j in range(n)])
    for i in range(n-1):
        for j in range(n-1): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); ekle(bm,tp,ad="dolgu",eksen=0)
    for i,(x,z,r_,h_) in enumerate(((-0.33,-0.36,0.34,0.27),(0.36,0.34,0.36,0.22))):
        torna2([(r_*1.02,0.02),(r_,h_-0.04),(r_*0.93,h_),(0.135,h_+0.015),(0.105,h_+0.045),(0.075,h_+0.040),(0.055,h_-0.02),(0.,h_-0.02)],(x,0,z),sv,n=20,aci=50,dv=lambda t,y,q: q*(1+0.02*math.sin(3*t+i)+0.02*NS(Vector((math.cos(t)*1.5,i*3.,math.sin(t)*1.5)))))
        torna2([(r_*1.00,-0.026),(r_*1.03+0.004,-0.024),(r_*1.03+0.004,0.024),(r_*1.00,0.026)],(x,h_-0.095,z),D,n=20,aci=40)
        for q in range(4): a = TAU*q/4+0.6*i+0.4; torna2([(0.030,0.),(0.034,0.06),(0.024,0.062),(0.020,0.02),(0.,0.02)],(x+math.cos(a)*r_*0.70,h_+0.002,z+math.sin(a)*r_*0.70),sv,n=8,aci=50)
def kalip():
    """ayaktaki kil kalıp: r 0,45, boy 0,90; ağız kuyusu r 0,32 (dibi 0,54); üç dövme çember, kamalı kilit, halat, ağzında taşmış tunç"""
    sv = siva2("967a57",isli=0.0,ad="klp",sam=1.6,catlak=1.0); D = demir2(pas=0.75,ad="klp",ol=1.2); ip = ip2(ada=0.06,ad="klp"); ic_s = siva2("5d4835",isli=0.0,ad="klpi",sam=0.3,catlak=0.6); c = curuf2(); rng = random.Random(33)
    dv = lambda t,y,q: q*(1+0.010*math.sin(3*t+y*3)+0.020*NS(Vector((math.cos(t)*1.7,y*2.6,math.sin(t)*1.7))))
    R_ = lambda y: 0.452-0.012*(y/0.9)+0.012*math.sin(math.pi*y/0.9)
    torna2([(R_(0.),-0.03)]+[(R_(y),y) for y in (0.10,0.24,0.42,0.60,0.76)]+[(0.430,0.850),(0.415,0.893),(0.385,0.908),(0.350,0.900),(0.334,0.872)],(0,0,0),sv,n=28,aci=60,dv=dv)
    torna2([(0.336,0.878),(0.324,0.80),(0.312,0.68),(0.304,0.552),(0.,0.545)],(0,0,0),ic_s,n=28,aci=60,bak="ic")
    for i,y in enumerate((0.30,0.545,0.790)):
        q = R_(y); torna2([(q-0.010,-0.026),(q+0.013,-0.024),(q+0.013,0.024),(q-0.010,0.026)],(0,y,0),D,n=28,aci=40)
        a = 0.7+i*0.25
        for s in (-1,1): b = a+s*0.085; kutu((0.030,0.066,0.050),(math.cos(b)*(q+0.026),y,math.sin(b)*(q+0.026)),D,(0,-math.degrees(b)+90,0),pah=0.005,seg=1)
        kutu((0.165,0.020,0.020),(math.cos(a)*(q+0.036),y,math.sin(a)*(q+0.036)),D,(0,-math.degrees(a)+90,4),pah=0.004,seg=1)
        for k in range(5): b = a+0.9+k*1.05; percin((math.cos(b)*(q+0.012),y,math.sin(b)*(q+0.012)),(90,90-math.degrees(b),0),D,0.011,0.007,6)
    for k in range(3): boru2([(math.cos(TAU*i/22)*(R_(0.67)+0.010),0.652+k*0.021+0.006*math.sin(i*2.3+k),math.sin(TAU*i/22)*(R_(0.67)+0.010)) for i in range(22)],0.0115,ip,5,kapali=True,yumusat=False)
    for i in range(9): a = 2.2+rng.uniform(-0.8,0.8); y = rng.uniform(0.80,0.895); q = 0.440-0.02*(y > 0.86); bm = bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1,radius=rng.uniform(0.012,0.030)); [setattr(v.co,"x",v.co.x*0.35) for v in bm.verts]; [setattr(v.co,"y",v.co.y*1.6) for v in bm.verts]; ekle(bm,c,(math.cos(a)*q,y,math.sin(a)*q),(0,-math.degrees(a),0),ad="damla")
def kalip_dibi():
    """ayaktaki kalıbın dibine tokmaklanmış toprak: iç yarıçap 0,455, tepesi 0,24, 0,86'da yere iner; dört takoz"""
    rng = random.Random(31); tp = toprak2("80664a",ad="kd"); od = mese2("7a5c3c",gri=0.4,ad="kd",eski=0.6); N = 26; hal = []
    for r_,y in ((0.452,0.10),(0.458,0.225),(0.52,0.235),(0.60,0.165),(0.71,0.070),(0.82,0.012),(0.90,-0.035)):
        hal.append([(math.cos(TAU*i/N)*r_*(1+(0.07*NS(Vector((math.cos(TAU*i/N)*1.8,math.sin(TAU*i/N)*1.8,r_*3))) if r_ > 0.5 else 0.)),y+(0.045*NS(Vector((math.cos(TAU*i/N)*2.6,math.sin(TAU*i/N)*2.6,r_*6))) if 0.45 < r_ < 0.85 else 0.),math.sin(TAU*i/N)*r_*(1+(0.07*NS(Vector((math.cos(TAU*i/N)*1.8,math.sin(TAU*i/N)*1.8,r_*3))) if r_ > 0.5 else 0.))) for i in range(N)])
    loft(hal,tp,ad="yigin")
    for a in (35,128,222,310): q = math.radians(a+rng.uniform(-8,8)); kalas((0.085,0.42,0.060),(math.cos(q)*0.545,0.20,math.sin(q)*0.545),od,(0,-math.degrees(q)+90,0),pah=0.010,ham=0.004,tohum=a)
    for i in range(7): a = rng.uniform(0,TAU); r_ = rng.uniform(0.62,0.95); topak((math.cos(a)*r_,0.02,math.sin(a)*r_),rng.uniform(0.022,0.045),rng,tp)
def takim_askisi():
    """döküm takımları askısı: iki çatal kazık ve sırık (x ±0,95, y 1,42); beş sap yaslı: kepçe, cüruf sıyırgası, maşa, süngü, gelberi. Yüzü +z"""
    rng = random.Random(41); k = kabuk2("4f3d2a",soy=0.6,ad="ask",yum=0.5); D = demir2("33302d",pas=0.55,ad="ask"); sp = mese2("8d6f46",gri=0.25,halka=0.7,ad="ask",balta=0.5); ip = ip2(ada=0.05,ad="ask")
    for s in (-1,1):
        boru2([(s*0.96,-0.2,0.02),(s*0.95,0.7,0),(s*0.94,1.40,0)],lambda t: 0.050-0.012*t,k,8,adim=2); boru2([(s*0.945,1.28,0),(s*0.965,1.42,0.06),(s*0.98,1.54,0.085)],lambda t: 0.028-0.008*t,k,6,adim=1); boru2([(s*0.945,1.28,0),(s*0.93,1.42,-0.05),(s*0.91,1.53,-0.075)],lambda t: 0.026-0.008*t,k,6,adim=1)
        boru2([(s*0.95,-0.1,-0.62),(s*0.95,0.6,-0.32),(s*0.945,1.18,-0.04)],lambda t: 0.036-0.008*t,k,6,adim=1)
    boru2([(-1.16,1.425,0),(0,1.405,0.01),(1.17,1.43,0)],lambda t: 0.032-0.006*t,k,8,adim=3)
    def sap(x,z0,L,mt=sp,r_=0.017): # yerden askıya yaslı; dönüş: (alt, üst)
        a = Vector((x,0.03,z0)); y = 1.42; u = Vector((x+rng.uniform(-0.05,0.05),y,0.055)); d = (u-a).normalized(); b = a+d*L; boru2([a[:],(a+d*L*0.5+Vector((0.004,0,0.004)))[:],b[:]],r_,mt,7,adim=2); return a,d,b
    a,d,b = sap(-0.70,0.46,1.95); 
    torna2([(0.,0.),(0.075,0.012),(0.115,0.055),(0.128,0.115),(0.135,0.118),(0.122,0.05),(0.08,0.0),(0.,-0.012)],(b+d*0.03)[:],D,(-24,0,14),12,kapali=True,aci=50); boru2([(b-d*0.35)[:],(b+d*0.02)[:]],0.022,D,7)
    a,d,b = sap(-0.33,0.50,1.80); boru2([(b-d*0.3)[:],(b+d*0.05)[:]],0.021,D,7); levha2([(-0.16,-0.05),(0.16,-0.05),(0.17,0.05),(-0.17,0.05)],0.008,(b+d*0.08)[:],D,(-20,0,4),pah=0.002)
    for s in (-1,1): a,d,b = sap(0.02+s*0.035,0.42,1.55,D,0.0125); boru2([(b)[:],(b+d*0.10+Vector((s*0.05,0,0)))[:],(b+d*0.22+Vector((s*0.015,0,0)))[:]],0.012,D,6,adim=2)
    a,d,b = sap(0.38,0.48,2.05,D,0.014)
    a,d,b = sap(0.72,0.44,1.75); boru2([(b-d*0.25)[:],(b+d*0.06)[:],(b+d*0.12+Vector((0,-0.05,0.09)))[:],(b+d*0.10+Vector((0,-0.12,0.14)))[:]],0.013,D,6,adim=2)
    # sırıkta asılı deri önlük ve kangal
    dr = deri2("6a452a",ad="onl"); bm = bmesh.new(); N,M_ = 9,8; g = []
    for i in range(N):
        u = i/(N-1)-0.5; g.append([bm.verts.new((0.52+u*(0.34+0.16*min(1.,v/3.)),1.445-0.095*v+(0.03*math.cos(u*9) if v == M_-1 else 0.),0.045+0.022*math.sin(u*15+v*0.5)*min(1.,v/2.)+0.012*v/4)) for v in range(M_)])
    for i in range(N-1):
        for j in range(M_-1): bm.faces.new((g[i][j],g[i+1][j],g[i+1][j+1],g[i][j+1]))
    geo = bmesh.ops.solidify(bm,geom=bm.faces[:],thickness=0.006); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,dr,ad="onluk",eksen=1),50)
def kulce_yigini():
    """bakır ve kalay külçesi: kızakta istif; yanında kırık çan. Kök orta, 1,25 x 0,8, boy 0,48"""
    rng = random.Random(51); bk = kulce2(); kl = kulce2("6f6e69",ad="k"); od = mese2("6f5338",gri=0.4,camur=0.7,ad="klc",eski=0.8); tn = tunc2("can_f1",ol=1.0,rag=0.26,pas=1.6)
    for s in (-1,1): kalas((1.18,0.085,0.10),(0,0.043,s*0.27),od,pah=0.012,ham=0.005,tohum=50+s)
    for i in range(4): kalas((0.15,0.035,0.74),(-0.45+i*0.30,0.103,0),od,(0,rng.uniform(-3,3),0),pah=0.007,ham=0.004,tohum=54+i)
    def kul(p,r,mt,s=(0.40,0.075,0.17)):
        bm = bmesh.new(); hal = []; n = 10
        for y,q in ((0.,0.80),(0.018,0.93),(0.052,1.0),(s[1],0.97)): hal.append([bm.verts.new((math.copysign(abs(math.cos(TAU*(i+0.5)/n))**0.55,math.cos(TAU*(i+0.5)/n))*s[0]/2*q,y+0.006*NS(Vector((i*1.3,y*30,p[0]*9)))*(1 if y > 0 else 0),math.copysign(abs(math.sin(TAU*(i+0.5)/n))**0.6,math.sin(TAU*(i+0.5)/n))*s[2]/2*q)) for i in range(n)])
        for a,b in zip(hal,hal[1:]):
            for i in range(n): j = (i+1)%n; bm.faces.new((a[i],a[j],b[j],b[i]))
        bm.faces.new(hal[-1]); bm.faces.new(hal[0][::-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,mt,p,r,ad="kulce",eksen=0),45)
    y = 0.122
    for kat,(ne,ds) in enumerate(((3,0),(3,90),(2,0))):
        for i in range(ne):
            for j in range(2 if kat < 2 else 1):
                p = (-0.33+(i*0.19 if ds else j*0.44)+rng.uniform(-0.01,0.01),y,(-0.22+(j*0.43 if ds else i*0.19)+rng.uniform(-0.01,0.01))); kul(p if ds == 0 else (-0.38+i*0.185,y,-0.20+j*0.40),(rng.uniform(-1,1),ds+rng.uniform(-6,6),rng.uniform(-2,2)),bk if rng.random() < 0.8 else kl)
        y += 0.078
    for i in range(3): kul((0.36+rng.uniform(-0.02,0.02),0.122+0.07*(i//2),-0.18+0.20*(i%2)),(0,rng.uniform(-12,12),0),kl,(0.24,0.068,0.15))
    # kırık çan: yana yatmış
    with ic((0.42,0.255,0.52),(74,28,0)): torna2([(0.02,0.30),(0.10,0.295),(0.135,0.255),(0.150,0.15),(0.175,0.02),(0.225,-0.10),(0.262,-0.17),(0.268,-0.195),(0.250,-0.20),(0.205,-0.10),(0.155,0.02),(0.130,0.15),(0.115,0.245),(0.02,0.265)],(0,0,0),tn,n=22,kapali=True,aci=40,dv=lambda t,y,q: q*(1-0.16*max(0.,math.cos(t-1.2))**6*max(0.,-y*4)))
def komur_yigini():
    """odun kömürü yığını, yıkık küfe ve kürek yeri. Kök orta; r 0,75, boy 0,5"""
    rng = random.Random(61); k = komur2("y",0.10); sp = orgu(14,0.26,0.034,ad="kuf"); bm = bmesh.new(); N = 26; hal = []
    hh = lambda r_,a: 0.50*max(0.,1-r_/0.80)**0.85+0.05*NS(Vector((math.cos(a)*r_*5,math.sin(a)*r_*5,1.)))
    for j in range(7): r_ = 0.86*j/6; hal.append([bm.verts.new((math.cos(TAU*i/N)*r_*(1+0.10*NS(Vector((math.cos(TAU*i/N)*1.3,math.sin(TAU*i/N)*1.3,5.)))),(hh(r_,TAU*i/N) if j < 6 else -0.03)-0.03,math.sin(TAU*i/N)*r_*0.92)) for i in range(N)] if j else [bm.verts.new((0,0.47,0))])
    for j in range(6):
        for i in range(N): q = (i+1)%N; bm.faces.new((hal[0][0],hal[1][q],hal[1][i]) if j == 0 else (hal[j][i],hal[j][q],hal[j+1][q],hal[j+1][i]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); ekle(bm,k,ad="yig",eksen=0)
    for i in range(230): a = rng.uniform(0,TAU); r_ = 0.92*math.sqrt(rng.random()); _k(( math.cos(a)*r_,max(0.012,hh(r_,a))+rng.uniform(-0.01,0.02),math.sin(a)*r_*0.92),rng,k,rng.uniform(0.028,0.062))
    with ic((0.70,0.255,0.42),(0,35,78)):
        torna2([(0.20,-0.30),(0.235,-0.10),(0.262,0.10),(0.280,0.28),(0.262,0.285),(0.245,0.10),(0.21,-0.10),(0.18,-0.27)],(0,0,0),sp,n=20,aci=70); torna2([(0.19,-0.29),(0.,-0.285)],(0,0,0),sp,n=20)
        for i in range(12): _k((rng.uniform(-0.14,0.14),rng.uniform(-0.2,0.10),rng.uniform(-0.05,0.15)),rng,k,rng.uniform(0.035,0.06))
def _k(p, rng, k, r): 
    from ordugah1 import _komur; _komur(p,rng,k,r)
def odun_istifi():
    """yarma odun istifi: iki kazık arası, x ±0,9, boy 0,85, derinlik 0,55; yanında kütük ve balta"""
    rng = random.Random(71); k = kabuk2("54422f",soy=0.10,ad="odn"); od = mese2("a07a4e",gri=0.12,halka=1.1,ad="odn",kes=1.2,ton=1.0); kz = kabuk2("4b3a29",soy=0.5,ad="odk",yum=0.4); D = demir2(pas=0.4,ad="odn"); sp = mese2("8d6f46",gri=0.22,halka=0.7,ad="sap",balta=0.5)
    for s in (-1,1):
        for z in (-0.18,0.18): boru2([(s*0.93,-0.15,z),(s*0.94,0.5,z),(s*0.96,0.98,z)],lambda t: 0.036-0.008*t,kz,6,adim=1)
    y = 0.; sat = 0
    while y < 0.80:
        x = -0.84+rng.uniform(0,0.05); en = 0.
        while x < 0.84:
            r_ = rng.uniform(0.058,0.092); x += r_; L = rng.uniform(0.48,0.60); a0 = rng.uniform(0,360)
            if rng.random() < 0.45: boru2([(x,y+r_*0.96,-L/2+rng.uniform(-0.03,0.03)),(x+rng.uniform(-0.01,0.01),y+r_*0.96,L/2+rng.uniform(-0.03,0.03))],r_*0.96,k,8,uc=True)
            else:      # yarma: üçgen kesit, kabuk sırtında
                P = [(0.,0.)]+[(math.cos(math.radians(q))*r_*1.45,math.sin(math.radians(q))*r_*1.45) for q in (-38,-13,13,38)]; cx = r_*0.8; P = [(u-cx,v) for u,v in P]
                levha2(P,L,(x,y+r_*0.98,rng.uniform(-0.03,0.03)),od,(0,0,a0),pah=0.005,eksen=2)
            x += r_*0.98; en = max(en,r_)
        y += en*1.62; sat += 1
    torna2([(0.235,-0.04),(0.225,0.05),(0.215,0.36),(0.205,0.385),(0.,0.39)],(1.42,0,0.20),mese2("8f6d45",gri=0.30,halka=1.3,ad="ktk",balta=1.2,eski=0.8),n=16,aci=40); torna2([(0.24,-0.04),(0.232,0.05),(0.222,0.352),(0.210,0.357)],(1.42,0,0.20),k,n=16,aci=60)
    with ic((1.40,0.40,0.22),(0,40,0)):
        boru2([(0.02,0.045,0.),(0.33,0.20,0.01),(0.66,0.30,0.)],0.0165,sp,7,adim=2); levha2([(-0.075,-0.055),(0.055,-0.03),(0.06,0.03),(-0.075,0.075)],0.034,(0.,0.020,0.),D,(0,0,65),pah=0.006)
    for i in range(16): a = rng.uniform(0,TAU); r_ = rng.uniform(0.2,0.75); levha2([(-0.05,-0.014),(0.05,-0.010),(0.045,0.016),(-0.045,0.012)],0.008,(1.42+math.cos(a)*r_,0.010,0.2+math.sin(a)*r_),od,(90+rng.uniform(-10,10),rng.uniform(0,360),0),pah=0.001)
def su_teknesi():
    """oyma kütük su teknesi: x ±0,72, boy 0,42; iki takoz üstünde; kenarında maşa"""
    k = mese2("6b5236",gri=0.5,halka=1.2,ad="tek",camur=0.6,eski=0.9,ton=1.2); D = demir2(pas=0.6,ad="tek"); N = 14; hal = []
    def kes(x,ic_):
        P = []; r_ = 0.235
        for i in range(N): a = math.pi*(1+i/(N-1)); P.append((x,0.30+math.sin(a)*(r_ if not ic_ else 0.165)*1.0,math.cos(a)*(r_ if not ic_ else 0.185)))
        return P
    dis = [kes(x,False) for x in (-0.74,-0.70,-0.30,0.10,0.55,0.72,0.75)]; ics = [kes(x,True) for x in (-0.60,-0.58,0.0,0.58,0.60)]
    bm = bmesh.new(); A = [[bm.verts.new((q[0],q[1]+0.012*NS(Vector((q[0]*3,q[2]*6,1.))),q[2]*(1+0.03*NS(Vector((q[0]*2,1.,q[1]*4)))))) for q in h] for h in dis]; B = [[bm.verts.new(q) for q in h] for h in ics]
    for h,j in zip(A,A[1:]):
        for i in range(N-1): bm.faces.new((h[i],h[i+1],j[i+1],j[i]))
    for h,j in zip(B,B[1:]):
        for i in range(N-1): bm.faces.new((h[i],j[i],j[i+1],h[i+1]))
    bm.faces.new(A[0]); bm.faces.new(A[-1][::-1]); bm.faces.new(B[0][::-1]); bm.faces.new(B[-1])
    for s in (0,N-1):
        d = [h[s] for h in A]; i_ = [h[s] for h in B]; bm.faces.new(d+i_[::-1])
    bm.faces.new((A[0][0],A[0][-1],B[0][-1],B[0][0])); bm.faces.new((A[-1][0],A[-1][-1],B[-1][-1],B[-1][0]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,k,ad="tekne",eksen=0),40)
    bm = bmesh.new(); bm.faces.new([bm.verts.new(q) for q in ((-0.6,0.245,-0.185),(-0.6,0.245,0.185),(0.6,0.245,0.185),(0.6,0.245,-0.185))]); bm.normal_update(); [bmesh.ops.reverse_faces(bm,faces=bm.faces) for _ in (0,) if bm.faces[:][0].normal.y < 0]; ekle(bm,su2(),ad="su",eksen=0)
    for x in (-0.48,0.50): kalas((0.13,0.10,0.52),(x,0.045,0),k,pah=0.012,ham=0.006,tohum=int(x*10)+8)
    for s in (-1,1): boru2([(0.30+s*0.02,0.10,0.42),(0.30+s*0.035,0.33,0.245),(0.30+s*0.01,0.42,0.02),(0.30-s*0.05,0.46,-0.18)],0.010,D,6,adim=3)
def curuf():
    """yere dökülmüş cüruf ve tunç sıçrakları (1,2 m): yassı"""
    rng = random.Random(81); c = curuf2()
    for i in range(34):
        a = rng.uniform(0,TAU); r_ = 0.62*math.sqrt(rng.random()); q = rng.uniform(0.016,0.075)*(1.3-r_); bm = bmesh.new(); n = 8; f = rng.uniform(-9,9)
        A = [bm.verts.new((math.cos(TAU*j/n)*q*(1+0.5*NS(Vector((j*1.3+f,1.,1.)))),-0.004,math.sin(TAU*j/n)*q*(1+0.5*NS(Vector((j*1.3+f,1.,1.)))))) for j in range(n)]; B = [bm.verts.new((v.co.x*0.72,q*0.22,v.co.z*0.72)) for v in A]
        for j in range(n): t = (j+1)%n; bm.faces.new((A[j],A[t],B[t],B[j]))
        bm.faces.new(B); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); ekle(bm,c,(math.cos(a)*r_,0,math.sin(a)*r_*0.8),(0,rng.uniform(0,360),0),ad="cur",eksen=0)
LISTE = {"Kalip":_parca(kalip),"Koruk":_parca(koruk),"Vinc":_parca(vinc),"VincYuk":_parca(vinc_yuk),"Cukur":_parca(cukur),"KalipDibi":_parca(kalip_dibi),"TakimAskisi":_parca(takim_askisi),"KulceYigini":_parca(kulce_yigini),"KomurYigini":_parca(komur_yigini),"OdunIstifi":_parca(odun_istifi),"SuTeknesi":_parca(su_teknesi),"Curuf":_parca(curuf)}
