# ordugah1.py — F1: 1453 ordugâhının döküm yeri (Bölüm 10b, FOUNDRY çevresi). Yerel sıfır FOUNDRY; x doğu, z güney, y yukarı; metre.
# Sözleşme: ocak kutusu x ±1,20 y 0…0,90 z -2,00…-0,40; pota evi (0; 1,24; -0,95) dış yarıçap 0,35; kalıplar x -1,4/0/1,4 z 1,4 r 0,45;
# Urban ve potanın yolu |x| < 1,9, z -0,40…0,55 boş kalır; oyuncu (-3,2; 3,8)'den bakar.
from batarya3 import *
from batarya2 import _parca
import batarya as BT

# ------------------------------------------------------------------ malzemeler
def tug2(h="94563a", h2="6d3a2a", isli=1.0, ad="ot"):
    """el dökümü ordugâh tuğlası: her biri ayrı pişmiş, köşesi kopuk, derz çamuru bulaşmış; ocağın ağzına yakın yer isli ve sırlı"""
    def f(m):
        c,c2 = hx(h),hx(h2); w = m.yer; d = m.ayir(w); g = m.gur(m.loc,11.,6,0.66); g2 = m.gur(m.loc,48.,5,0.7); i = m.gur(m.loc,190.,3,0.7)
        a = m.kar(m.rnd,c,c2); a = m.kar(m.ara(m.rs(9.1),0.80,0.86),a,hx("ab8058")); a = m.kar(m.ara(m.rs(17.3),0.84,0.90),a,hx("4b2f28")); a = m.kar(m.ara(m.rs(5.7),0.,1.,0.,0.35),a,hx("7d5a44"))
        a = m.kar(m.ara(g,0.38,0.70,0.45,0.),a,k_(c2,0.45)); a = m.kar(m.ara(g2,0.40,0.62,0.,0.35),a,k_(c,1.35)); a = m.kar(m.ara(i,0.55,0.75,0.,0.40),a,k_(c2,0.5))
        gz = m.car(m.ara(m.vor(m.kay(m.loc,m.olc(m.n_renk(m.loc,40.),(0.004,)*3)),120.),0.10,0.26,1.,0.),m.ara(m.gur(m.loc,20.,3),0.48,0.62)); a = m.kar(m.car(gz,0.7),a,k_(c2,0.25))
        cam = m.enb(m.ara(m.gur(w,7.5,6,0.68),0.50,0.58),m.ara(m.gur(w,1.9,5,0.62),0.545,0.575)); a = m.kar(m.car(cam,0.86),a,m.kar(g2,hx("8d7756"),hx("b09a75")))                              # derz çamuru yüze taşmış
        ke = m.car(m.kenar(0.006,0.03,0.3),m.ara(g2,0.35,0.6)); a = m.kar(m.car(ke,0.55),a,hx("c48d63")); a = m.kar(m.car(m.kuytu(0.035,0.3,0.92,10),0.80),a,hx("1b110b"))
        # is: ocağın içine ve ağzına doğru, yukarı yalayarak
        ig = m.uzak(m.kay(w,m.olc(m.n_renk(w,5.),(0.16,)*3)),(0.,1.45,-1.35),0.35,1.05,(1.,0.72,1.)); ag = m.uzak(m.kay(w,m.olc(m.n_renk(w,7.),(0.10,)*3)),(0.,0.52,-0.42),0.16,0.52,(1.,0.75,1.))
        sl = m.mat('MINIMUM',m.car(m.enb(ig,m.car(ag,0.9)),isli,m.ara(m.gur(w,4.,5,0.65),0.28,0.55,0.55,1.)),1.); a = m.kar(m.car(sl,0.90),a,m.kar(m.ara(g2,0.35,0.7),hx("0f0c0a"),hx("2d241e")))
        dn = m.car(m.ara(m.top_(m.ayir(m.dunya)[2],m.car(m.cik(m.gur(w,6.,5),0.5),-0.30)),0.02,0.30,1.,0.),0.70); a = m.kar(dn,a,m.kar(g2,hx("5e4c36"),hx("8a7556")))
        return m.son(a,m.karf(sl,m.karf(g2,0.86,0.97),0.72),0.,m.top_(m.car(m.cik(g,0.5),0.010),m.car(m.cik(g2,0.5),0.0040),m.car(m.cik(i,0.5),0.0016),m.car(gz,-0.0030),m.car(cam,0.0050)),1.0,bevel=0.005)
    return bir("tug2"+h+ad+str(isli),f)
