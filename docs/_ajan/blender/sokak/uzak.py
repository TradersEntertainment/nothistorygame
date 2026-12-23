# uzak.py: sokağın sonundaki tepe mahallesi ve cami silueti (yerel: +x yönünde uzaklaşır; ters uç 180° döndürülür)
from sokak import *
import sokak as S, kit, isaret
from isaret import yak, yog
from bina import lamba_koy, yogun, hx
z = S.z; KRM_ = None
def yuks(x,zz): t = min(1,max(0,(x-92)/62)); t = t*t*(3-2*t); return 30*t*(0.80+0.20*math.cos((zz-8)*0.045))+1.2*noise.noise(Vector((x*0.05,zz*0.05,0)))
def ev(x,zz,yw,w,d,kat,sv,kir,rn,koy=0.):
    """yamaç evi: sıva gövde, silme, saçak, kiremit kırma çatı, baca; pencereler kasalı, bir kısmı yanık"""
    y = yuks(x,zz)-1.2; h = 1.2+kat*2.9
    with ic((x,y,zz),(0,yw,0)):
        kutu((w,h,d),(0,h/2,0),sv,pah=0.05,seg=1); kutu((w+0.9,0.16,d+0.9),(0,h+0.02,0),z.ahsap("5a4632",0.6),pah=0.03,seg=1); [kutu((w+0.12,0.14,d+0.12),(0,1.2+2.9*k,0),z.siva("b8ae98"),pah=0.02,seg=1) for k in range(1,kat)]
        ch = 0.30*min(w,d); bm = bmesh.new(); a, b = w/2+0.5, d/2+0.5; r = max(0.,a-b) if a > b else 0.; r2 = max(0.,b-a) if b > a else 0.; T_ = [bm.verts.new(q) for q in ((-a,h+0.10,-b),(a,h+0.10,-b),(a,h+0.10,b),(-a,h+0.10,b))]; U = [bm.verts.new((-r-0.01,h+0.1+ch,-r2)),bm.verts.new((r+0.01,h+0.1+ch,r2))]
        if a >= b: [bm.faces.new(f) for f in ((T_[3],T_[2],U[1],U[0]),(T_[1],T_[0],U[0],U[1]),(T_[2],T_[1],U[1]),(T_[0],T_[3],U[0]))]
        else: [bm.faces.new(f) for f in ((T_[3],T_[2],U[1]),(T_[2],T_[1],U[0],U[1]),(T_[1],T_[0],U[0]),(T_[0],T_[3],U[1],U[0]))]
        ekle(bm,kir,duz=True,eksen=0,ad="cati"); kutu((0.55,1.5,0.55),(w*0.22,h+ch*0.8+0.3,-d*0.12),z.siva("8d8272"),pah=0.04,seg=1); kutu((0.70,0.12,0.70),(w*0.22,h+ch*0.8+1.08,-d*0.12),z.siva("6a6256"),pah=0.03,seg=1)
        for yz,(gen,der,donus) in enumerate(((w,d,0),(d,w,90))):
            n = max(2,int(gen/2.1))
            with ic((0,0,0),(0,donus,0)):
                for k in range(kat):
                    for i in range(n):
                        px, py = -gen/2+gen*(i+0.5)/n, 1.2+2.9*k+1.45; yn = rn.random() < (0.30 if koy == 0 else koy); k1((1.06,1.56,0.10),(px,py,der/2+0.02),z.siva("c9bfa6"),pah=0); o = duzlem(0.86,1.36,(px,py,der/2+0.075),z.duz("10141a",0.2)); c = rn.choice(("ffb25c","ffc27a","ff9f4a","ffd9a0","cfe0ff"))
                        if yn: yak(o,956,hx(c),rn.uniform(0.9,2.2))
                        duzlem(0.06,1.36,(px,py,der/2+0.09),PVC)
                        if yn and rn.random() < 0.5: lamba_koy(956,(px,py,der/2+0.7),c,26.,0.3)
