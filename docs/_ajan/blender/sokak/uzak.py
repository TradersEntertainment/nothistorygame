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
                        if yn: yak(o,956,hx(c),rn.uniform(0.9,2.2)); k1((0.40,1.30,0.02),(px+rn.choice((-0.22,0.22)),py,der/2+0.082),z.bez("6a4a3a"),pah=0)
                        k1((0.05,1.36,0.03),(px,py,der/2+0.085),PVC,pah=0); k1((0.86,0.05,0.03),(px,py+0.25,der/2+0.085),PVC,pah=0)
                        if yn and rn.random() < 0.5: lamba_koy(956,(px,py,der/2+0.7),c,26.,0.3)
def kubbe(x,y,zz,r,mat,kab=12,sis=1.0): torna([(r*math.cos(t*math.pi/24),r*sis*math.sin(t*math.pi/24)) for t in range(12)]+[(0,r*sis)],(x,y,zz),mat,n=36); [boru([(x+math.cos(TAU*i/kab)*r*1.005*math.cos(t),y+r*sis*1.005*math.sin(t),zz+math.sin(TAU*i/kab)*r*1.005*math.cos(t)) for t in (0,0.3,0.6,0.9,1.2,1.5)],0.05,mat,4,False) for i in range(kab)]
def minare(x,y,zz,H,ts,kr):
    torna([(1.45,0),(1.45,4.5),(1.15,5.6),(1.05,6.0),(0.98,H*0.62),(1.05,H*0.63),(1.55,H*0.655),(1.62,H*0.665),(1.62,H*0.695),(1.55,H*0.695),(1.52,H*0.67),(0.85,H*0.67),(0.80,H*0.86),(1.0,H*0.87),(1.0,H*0.875),(0,H)],(x,y,zz),ts,n=20); torna([(0.98,H*0.874),(0.92,H*0.88),(0.42,H*0.96),(0,H*1.06)],(x,y,zz),kr,n=16); torna([(0,0),(0.10,0.05),(0.16,0.25),(0.06,0.45),(0.12,0.6),(0,1.0)],(x,y+H*1.05,zz),PIRC,n=8); o = simit(1.50,0.05,(x,y+H*0.698,zz),AMP_,n=24,m=5); yak(o,956,hx("ffd890"),9.); lamba_koy(956,(x-1.9,y+H*0.72,zz),"ffcf80",130.,0.4)
PIRC = z.metal("c69a48",0.24,0.5); AMP_ = z.duz("f2ead8",0.5)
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
            if not (x > 128 and 0 < q < 34): ev(x+rn.uniform(-1.5,1.5),q+w/2,-90+rn.uniform(-14,14),w,rn.uniform(6,8),rn.choice((2,2,3,3)) if x < 140 else 2,rn.choice(SV),rn.choice(KI),rn)
            q += w+rn.uniform(0.6,3.2)
    for _ in range(46):       # yamaç ağaçları: servi ve yuvarlak taç (gürültülü yüzey)
        x, zz = rn.uniform(100,152), rn.uniform(-44,70); y = yuks(x,zz); se = rn.random() < 0.55; bm = bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=3,radius=1.); of = Vector((x,zz,0)); sx, sy = (0.95,4.6) if se else (2.3,2.2)
        for v in bm.verts: n_ = 1+0.35*noise.noise(v.co*2.6+of)+0.16*noise.noise(v.co*7.+of); v.co = Vector((v.co.x*sx*n_*(1-0.35*v.co.y if se else 1),v.co.y*sy*n_,v.co.z*sx*n_*(1-0.35*v.co.y if se else 1)))
        ekle(bm,z.yaprak("26361a"),(x,y+sy*0.85+0.6,zz),ad="taç"); silindir(0.16,1.8,(x,y+0.6,zz),z.kabuk(),n=6,pah=0)
    # cami: merkezî kubbe, dört yarım kubbe, köşe kubbecikleri, iki minare
    ts = z.siva("b9ae98"); kr = z.metal("5a656c",0.55,ok=0.2); cx, cz = 141., 17.; y = yuks(cx,cz)-1.5
    with ic((cx,y,cz),(0,-8,0)):
        kutu((20,9.5,20),(0,4.75,0),ts,pah=0.15,seg=2); kutu((20.6,0.5,20.6),(0,9.6,0),ts,pah=0.12,seg=2); kutu((13.5,4.2,13.5),(0,11.6,0),ts,pah=0.2,seg=2); torna([(6.7,0),(6.7,2.2),(6.95,2.3),(6.95,2.6),(6.5,2.7)],(0,13.4,0),ts,n=40); kubbe(0,16.0,0,6.5,kr,16,0.86); torna([(0,0),(0.25,0.1),(0.35,0.6),(0.12,1.0),(0.24,1.35),(0.05,1.8),(0,2.6)],(0,21.6,0),PIRC,n=10)
        for a in range(4):
            with ic((0,0,0),(0,90*a,0)): kubbe(0,10.3,6.6,4.6,kr,10,0.72); [kubbe(s*8.2,9.8,8.2,1.7,kr,8,0.9) for s in (1,)]
        for a in range(16):
            t = TAU*a/16; o = kutu((0.75,1.35,0.12),(math.cos(t)*6.72,14.6,math.sin(t)*6.72),AMP_,(0,90-math.degrees(t),0),pah=0.03,seg=1); yak(o,956,hx("ffbe6a"),2.4)
        for s in (-1,1):
            for i in range(5):
                for yk in (2.6,6.4): o = kutu((1.25,2.1,0.12),(-7.4+3.7*i,yk,s*10.02),AMP_,pah=0.05,seg=1); yak(o,956,hx("ffb25c"),1.5); o = kutu((0.12,2.1,1.25),(s*10.02,yk,-7.4+3.7*i),AMP_,pah=0.05,seg=1); yak(o,956,hx("ffb25c"),1.5)
        [lamba_koy(956,(-16,2,q),"ffb868",2600.,0.6) for q in (-9,9)]; lamba_koy(956,(-9,11.5,0),"ffc88a",900.,0.5)
    for q in (cz-13.5,cz+13.5): minare(cx-9,yuks(cx-9,q)-1.,q,33.,ts,kr); lamba_koy(956,(cx-15,yuks(cx-9,q)+3.,q),"ffb868",1500.,0.5)
    for x,q in ((100,4),(104,24),(112,-14),(118,38),(122,12),(134,-6),(110,52)): lamba_koy(956,(x,yuks(x,q)+6.,q),"ff9c48",700.,0.3)
S.BINA["tepe"] = tepe