def siva2(h="a88d66", isli=1.0, ad="", catlak=1.0, sam=1.0):
    """samanlı kerpiç sıva: elle sıvanmış dalga, kuruma çatlağı, dökülen yer, is"""
    def f(m):
        c = hx(h); w = m.yer; d = m.ayir(w); g = m.gur(w,3.4,6,0.62); g2 = m.gur(w,26.,5,0.68); i = m.gur(w,130.,4,0.72); el = m.gur(m.olc(w,(2.,8.,2.)),1.,3,0.5)
        a = m.kar(m.ara(g,0.32,0.68),k_(c,0.66),k_(c,1.14)); a = m.kar(m.ara(el,0.38,0.62,0.30,0.),a,k_(c,0.55)); a = m.kar(m.ara(g2,0.42,0.66,0.40,0.),a,k_(c,0.50)); a = m.kar(m.ara(i,0.55,0.78,0.,0.35),a,k_(c,1.4))
        n1 = m.n_renk(w,22.); sv = m.vor(m.olc(m.kay(w,m.olc(n1,(0.05,)*3)),(16.,150.,16.)),1.,'F1',"Distance"); sr = m.ayir(m.vor(m.olc(m.kay(w,m.olc(n1,(0.05,)*3)),(16.,150.,16.)),1.,'F1',"Color"))[0]; sm = m.car(m.ara(sv,0.16,0.10),m.ara(sr,0.62,0.66),sam); a = m.kar(m.car(sm,0.8),a,hx("c9ad72"))
        cv = m.vor(m.kay(w,m.olc(m.n_renk(w,9.),(0.07,)*3)),5.2,'DISTANCE_TO_EDGE'); ct = m.car(m.ara(cv,0.002,0.016,1.,0.),m.ara(m.gur(w,2.1,4),0.40,0.58),catlak); a = m.kar(m.car(ct,0.85),a,hx("1c130c"))
        dk = m.ara(m.gur(w,2.6,6,0.66),0.615,0.640); a = m.kar(m.car(dk,0.85),a,m.kar(m.ara(g2,0.35,0.65),hx("6b4631"),hx("93684a")))                      # sıvanın döküldüğü yer: alttaki kızıl çamur
        a = m.kar(m.car(m.kuytu(0.07,0.3,0.92,10),0.70),a,hx("191009")); a = m.kar(m.car(m.kenar(0.010,0.02,0.3),0.4),a,k_(c,1.4))
        ig = m.uzak(m.kay(w,m.olc(m.n_renk(w,4.),(0.22,)*3)),(0.,1.70,-1.10),0.45,1.30,(0.8,0.75,1.1)); ust = m.ara(m.top_(d[1],m.car(m.cik(g,0.5),0.9)),3.45,3.95); ak = m.car(m.ara(m.gur(m.vek(m.car(d[0],9.),m.car(d[1],0.8),m.car(d[2],9.)),1.,4,0.6),0.50,0.66),m.ara(d[1],2.1,3.2)); sl = m.mat('MINIMUM',m.car(m.enb(ig,ust,m.car(ak,0.6)),isli),1.); a = m.kar(m.car(sl,0.88),a,m.kar(m.ara(g2,0.35,0.7),hx("120e0b"),hx("33291f")))
        return m.son(a,m.karf(g2,0.88,0.98),0.,m.top_(m.car(m.cik(g,0.5),0.020),m.car(m.cik(el,0.5),0.012),m.car(m.cik(g2,0.5),0.0050),m.car(m.cik(i,0.5),0.0014),m.car(sm,0.0016),m.car(ct,-0.0060),m.car(dk,-0.0075)),1.0,bevel=0.006)
    return bir("siva2"+h+ad+str(isli)+str(catlak)+str(sam),f)