def kubbe(x,y,zz,r,mat,kab=12,sis=1.0): torna([(r*math.cos(t*math.pi/24),r*sis*math.sin(t*math.pi/24)) for t in range(12)]+[(0,r*sis)],(x,y,zz),mat,n=36); [boru([(x+math.cos(TAU*i/kab)*r*1.005*math.cos(t),y+r*sis*1.005*math.sin(t),zz+math.sin(TAU*i/kab)*r*1.005*math.cos(t)) for t in (0,0.3,0.6,0.9,1.2,1.5)],0.05,mat,4,False) for i in range(kab)]
def minare(x,y,zz,H,ts,kr):
    torna([(1.45,0),(1.45,4.5),(1.15,5.6),(1.05,6.0),(0.98,H*0.62),(1.05,H*0.63),(1.55,H*0.655),(1.62,H*0.665),(1.62,H*0.695),(1.55,H*0.695),(1.52,H*0.67),(0.85,H*0.67),(0.80,H*0.86),(1.0,H*0.87),(1.0,H*0.875),(0,H)],(x,y,zz),ts,n=20); torna([(0.98,H*0.874),(0.92,H*0.88),(0.42,H*0.96),(0,H*1.06)],(x,y,zz),kr,n=16); torna([(0,0),(0.10,0.05),(0.16,0.25),(0.06,0.45),(0.12,0.6),(0,1.0)],(x,y+H*1.05,zz),PIRC,n=8); o = simit(1.50,0.05,(x,y+H*0.698,zz),AMP_,n=24,m=5); yak(o,956,hx("ffd890"),9.); lamba_koy(956,(x-1.9,y+H*0.72,zz),"ffcf80",130.,0.4)
PIRC = z.metal("c69a48",0.24,0.5); AMP_ = z.duz("f2ead8",0.5)
def kemer(w,h,p,mat,der=0.12,a=0.,n=12,ad="kemer"):
    """üstü yarım daire pano (x-y düzleminde, +z'ye bakar); p: taban ortası"""
    bm = bmesh.new(); P = [(-w/2,0),(w/2,0)]+[(w/2*math.cos(math.pi*i/n),h-w/2+w/2*math.sin(math.pi*i/n)) for i in range(n+1)]
    U = [bm.verts.new((q,y,der/2)) for q,y in P]; D = [bm.verts.new((q,y,-der/2)) for q,y in P]; bm.faces.new(U); m = len(P); [bm.faces.new((U[i],D[i],D[(i+1)%m],U[(i+1)%m])) for i in range(m)]; bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return ekle(bm,mat,p,(0,a,0),eksen=0,ad=ad)
def kemer_soz(w,h,p,mat,k=0.16,n=12):
    """kemerin taş çerçevesi"""
    return boru([(p[0]-w/2,p[1],p[2]),(p[0]-w/2,p[1]+h-w/2,p[2])]+[(p[0]-w/2*math.cos(math.pi*i/n),p[1]+h-w/2+w/2*math.sin(math.pi*i/n),p[2]) for i in range(1,n)]+[(p[0]+w/2,p[1]+h-w/2,p[2]),(p[0]+w/2,p[1],p[2])],k,mat,5,False)
def yarim(r,mat,p,sis=0.8,kab=9):
    """-x'e bakan yarım kubbe + kurşun dikişleri"""
    bm = bmesh.new(); V = [[bm.verts.new((-math.sin(math.pi*i/20)*r*math.cos(j*math.pi/20),r*sis*math.sin(j*math.pi/20),-math.cos(math.pi*i/20)*r*math.cos(j*math.pi/20))) for i in range(21)] for j in range(10)]; T_ = bm.verts.new((0,r*sis,0))
    for j in range(9):
        for i in range(20): bm.faces.new((V[j][i],V[j][i+1],V[j+1][i+1],V[j+1][i]))
    [bm.faces.new((V[9][i],V[9][i+1],T_)) for i in range(20)]; bmesh.ops.recalc_face_normals(bm,faces=bm.faces); ekle(bm,mat,p,eksen=1,ad="yarim")
    for i in range(kab+1): t = math.pi*i/kab; boru([(p[0]-math.sin(t)*r*1.005*math.cos(q),p[1]+r*sis*1.005*math.sin(q),p[2]-math.cos(t)*r*1.005*math.cos(q)) for q in (0,0.3,0.6,0.9,1.2,1.5)],0.05,mat,4,False)