def komur2(ad="", kul=0.5):
    """odun kömürü: lifli kırık, mavimsi parlak yüz, kenarında ve üstünde kül. Közün ışığı oyunda (kuytu haritasından) gelir"""
    def f(m):
        w = m.lif; l = m.gur(m.olc(w,(14.,150.,150.)),1.,4,0.65); g = m.gur(m.yer,40.,5,0.7); n = m.yon(); kr = m.ara(m.vor(m.olc(w,(60.,24.,24.)),1.,'DISTANCE_TO_EDGE'),0.0,0.08,1.,0.)
        a = m.kar(m.ara(l,0.35,0.65),hx("0d0c0c"),hx("2b2928")); a = m.kar(m.car(kr,0.8),a,hx("050404")); a = m.kar(m.ara(m.rs(7.),0.7,0.95,0.,0.5),a,hx("3a3634"))
        k = m.car(m.ara(n[2],0.15,0.85),m.ara(g,0.42,0.62),kul); k = m.enb(k,m.car(m.kenar(0.006,0.03,0.3),kul,0.8)); a = m.kar(k,a,m.kar(g,hx("8a847b"),hx("c4bdb0")))
        return m.son(a,m.karf(k,m.karf(l,0.42,0.75),0.95),0.,m.top_(m.car(m.cik(l,0.5),0.0030),m.car(kr,-0.0040),m.car(m.cik(g,0.5),0.0030)),1.0,bevel=0.003)
    return bir("komur2"+ad+str(kul),f)
def kul2():
    """kül ve kömür tozu: ocağın önüne süpürülmüş"""
    def f(m):
        w = m.yer; g = m.gur(w,7.,6,0.68); g2 = m.gur(w,55.,5,0.72); v = m.vor(w,70.); vr = m.ayir(m.vor(w,70.,'F1',"Color"))[0]; ks = m.car(m.ara(v,0.34,0.24),m.ara(vr,0.70,0.74))
        a = m.kar(m.ara(g,0.34,0.66),hx("4d463d"),hx("948b7c")); a = m.kar(m.ara(g2,0.42,0.66,0.55,0.),a,hx("2a2520")); a = m.kar(ks,a,m.kar(vr,hx("100e0d"),hx("24201d"))); a = m.kar(m.car(m.kuytu(0.06),0.6),a,hx("14100c"))
        return m.son(a,0.97,0.,m.top_(m.car(m.cik(g,0.5),0.020),m.car(m.cik(g2,0.5),0.008),m.car(ks,0.008)),1.0,bevel=0.)
    return bir("kul2",f)
def kulce2(h="74462f", ad=""):
    """ham döküm külçe: kabuklu, gözenekli bakır/kalay; kenarı sürtünmüş"""
    def f(m):
        c = hx(h); w = m.lif; g = m.gur(w,16.,6,0.66); g2 = m.gur(w,70.,5,0.7); gz = m.car(m.ara(m.vor(m.kay(w,m.olc(m.n_renk(w,40.),(0.006,)*3)),90.),0.10,0.30,1.,0.),m.ara(g,0.45,0.60)); a = m.kar(m.ara(g,0.3,0.7),k_(c,0.55),k_(c,1.05)); a = m.kar(m.ara(g2,0.55,0.70,0.,0.5),a,hx("3e2d26")); a = m.kar(m.car(m.ara(m.gur(w,9.,5,0.66),0.50,0.62),0.75),a,m.kar(g2,hx("3f5f52"),hx("6d8573")) if ad != "k" else hx("77766f")); a = m.kar(m.car(m.ara(m.yon()[2],0.3,0.9),m.ara(g2,0.40,0.62),0.45),a,hx("7d6a4e"))
        ke = m.car(m.kenar(0.006,0.03,0.3),m.ara(g2,0.3,0.55)); a = m.kar(m.car(ke,0.9),a,k_(c,1.9)); a = m.kar(m.car(m.kuytu(0.04),0.75),a,hx("120d0a")); a = m.kar(m.car(gz,0.7),a,hx("1a1210"))
        return m.son(a,m.karf(ke,m.karf(g2,0.55,0.80),0.34),m.karf(ke,m.karf(g,0.20,0.55),0.95),m.top_(m.car(m.cik(g,0.5),0.008),m.car(m.cik(g2,0.5),0.0026),m.car(gz,-0.004)),1.0,bevel=0.003)
    return bir("kulce2"+h+ad,f)