def cami(cx,cz,rn):
    """klasik düzen: orta kubbe, yarım kubbeler, ağırlık kuleleri, kemerli alın duvarı, revaklı ön yüz, iki minare. Aydınlatma aşağıdan sıcak; pencereler yalnız sızıntı."""
    ts = z.siva("a89d86",0.3); ko = z.siva("8a806c",0.3); kr = z.duz("8b959c",0.55,gur=0.12,kir=0.35); KY = z.duz("15120e",0.8); y = yuks(cx,cz)-1.5
    def pen(w,h,p,a=0.,g=0.55): o = kemer(w,h,p,AMP_,0.10,a,8,"pencere"); yak(o,956,hx("ffae58"),g); return o
    with ic((cx,y,cz),(0,-6,0)):
        for w,h0,h1 in ((21,0,6.6),(16.5,6.6,9.6)): kutu((w,h1-h0,w),(0,(h0+h1)/2,0),ts,pah=0.12,seg=2); kutu((w+0.7,0.42,w+0.7),(0,h1,0),ko,pah=0.12,seg=2)
        torna([(9.2,0),(9.2,3.1),(7.4,4.6),(7.15,4.9),(7.15,6.6),(7.45,6.75),(7.45,7.05),(6.9,7.2)],(0,9.6,0),ts,n=8*5); kubbe(0,16.7,0,6.95,kr,24,0.88); torna([(0,0),(0.25,0.1),(0.35,0.6),(0.12,1.0),(0.24,1.35),(0.05,1.8),(0,2.6)],(0,22.7,0),PIRC,n=10)
        for i in range(24): t = TAU*(i+0.5)/24; pen(0.72,1.25,(math.cos(t)*7.17,14.75,math.sin(t)*7.17),90-math.degrees(t),0.8); torna([(0.20,0),(0.20,2.1),(0,2.3)],(math.cos(TAU*i/24)*7.25,14.4,math.sin(TAU*i/24)*7.25),ts,n=6)      # kasnak: kemerli pencere + payanda
        for a in range(4):
            with ic((0,0,0),(0,90*a,0)):
                # ağırlık kulesi + köşe kubbesi
                torna([(1.45,0),(1.45,5.6),(1.70,5.75),(1.70,6.05),(1.35,6.15)],(7.3,8.2,7.3),ts,n=8); kubbe(7.3,14.3,7.3,1.38,kr,8,1.05); kubbe(8.9,6.8,8.9,1.55,kr,8,0.8)
                if a%2 == 0:      # ön ve arka: yarım kubbe, iki yanında küçük eksedra
                    yarim(6.1,kr,(-7.6,9.3,0),0.80,11); torna([(6.2,-1.5),(6.2,-0.1),(6.4,0.0),(6.3,0.12)],(-7.6,9.4,0),ts,n=40); [yarim(2.5,kr,(-8.6,6.9,q),0.85,7) for q in (-6.3,6.3)]
                    for i in range(7): t = math.radians(120+20*i); pen(0.62,1.0,(-7.6+math.cos(t)*6.24,8.0,math.sin(t)*6.24),90-math.degrees(t),0.7)
                    # alt duvar: kör kemerler içinde tek sıra uzun pencere
                    for q in (-8.1,-4.05,0,4.05,8.1):
                        with ic((-10.52,0.6,q),(0,-90,0)): kemer_soz(2.9,5.3,(0,0,0.02),ko,0.15); kemer(2.7,5.1,(0,0,0.02),ts,0.06); pen(0.95,2.1,(0,2.4,0.07),0.,0.6)
                else:             # yan: büyük kemerli alın duvarı, içinde üç sıra küçük pencere
                    with ic((-8.32,8.4,0),(0,-90,0)):
                        kemer(12.6,6.9,(0,0,0),ts,0.5); kemer_soz(12.9,7.05,(0,0,0.25),ko,0.30,20)
                        for n_,yy in ((7,0.5),(5,2.3),(3,4.1)): [pen(0.75,1.3,((i-(n_-1)/2)*1.55,yy,0.28)) for i in range(n_)]
        # son cemaat revakı: yedi kubbecik, sütunlar arasında karanlık kemerler
        kutu((3.6,0.5,20.4),(-12.4,5.0,0),ts,pah=0.1,seg=2); kutu((3.9,0.22,20.8),(-12.4,5.3,0),ko,pah=0.06,seg=2)
        for i in range(7):
            q = -8.7+2.9*i; kubbe(-12.4,5.35,q,1.25,kr,8,0.75)
            with ic((-14.22,0.9,q),(0,-90,0)): kemer(2.9,3.95,(0,0,-0.10),ts,0.16); kemer(2.2,3.45,(0,0,0.0),KY,0.06); kemer_soz(2.3,3.5,(0,0,0.03),ko,0.13)
        for i in range(8): q = -10.15+2.9*i; torna([(0.30,0),(0.30,0.25),(0.20,0.35),(0.18,2.7),(0.30,3.0),(0.34,3.2)],(-14.35,0.9,q),ts,n=10)
        [lamba_koy(956,(-19.5,1.2,q),"ffa650",2100.,0.6) for q in (-9.,0.,9.)]; [lamba_koy(956,(-11.6,7.6,q),"ffb060",330.,0.4) for q in (-7.5,0.,7.5)]; [lamba_koy(956,(-4.,13.2,s*9.6),"ffb468",210.,0.4) for s in (-1,1)]; lamba_koy(956,(-9.4,13.4,0),"ffb468",420.,0.4); [lamba_koy(956,(-10.6,17.6,q),"ffbe78",620.,0.4) for q in (-6.5,6.5)]
    for q in (cz-13.,cz+13.): minare(cx-9,yuks(cx-9,q)-1.,q,34.,ts,kr); lamba_koy(956,(cx-12.4,yuks(cx-9,q)+7.5,q),"ffb060",900.,0.4); [lamba_koy(956,(cx-9-1.35*math.cos(a),yuks(cx-9,q)-1.+34*0.695+0.35,q+1.35*math.sin(a)),"ffd9a0",60.,0.12) for a in (-0.7,0.7)]