def curuf2():
    """cüruf ve dökülmüş tunç sıçrağı: camsı kara, yer yer kızıl-yeşil"""
    def f(m):
        w = m.yer; g = m.gur(w,18.,6,0.66); g2 = m.gur(w,70.,5,0.7); a = m.kar(m.ara(g,0.3,0.7),hx("171311"),hx("3d342c")); a = m.kar(m.car(m.ara(g2,0.55,0.70),0.6),a,hx("7a4a2a")); a = m.kar(m.car(m.ara(m.gur(w,11.,4),0.58,0.68),0.5),a,hx("46604f")); ke = m.kenar(0.004,0.03,0.3); a = m.kar(m.car(ke,0.7),a,hx("a9764a"))
        return m.son(a,m.karf(g2,0.24,0.62),m.karf(ke,0.15,0.8),m.top_(m.car(m.cik(g,0.5),0.012),m.car(m.cik(g2,0.5),0.003)),1.0,bevel=0.003)
    return bir("curuf2",f)

# ------------------------------------------------------------------ yardımcılar
def tugla_sira(P0, yon, n_, dis, boy, tm, rng, kal=0.115, ub=0.255, h=0.066, derz=0.013, kaydir=0., atla=None):
    """bir sıra tuğla: P0'dan yon boyunca, dış yüzü dis yönünde; her tuğla ayrı oturmuş"""
    x = -kaydir; ang = math.degrees(math.atan2(-yon[2],yon[0]))
    while x < boy-0.02:
        a,b = max(0.,x),min(boy,x+ub)
        if b-a > 0.05 and not (atla and atla((a+b)/2,a,b)):
            L = b-a-derz; c = (a+b)/2; it = rng.uniform(-0.007,0.007); y = P0[1]+h/2
            kutu((L*rng.uniform(0.975,1.0),h*rng.uniform(0.94,1.02),kal),(P0[0]+yon[0]*c+dis[0]*(-kal/2+it),y+rng.uniform(-0.002,0.002),P0[2]+yon[2]*c+dis[2]*(-kal/2+it)),tm,(rng.uniform(-1.5,1.5),ang+rng.uniform(-1.6,1.6),rng.uniform(-0.9,0.9)),pah=rng.uniform(0.006,0.013),seg=1)
        x += ub
def kemer_tas(cx, y0, z, r0, r1, kal, tm, rng, n=9, dis=1):
    """ateş ağzının tuğla kemeri"""
    for i in range(n):
        a = math.pi*(i+0.5)/n; rm = (r0+r1)/2; kutu((math.pi*rm/n-0.010,r1-r0,kal),(cx+math.cos(a)*rm,y0+math.sin(a)*rm,z),tm,(rng.uniform(-1,1),0,math.degrees(a)-90+rng.uniform(-2,2)),pah=0.008,seg=1)
def loft(hal, mt, kapali=True, ust=False, alt=False, ad="loft", don=False):
    """halka listesi (her biri eş sayıda nokta) → kabuk"""
    bm = bmesh.new(); V = [[bm.verts.new(q) for q in h] for h in hal]; n = len(hal[0])
    for a,b in zip(V,V[1:]):
        for i in range(n if kapali else n-1): j = (i+1)%n; bm.faces.new((a[i],a[j],b[j],b[i]))
    if ust: bm.faces.new(V[-1])
    if alt: bm.faces.new(V[0][::-1])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    if not (ust and alt):      # açık kabukta recalc'ın yönü şansa kalır: yüzler dışa (ve yukarı) baksın
        bm.normal_update(); mr = [sum(q[k] for h in hal for q in h)/sum(len(h) for h in hal) for k in (0,2)]
        if sum(f.calc_area()*(f.normal.x*(f.calc_center_median().x-mr[0])+f.normal.z*(f.calc_center_median().z-mr[1])+0.3*f.normal.y) for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    if don: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    return keskin(ekle(bm,mt,ad=ad,eksen=1),40)
def dort(x0,x1,z0,z1,y,k=4,kose=0.10,tit=0.,f=0.):
    """köşesi yuvarlak dikdörtgen halka; k: kenar başına ara nokta"""
    P = []; K = [(x1-kose,z1-kose,0),(x0+kose,z1-kose,90),(x0+kose,z0+kose,180),(x1-kose,z0+kose,270)]
    for i,(cx,cz,a0) in enumerate(K):
        for q in range(3): a = math.radians(a0+45*q); P.append((cx+math.cos(a)*kose,cz+math.sin(a)*kose))
        a1 = math.radians(a0+90); e = (cx+math.cos(a1)*kose,cz+math.sin(a1)*kose); nx,nz,na = K[(i+1)%4]; b = math.radians(na); s = (nx+math.cos(b)*kose,nz+math.sin(b)*kose)
        for q in range(1,k): t = q/k; P.append((e[0]+(s[0]-e[0])*t,e[1]+(s[1]-e[1])*t))
    O = []
    for x,z in P: v = NV(Vector((x*2.1+f,y*2.3,z*2.1))); O.append((x+v.x*tit,y+v.y*tit*0.7,z+v.z*tit))
    return O
def kuyruk(x, z, y0, y1): return (x,y0,z),(x,y1,z)

# ------------------------------------------------------------------ OCAK
def _kor_h(x, z):
    r = math.hypot(x,z+0.95); h = 0.955+0.13*math.exp(-((r-0.50)/0.17)**2)+0.05*max(0.,(-1.0-z))
    return h if r > 0.36 else 0.93
def ocak():
    rng = random.Random(1453); tm = tug2(); sv = siva2("9c8260",ad="ocak"); D = demir2("37332f",pas=0.7,ad="ocak",ol=1.3); od = mese2("6a4f35",gri=0.5,halka=1.0,ad="lento",eski=0.8,ton=1.0); H = 0.079
    X,Z0,Z1 = 1.165,-1.985,-0.425
    # gövdenin çamur dolgusu (derz), tuğlalar bundan 12 mm dışarı taşar
    hc = siva2("7f6a4c",isli=0.6,ad="derz",catlak=0.3,sam=0.4)
    for x0,x1,y0,y1,z0,z1 in ((-X+0.016,-0.30,0.,0.905,Z0+0.02,Z1-0.016),(0.30,X-0.016,0.,0.905,Z0+0.02,Z1-0.016),(-0.31,0.31,0.50,0.88,Z0+0.02,Z1-0.030),(-0.31,0.31,0.,0.905,Z0+0.02,-1.02)):
        kutu((x1-x0,y1-y0,z1-z0),((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),hc,pah=0.01,seg=1)
    kutu((0.60,0.02,0.60),(0,0.03,-0.72),kul2(),pah=0.004,seg=1)
    for k in range(11):
        y = 0.022+k*H; ka = 0.127*(k%2)+0.02
        ag = (lambda c,a,b: -0.31 < (a+b)/2-X < 0.31 and y < 0.40 or abs((a+b)/2-X) < 0.40 and 0.24 < y < 0.60 and math.hypot((a+b)/2-X,y+0.03-0.30) < 0.40)
        tugla_sira((-X,y,Z1),(1,0,0),2,(0,0,1),2*X,tm,rng,kaydir=ka,atla=ag); tugla_sira((-X,y,Z0),(0,0,1),2,(-1,0,0),Z1-Z0,tm,rng,kaydir=ka); tugla_sira((X,y,Z1),(0,0,-1),2,(1,0,0),Z1-Z0,tm,rng,kaydir=ka)
        if k > 1: tugla_sira((X,y,Z0),(-1,0,0),2,(0,0,-1),2*X,tm,rng,kaydir=ka,ub=0.51)
    kemer_tas(0,0.27,Z1-0.052,0.255,0.375,0.128,tm,rng,n=9)
    for s in (-1,1): kutu((0.10,0.27,0.13),(s*0.315,0.145,Z1-0.055),tm,(0,rng.uniform(-3,3),0),pah=0.012,seg=1)
    # ağzın içi: isli yan ve sırt (kor ayrı parça)
    kr = kara("0d0a08"); kutu((0.03,0.52,0.60),(-0.285,0.27,-0.74),kr,pah=0.002,seg=1); kutu((0.03,0.52,0.60),(0.285,0.27,-0.74),kr,pah=0.002,seg=1); kutu((0.6,0.52,0.03),(0,0.27,-1.03),kr,pah=0.002,seg=1); kutu((0.6,0.03,0.6),(0,0.515,-0.74),kr,pah=0.002,seg=1)
    # ocak tablası: başlık sırası (dikine tuğla), önde alçak dudak; ortası közle dolar
    y = 0.022+11*H
    for i in range(18):
        x = -X+0.065+i*(2*X-0.13)/17; kutu((0.112,0.074,0.225),(x,y+0.034+rng.uniform(-0.004,0.004),Z1-0.108+rng.uniform(-0.006,0.006)),tm,(rng.uniform(-1.5,1.5),rng.uniform(-3,3),rng.uniform(-2,2)),pah=0.011,seg=1)
    kutu((1.66,0.04,1.10),(0,0.905,-1.20),kul2(),pah=0.01,seg=1)
    # yanak duvarları ve sırt: 0,97…1,98
    for k in range(14):
        y = 0.022+11*H+k*H; ka = 0.127*((k+1)%2)+0.02
        if y > 2.02: break
        for s in (-1,1):
            dy = (s,0,0); tugla_sira((s*X,y,Z0 if s < 0 else -0.79),(0,0,1 if s < 0 else -1),1,dy,1.195,tm,rng,kaydir=ka); tugla_sira((-s*0 + (-X if s < 0 else 0.79),y,-0.79),(1,0,0),1,(0,0,1),0.375,tm,rng,kaydir=ka)
            tugla_sira((s*0.795,y,-0.79 if s < 0 else Z0+0.25),(0,0,-1 if s < 0 else 1),1,(-s,0,0),0.945,tm,rng,kaydir=ka+0.06)
        tugla_sira((-0.80,y,Z0+0.27),(1,0,0),1,(0,0,1),1.60,tm,rng,kaydir=ka)
    for s in (-1,1): kutu((0.33,1.10,1.15),(s*0.98,1.49,-1.385),hc,pah=0.01,seg=1)
    kutu((2.28,1.14,0.20),(0,1.47,Z0+0.13),hc,pah=0.01,seg=1)
    # lento: iki yontma kiriş, demir kuşaklı
    kalas((2.46,0.175,0.185),(0,2.036,-0.835),od,pah=0.016,ham=0.007,tohum=3); kalas((2.40,0.15,0.17),(0.02,2.040,-1.03),od,pah=0.016,ham=0.007,tohum=4)
    for x in (-1.00,-0.02,0.98):
        BT.serit([(x,1.950,-0.925),(x,1.958,-0.738),(x,2.132,-0.738),(x,2.136,-0.925)],0.052,0.006,D,ek=[(0,-1,0),(0,-0.6,0.8),(0,0.6,0.8),(0,1,0)])
        percin((x,2.045,-0.731),(90,0,0),D,0.013,0.008,6)
    # davlumbaz: çubuk örgü üstüne kerpiç sıva; içe doğru kapanır, baca olur
    Y = [2.02,2.10,2.30,2.55,2.82,3.06,3.20,3.52,3.86,3.90]; W = [1.17,1.18,1.06,0.88,0.68,0.50,0.43,0.40,0.385,0.42]; F = [-0.765,-0.755,-0.86,-1.00,-1.12,-1.215,-1.25,-1.265,-1.28,-1.25]; B = [-1.995,-2.00,-1.99,-1.975,-1.965,-1.955,-1.95,-1.94,-1.925,-1.955]
    hal = [dort(-w_,w_,b,f_,yy,k=5,kose=min(0.16,w_*0.42),tit=0.030,f=3.) for yy,w_,f_,b in zip(Y,W,F,B)]; ic_h = [[(q[0]*0.80,3.90 if i == 0 else 3.30,(q[2]+1.6)*0.74-1.6) for q in hal[-1]] for i in range(2)]
    loft(hal,sv,ad="davlumbaz"); loft([hal[-1],ic_h[0],ic_h[1]],kr,ad="baca_ic",don=True)
    loft([dort(-1.10,1.10,-1.95,-0.83,2.03,k=3,kose=0.05),dort(-0.45,0.45,-1.90,-1.30,3.0,k=3,kose=0.05)],kr,ad="davl_ic",don=True)
    for yy,w_,f_,b in ((2.70,0.79,-1.055,-1.985),(3.36,0.437,-1.235,-1.965)):       # bacayı saran dövme çember
        P = dort(-w_,w_,b,f_,yy,k=3,kose=0.16,tit=0.010,f=3.); P = P+[P[0]]; cx,cz = 0.,(f_+b)/2
        BT.serit(P,0.055,0.007,D,ek=[(q[0]*0.8,0,(q[2]-cz)) for q in P])
    # ağzın önüne süpürülmüş kül ve kömür
    bm = bmesh.new(); hv = []; N = 20
    for j in range(6):
        t = j/5; hv.append([bm.verts.new((math.cos(TAU*i/N)*0.62*t*(1+0.22*NS(Vector((math.cos(TAU*i/N)*1.3,math.sin(TAU*i/N)*1.3,2.)))),0.070*(1-t*t)+0.012*(1-t)*NS(Vector((i*0.7,j*0.9,1.)))-0.012*t,-0.24+math.sin(TAU*i/N)*0.40*t*(1+0.2*NS(Vector((i*0.4,3.,1.)))))) for i in range(N)] if j else [bm.verts.new((0,0.072,-0.24))])
    for j in range(5):
        for i in range(N): k = (i+1)%N; bm.faces.new((hv[0][0],hv[1][k],hv[1][i]) if j == 0 else (hv[j][i],hv[j][k],hv[j+1][k],hv[j+1][i]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); keskin(ekle(bm,kul2(),ad="kul",eksen=0),80)
def tabela():
    """DÖKÜMHANE tahtası: lentoya çakılı iki dikme, iki enli kalas. Yazı yüzü z +0,030; orta y 0"""
    od = mese2("8a6a44",gri=0.35,halka=1.1,ad="tab",eski=0.9,ton=1.2); dk = mese2("5a432d",gri=0.4,ad="tabd"); D = demir2(pas=0.7,ad="tab")
    for i,(y,w,l) in enumerate(((0.105,0.200,1.86),(-0.105,0.205,1.80))): kalas((l,w,0.034),(0.02*(-1)**i,y,0),od,pah=0.008,ham=0.005,tohum=20+i,r=(0,0,0.6*(-1)**i))
    for x in (-0.66,0.66):
        kalas((0.075,0.80,0.055),(x,-0.13,-0.046),dk,pah=0.009,ham=0.004,tohum=24+int(x*3))
        for y in (0.13,0.075,-0.075,-0.135): civi((x+0.008,y,0.018),(90,0,0),D,0.013,0.008)
def kor_yatagi():
    """ocağın közü: pota çevresine yığılmış odun kömürü; ağızdaki köz. Işığı oyunda"""
    rng = random.Random(77); k = komur2("k",0.45)
    bm = bmesh.new(); N = 22; g = []
    for i in range(N+1):
        g.append([bm.verts.new((-0.80+1.60*i/N,_kor_h(-0.80+1.60*i/N,-1.72+1.10*j/14)-0.035+0.02*NS(Vector((i*0.8,j*0.8,1.))),-1.72+1.10*j/14)) for j in range(15)])
    for i in range(N):
        for j in range(14): bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); ekle(bm,k,ad="kor_t",eksen=0)
    for i in range(250):
        x,z = rng.uniform(-0.76,0.76),rng.uniform(-1.68,-0.66); r = math.hypot(x,z+0.95)
        if r < 0.375: continue
        _komur((x,_kor_h(x,z)+rng.uniform(-0.012,0.022),z),rng,k,rng.uniform(0.038,0.075))
    for i in range(26): _komur((rng.uniform(-0.22,0.22),0.055+rng.uniform(0.,0.07),rng.uniform(-0.96,-0.50)),rng,k,rng.uniform(0.04,0.07))
def _komur(p, rng, k, r):
    """bir parça odun kömürü: kısa, köşeli kütük kırığı"""
    n = 5; L = r*rng.uniform(1.6,2.8); bm = bmesh.new(); A = []; f = rng.uniform(-9,9)
    for q,(y,s) in enumerate(((-L/2,0.80),(L/2,0.86))): A.append([bm.verts.new((math.cos(TAU*i/n+f)*r*s*(0.75+0.45*abs(NS(Vector((i*1.7+f,q,1.))))+0.1),y+0.35*r*NS(Vector((i*2.1,q*3.+f,2.))),math.sin(TAU*i/n+f)*r*s*0.8)) for i in range(n)])
    for i in range(n): j = (i+1)%n; bm.faces.new((A[0][i],A[0][j],A[1][j],A[1][i]))
    bm.faces.new(A[0][::-1]); bm.faces.new(A[1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    ekle(bm,k,p,(rng.uniform(60,120),rng.uniform(0,360),rng.uniform(-25,25)),eksen=1,duz=True,ad="komur")
LISTE = {"Ocak":_parca(ocak),"Tabela":_parca(tabela),"KorYatagi":_parca(kor_yatagi)}