def tepe():
    grup("tepe"); rn = random.Random(77); KI = [z.duz(h,0.8,gur=0.25,kab=0.) for h in ("7a3f2c","6a3626","84503a")]; SV = [z.siva(h) for h in ("a8977a","8f8a7c","b08a5e","7f8a86","a5786a","c2b592")]
    bm = bmesh.new(); nx, nz = 30, 44; V = [[bm.verts.new((88+3.2*i,yuks(88+3.2*i,-70+3.6*j)-0.1,-70+3.6*j)) for i in range(nx+1)] for j in range(nz+1)]
    for j in range(nz):
        for i in range(nx): bm.faces.new((V[j+1][i],V[j+1][i+1],V[j][i+1],V[j][i]))
    ekle(bm,z.duz("2a2e24",0.95,gur=0.3,ol=8.),eksen=0,ad="yer")
    for sira,x in enumerate((97,106,115,124,133,142,151)):
        q = -46+rn.uniform(0,5)
        while q < 74:
            w = rn.uniform(6.5,10.5)
            if not (x > 126 and 4 < q < 44): ev(x+rn.uniform(-1.5,1.5),q+w/2,-90+rn.uniform(-14,14),w,rn.uniform(6,8),rn.choice((2,2,3,3)) if x < 140 else 2,rn.choice(SV),rn.choice(KI),rn)
            q += w+rn.uniform(0.6,3.2)
    for _ in range(46):       # yamaç ağaçları: servi ve yuvarlak taç (gürültülü yüzey)
        x, zz = rn.uniform(100,152), rn.uniform(-44,70); y = yuks(x,zz); se = rn.random() < 0.55; bm = bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=3,radius=1.); of = Vector((x,zz,0)); sx, sy = (0.95,4.6) if se else (2.3,2.2)
        for v in bm.verts: n_ = 1+0.35*noise.noise(v.co*2.6+of)+0.16*noise.noise(v.co*7.+of); v.co = Vector((v.co.x*sx*n_*(1-0.35*v.co.y if se else 1),v.co.y*sy*n_,v.co.z*sx*n_*(1-0.35*v.co.y if se else 1)))
        ekle(bm,z.yaprak("26361a"),(x,y+sy*0.85+0.6,zz),ad="taç"); silindir(0.16,1.8,(x,y+0.6,zz),z.kabuk(),n=6,pah=0)
    cami(141.,24.5,rn)
    for x,q in ((100,4),(104,24),(112,-14),(118,38),(134,-6),(110,52)): lamba_koy(956,(x,yuks(x,q)+6.,q),"ff9c48",700.,0.3)
S.BINA["tepe"] = tepe
