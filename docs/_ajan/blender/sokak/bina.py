# bina.py: sokağın binaları, 2. sürüm. Pencerelerin arkasında sığ oda (perde, avize, eşya), dükkânların içi dolu; cam ayrı grup (<ad>_cam).
# Ön yüz z=0, +z'ye bakar, orta x=0. İç lambalar isaret.ISIK'e kimlikle yazılır: hangi pencerenin yandığını yerleşim seçer.
from sokak import *
import sokak as S, sokak2, kit, isaret
from isaret import yak, yakd, gec, yog
hx = S.z.hx
def ag_(): return kit._aktif[0]
def lamba_koy(kim, p, renk, guc, yar=0.05): q = EBEVEYN[-1]@Vector(p); isaret.ISIK.setdefault(ag_(),[]).append([kim,[q.x,q.y,q.z],list(hx(renk)),guc,yar])
class yogun:       # with yogun(k): içeride eklenenlerin doku yoğunluğu k
    def __init__(s,k): s.k = k
    def __enter__(s): s.n = len(GRUP.setdefault(ag_(),[])); s.g = ag_()
    def __exit__(s,*a):
        for o in GRUP[s.g][s.n:]:
            if "yog" not in o.data.attributes: yog(o,s.k)
def cephe(w,y0,y1,delik,mat,z0=0.,kal=0.18,x0=None):
    """delikli düz cephe + pencere yanakları (yanaklar boşluğun içine bakar)"""
    xa = -w/2 if x0 is None else x0; xs = sorted({xa,xa+w,*[q for d in delik for q in d[:2]]}); ys = sorted({y0,y1,*[q for d in delik for q in d[2:4]]}); bm = bmesh.new()
    def q4(*p): bm.faces.new([bm.verts.new(v) for v in p])
    for i in range(len(xs)-1):
        for j in range(len(ys)-1):
            cx, cy = (xs[i]+xs[i+1])/2, (ys[j]+ys[j+1])/2
            if any(d[0] < cx < d[1] and d[2] < cy < d[3] for d in delik): continue
            q4((xs[i],ys[j],z0),(xs[i+1],ys[j],z0),(xs[i+1],ys[j+1],z0),(xs[i],ys[j+1],z0))
    for a,b,c,d in [e[:4] for e in delik]:
        z1 = z0-kal; q4((a,d,z1),(a,d,z0),(a,c,z0),(a,c,z1)); q4((b,d,z0),(b,d,z1),(b,c,z1),(b,c,z0)); q4((b,d,z1),(b,d,z0),(a,d,z0),(a,d,z1)); q4((b,c,z0),(b,c,z1),(a,c,z1),(a,c,z0))
    bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=1e-4); return ekle(bm,mat,duz=True,eksen=0,ad="cephe")
def yan(w,y0,y1,der,mat,z0=0.,k=0.35):
    for s in (-1,1):
        bm = bmesh.new(); x = s*w/2; p = [(x,y0,z0),(x,y0,z0-der),(x,y1,z0-der),(x,y1,z0)]; bm.faces.new([bm.verts.new(q) for q in (p if s > 0 else p[::-1])]); o = ekle(bm,mat,duz=True,eksen=0,ad="yan"); yog(o,k)
def cam(w,h,p,r=(0,0,0)):
    g = ag_(); grup(g+"_cam"); o = duzlem(w,h,p,CAMK,r); grup(g); return o
DV = {k:S.z.duz(v,0.85,gur=0.10,kir=0.3) for k,v in {"krem":"c9b48c","gul":"b98478","yesil":"8fa184","mavi":"7f93a6","hardal":"b9924e","beyaz":"cfccc2","vis":"7a3a38"}.items()}
PRD = {k:S.z.bez(v,per=0.4) for k,v in {"krem":"cbbb96","bordo":"6a2a26","yesil":"4a5c40","kahve":"6e5034","mavi":"4a5a72","gul":"a86a62"}.items()}; TUL = S.z.bez("d9d3c4"); AHK = S.z.ahsap("4a2f1f",0.45); AHS = S.z.ahsap("7a5230",0.5); PRC = S.z.metal("b8893e",0.3,0.5); BYZ = S.z.duz("d8d5cc",0.45); SIY = S.z.duz("121214",0.5)
def perde(x0,x1,y0,y1,z,mat,g=0.55,kiv=0.030,sik=11.,n=None):
    n = n or max(6,int((x1-x0)*42)); bm = bmesh.new(); f0 = RND.uniform(0,6.28); f = lambda i: z+kiv*math.sin(f0+(x0+(x1-x0)*i/n)*sik*TAU*0.5+0.6*math.sin(i*0.7)); A = [bm.verts.new((x0+(x1-x0)*i/n,y0,f(i)*1.0+0.01*math.sin(i))) for i in range(n+1)]; B = [bm.verts.new((x0+(x1-x0)*i/n,y1,z+(f(i)-z)*0.6)) for i in range(n+1)]
    for i in range(n): bm.faces.new((A[i],A[i+1],B[i+1],B[i]))
    o = ekle(bm,mat,eksen=1,ad="perde"); gec(o,g); return o
def kutu_ic(w,y0,y1,z0,z1,duvar,tavan,zemin):
    """odanın içi: arka, yan, tavan, taban yüzleri içe bakar"""
    def q(p,m): bm = bmesh.new(); bm.faces.new([bm.verts.new(v) for v in p]); return ekle(bm,m,duz=True,eksen=0,ad="oda")
    a = w/2; q([(-a,y0,z1),(a,y0,z1),(a,y1,z1),(-a,y1,z1)],duvar); q([(-a,y0,z0),(-a,y0,z1),(-a,y1,z1),(-a,y1,z0)],duvar); q([(a,y0,z1),(a,y0,z0),(a,y1,z0),(a,y1,z1)],duvar); q([(-a,y1,z1),(a,y1,z1),(a,y1,z0),(-a,y1,z0)],tavan); q([(-a,y0,z0),(a,y0,z0),(a,y0,z1),(-a,y0,z1)],zemin)
AMP = S.z.duz("f2ead8",0.5)
def avize(x,y,z,kim,renk="ffb066",g=1.0,tip=0,tav=None):
    boru([(x,tav or y+0.30,z),(x,y+0.06,z)],0.006,PRC,5,False); r = hx(renk)
    if tip == 0:      # cam çanak
        o = torna([(0.03,0.07),(0.10,0.045),(0.155,0.0),(0.16,-0.02),(0.12,-0.055),(0.05,-0.08),(0.025,-0.084),(0,-0.085)],(x,y,z),AMP,n=18); yakd(o,kim,r,5.2*g,lambda v: 0.16+0.95*math.exp(-(math.hypot(v.x,v.z)/0.085)**2))
    elif tip == 1:    # üç kollu
        for a in range(3): t = a*TAU/3+0.4; boru([(x,y+0.05,z),(x+math.cos(t)*0.11,y-0.02,z+math.sin(t)*0.11),(x+math.cos(t)*0.15,y+0.03,z+math.sin(t)*0.15)],0.006,PRC,5); o = torna([(0.02,-0.01),(0.05,0.02),(0.055,0.07),(0.045,0.10)],(x+math.cos(t)*0.15,y+0.03,z+math.sin(t)*0.15),AMP,n=12); yakd(o,kim,r,7.*g,lambda v: 0.25+0.85*max(0.,1-abs(v.y-0.03)/0.05))
    elif tip == 2:    # kumaş şapka
        o = torna([(0.07,0.09),(0.17,-0.07),(0.165,-0.07),(0.065,0.09)],(x,y,z),PRD["krem"],n=20); yakd(o,kim,r,2.6*g,lambda v: 0.40+0.60*max(0.,1-abs(v.y)/0.09)); o = kure(0.035,(x,y-0.01,z),AMP,n=10); yak(o,kim,r,14.*g)
    else:             # floresan halka
        o = simit(0.13,0.014,(x,y+0.16,z),AMP,n=22,m=6); yak(o,kim,r,11.*g); y += 0.12
    lamba_koy(kim,(x,y-0.02,z),renk,30.*g,0.09)
ODA_T = ("salon","mutfak","yatak","tv","kitap")
def oda(x,y,w,h,kim=0,tip="salon",z0=0.,W=None,der=1.15,tul=None,prd=None,duv=None,renk=None,acik=0.30):
    """pencere boşluğunun arkası; kim: lamba kimliği"""
    rn = random.Random(int(abs(x)*97+y*31)+kim*7); W = W or w+0.55; y0, y1 = y-h/2-0.30, y+h/2+0.22; duv = duv or rn.choice(list(DV)); prd = prd or rn.choice(list(PRD)); renk = renk or {"salon":"ffb066","mutfak":"ffe2b4","yatak":"ff8f4a","tv":"6f9dff","kitap":"ffc27a"}[tip]
    with ic((x,0,z0)), yogun(0.5):
        kutu_ic(W,y0,y1,0.,-der,DV[duv],DV["beyaz"],AHS); zb = -der+0.02
        if tip in ("salon","kitap","tv"):
            kutu((0.42,0.32,0.02),(rn.uniform(-.2,.2)*w,y+0.22*h,zb),AHK,pah=0.004,seg=1); kutu((0.34,0.24,0.004),(rn.uniform(-.02,.02),y+0.22*h,zb+0.012),DV["yesil"],pah=0,seg=1)
        if tip == "salon":
            kutu((0.62,h*0.72,0.26),(W/2-0.34,y0+h*0.36,zb+0.13),AHK,pah=0.01,seg=1); [silindir(0.05,rn.uniform(.10,.18),(W/2-0.55+0.16*i,y0+h*0.72+0.07,zb+0.13),DV["hardal" if i%2 else "mavi"],n=10,pah=0) for i in range(3)]; avize(-0.05*w,y+h*0.30,-der*0.52,kim,renk,1.0,rn.choice((0,1)),y1)
        elif tip == "kitap":
            [kutu((W*0.9,0.02,0.20),(0,y0+0.35+0.34*i,zb+0.11),AHK,pah=0,seg=1) for i in range(int((h+0.2)/0.34))]
            for i in range(int((h+0.2)/0.34)):
                q = -W*0.42
                while q < W*0.42: b = rn.uniform(0.025,0.06); hh = rn.uniform(0.17,0.27); kutu((b,hh,0.14),(q+b/2,y0+0.36+0.34*i+hh/2,zb+0.10),S.z.duz(rn.choice(("7a2a22","2f4a3a","2d3f5e","a5813a","c9bfa6","4a3324")),0.7),pah=0,seg=1); q += b+rn.choice((0.002,0.002,0.10))
            avize(0.1*w,y+h*0.28,-der*0.5,kim,renk,0.85,2,y1)
        elif tip == "mutfak":
            kutu((W*0.94,0.55,0.30),(0,y+h*0.30,zb+0.15),BYZ,pah=0.01,seg=1); [kutu((0.006,0.50,0.004),(-W*0.45+W*0.3*i,y+h*0.30,zb+0.303),SIY,pah=0,seg=1) for i in range(4)]; avize(0,y+h/2-0.02,-der*0.42,kim,renk,1.05,3); torna([(0,0),(0.08,0),(0.095,0.05),(0.07,0.12),(0.03,0.14),(0,0.15)],(-w*0.26,y-h/2+0.0,-0.10),KRM,n=14); torna([(0,0),(0.045,0),(0.055,0.16),(0.05,0.16),(0.04,0.01)],(w*0.30,y-h/2,-0.10),S.z.duz("3f7fa8",0.3),n=12)
        elif tip == "yatak":
            kutu((0.36,0.5,0.3),(w*0.24,y0+0.25,zb+0.18),AHK,pah=0.01,seg=1); avize(w*0.24,y0+0.72,zb+0.20,kim,renk,0.75,2)
        elif tip == "tv":
            kutu((0.62,0.46,0.36),(-w*0.12,y-0.10*h,zb+0.20),AHK,pah=0.02,seg=2); o = kutu((0.44,0.34,0.02),(-w*0.16,y-0.10*h,zb+0.385),AMP,pah=0.03,seg=3); yak(o,kim,hx(renk),5.); lamba_koy(kim,(-w*0.16,y-0.05*h,zb+0.62),renk,16.,0.16); kutu((0.50,0.62,0.30),(w*0.25,y-h*0.35,-0.42),S.z.bez("5a3a2c"),pah=0.10,seg=3); kure(0.105,(w*0.25,y-h*0.35+0.42,-0.42),S.z.duz("241c18",0.8),n=14)
        # perdeler: iki yanda kumaş, ortada tül
        zp = -0.06; ap = {"salon":0.24,"mutfak":0.,"yatak":0.47,"tv":0.30,"kitap":0.20}[tip]*rn.uniform(0.85,1.15)
        if tip == "mutfak": perde(-w/2-0.02,w/2+0.02,y-h/2-0.05,y-h*0.02,zp,PRD["krem" if rn.random() < 0.5 else "gul"],0.6,0.02,14.); boru([(-w/2,y-h*0.02,zp),(w/2,y-h*0.02,zp)],0.006,PRC,5,False)
        else:
            b1, b2 = w*ap, w*ap*rn.uniform(0.55,1.0); perde(-w/2-0.10,-w/2+b1,y-h/2-0.08,y+h/2+0.10,zp,PRD[prd],0.45); perde(w/2-b2,w/2+0.10,y-h/2-0.08,y+h/2+0.10,zp,PRD[prd],0.45)
            if tul is None: tul = rn.random() < 0.55
            if tul: perde(-w/2+b1*0.8,(w/2-b2*0.8) if rn.random() < 0.6 else w*0.12,y-h/2-0.08,y+h/2+0.10,zp-0.05,TUL,0.75,0.022,16.)
def pencere(x,y,w,h,kim=None,cer=None,kan=2,denizlik=True,z0=0.,ust=False,tip=None,W=None,der=1.15,kal=0.18,**k):
    """boşluk + kasa + cam + oda. kal: duvar kalınlığı"""
    cer = cer or PVC; kim = kim or 0
    with ic((x,y,z0-0.10)):
        cam(w-0.04,h-0.04,(0,0,-0.004))
        for s in (-1,1): k1((0.055,h,0.055),(s*(w/2-0.0275),0,0),cer); k1((w-0.11,0.055,0.055),(0,s*(h/2-0.0275),0),cer)
        for i in range(1,kan): k1((0.062,h-0.11,0.048),(-w/2+w*i/kan,0,0.002),cer)
        if ust: k1((w-0.11,0.05,0.048),(0,h/2-0.38,0.002),cer)
        if denizlik: k1((w+0.14,0.04,0.24),(0,-h/2-0.02,0.10),MERM,(3,0,0),pah=0.008)
    if tip != "yok": oda(x,y,w,h,kim,tip or ODA_T[(int(abs(x)*10)+int(y*3)+kim)%5],z0-kal,W,der,**k)
# ------------------------------------------------------------------ mallar
ETK = [S.z.duz(c,0.42,gur=0.05,kir=0.3) for c in ("b3271f","d9a22c","2f7a4c","25539a","e4ddc8","8a3a6a","d8641e","3a8fa0","f0e6c4","5a2f1c")]; KAPK = S.z.metal("c2c6ca",0.25,0.2); SISE = [S.z.duz(c,0.10,gur=0.05,kir=0.2,kab=0.) for c in ("2c5a34","5a3216","a8c4b8","7a1f1a","c08a28")]
def mal(tur,x,y,z,rn):
    """raf malı; döner: genişlik"""
    if tur == "konserve":
        r, h = rn.choice(((0.042,0.10),(0.05,0.065),(0.037,0.13))); m = rn.choice(ETK); torna([(0,0),(r,0),(r,0.006),(r*0.965,0.010),(r*0.965,h-0.010),(r,h-0.006),(r,h),(r*0.9,h-0.003),(0,h-0.003)],(x+r,y,z),KAPK,n=7); torna([(r*0.985,0.013),(r*0.985,h-0.013)],(x+r,y,z),m,n=7); return r*2+0.006
    if tur == "sise":
        r = rn.uniform(0.032,0.042); h = rn.uniform(0.24,0.30); torna([(0,0),(r,0),(r,h*0.55),(r*0.9,h*0.66),(r*0.38,h*0.80),(r*0.36,h*0.95),(r*0.42,h*0.95),(r*0.42,h),(0,h)],(x+r,y,z),rn.choice(SISE),n=7); torna([(r*1.02,h*0.18),(r*1.02,h*0.45)],(x+r,y,z),rn.choice(ETK),n=7); torna([(0,h*1.005),(r*0.45,h*1.005),(r*0.45,h*0.945)],(x+r,y,z),rn.choice(ETK),n=7); return r*2+0.012
    if tur == "kavanoz":
        r = rn.uniform(0.040,0.050); h = 0.13; torna([(0,0),(r,0),(r,h*0.78),(r*0.85,h*0.86),(r*0.85,h*0.88)],(x+r,y,z),rn.choice(SISE),n=7); torna([(r*0.9,h*0.86),(r*0.9,h),(0,h)],(x+r,y,z),rn.choice(ETK),n=7); torna([(r*1.02,h*0.2),(r*1.02,h*0.6)],(x+r,y,z),ETK[4],n=7); return r*2+0.01
    if tur == "paket":
        w, h = rn.uniform(0.09,0.14), rn.uniform(0.15,0.21); m = rn.choice(ETK); bm = bmesh.new(); n = 4; P = [[bm.verts.new((w*(i/n-0.5)*(1-0.06*math.sin(math.pi*j/n)),h*j/n,0.030*math.sin(math.pi*i/n)**0.6*math.sin(math.pi*j/n)**0.6)) for i in range(n+1)] for j in range(n+1)]
        for j in range(n):
            for i in range(n): bm.faces.new((P[j][i],P[j][i+1],P[j+1][i+1],P[j+1][i]))
        ekle(bm,m,(x+w/2,y,z),(-7,rn.uniform(-9,9),rn.uniform(-3,3)),eksen=0,ad="paket"); silindir(w*0.22,0.004,(x+w/2,y+h*0.5,z+0.034),rn.choice((ETK[4],ETK[8],ETK[1])),(83,0,0),7,0); return w+0.01
    if tur == "deterjan":
        w, h = 0.10, rn.uniform(0.20,0.27); m = rn.choice(ETK); torna([(0,0),(0.05,0),(0.054,0.02),(0.054,h*0.6),(0.035,h*0.78),(0.018,h*0.82),(0.018,h*0.9)],(x+w/2,y,z),m,n=7); silindir(0.022,0.03,(x+w/2,y+h*0.93,z),rn.choice(ETK),n=7,pah=0); boru([(x+w/2+0.03,y+h*0.72,z),(x+w/2+0.055,y+h*0.62,z),(x+w/2+0.052,y+h*0.42,z)],0.009,m,6); return w+0.02
    w, h = rn.uniform(0.07,0.13), rn.uniform(0.12,0.24); m, m2 = rn.sample(ETK,2); kutu((w,h,0.07),(x+w/2,y+h/2,z),m,(0,rn.uniform(-4,4),0),pah=0,seg=1); kutu((w*0.8,h*0.34,0.002),(x+w/2,y+h*0.58,z+0.0365),m2,pah=0,seg=1); return w+0.006
def raf(x0,x1,y,z,rn,turler,sira=1,der=0.24,mat=None,bos=0.10):
    k1((x1-x0,0.022,der),((x0+x1)/2,y-0.011,z),mat or AHS,pah=0.002); k1((x1-x0,0.030,0.006),((x0+x1)/2,y-0.008,z+der/2),BYZ,pah=0); x = x0+0.02
    while x < x1-0.13:
        t = rn.choice(turler); n = rn.randint(2,5)
        for _ in range(n):
            if x > x1-0.13: break
            x += mal(t,x,y,z+der*0.18,rn)
        if rn.random() < bos: x += rn.uniform(0.05,0.18)
def tup(p,L,kim,renk,g=1.,r=(0,0,0)):
    """tavan floresanı"""
    with ic(p,r): k1((L+0.10,0.05,0.10),(0,0.035,0),BYZ); o = silindir(0.016,L,(0,-0.005,0),AMP,(0,0,90),10); yak(o,kim,hx(renk),13.*g); [lamba_koy(kim,(q*L/3,-0.05,0),renk,13.*g,0.08) for q in (-1,0,1)]
def terazi(p):
    with ic(p): kutu((0.30,0.13,0.26),(0,0.065,0),S.z.boyali("b8402c",0.3,0.4),pah=0.02); torna([(0,0),(0.02,0),(0.02,0.05),(0.12,0.055),(0.145,0.075),(0.14,0.075),(0,0.062)],(0,0.13,0),KRM,n=20); torna([(0,0),(0.088,0),(0.094,0.02),(0.088,0.045),(0.078,0.045),(0.078,0.036),(0,0.036)],(0,0.30,-0.08),S.z.boyali("b8402c",0.3,0.4),(90,0,0),26); torna([(0,0),(0.077,0),(0,0.002)],(0,0.30,-0.043),S.z.duz("cfc4a8",0.5),(90,0,0),24); k1((0.05,0.18,0.03),(0,0.18,-0.10),KRM); [k1((0.003,0.012,0.002),(math.sin(t*0.42-2.1)*0.064,0.30+math.cos(t*0.42-2.1)*0.064,-0.040),SIY,(0,0,-math.degrees(t*0.42-2.1)),pah=0) for t in range(11)]; k1((0.004,0.060,0.003),(0.012,0.322,-0.039),ETK[0],(0,0,-28),pah=0)
def ampul(p,kim,renk="ffb25a",g=0.35,yar=0.04,isi=None): o = kure(0.032,p,AMP,n=10); yak(o,kim,hx(renk),9.*(isi or g)); lamba_koy(kim,p,renk,10.*g,yar)
def vitrin_kasa(w,y0,y1,bol,mat):
    [k1((0.06,y1-y0,0.07),(x,(y0+y1)/2,0.03),mat) for x in bol]; [k1((w,0.06,0.07),(0,y,0.03),mat) for y in (y0+0.03,y1-0.03)]
    for a,b in zip(bol,bol[1:]): cam(b-a-0.05,y1-y0-0.10,((a+b)/2,(y0+y1)/2,0.02))
def bakkal(x,w,y0,y1,kim=900):
    """içi: arka ve yan raflar, tezgâh, terazi, buzdolabı, sarkan torbalar, bakkalın kendisi yok (arka odada ışık)"""
    rn = random.Random(17); D = 2.3
    with ic((x,0,-0.10)):
        vitrin_kasa(w,y0,y1,(-w/2+0.03,-w/6,w/6,w/2-0.03),S.z.boyali("5a1f18",0.4,0.8))
        with yogun(0.62):
            kutu_ic(w+0.5,0.05,3.05,-0.10,-D,DV["krem"],DV["beyaz"],S.z.karo_tas("8a7a66")); 
            for i,(t) in enumerate((("konserve","kutu"),("paket","kutu"),("sise","konserve"),("sise","deterjan"),("deterjan","kutu"))): raf(-w/2-0.1,w/2-0.75,0.62+0.42*i,-D+0.17,rn,t)
            [k1((0.03,2.4,0.24),(q,1.35,-D+0.15),AHS,pah=0) for q in (-w/2-0.12,-w/6-0.15,w/6-0.25,w/2-0.74)]
            with ic((-w/2-0.10,0,-1.1),(0,90,0)): [raf(-0.75,0.75,0.75+0.42*i,0.0,rn,t) for i,t in enumerate((("paket",),("konserve","kavanoz"),("kutu",),("sise",)))]
            # vitrin önü: iki kademe mal
            k1((w*0.62,0.05,0.42),(-w*0.17,y0+0.06,-0.32),AHS); raf(-w/2+0.12,w*0.12,y0+0.10,-0.26,rn,("konserve","kavanoz","kutu"),bos=0.0); raf(-w/2+0.12,w*0.12,y0+0.36,-0.46,rn,("paket","sise"),der=0.16,bos=0.05)
            # tezgâh + terazi + yazarkasa + şekerlik
            with ic((0.55,0,-1.25)): k1((1.5,0.92,0.45),(0,0.46,0),AHS,pah=0.01); k1((1.6,0.04,0.52),(0,0.94,0),MERM); terazi((-0.35,0.96,0.02)); kutu((0.34,0.18,0.30),(0.30,1.05,0),BYZ,pah=0.03); kutu((0.26,0.10,0.04),(0.30,1.17,-0.10),SIY,(-20,0,0),pah=0.01); [torna([(0,0),(0.05,0),(0.06,0.10),(0.04,0.13),(0.04,0.14)],(0.62+0.0*i,0.96,0.12-0.16*i),SISE[4 if i else 2],n=12) for i in range(2)]
            kisi((0.70,0.02,-1.66),-14,sac="2a2420",kaz="24384a",ten="b87a50"); kutu((0.25,0.46,0.02),(0.655,1.13,-1.535),S.z.bez("e4dccb"),(0,-14,0),pah=0.006); lamba_koy(kim,(0.45,1.95,-0.95),"ffe2bc",1.1,0.05)      # bakkal: tezgâhın arkasında, çayı elinde
            # buzdolabı: içi ışıklı
            with ic((w/2-0.28,0,-D+0.42)):
                k1((0.72,2.05,0.04),(0,1.03,-0.30),BYZ); [k1((0.04,2.05,0.60),(q*0.34,1.03,0),BYZ) for q in (-1,1)]; k1((0.72,0.24,0.60),(0,2.05,0),S.z.duz("1f5fa0",0.35)); k1((0.72,0.30,0.60),(0,0.15,0),BYZ); [raf(-0.31,0.31,0.36+0.33*i,-0.02,rn,("sise",),der=0.5,bos=0.,mat=KAPK) for i in range(5)]; o = silindir(0.012,1.5,(0.29,1.1,0.26),AMP,n=8); yak(o,kim,hx("dff0ff"),14.); [lamba_koy(kim,(0.12,q,0.30),"d8ecff",3.0,0.05) for q in (0.7,1.5)]; [k1((0.03,1.75,0.03),(q*0.335,1.12,0.31),ALU) for q in (-1,1)]
            tup((-0.35,2.86,-1.05),1.5,kim,"ffe0b0",0.95); tup((-0.3,2.86,-0.42),1.2,kim,"ffd9a0",0.55)
            # tavandan sarkanlar: sucuk, torba, file
            for i in range(5): q = -1.3+0.36*i; boru([(q,2.95,-0.55),(q,2.62,-0.55)],0.003,SIY,4,False); [kure(0.032,(q+0.02*math.sin(j*2.),2.60-0.07*j,-0.55),S.z.duz("6a2418",0.4),n=6,s=(1,1.2,1)) for j in range(4)]
            [k1((0.42,0.30,0.003),(q,2.42,0.012-0.02),rn.choice(ETK),(0,0,a),pah=0) for q,a in ((-w/2+0.36,3),(w/2-0.40,-4))]
def hac_():
    """iki yüzlü ışıklı eczane haçı: koyu sac kasa, içinde yeşil ışıklı çubuklar, ortada açık yeşil küçük haç"""
    KS = S.z.duz("1a211d",0.4,gur=0.05); IC = S.z.duz("0a2414",0.35,gur=0.02); G = hx("12e04c"); A = hx("8cffb0")
    [k1((0.13,0.70 if q else 0.27,0.27 if q else 0.70),(0,0,0.42),KS,pah=0.008) for q in (0,1)]
    for s in (-1,1):
        x = s*0.067
        for r_,k in ((0.315,1.0),(0.255,0.55),(0.195,1.0)):      # iç içe haç biçimli ışık çubukları
            i_ = r_*0.36; P = [(i_,r_),(i_,i_),(r_,i_),(r_,-i_),(i_,-i_),(i_,-r_),(-i_,-r_),(-i_,-i_),(-r_,-i_),(-r_,i_),(-i_,i_),(-i_,r_)]
            for a,b in zip(P,P[1:]+P[:1]):
                yak(k1((0.006,abs(a[0]-b[0])+0.026,abs(a[1]-b[1])+0.026),(x,(a[0]+b[0])/2,0.42+(a[1]+b[1])/2),IC,pah=0),970,G,2.3*k)
        [yak(k1((0.007,0.26 if q else 0.075,0.075 if q else 0.26),(x+s*0.001,0,0.42),IC,pah=0),970,A,1.1) for q in (0,1)]
    [lamba_koy(970,(s*0.20,0,0.42),"28ff6a",5.5,0.12) for s in (-1,1)]
def eczane(x,w,y0,y1,kim=901):
    rn = random.Random(23); D = 2.2; BY = S.z.duz("e2e2dc",0.35)
    with ic((x,0,-0.10)):
        vitrin_kasa(w,y0,y1,(-w/2+0.03,-w/4,0,w/4,w/2-0.03),ALU)
        with yogun(0.55):
            kutu_ic(w+0.4,0.05,3.05,-0.10,-D,DV["beyaz"],DV["beyaz"],S.z.karo_tas("a7a49a"))
            for i in range(5): raf(-w/2-0.05,w/2+0.05,0.70+0.40*i,-D+0.15,rn,("kutu","kutu","kavanoz"),mat=BY)
            [k1((0.03,2.3,0.24),(-w/2+w*q/4,1.35,-D+0.15),BY,pah=0) for q in range(5)]; k1((w*0.6,0.98,0.45),(-0.4,0.49,-1.15),BY,pah=0.02); k1((w*0.62,0.04,0.52),(-0.4,1.0,-1.15),S.z.duz("7fae98",0.3)); kutu((0.36,0.28,0.30),(0.5,1.16,-1.15),SIY,pah=0.03)
            for q,c,h_ in ((-w*0.375,"1f6e52",1.86),(-w*0.125,"c8d8cf",1.30)):      # boy afişi: renkli zemin, beyaz haç ya da yaprak, yazı satırları
                kutu((0.98,h_,0.025),(q,y0+0.12+h_/2,-0.20),S.z.duz(c,0.45,gur=0.05),pah=0.004,seg=1); m_ = S.z.duz("f0eee4" if c == "1f6e52" else "1f6e52",0.5); yy = y0+0.12+h_*0.66
                [k1(b_,(q,yy,-0.185),m_,pah=0) for b_ in ((0.42,0.13,0.004),(0.13,0.42,0.004))]; [k1((0.70-0.16*(i%2),0.040,0.004),(q,yy-0.38-0.085*i,-0.185),m_,pah=0) for i in range(4 if h_ > 1.5 else 3)]
            with ic((-w/2-0.14,0,-1.15),(0,90,0)): [raf(-0.95,0.95,0.70+0.40*i,0.12,rn,("kutu","kutu","kavanoz"),mat=BY) for i in range(5)]
            for q,c in ((w*0.36,"b84a3a"),): k1((0.75,1.15,0.02),(q,1.25,-0.30),S.z.duz("e8e4d8",0.5),(-6,0,0),pah=0); k1((0.60,0.45,0.004),(q,1.45,-0.272),S.z.duz(c,0.5),(-6,0,0),pah=0); [k1((0.5-0.1*(i%2),0.025,0.004),(q,1.12-0.07*i,-0.262+0.007*i*-1),SIY,(-6,0,0),pah=0) for i in range(4)]
            for i in range(9): mal("kutu" if i%3 else "kavanoz",-w*0.22+i*0.19,y0+0.09,-0.25,rn)
            k1((w*0.55,0.05,0.40),(0,y0+0.065,-0.28),BY); tup((-w/5,2.88,-0.9),1.5,kim,"dcefff",0.95); tup((w/4,2.88,-0.9),1.5,kim,"dcefff",0.95)
def sandalye(x,z_,a,ters=0.,mat=None):
    """kahve sandalyesi: iki dikme, üç yatay çıta, hasır oturak; ters: masanın üstünde baş aşağı (oturağın altı y)"""
    m = mat or AHK
    with ic((x,(ters+0.45 if ters else 0.05),z_),(180 if ters else 0,a,0)):
        k1((0.38,0.035,0.38),(0,0.44,0),S.z.duz("9a7a44",0.8,gur=0.3,ol=60.),pah=0.012); [boru([(p*0.155,0.43,0.155),(p*0.170,0.0,0.175)],0.015,m,7,False) for p in (-1,1)]; [boru([(p*0.170,0.0,-0.190),(p*0.160,0.43,-0.165),(p*0.155,0.90,-0.215)],0.015,m,7) for p in (-1,1)]
        [k1((0.31,0.045,0.014),(0,y,-0.19-0.03*(y-0.6)),m,(-6,0,0),pah=0.004) for y in (0.60,0.72,0.86)]; [boru([(p*0.160,0.20,0.160),(p*0.163,0.20,-0.175)],0.009,m,6,False) for p in (-1,1)]; boru([(-0.16,0.26,0.165),(0.16,0.26,0.165)],0.009,m,6,False)
def cay_bardagi(x,y,z_,dolu=True): torna([(0,0.004),(0.021,0.004),(0.019,0.03),(0.016,0.045),(0.024,0.078),(0.022,0.078),(0,0.070)],(x,y,z_),S.z.duz("8a3410" if dolu else "cfd6d4",0.12),n=12); torna([(0,0),(0.045,0.004),(0.050,0.010),(0.046,0.010),(0,0.005)],(x,y,z_),BYZ,n=16)
def maç_tv(w,h,kim):
    """duvara asılı düz televizyon, maç yayını: tribün, saha çizgileri, oyuncular, skor bandı (marka yok). Renkler köşe ışımasından"""
    SY = S.z.duz("0c0d0f",0.35,gur=0.05); boru([(0,0.05,-0.02),(0,0.0,0.05)],0.022,DEM,8,False); kutu((w,h,0.045),(0,0,0.075),SY,(4,0,0),pah=0.010,seg=2)
    with ic((0,0,0.101),(4,0,0)):
        W, H_ = w-0.05, h-0.05; EK_ = S.z.duz("0a0b0c",0.45,gur=0.02); dl = lambda b,p,c,g: yak(k1((*b,0.0012),(p[0],p[1],p[2]),EK_,pah=0),kim,hx(c),g*0.62)      # ekran camı koyu: odanın lambası görüntüyü yıkamasın
        dl((W,H_*0.66),(0,-H_*0.17,0.0),"2f8a3e",0.62); [dl((W/9,H_*0.66),(-W/2+W/9*(2*i+1.5),-H_*0.17,0.0006),"3fa04c",0.70) for i in range(4)]      # biçilmiş çim şeritleri
        dl((W,H_*0.20),(0,H_*0.26,0.0),"3a4a78",0.55); [dl((0.012,0.012),(-W/2+0.03+0.045*i+0.012*(j%2),H_*(0.20+0.05*j),0.0008),("d8d0c0","c04a3a","e0b84a","5a78c0")[(i*3+j)%4],0.7) for i in range(21) for j in range(3)]      # tribün
        dl((W,H_*0.14),(0,H_*0.43,0.0),"8fa8c8",0.42)
        for b,p in (((W,0.006),(0,H_*0.12,0.0014)),((0.006,H_*0.58),(-W*0.06,-H_*0.17,0.0014)),((0.006,H_*0.30),(W*0.33,-H_*0.13,0.0014)),((W*0.17,0.006),(W*0.415,H_*0.02,0.0014)),((W*0.17,0.006),(W*0.415,-H_*0.28,0.0014))): dl(b,p,"f0f4ea",0.95)
        o = simit(H_*0.15,0.003,(-W*0.06,-H_*0.17,0.0014),EK_,(90,0,0),24,4); yak(o,kim,hx("f0f4ea"),0.6)
        for x,y,c in ((-0.32,-0.10,"d8382c"),(-0.20,-0.30,"f2f2ee"),(-0.10,-0.02,"d8382c"),(0.05,-0.24,"f2f2ee"),(0.12,-0.08,"d8382c"),(0.22,-0.34,"d8382c"),(0.27,-0.12,"f2f2ee"),(-0.38,-0.36,"f2f2ee")): dl((0.020,0.030),(x*W,y*H_+0.012,0.0022),c,1.1); dl((0.016,0.020),(x*W,y*H_-0.012,0.0022),"1c2230",0.5)
        dl((W*0.30,0.040),(-W*0.32,H_*0.41,0.0026),"14202e",0.4); dl((W*0.10,0.028),(-W*0.41,H_*0.41,0.0034),"d8382c",0.9); dl((W*0.10,0.028),(-W*0.23,H_*0.41,0.0034),"f2f2ee",0.9)
    lamba_koy(kim,(0,-0.1,0.55),"9fd0b0",1.6,0.25)
def kiraathane(x,w,y0,y1,kim=902):
    """kapanmak üzere kahve: alçak sarkan lambanın altında tavla masası, camın önünde sandalye silueti, arkada ışıklı ocak ve semaver; öbür masalarda ters sandalyeler"""
    D = 3.0; YS = S.z.boyali("3a5a44",0.45,0.8); LM = S.z.boyali("6d8462",0.5,0.5,kir=0.5); DUV = S.z.duz("dcb274",0.85,gur=0.14,kir=0.4)
    with ic((x,0,-0.10)):
        vitrin_kasa(w,y0,y1,[-w/2+0.03+(w-0.06)*i/3 for i in range(4)],YS)
        with yogun(0.62):
            kutu_ic(w+0.4,0.05,3.05,-0.10,-D,DUV,DV["krem"],S.z.ahsap("6a4a30",0.6)); a = (w+0.4)/2
            [k1((0.150,1.08,0.018),(-a+0.08+0.158*i,0.59,-D+0.012),LM,pah=0.004) for i in range(int((w+0.36)/0.158))]; k1((w+0.4,0.05,0.045),(0,1.15,-D+0.025),AHK,pah=0.008); [k1((0.018,1.08,D-0.14),(s*(a-0.012),0.59,-D/2),LM,pah=0) for s in (-1,1)]
            mx, mz = -0.30, -1.20      # tavla masası
            def masa(px,pz,a_,en=0.74): 
                with ic((px,0.05,pz),(0,a_,0)): k1((en,0.03,en),(0,0.74,0),AHS,pah=0.01); k1((en-0.10,0.07,en-0.10),(0,0.69,0),AHK,pah=0.006); [boru([(p*en*0.40,0.70,q*en*0.40),(p*en*0.44,0.,q*en*0.44)],0.021,AHK,8,False) for p in (-1,1) for q in (-1,1)]
            masa(mx,mz,12)
            with ic((mx,0.806,mz),(0,-9,0)):
                k1((0.46,0.045,0.46),(0,0.022,0),AHK,pah=0.006); [k1((0.205,0.004,0.42),(s*0.110,0.0455,0),S.z.duz("b58a4e",0.5),pah=0) for s in (-1,1)]; [k1((0.022,0.003,0.15),(s*0.110+(i-2.5)*0.034,0.0485,q*0.125),S.z.duz("6a1f18" if (i+(q > 0))%2 else "2c1c12",0.5),pah=0) for s in (-1,1) for i in range(6) for q in (-1,1)]
                rp = random.Random(5); [silindir(0.0145,0.008,(rp.choice((-1,1))*0.110+(rp.randrange(6)-2.5)*0.034,0.055,rp.choice((-1,1))*rp.uniform(0.09,0.18)),S.z.duz(("e6dcc4","2a1a12")[i%2],0.35),(0,0,0),12) for i in range(18)]
            cay_bardagi(mx-0.29,0.806,mz+0.16); cay_bardagi(mx+0.30,0.806,mz-0.12,False)
            sandalye(mx+0.06,mz+0.60,184); sandalye(mx-0.66,mz-0.12,82); sandalye(mx+0.72,mz-0.18,-64)      # ilki camın önünde: siluet
            for px,pz,a_ in ((w*0.36,-0.92,-8),(-w*0.40,-2.35,6)): masa(px,pz,a_,0.66); [sandalye(px+q,pz+0.03*q,20*q*5,ters=0.81) for q in (-0.17,0.17)]
            k1((1.35,1.0,0.5),(w/2-0.55,0.55,-D+0.36),LM,pah=0.01); k1((1.42,0.035,0.56),(w/2-0.55,1.065,-D+0.37),AHS,pah=0.008); SX = w/2-0.52      # ocak
            torna([(0,0),(0.11,0),(0.12,0.02),(0.075,0.05),(0.085,0.09),(0.165,0.16),(0.175,0.32),(0.150,0.42),(0.070,0.47),(0.055,0.52),(0.095,0.55),(0.10,0.565),(0.0,0.575)],(SX,1.08,-D+0.42),PRC,n=24); torna([(0,0),(0.060,0.0),(0.085,0.05),(0.078,0.10),(0.045,0.125),(0.012,0.135),(0.016,0.155),(0,0.165)],(SX,1.652,-D+0.42),BYZ,n=18); boru([(SX+0.08,1.70,-D+0.42),(SX+0.15,1.72,-D+0.42),(SX+0.18,1.77,-D+0.42)],0.010,BYZ,7); [boru([(SX+s*0.165,1.30,-D+0.42),(SX+s*0.235,1.34,-D+0.42),(SX+s*0.215,1.44,-D+0.42),(SX+s*0.155,1.44,-D+0.42)],0.010,PRC,7) for s in (-1,1)]; boru([(SX,1.20,-D+0.58),(SX,1.19,-D+0.66),(SX,1.15,-D+0.67)],0.012,PRC,7)
            k1((1.25,0.025,0.17),(w/2-0.55,1.98,-D+0.10),AHK,pah=0.004); [torna([(0,0.004),(0.021,0.004),(0.016,0.045),(0.024,0.078),(0,0.070)],(w/2-1.10+0.075*i,1.995,-D+0.10),S.z.duz("dfe4e0",0.12),n=9) for i in range(9)]; [torna([(0,0),(0.045,0),(0.05,0.12),(0.03,0.15),(0,0.155)],(w/2-0.36+0.13*i,1.995,-D+0.10),S.z.duz(h,0.35),n=14) for i,h in enumerate(("8a2a1e","c9b06a","35503c"))]
            with ic((-w*0.12,1.92,-D+0.03)): simit(0.17,0.016,(0,0,0),AHK,(90,0,0),n=28,m=8); torna([(0,0),(0.165,0),(0.165,0.01),(0,0.012)],(0,0,0),BYZ,(90,0,0),n=28); k1((0.012,0.10,0.006),(0.02,0.045,0.018),SIY,(0,0,-24),pah=0); k1((0.010,0.13,0.006),(-0.055,-0.03,0.018),SIY,(0,0,118),pah=0)
            kutu((0.42,0.54,0.02),(-w*0.36,1.93,-D+0.03),AHK,(0,0,2),pah=0.004); kutu((0.34,0.46,0.004),(-w*0.36,1.93,-D+0.042),DV["yesil"],(0,0,2),pah=0)
            boru([(mx,3.05,mz),(mx,1.99,mz)],0.005,SIY,5,False); torna([(0.02,0.11),(0.045,0.085),(0.07,0.06),(0.215,-0.03),(0.212,-0.034),(0.02,0.045)],(mx,1.92,mz),S.z.boyali("2f5a44",0.35,0.5),n=26); ampul((mx,1.872,mz),kim,"ffb866",1.7,0.065)      # sarkan emaye lamba
            kisi((0.92,0.03,-1.66),30,sac="3c3834",kaz="26344c",ten="c08a60",bacak=True); lamba_koy(kim,(0.55,2.0,-0.95),"ffd9a8",5.,0.06)      # kahveci: son bardağı elinde, maça bakıyor
            CR = S.z.ahsap("4a2c18",0.35); AY = S.z.duz("8fa297",0.12,gur=0.35,kir=0.35,ol=1.2)
            with ic((a-0.02,1.83,-1.42),(0,-90,0)):      # sağ duvar: duvarda maç açık televizyon, iki çerçeve, takvim, raf
                maç_tv(1.06,0.61,kim)
            for pz,py,bw,bh,rk,dn in ((-0.52,2.02,0.40,0.52,"b89a66",1.5),(-0.60,1.42,0.34,0.26,"8d9a90",-1.),(-2.28,2.10,0.36,0.46,"a8b0a0",-2.)):
                with ic((a-0.02,py,pz),(0,-90,dn)): kutu((bw+0.07,bh+0.07,0.03),(0,0,0.010),AHK,pah=0.006); k1((bw,bh,0.006),(0,0,0.027),S.z.duz("d8ccb0",0.6),pah=0); k1((bw*0.80,bh*0.80,0.004),(0,0,0.031),S.z.duz(rk,0.5,gur=0.5,kir=0.3,ol=6.),pah=0); torna([(0,0),(bw*0.17,0.0),(bw*0.20,bh*0.10),(bw*0.12,bh*0.20),(0,bh*0.21)],(0,-bh*0.36,0.034),S.z.duz("3a3028",0.6),n=12); kure(bw*0.11,(0,-bh*0.05,0.034),S.z.duz("4a3a2c",0.6),n=10,s=(1,1.15,0.2))
            with ic((a-0.02,1.34,-2.28),(0,-90,0)): k1((0.66,0.028,0.19),(0,0,0.095),AHK,pah=0.005); kutu((0.30,0.17,0.13),(-0.12,0.10,0.09),CR,pah=0.018,seg=3); k1((0.15,0.11,0.004),(-0.17,0.10,0.157),S.z.duz("c9b27a",0.6),pah=0); [silindir(0.014,0.012,(-0.02,0.065+0.05*i,0.160),PRC,(90,0,0),12) for i in range(2)]; [torna([(0,0),(0.034,0),(0.036,0.10),(0.020,0.12),(0,0.122)],(0.13+0.09*i,0.014,0.09),S.z.duz(h,0.3),n=12) for i,h in enumerate(("7a2a1e","2f4f3c"))]
            [boru([(0.62+q,3.05,-1.95),(0.62+q,2.80,-1.95)],0.004,SIY,4,False) for q in (-0.45,0.45)]; kutu((1.26,0.050,0.10),(0.62,2.78,-1.95),BYZ,pah=0.012); o = silindir(0.016,1.14,(0.62,2.745,-1.95),AMP,(0,0,90),10); yak(o,kim,hx("fff0d0"),0.30)      # tavandan sarkan floresan
            boru([(SX+0.42,1.97,-D+0.18),(SX+0.42,1.88,-D+0.22)],0.004,SIY,5,False); ampul((SX+0.42,1.85,-D+0.22),kim,"ffb45e",0.16,0.06,0.9)      # ocağın üstündeki küçük ampul: semaver siluet
def sahaf(x,w,y0,y1,kim=903):
    rn = random.Random(41); D = 1.8
    with ic((x,0,-0.10)):
        vitrin_kasa(w,y0,y1,(-w/2+0.03,0,w/2-0.03),AHK)
        with yogun(0.5):
            kutu_ic(w+0.4,0.05,3.05,-0.10,-D,DV["hardal"],DV["beyaz"],S.z.ahsap("6a4a30",0.6))
            def kit_(x0,x1,y,z):
                q = x0
                while q < x1:
                    b = rn.uniform(0.02,0.05); hh = rn.uniform(0.17,0.27); kutu((b,hh,0.15),(q+b/2,y+hh/2,z),S.z.duz(rn.choice(("7a2a22","2f4a3a","2d3f5e","a5813a","c9bfa6","4a3324","8a5a3a")),0.7),(0,0,rn.choice((0,0,0,0,7))),pah=0,seg=1); q += b+0.002+(0.12 if rn.random() < 0.06 else 0)
            for i in range(6): k1((w+0.3,0.022,0.22),(0,0.40+0.36*i,-D+0.13),AHK,pah=0); kit_(-w/2-0.1,w/2+0.1,0.411+0.36*i,-D+0.13)
            k1((w*0.9,0.05,0.5),(0,y0+0.06,-0.34),AHK); [[kutu((0.17,rn.uniform(.03,.05),0.24),(q,y0+0.11+0.045*j,-0.32),S.z.duz(rn.choice(("7a2a22","2f4a3a","2d3f5e","a5813a")),0.7),(0,rn.uniform(-14,14),0),pah=0.002,seg=1) for j in range(rn.randint(2,6))] for q in (-w*0.36,-w*0.14,w*0.10,w*0.33)]
            avize(0.1,2.25,-0.95,kim,"ffa858",1.6,2)
def merdiven(w,h,kim,y0=0.):
    """buzlu cam: arkasındaki lamba ve merdiven, köşe başına yumuşak ışıma"""
    nx, ny = 18, int(18*(h-y0)/w); bm = bmesh.new(); P = [[bm.verts.new((w*(i/nx-0.5),y0+(h-y0)*j/ny,-0.035)) for i in range(nx+1)] for j in range(ny+1)]
    for j in range(ny):
        for i in range(nx): bm.faces.new((P[j][i],P[j][i+1],P[j+1][i+1],P[j+1][i]))
    o = ekle(bm,S.z.duz("cdbb90",0.5,gur=0.25),eksen=0,ad="buz"); r = hx("ffb263"); yum = lambda a,b,q: (lambda t: t*t*(3-2*t))(min(1,max(0,(q-a)/(b-a))))
    def f(v):
        x, y = v.x/w, v.y; d = math.hypot((x-0.16)*w,(y-(h-0.30))); g = 0.10+1.5/(1+(d/0.17)**2)+0.55/(1+(d/0.75)**2); q = y-(0.75+(x+0.5)*1.35); bas = 0.055*math.sin((x+0.5)*TAU*4.5)   # basamaklı merdiven altı koyu
        g *= 1-0.62*yum(0.05,-0.10,q-bas-0.55*(0 if x < 0.5 else 1)); k = abs(q-0.62); g *= 1-0.45*yum(0.055,0.015,k); g *= 1-0.22*yum(0.3,0.0,q)*(0.5+0.5*math.sin((x+0.5)*TAU*9)) if q < 0.62 and q > 0 else 1.; return g*0.62
    yak(o,kim,r,1.); d_ = []; [d_.extend(c*f(v.co) for c in r) for v in o.data.vertices]; o.data.attributes["isr"].data.foreach_set("vector",d_); return o
def kapi(x,w,h,z=-0.13,kim=950,renk="2c3a33",tip=0):
    """apartman kapısı: buzlu cam, arkasında aydınlık merdiven boşluğu (sığ)"""
    kd = S.z.boyali(renk,0.4,1.)
    with ic((x,0,z)):
        merdiven(w,h,kim)
        cam(w-0.12,h-0.12,(0,h/2,-0.012))
        [k1((0.07,h,0.06),(s*(w/2-0.035),h/2,0),kd) for s in (-1,1)]; [k1((w-0.14,0.07,0.06),(0,y,0),kd) for y in (0.04,0.75,h-0.45,h-0.04)]; k1((w-0.14,0.70,0.03),(0,0.41,-0.005),kd); [k1((w*0.62,0.42,0.012),(0,0.40,0.014),kd,pah=0.006)]
        n = 5
        if tip == 0: ys = (0.78+h-0.48)/2; [k1((0.014,h-1.25,0.014),(q*w*0.36,ys,0.012),DEM,pah=0) for q in (-1,-0.5,0,0.5,1)]; [simit(w*0.085,0.007,(-w*0.27+i*w*0.18,ys+e*w*0.18*2.2,0.015),DEM,(90,0,0),12,4) for i in range(4) for e in (-1,0,1)]; [k1((w*0.74,0.014,0.014),(0,ys+e,0.012),DEM,pah=0) for e in (-w*0.12,w*0.12)]
        else: [k1((0.016,h-1.25,0.016),(-w*0.36+i*w*0.12,(0.78+h-0.48)/2,0.012),DEM,pah=0) for i in range(7)]; [simit(0.05,0.006,(-w*0.30+i*w*0.12,1.36,0.015),DEM,(90,0,0),14,5) for i in range(6)]
        boru([(w/2-0.10,0.98,0.04),(w/2-0.10,1.02,0.085),(w/2-0.10,1.26,0.085),(w/2-0.10,1.30,0.04)],0.012,S.z.metal("c69a48",0.25),8)
def ampullu(x,y,W_,H_):
    """ışıklı kutunun parlaklığı: aralıklı ampullerin yumuşak lekeleri, üst ve alt kenara doğru söner"""
    m = max(2,int(W_/0.62)); X_ = [x-W_/2+W_*(i+0.5)/m for i in range(m)]; s = W_/m*0.42
    return lambda v: (0.34+0.66*min(1.,sum(math.exp(-((v.x-q)/s)**2) for q in X_)))*(0.36+0.64*math.exp(-((v.y-y-0.02)/(H_*0.34))**2))
# her esnafın tabelacısı başka: (yazı tipi, boy çarpanı); listede olmayan title.ttf
YAZI = {"HIRDAVAT":("BigShoulders-Bold.ttf",1.22),"NALBUR":("BigShoulders-Bold.ttf",1.22),"ÇİLİNGİR":("BigShoulders-Bold.ttf",1.20),"SAATÇİ":("YoungSerif-Regular.ttf",1.10),"KIRAATHANE":("YoungSerif-Regular.ttf",1.06),"TERZİ":("Lora-BoldItalic.ttf",1.02),"PASTANE":("Lora-BoldItalic.ttf",1.15),"SAHAF":("Lora-BoldItalic.ttf",1.10),"KUNDURACI":("NationalPark-Bold.ttf",1.10),"BERBER":("NationalPark-Bold.ttf",1.05),"MANAV":("EricaOne-Regular.ttf",1.05),"TUHAFİYE":("Outfit-Bold.ttf",1.08),"RADYO TAMİRİ":("Outfit-Bold.ttf",1.05)}
def tabela(t,x,y,w,h,zemin,harf="f2e6c4",boy=None,lamba_=True,kim=960,z=0.0,font="title.ttf",tip="sac",kol=0.15,kq=0.34):
    """tip: sac (boyalı sac, düz boya harf, kuğu boyunlu iki lamba) · kutu (içinden ışıklı pleksi, koyu harf) · oyma (ahşap üstüne kabartma harf). Harf–zemin parlaklık oranı > 4:1"""
    font, bk = YAZI.get(t,(font,1.)); b_ = (boy or h*0.62)*bk; cr = DEM if tip != "oyma" else AHK
    k1((w,h,0.09 if tip != "kutu" else 0.15),(x,y,z+(0.045 if tip != "kutu" else 0.075)),{"sac":lambda: S.z.boyali(zemin,0.55,0.35,pas=0.4),"kutu":lambda: ALU,"oyma":lambda: S.z.ahsap(zemin,0.5)}[tip](),pah=0.012); zz = z+(0.09 if tip != "kutu" else 0.15)
    [k1((w+0.03,0.03,zz-z+0.02),(x,y+s*h/2,(z+zz)/2+0.005),cr) for s in (-1,1)]; [k1((0.03,h,zz-z+0.02),(x+s*w/2,y,(z+zz)/2+0.005),cr) for s in (-1,1)]
    if tip == "kutu":      # ışıklı kutu: içindeki iki floresan ortayı kenardan parlak yapar; harf ışığı keser
        n = 30; bm = bmesh.new(); W_, H_ = w-0.05, h-0.05; V = [[bm.verts.new((x-W_/2+W_*i/n,y-H_/2+H_*j/8,zz+0.004)) for i in range(n+1)] for j in range(9)]; [bm.faces.new((V[j][i],V[j][i+1],V[j+1][i+1],V[j+1][i])) for j in range(8) for i in range(n)]
        o = ekle(bm,AMP,eksen=0,ad="pleksi"); yakd(o,964,hx("ffd79a"),0.62,ampullu(x,y,W_,H_)); o = yazi(t,(x+0.010,y-0.024,zz+0.0055),b_,AMP,0.001,font=font); yakd(o,964,hx("ffc27c"),0.62,lambda v: 0.40*ampullu(x,y,W_,H_)(v)); o = yazi(t,(x,y-0.01,zz+0.010),b_,S.z.duz(zemin,0.5,gur=0.03,kir=0.1),0.004,font=font); yog(o,2.0); lamba_koy(964,(x,y-0.22,zz+0.40),"ffd79a",4.6*w/2.4,0.25); return
    o = yazi(t,(x,y-0.01,zz+(0.010 if tip == "sac" else 0.013)),b_,S.z.duz(harf,0.5 if tip == "sac" else 0.45,gur=0.02,kir=0.04),(0.020 if b_ > 0.33 else 0.011) if tip == "sac" else 0.026,font=font); yog(o,2.4)      # kabartma kesme harf
    if lamba_:
        for q in ((-kq,kq) if w > 2.2 else (0.,)):
            with ic((x+q*w,y+h/2+0.04,z)): boru([(0,0,0.02),(0,kol*0.7,0.10),(0,kol,0.32),(0,kol*0.7+0.01,0.47)],0.010,DEM,7); torna([(0.02,0.05),(0.03,0.035),(0.075,-0.01),(0.095,-0.05),(0.09,-0.05),(0.03,0.02)],(0,kol*0.7-0.015,0.49),S.z.boyali("24302b",0.4,0.6),(26,0,0),18); ampul((0,kol*0.7-0.055,0.475),kim,"ffcf8e",1.7)
HARF = {"A":(.72,[[(0,0),(.10,.32),(.20,.62),(.35,1.02),(.50,.55),(.70,-.04)],[(.06,.36),(.34,.42),(.66,.34)]]),"Y":(.62,[[(0,1.02),(.12,.74),(.30,.50)],[(.62,1.05),(.42,.62),(.28,.30),(.18,-.04)]]),
 "S":(.56,[[(.54,.86),(.40,1.0),(.18,.98),(.06,.78),(.20,.58),(.42,.44),(.50,.22),(.34,.02),(.12,.0),(.02,.12)]]),"E":(.54,[[(.54,.98),(.30,1.0),(.08,.96),(.05,.5),(.06,.04),(.30,.0),(.56,.06)],[(.07,.52),(.42,.56)]]),
 "+":(.66,[[(-.02,.47),(.30,.50),(.66,.55)],[(.35,.98),(.32,.52),(.29,.06)]]),"M":(.84,[[(0,-.02),(.06,.55),(.12,1.0),(.26,.62),(.40,.32),(.56,.66),(.72,1.04),(.76,.5),(.82,-.03)]]),"U":(.62,[[(.04,1.0),(.03,.55),(.06,.18),(.24,.0),(.46,.08),(.56,.45),(.60,1.03)]]),
 "R":(.60,[[(.05,-.02),(.05,.5),(.08,1.0)],[(0,.92),(.26,1.04),(.52,.90),(.46,.62),(.20,.50),(.08,.48)],[(.22,.50),(.40,.24),(.62,-.05)]]),"T":(.66,[[(0,.96),(.32,1.0),(.68,1.03)],[(.34,1.0),(.33,.5),(.29,-.02)]]),
 "K":(.60,[[(.05,1.0),(.05,.5),(.03,0)],[(.56,1.02),(.30,.66),(.08,.46)],[(.18,.54),(.38,.24),(.62,-.04)]]),"I":(.20,[[(.09,1.0),(.10,.5),(.08,0)]]),"L":(.50,[[(.07,1.0),(.05,.5),(.05,.04),(.26,.0),(.50,.05)]]),
 "Z":(.60,[[(.02,.97),(.30,1.0),(.58,1.0),(.32,.52),(.02,.04),(.30,.0),(.62,.03)]]),"N":(.66,[[(.03,-.02),(.05,.5),(.07,1.0),(.32,.52),(.58,.0),(.60,.5),(.64,1.04)]]),"G":(.64,[[(.58,.86),(.38,1.02),(.12,.86),(.02,.48),(.14,.10),(.38,-.02),(.58,.14),(.60,.44),(.36,.44)]]),
 "C":(.58,[[(.56,.86),(.36,1.02),(.10,.84),(.02,.48),(.12,.10),(.36,-.02),(.58,.12)]])}
def elyazi(t,x,y,boy,mat,aci,zf,tohum=5):
    """sprey boyayla yazılmış el yazısı: değişen kalınlıkta şerit, harfler oynak, iki akma izi; zf(y): yüzeyin derinliği (kepenk dalgası)"""
    rn = random.Random(tohum); L = []; q = 0.; TR = {"Ş":("S",0),"Ç":("C",0),"İ":("I",1)}
    for h in t:
        if h == " ": q += 0.42; continue
        b, nk = TR.get(h,(h,None)); g, P = HARF[b]; P = [list(k) for k in P]
        if nk == 0: P.append([(.26,-.02),(.32,-.14),(.20,-.24)])
        if nk == 1: P.append([(.08,1.18),(.11,1.24)])
        o, e, k_ = rn.uniform(-.06,.06), rn.uniform(-.10,.10), rn.uniform(.90,1.10); L += [[(q+(a+b_*e)*k_,o+b_*k_) for a,b_ in k] for k in P]; q += g*k_+rn.uniform(.10,.20)
    ca, sa = math.cos(math.radians(aci)), math.sin(math.radians(aci)); bm = bmesh.new(); alt = []
    for k in L:
        R_ = []; n = len(k)
        for i in range(n-1):      # Catmull-Rom
            a, b, c, d_ = k[max(0,i-1)], k[i], k[i+1], k[min(n-1,i+2)]; ad = max(2,int(math.dist(b,c)*boy/0.012))
            for j in range(ad+(i == n-2)): u = j/ad; R_.append(tuple(0.5*(2*b[m]+(c[m]-a[m])*u+(2*a[m]-5*b[m]+4*c[m]-d_[m])*u*u+(3*b[m]-a[m]-3*c[m]+d_[m])*u**3) for m in (0,1)))
        V = []; m = len(R_); f = rn.uniform(0,6)
        for i,(a,b) in enumerate(R_):
            t0, t1 = R_[max(0,i-1)], R_[min(m-1,i+1)]; dx, dy = t1[0]-t0[0], t1[1]-t0[1]; u = math.hypot(dx,dy) or 1; g = 0.098*(0.72+0.28*math.sin(f+i*0.31))*(1 if 0 < i < m-1 else 0.55); nx, ny = -dy/u*g, dx/u*g; s_ = []
            for w_ in (-1,-0.33,0.33,1): a1, b1 = (a+w_*nx-q/2)*boy, (b+w_*ny-0.5)*boy; X, Y_ = x+a1*ca-b1*sa, y+a1*sa+b1*ca; s_.append(bm.verts.new((X,Y_,max(zf(Y_+0.004),zf(Y_),zf(Y_-0.004))+0.0030)))
            V.append(s_)
        [bm.faces.new((A[k_],B[k_],B[k_+1],A[k_+1])) for A,B in zip(V,V[1:]) for k_ in range(3)]; e = min(V,key=lambda c: c[0].co.y); alt.append(tuple((e[0].co+e[3].co)/2))
    for a in rn.sample(alt,min(3,len(alt))):      # akma
        l = rn.uniform(.05,.16); V = [[bm.verts.new((a[0]+w_*(0.0032 if j < 7 else 0.0055),a[1]-l*j/8,zf(a[1]-l*j/8)+0.0024)) for w_ in (-1,1)] for j in range(9)]; [bm.faces.new((A[1],A[0],B[0],B[1])) for A,B in zip(V,V[1:])]
    for f in bm.faces:
        f.normal_update()
        if f.normal.z < 0: f.normal_flip()
    o = ekle(bm,mat,eksen=0,ad="elyazi"); yog(o,2.0); return o
def kepenk(x,w,h,renk,y0=0.,z0=0.,yazi_=None,afis=0,acik=0.,mal=None):
    """oluklu sarma kepenk; oluklar gerçek geometri"""
    rn = random.Random(int(abs(x)*100)+len(renk))
    with ic((x,y0,z0-0.10)):
        per = 0.095; n = int((h-0.16)/per); bm = bmesh.new(); L = []; pr = [(0.,0.),(0.16,0.),(0.30,0.016),(0.62,0.020),(0.84,0.012),(0.94,0.0)]
        if mal:      # yakından görülen kepenk: yuvarlak oluk, sık kesit
            pr = [(0.,0.),(0.14,0.)]+[(0.14+0.80*i/24,0.020*math.sin(math.pi*i/24)**2) for i in range(1,24)]+[(0.94,0.)]
        for i in range(n):
            for a,b in pr: L.append((0.07+acik+(i+a)*per*(h-0.16-acik)/(n*per),b))
        A = [(bm.verts.new((-w/2+0.04,y,z)),bm.verts.new((0,y,z)),bm.verts.new((w/2-0.04,y,z))) for y,z in L]
        for a,b in zip(A,A[1:]): bm.faces.new((a[0],a[1],b[1],b[0])); bm.faces.new((a[1],a[2],b[2],b[1]))
        o = ekle(bm,mal or S.z.oluklu2(renk),eksen=0,ad="kepenk"); keskin(o,50)
        kutu((w-0.09,0.09,0.045),(0,0.045+acik,0.010),DEM,pah=0.008); [k1((0.06,h,0.09),(s*(w/2-0.03),h/2,0.02),DEM) for s in (-1,1)]; [k1((0.02,h,0.03),(s*(w/2-0.065),h/2,0.05),DEM) for s in (-1,1)]; k1((w,0.24,0.22),(0,h-0.12,0.06),S.z.boyali(renk,0.45,1.0),pah=0.02); [boru([(s*w*0.3-0.07,0.12+acik,0.03),(s*w*0.3-0.07,0.12+acik,0.065),(s*w*0.3+0.07,0.12+acik,0.065),(s*w*0.3+0.07,0.12+acik,0.03)],0.010,KRM,6,False) for s in (-1,1)]; kutu((0.10,0.12,0.05),(0,0.10+acik,0.045),KRM,pah=0.01)
        def dalga(yy):
            u = ((yy-0.07-acik)/((h-0.16-acik)/n))%1; return max(0.,[b0+(b1-b0)*(u-a0)/(a1-a0) for (a0,b0),(a1,b1) in zip(pr,pr[1:]+[(1.,0.)]) if a0 <= u <= a1][0])
        if yazi_: elyazi(yazi_[0],yazi_[1],yazi_[2],yazi_[3],S.z.duz(yazi_[4],0.7,gur=0.12,kir=0.25),yazi_[5],dalga)
        for i in range(afis):
            ax, ay, a = rn.uniform(-w*0.32,w*0.32), rn.uniform(1.0,h-0.8), rn.uniform(-6,6)
            with ic((ax,ay,0.026),(0,0,a)): afis_(rn,0.42,0.58)
def afis_(rn,w,h):
    """duvar ilanı (kâğıt, köşesi kalkık, resim ve satırlar)"""
    c = rn.choice((("c9b98a","7a2018"),("b8b09a","1f3f5a"),("d0c2a0","2f4a2a"),("a98a4a","3a1c14"))); bm = bmesh.new(); n = 5; P = [[bm.verts.new((w*(i/n-0.5),h*(j/n-0.5),0.002+0.030*max(0,(i/n+j/n-1.55))**1.2*2)) for i in range(n+1)] for j in range(n+1)]
    for j in range(n):
        for i in range(n): bm.faces.new((P[j][i],P[j][i+1],P[j+1][i+1],P[j+1][i]))
    ekle(bm,S.z.kagit(c[0]),eksen=0,ad="afis"); k1((w*0.80,h*0.40,0.002),(-0.01,h*0.10,0.005),S.z.duz(c[1],0.7),pah=0); k1((w*0.70,h*0.10,0.002),(-0.01,-h*0.20,0.005),S.z.duz("15120e",0.7),pah=0); [k1((w*rn.uniform(.4,.7),h*0.022,0.002),(-0.01,-h*(0.30+0.05*q),0.005),S.z.duz("3a3428",0.7),pah=0) for q in range(3)]
def camasir(p,L,rn,kim=None,yaz=("ece6d8","9ab6d0","c4513f","e2b656","ece6d8","e6cfc2")):
    """ip ve ıslak çamaşır: gömlek, çarşaf, havlu, çorap"""
    with ic(p):
        ip = lambda t: -0.05*4*t*(1-t); boru([(-L/2+L*i/8,ip(i/8),0) for i in range(9)],0.004,PVC,5,False); x = -L/2+0.12
        while x < L/2-0.35:
            tur = rn.choice(("gomlek","gomlek","havlu","corap","corap")); m = S.z.bez(rn.choice(yaz)); w, h = {"gomlek":(0.46,0.62),"havlu":(0.34,0.55),"corap":(0.10,0.26),"carsaf":(0.85,0.85)}[tur]; w = min(w,L/2-0.05-x); y0 = ip((x+w/2+L/2)/L)-0.01; n, k = max(4,int(w*22)), 8; bm = bmesh.new(); f = rn.uniform(0,6)
            P = [[bm.verts.new((x+w*i/n+(0.02*math.sin(j*0.8) if tur == "gomlek" else 0),y0-h*j/k-0.02*math.sin(math.pi*i/n)*(j/k),0.035*(j/k)*math.sin(f+i*1.15+0.4*j)+0.004*j)) for i in range(n+1)] for j in range(k+1)]
            for j in range(k):
                for i in range(n):
                    if tur == "gomlek" and j > 3 and (i < n*0.24 or i >= n*0.76): continue
                    bm.faces.new((P[j+1][i],P[j+1][i+1],P[j][i+1],P[j][i]))
            o = ekle(bm,m,eksen=1,ad="camasir"); md = o.modifiers.new("k",'SOLIDIFY'); md.thickness = 0.006; gec(o,0.35); [k1((0.012,0.07,0.014),(x+w*q,y0+0.02,0),AHS,pah=0) for q in (0.08,0.92)]; x += w+rn.uniform(0.04,0.16)
def oluklu2(h):
    def f(m):
        w = m.dunya; d = m.ayir(w); c = hx(h); g = m.gur(w,3.,6,0.6); g1 = m.gur(w,24.,6,0.62); a = m.kar(m.ara(g,0.3,0.7), tuple(x*0.80 for x in c), tuple(min(1,x*1.1) for x in c)); ps = m.mat('MULTIPLY', m.ara(g1,0.57,0.68), m.ara(d[2],0.1,1.1,1.,0.10)); a = m.kar(ps, a, m.kar(g1,hx("4a2412"),hx("7d4422"))); iz, dip = S.z._su(m,d); a = m.kar(m.mat('MULTIPLY',iz,0.4), a, hx("1b1a18")); a = m.kar(m.mat('MULTIPLY',dip,0.6), a, hx("1e1b17")); a = m.kar(m.mat('MULTIPLY',m.kir(0.05),0.6), a, hx("0d0d0c")); return m.son(a, m.karf(ps,0.40,0.85), 0., m.gur(w,60.,3), 0.0006, bevel=0.002)
    return S.z._bir("oluklu2"+h, f)
S.z.oluklu2 = oluklu2
def oluklu3(h):
    """yaşlı kepenk: oluk diplerinde kir, dikey pas akıntısı, alt kenarda kabarmış pas, silinmiş boya"""
    def f(m):
        w = m.dunya; d = m.ayir(w); c = hx(h); g = m.gur(w,2.2,6,0.6); g1 = m.gur(w,5.5,8,0.66); g2 = m.gur(w,60.,4,0.6); a = m.kar(m.ara(g,0.3,0.7), tuple(x*0.62 for x in c), tuple(min(1,x*1.12) for x in c)); iz, dip = S.z._su(m,d)
        ps = m.mat('MAXIMUM', m.ara(g1,0.585,0.66), m.mat('MULTIPLY',m.ara(iz,0.35,0.9),m.ara(g1,0.46,0.58))); a = m.kar(m.mat('MULTIPLY',ps,0.85), a, m.kar(g2,hx("4a2210"),hx("9a5426"))); a = m.kar(m.mat('MULTIPLY',iz,0.55), a, hx("2a1a12")); a = m.kar(m.mat('MULTIPLY',dip,0.7), a, hx("2a1a10")); a = m.kar(m.mat('MULTIPLY',m.kir(0.05),0.75), a, hx("0d0d0c")); return m.son(a, m.karf(ps,0.36,0.85), 0., m.gur(w,60.,3), 0.0009, bevel=0.002)
    return S.z._bir("oluklu3"+h, f)
def kisi(p,yaw,sac="1a1310",kaz="6a2f2a",ten="a8765a",bacak=False):
    """pencerede çay bardağıyla dışarı bakan biri: kod heykel (kapsül + elipsoit birleşimi), odanın lambası arkasında kaldığından siluet"""
    import esya as E_
    def govde(yap,mat,vx,ad):
        bm = bmesh.new(); yap(bm); me = bpy.data.meshes.new(ad); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(ad,me); bpy.context.scene.collection.objects.link(o); md = o.modifiers.new("v",'REMESH'); md.mode = 'VOXEL'; md.voxel_size = vx; m2 = o.modifiers.new("y",'SMOOTH'); m2.factor = 0.5; m2.iterations = 6
        dg = bpy.context.evaluated_depsgraph_get(); b2 = bmesh.new(); b2.from_mesh(o.evaluated_get(dg).to_mesh()); bpy.data.objects.remove(o); q = ekle(b2,mat,eksen=0,ad=ad); [setattr(f,'use_smooth',True) for f in q.data.polygons]; return q
    K, E = E_._kapsul, E_._elips
    with ic(p,(0,yaw,0)):
        def kz(b):
            E(b,(0,1.18,0),(0.165,0.26,0.105)); K(b,(-0.150,1.375,0),(0.150,1.375,0),0.062,0.062); K(b,(0,1.36,0),(0,1.47,0.012),0.062,0.052)
            K(b,(0.180,1.365,0),(0.225,1.10,0.03),0.054,0.044); K(b,(0.225,1.10,0.03),(0.105,1.265,0.19),0.043,0.034); K(b,(-0.180,1.365,0),(-0.215,1.09,0.02),0.054,0.044); K(b,(-0.215,1.09,0.02),(-0.02,1.06,0.15),0.043,0.034)
        def tn(b): E(b,(0,1.615,0.022),(0.073,0.100,0.088)); E(b,(0,1.560,0.050),(0.050,0.052,0.058)); K(b,(0,1.46,0.005),(0,1.55,0.012),0.047,0.045); E(b,(0,1.603,0.112),(0.012,0.020,0.016)); K(b,(0.105,1.265,0.19),(0.075,1.315,0.215),0.030,0.026); [E(b,(s*0.074,1.605,0.012),(0.012,0.028,0.018)) for s in (-1,1)]
        def yz_(b): E(b,(0,1.574,0.106),(0.032,0.0095,0.012))      # bıyık
        def gz_(b): [E(b,(s*0.031,1.640,0.093),(0.019,0.010,0.012)) for s in (-1,1)]      # göz çukuru: tenin koyusu, uzaktan maske gibi durmaz
        def sc_(b): E(b,(0,1.655,-0.012),(0.080,0.086,0.090)); E(b,(0,1.655,-0.100),(0.045,0.045,0.040)); [E(b,(s*0.066,1.610,-0.020),(0.022,0.070,0.060)) for s in (-1,1)]
        if bacak:
            def pn(b): E(b,(0,0.94,0),(0.160,0.13,0.108)); [(K(b,(s*0.085,0.90,0),(s*0.092,0.50,0.012),0.085,0.064),K(b,(s*0.092,0.50,0.012),(s*0.094,0.09,-0.006),0.064,0.056)) for s in (-1,1)]
            govde(pn,S.z.bez("2a2c34"),0.012,"pantolon"); govde(lambda b: [E(b,(s*0.098,0.045,0.055),(0.044,0.042,0.120)) for s in (-1,1)],S.z.duz("1a1210",0.35),0.010,"ayakkabi")
        govde(kz,S.z.bez(kaz),0.012,"kazak"); govde(tn,S.z.duz(ten,0.55,gur=0.05),0.008,"ten"); govde(sc_,S.z.duz(sac,0.5,gur=0.2),0.008,"sac"); govde(yz_,S.z.duz("3a2618",0.6),0.0045,"yuz"); govde(gz_,S.z.duz("6e4630",0.6),0.0045,"goz")
        torna([(0,0),(0.020,0),(0.017,0.030),(0.024,0.072),(0.022,0.072),(0.015,0.030),(0,0.006)],(0.070,1.305,0.235),S.z.duz("8a2f16",0.08),n=14)
def zil(x,y): k1((0.16,0.30,0.03),(x,y,0.012),ALU); [silindir(0.011,0.012,(x-0.02+0.04*(i%2),y-0.09+0.045*(i//2),0.03),KRM,(90,0,0),8,0) for i in range(8)]
def sayac(x,y,m="c9c2ae"): k1((0.42,0.52,0.18),(x,y,0.09),S.z.boyali(m,0.45,1.2),pah=0.012); k1((0.30,0.02,0.01),(x,y+0.1,0.185),KARA); boru([(x-0.07,y+0.26,0.09),(x-0.07,y+1.0,0.06),(x-0.07,y+1.18,0.055),(x-0.07,y+1.22,0.02),(x-0.07,y+1.22,-0.03)],0.016,S.z.boyali("c79a22",0.45,1.4),8)
def govde2(w,h,der,rn,cati=True):
    """yan duvarlar: sıva, eski bina izi, baca; arka kapalı"""
    yan(w,0,h,der,S.z.siva("8d877a")); [k1((0.42,h*0.93,0.10),(s*(w/2+0.04),h*0.465,-der*0.62),S.z.siva("7d7568"),(0,90,0),pah=0.01) for s in (-1,1)]
    bm = bmesh.new(); bm.faces.new([bm.verts.new(q) for q in ((-w/2,h-0.35,0),(w/2,h-0.35,0),(w/2,h-0.35,-der),(-w/2,h-0.35,-der))]); yog(ekle(bm,GRI,duz=True,eksen=0),0.15)
    if cati:
        with yogun(0.4): cati_ustu(w,h-0.35,der-1.5,rn)
# ================================================================== binalar
def radyocu(x,w,y0,y1,kim=904):
    """radyo-televizyon tamircisi: raflarda eski cihazlar, biri açık kalmış (mavi ışık), tezgâhta masa lambası"""
    rn = random.Random(61); D = 2.0; CEV = [S.z.ahsap(c,0.4) for c in ("5a3218","7a4a24","3a2416")]; EKR = S.z.duz("1a2224",0.08,gur=0.05,kir=0.1,kab=0.)
    def tv(p,b,acik=False,a=0.):
        with ic(p,(0,a,0)):
            kutu((b,b*0.74,b*0.55),(0,b*0.37+0.03,0),rn.choice(CEV),pah=0.02,seg=2); o = kutu((b*0.66,b*0.54,0.03),(-b*0.12,b*0.38+0.03,b*0.275),EKR,pah=0.045,seg=3); (yak(o,kim,hx("8fb4ff"),5.5) if acik else None); k1((b*0.17,b*0.56,0.012),(b*0.36,b*0.38+0.03,b*0.277),ALU,pah=0.004); [silindir(0.018,0.025,(b*0.36,b*(0.20+0.16*q)+0.05,b*0.295),KRM,(90,0,0),10,0) for q in range(3)]; [boru([(0,b*0.77,-0.05),(s_*b*0.35,b*1.25,-0.08)],0.003,KRM,4,False) for s_ in (-1,1)]
            if acik: lamba_koy(kim,(-b*0.12,b*0.42,b*0.45),"86aaff",9.,0.14)
    def radyo(p,b,a=0.):
        with ic(p,(0,a,0)): kutu((b,b*0.55,b*0.38),(0,b*0.28,0),rn.choice(CEV),pah=0.03,seg=3); k1((b*0.52,b*0.36,0.01),(-b*0.18,b*0.30,b*0.19),S.z.bez("b89a5a",per=0.8),pah=0.004); k1((b*0.30,b*0.20,0.01),(b*0.28,b*0.36,b*0.19),AMP,pah=0.003); [silindir(0.022,0.03,(b*(0.18+0.2*q),b*0.12,b*0.2),PRC,(90,0,0),12,0) for q in range(2)]
    with ic((x,0,-0.10)):
        vitrin_kasa(w,y0,y1,(-w/2+0.03,-w/6,w/6,w/2-0.03),AHK)
        with yogun(0.6):
            kutu_ic(w+0.4,0.05,3.05,-0.10,-D,DV["yesil"],DV["beyaz"],S.z.ahsap("6a4a30",0.6))
            for i in range(4): k1((w+0.3,0.025,0.36),(0,0.62+0.55*i,-D+0.20),AHS,pah=0); [(tv if rn.random() < 0.45 else radyo)((-w/2+0.25+0.52*j+rn.uniform(-.03,.03),0.632+0.55*i,-D+0.22),rn.uniform(0.36,0.46),a=rn.uniform(-10,10)) for j in range(7) if rn.random() < 0.85]
            k1((w*0.94,0.05,0.62),(0,y0+0.06,-0.40),AHS); tv((-0.95,y0+0.085,-0.42),0.62,True,8); radyo((-0.25,y0+0.085,-0.36),0.50,-6); tv((0.45,y0+0.085,-0.44),0.55,a=-4); radyo((1.12,y0+0.085,-0.36),0.44,9); radyo((-0.25,y0+0.085+0.275,-0.38),0.38,4)
            k1((1.2,0.9,0.5),(0.7,0.47,-1.35),AHS,pah=0.01); boru([(0.95,0.92,-1.4),(0.95,1.22,-1.45),(0.80,1.42,-1.30)],0.012,KRM,6); torna([(0.02,0.06),(0.035,0.05),(0.095,-0.03),(0.09,-0.03),(0.02,0.04)],(0.77,1.40,-1.26),S.z.boyali("a8382a",0.3,0.4),(25,0,20),18); ampul((0.76,1.375,-1.25),kim,"ffb25a",0.8)
def bina1(ad="bina1",w=12.4,kat=4,b=False):
    """70'ler apartmanı, cam mozaik; çıkma katlar; zeminde hırdavat (kepenk), BAKKAL (açık), terzi"""
    grup(ad); rn = random.Random(71); H0 = 3.5; HK = 2.95; h = H0+kat*HK+0.7; gv = S.z.siva("9a7a62") if b else S.z.siva("b09c70",1.0,0.020); bt = S.z.siva("807b70") if b else S.z.siva("938a76"); C = 0.55; ts = S.z.tas("8e8778")
    d0 = [(-5.7,-2.35,0.,2.75),(-1.95,1.35,0.42,2.75),(1.75,2.95,0.,2.6),(3.3,5.8,0.,2.75)]
    with yogun(1.25):
        cephe(w,0,H0-0.1,d0,ts); kepenk(-4.025,3.35,2.75,"6a3a34" if b else "46606a",afis=1 if b else 0,yazi_=None if b else ("AYŞE + MURAT",0.42,1.56,0.225,"cfd8d2",4)); kepenk(4.55,2.5,2.75,"5d6a72" if b else "6e5a3c",afis=2 if b else 1)
        if b: radyocu(-0.3,3.3,0.42,2.75); tabela("RADYO TAMİRİ",-0.3,3.05,3.4,0.48,"17323e","ffe2a4",0.32,kim=965,tip="kutu")
        else: bakkal(-0.3,3.3,0.42,2.75); tabela("BAKKAL",-0.3,3.05,3.6,0.50,"7a1a16","f6e7b8",0.38,kim=960,kol=0.085); tente(-0.3,2.78,3.6,1.15,"8a2a24","d9cfb6",24)
        if not b:
            with ic((-4.95,1.78,-0.072),(0,0,-3)): afis_(random.Random(5),0.42,0.58)
        kapi(2.35,1.2,2.6,tip=1); k1((1.5,0.13,0.45),(2.35,0.065,0.15),MERM,pah=0.01); zil(3.12,1.45)
        tabela("NALBUR" if b else "SAATÇİ",4.55,3.05,2.4,0.46,"4a2a14" if b else "18294a","f4e6c4" if b else "ffe6bc",0.32,True,962 if b else 964,tip="sac" if b else "kutu",kol=0.085); [lamba_koy(962,(-4.025+q,2.60,0.42),"ffcf8e",8.,0.12) for q in ((-1.15,1.15) if not b else ())]; tabela("PASTANE" if b else "HIRDAVAT",-4.025,3.05,3.3,0.46,"7a1c3a" if b else "16402c","ffd9c4" if b else "f6e08c",0.33,True,964 if b else 962,tip="kutu" if b else "sac",kol=0.085)
    if not b:
        with yogun(1.1): meyve(-1.35,0.0,0.62)
        k1((0.42,H0+0.2,0.05),(-6.24,H0/2+0.1,-0.10),ts,pah=0)      # iki binanın arasındaki aralık
        with ic((0,0,C)):      # cephe boyunca kablo demeti, kroşeler, dağıtım kutusu, kopuk sarkan uç
            KB = [(-6.1,3.72),(-4.9,3.70),(-3.2,3.74),(-1.9,3.71),(-0.1,3.73),(1.6,3.70),(3.1,3.74),(4.8,3.71),(6.1,3.73)]
            for (xa,ya),(xb,yb) in zip(KB,KB[1:]): [kablo((xa,ya+d,0.03+0.008*e),(xb,yb+d,0.03+0.008*e),q,rr,7) for d,e,q,rr in ((0.,0,0.035,0.010),(0.022,1,0.055,0.007),(-0.018,2,0.075,0.006))]; k1((0.022,0.07,0.035),(xa,ya,0.018),DEM,pah=0.004)
            kutu((0.26,0.34,0.11),(0.42,3.98,0.055),GRI,pah=0.015); k1((0.20,0.006,0.004),(0.42,3.90,0.112),SIY,pah=0); boru([(0.42,3.82,0.05),(0.42,3.74,0.04)],0.012,KAUCUK,6,False); boru([(-1.9,3.71,0.04),(-1.86,3.45,0.07),(-1.93,3.28,0.05),(-1.84,3.20,0.06)],0.006,KAUCUK,5)
            LX, LY = -5.72, 5.62      # birinci kat balkonunda yanan duvar lambası: sıvada ışık havuzu
            k1((0.09,0.14,0.03),(LX,LY-0.02,0.015),DEM,pah=0.008); boru([(LX,LY,0.02),(LX,LY+0.05,0.10),(LX,LY+0.02,0.14)],0.010,DEM,7); torna([(0.03,0.06),(0.06,0.05),(0.115,0.0),(0.112,-0.004),(0.03,0.04)],(LX,LY+0.0,0.14),S.z.boyali("2f5a44",0.35,0.5),n=20); o = kure(0.045,(LX,LY-0.025,0.14),AMP,n=12); yak(o,966,hx("ffc478"),9.); lamba_koy(966,(LX,LY-0.03,0.15),"ffb45e",12.,0.08)
    k1((w,0.16,C),(0,H0-0.02,C/2),bt,pah=0.01)
    with ic((0,0,C)):
        dl = []; bal = [(-4.35,2.9),(4.35,2.9)]
        for k in range(kat):
            y = H0+k*HK
            for x in (-1.35,1.35): dl.append((x-0.8,x+0.8,y+0.95,y+2.4))
            for x,_ in bal: dl.append((x-1.2,x+1.2,y+0.12,y+2.4))
        cephe(w,H0,h,dl,gv,kal=0.2); yan(w,H0,h,C,gv,k=1.)
        for k in range(kat):
            y = H0+k*HK; k1((w+0.05,0.10,0.07),(0,y+0.0,0.03),bt,pah=0.01)
            for i,x in enumerate((-1.35,1.35)): pencere(x,y+1.675,1.6,1.45,k*4+i+2,kan=3 if (k+i)%3 else 2,kal=0.2,**({"tip":("kitap","salon")[i],"duv":"krem","tul":False,"prd":("yesil","bordo")[i]} if k == 0 and not b else {}))
            for i,(x,bw) in enumerate(bal):
                cr = PVC if (k+i)%2 else AHC; kim = k*4+i*3+1; pencere(x-0.45,y+1.26,1.5,2.28,kim,cer=cr,kan=2,denizlik=False,ust=True,tip="yok"); pencere(x+0.75,y+1.26,0.9,2.28,kim,cer=cr,kan=1,denizlik=False,tip="yok"); oda(x,y+1.26,2.4,2.28,kim,("salon","tv","kitap","salon","yatak")[(k*2+i)%5],-0.2,der=1.5,**({"duv":"hardal","tul":True} if k == 0 and not b else {}))
                balkon(x,y+0.09,bw,0.95,DEM,tip=(k+i)%2,dolu=gv if (k%2 == 0) else None)
                if (k*2+i)%3 == 0: [saksi(x-0.9+j*0.42,y+0.12,0.72,0.9) for j in range(3)]
                if (k,i) in (((0,1),(2,0)) if b else ((1,0),(2,1))): camasir((x,y+2.05,0.80),2.4,rn)
        for x,y in ((0.0,H0+HK+0.75),(0.0,H0+2*HK+0.75)): klima(x,y,-2.2)
        canak(-3.2,H0+3*HK+1.2,0.92,25); canak(5.2,H0+HK+1.25,0.92,40); sacak(w,h-0.05,bt,0.42); inis(-6.05,H0,h-0.3)
        boru([(0.0,h-0.5,0.02),(0.03,H0+6,0.02),(-0.02,H0+3,0.02),(0.02,H0+0.1,0.02)],0.012,KAUCUK,5); boru([(0.09,h-0.5,0.02),(0.07,H0+5,0.02),(0.11,H0+0.1,0.02)],0.008,KAUCUK,5)
    govde2(w,h,9,rn); inis(-6.05,0,H0)
MYV = {k:S.z.duz(v,0.32,gur=0.18,kir=0.4,kab=0.001,ol=40.) for k,v in {"portakal":"d8761c","domates":"b32a1a","limon":"d6b52a","elma":"6f9a34","patates":"8a6a42","sogan":"a8642e"}.items()}
def meyve(x,y,z):
    """dükkân önü: kasalarda gerçek meyve, tabure, çay bardağı, süpürge"""
    rn = random.Random(9)
    with ic((x,y,z)):
        for i,(q,ne,a,yk) in enumerate((( -0.62,"portakal",5,0),(-0.02,"domates",-4,0),(-0.32,"elma",2,1),(2.35,"patates",6,0),(2.95,"sogan",-7,0),(2.62,"limon",3,1))):
            with ic((q,yk*0.235,-0.02-0.03*yk),(0,a,0)):
                for yy in (0.03,0.11,0.19): [k1((0.52,0.055,0.012),(0,yy,s*0.17),AHC) for s in (-1,1)]; [k1((0.012,0.055,0.33),(s*0.255,yy,0),AHC) for s in (-1,1)]
                [k1((0.03,0.22,0.03),(a_*0.24,0.11,b_*0.15),AHC) for a_ in (-1,1) for b_ in (-1,1)]; k1((0.5,0.01,0.33),(0,0.01,0),AHC)
                r = {"portakal":0.040,"domates":0.036,"limon":0.030,"elma":0.036,"patates":0.038,"sogan":0.036}[ne]
                if yk == 0 and i in (0,1,3,4): pass
                for a1 in range(5):
                    for b1 in range(3): kure(r*rn.uniform(1.08,1.28),(-0.19+a1*0.095+rn.uniform(-.012,.012),0.17+rn.uniform(0,0.03)+(0.035 if 0 < a1 < 4 and b1 == 1 else 0),-0.10+b1*0.10+rn.uniform(-.012,.012)),MYV[ne],n=8,s=(1,0.92,1) if ne != "limon" else (1.25,0.9,0.9))
        with ic((1.14,0,0.06)): torna([(0,0.40),(0.15,0.40),(0.16,0.415),(0.15,0.43),(0,0.43)],(0,0,0),AHS,n=20); [boru([(math.cos(a)*0.11,0.40,math.sin(a)*0.11),(math.cos(a)*0.16,0.0,math.sin(a)*0.16)],0.013,AHS,6,False) for a in (0.7,2.3,3.9,5.5)]; torna([(0,0),(0.045,0),(0.055,0.008),(0.05,0.010),(0,0.004)],(0,0.43,0),BYZ,n=18); torna([(0,0.008),(0.020,0.008),(0.024,0.03),(0.019,0.05),(0.024,0.085),(0.022,0.085),(0.017,0.05),(0,0.045)],(0,0.43,0),SISE[1],n=14)
def bina2(ad="bina2",w=9.0,renk="6e3b2a",sol="berber"):
    """üç katlı ahşap ev: cumba, giyotin pencere; zeminde berber"""
    grup(ad); rn = random.Random(12); th = S.z.tahta(renk); sv = S.z.ahsap("94886c",0.6); H0 = 3.4; HK = 3.1; h = H0+2*HK+0.5; dl = [(-3.9,-1.2,0.,2.6),(-0.45,0.75,0.,2.7),(1.5,2.6,0.95,2.6),(3.0,4.1,0.95,2.6)]; ts = S.z.tas("7c766a")
    with yogun(1.2):
        cephe(w,0,H0,dl,S.z.siva("9a8468")); k1((w+0.06,0.45,0.05),(0,0.225,0.02),ts,pah=0.01) if False else [k1((b-a,0.45,0.05),((a+b)/2,0.225,0.02),ts,pah=0.01) for a,b in ((-4.53,-3.9),(-1.2,-0.55),(0.85,4.53))]
        kepenk(-2.55,2.7,2.6,"5c3a34",afis=1); tabela("BERBER" if sol == "berber" else "TERZİ",-3.05,2.94,1.90,0.46,"17344a" if sol == "berber" else "4e1a12","fff4da",0.33 if sol == "berber" else 0.40,True,961,kol=0.085)
        if sol == "berber":
          with ic((-4.18,1.95,0.06)):      # berber direği: sarmal şerit
            k1((0.05,0.05,0.12),(0,0.42,-0.01),DEM); k1((0.05,0.05,0.12),(0,-0.42,-0.01),DEM); BY = S.z.duz("e8e2d4",0.3); [sarmal(0.066,0.018,0.66,2.2,(0,0,0.10),S.z.duz(c,0.3),6,18) for c in ("a3231d",)]; silindir(0.070,0.70,(0,0,0.10),BY,n=20); [torna([(0,0),(0.09,0),(0.09,0.03),(0.05,0.06),(0,0.07)],(0,s*0.35,0.10),KRM,(0 if s > 0 else 180,0,0),18) for s in (-1,1)]
        kh = S.z.ahsap("4a2f1f",0.55)
        with ic((0.15,0,-0.12)):
            [k1((0.56,2.1,0.05),(s*0.29,1.05,0),kh) for s in (-1,1)]; [k1((0.38,p,0.02),(s*0.29,q,0.03),kh,pah=0.008) for s in (-1,1) for p,q in ((0.6,0.45),(0.85,1.5))]; k1((1.24,2.72,0.02),(0,1.36,-0.045),KARA,pah=0); merdiven(1.14,2.67,950,2.17); cam(1.14,0.5,(0,2.42,0.0)); [k1((0.03,0.5,0.03),(-0.4+i*0.2,2.42,0.02),DEM,pah=0) for i in range(5)]; torna([(0.03,0),(0.035,0.02),(0.02,0.035),(0,0.04)],(0.06,1.05,0.03),S.z.metal("c69a48",0.25),(90,0,0),16); torna([(0.05,0),(0.055,0.012),(0.03,0.02),(0,0.02)],(-0.29,1.55,0.045),PRC,(90,0,0),16)
        [k1((0.12,2.85,0.08),(0.15+s*0.66,1.42,0.03),sv,pah=0.01) for s in (-1,1)]; k1((1.6,0.16,0.16),(0.15,2.86,0.06),sv,pah=0.02); [k1((1.9-0.25*i,0.15,0.62-0.28*i),(0.15,0.075+0.15*i,0.31-0.14*i),ts,pah=0.012) for i in range(2)]
        with ic((0.15,3.10,0.0)): torna([(0.045,0),(0.05,0.01),(0.03,0.025),(0,0.025)],(0,0.02,0.0),DEM,(90,0,0),16); boru([(0,0.02,0.02),(0,0.075,0.09),(0,0.085,0.20),(0,0.03,0.255)],0.009,DEM,7); torna([(0.018,0.05),(0.03,0.035),(0.095,-0.012),(0.105,-0.035),(0.10,-0.035),(0.03,0.022)],(0,0.01,0.262),S.z.boyali("2c3a34",0.4,0.8),(8,0,0),20); ampul((0,-0.035,0.262),957,"ffb45e",5.0,isi=2.3)      # kapı lambası
        for x in (2.05,3.55): pencere(x,1.775,1.1,1.65,17 if x < 3 else 0,sv,1,ust=True,tip="yatak",der=0.8); [k1((0.018,1.6,0.018),(x-0.45+i*0.15,1.775,0.02),DEM,pah=0) for i in range(7)]; [k1((1.05,0.025,0.02),(x,1.775+q,0.02),DEM,pah=0) for q in (-0.7,0.,0.7)]
        with ic((1.0,1.35,0.0)): afis_(rn,0.36,0.50)
        zil(1.02,1.95) if False else None; sayac(-0.85,1.55,"8f8a78")
    cw, cc = 4.2, 0.95; ust = []
    for k in range(2):
        for x in (-3.55,-2.65,2.65,3.55): ust.append((x-0.36,x+0.36,H0+k*HK+0.75,H0+k*HK+2.45))
    cephe(w,H0,h,ust+[(-cw/2+0.06,cw/2-0.06,H0+0.12,H0+2*HK-0.20)],th,kal=0.14); k1((w+0.10,0.20,0.10),(0,H0,0.04),sv,pah=0.02)
    def giyotin(x,y,kim,z0=0.,tip=None,on=0.):
        pencere(x,y,0.72,1.7,kim,sv,1,denizlik=False,z0=z0+0.02,tip=tip,W=0.88,der=0.9 if z0 == 0 else 1.6,kal=0.16); k1((0.66,0.05,0.05),(x,y,z0-0.07),sv); k1((0.025,1.6,0.03),(x,y,z0-0.075),sv)
        for s in (-1,1): k1((0.11,1.9-on,0.045),(x+s*0.42,y,z0+0.018+on),sv,pah=0.008)
        k1((1.02,0.12+on,0.09),(x,y+0.96,z0+0.03+on),sv,pah=0.015); k1((0.98,0.07+on,0.12),(x,y-0.93,z0+0.04+on),sv,pah=0.015)
    for k in range(2):
        if k == 1: kisi((2.78,H0+k*HK+0.36,-0.44),42,kaz="4a2a2e",ten="8a5a40")      # aydınlık mutfak penceresinde çay içen biri
        for i,x in enumerate((-3.55,-2.65,2.65,3.55)): giyotin(x,H0+k*HK+1.6,k*8+i+1,0.,("salon","salon","mutfak","yatak")[i],0.006*(i%2))
        k1((w+0.08,0.18,0.08),(0,H0+(k+1)*HK,0.03),sv,pah=0.02)
    y0, y1 = H0+0.05, H0+2*HK-0.05; dc = [(x-0.36,x+0.36,H0+k*HK+0.75,H0+k*HK+2.45) for k in range(2) for x in (-1.45,-0.49,0.49,1.45)]
    with ic((0,0,cc)):
        cephe(cw,y0,y1,dc,th,kal=0.14); yan(cw,y0,y1,cc,th,k=1.)
        for k in range(2):
            for i,x in enumerate((-1.45,-0.49,0.49,1.45)): pencere(x,H0+k*HK+1.6,0.72,1.7,k*8+5,sv,1,denizlik=False,z0=0.02,tip="yok"); k1((0.66,0.05,0.05),(x,H0+k*HK+1.6,-0.07),sv); k1((0.025,1.6,0.03),(x,H0+k*HK+1.6,-0.075),sv); [k1((0.11,1.9,0.045),(x+s*0.42,H0+k*HK+1.6,0.018),sv,pah=0.008) for s in (-1,1)]; k1((1.02,0.12+0.005*(i%2),0.09),(x,H0+k*HK+2.56,0.03+0.005*(i%2)),sv,pah=0.015); k1((0.98,0.07+0.005*(i%2),0.12),(x,H0+k*HK+0.67,0.04+0.005*(i%2)),sv,pah=0.015)
            # cumbanın içi tek geniş oda: her pencerede ayrı perde
            with ic((0,0,-0.14)), yogun(0.5):
                yy = H0+k*HK; kutu_ic(cw-0.1,yy+0.12,yy+HK-0.25,0.,-2.2,DV["gul" if k else "krem"],DV["beyaz"],AHS); avize(0.55,yy+2.30,-1.05,k*8+5,"ffb066",1.7,1); kutu((1.1,1.9,0.4),(-1.2,yy+1.05,-1.95),AHK,pah=0.02,seg=1); kutu((0.6,0.45,0.02),(0.5,yy+1.9,-2.17),PRC,pah=0.01,seg=1); kutu((0.5,0.36,0.02),(0.5,yy+1.9,-2.16),DV["mavi"],pah=0,seg=1); kutu((1.5,0.55,0.5),(0.2,yy+0.62,-0.45),S.z.bez("6a3a34"),pah=0.10,seg=3)
                for i,x in enumerate((-1.45,-0.49,0.49,1.45)): perde(x-0.40,x-0.36+0.72*(0.42 if i%2 else 0.30),yy+0.66,yy+2.55,-0.05,PRD["bordo" if k else "krem"],0.45); perde(x+0.36-0.72*(0.26 if i%2 else 0.42),x+0.40,yy+0.66,yy+2.55,-0.05,PRD["bordo" if k else "krem"],0.45); (perde(x-0.2,x+0.36,yy+0.66,yy+2.55,-0.10,TUL,0.75,0.02,16.) if i in (0,3) else None); (saksi(x+0.05,yy+0.70,-0.16,0.62) if (k+i)%3 == 0 else None)
            k1((cw+0.10,0.16,0.10),(0,H0+(k+1)*HK-0.10,0.03),sv,pah=0.02)
        [k1((0.12,y1-y0,0.12),(s*cw/2,(y0+y1)/2,-0.02),sv,pah=0.012) for s in (-1,1)]; k1((cw+0.14,0.22,0.12),(0,y0+0.04,0.02),sv,pah=0.02)
    k1((cw,0.06,cc),(0,y0-0.02,cc/2),th,pah=0.); k1((cw+0.5,0.10,cc+0.35),(0,y1+0.10,cc/2+0.05),sv,pah=0.02)
    for q in (-1.78,0.75,1.95):   # eliböğründe: tabelayı kesmez
        with ic((q,y0,0)): boru([(0,-0.72,0.03),(0,-0.60,0.26),(0,-0.30,0.60),(0,-0.06,0.86)],0.050,sv,8); k1((0.12,0.72,0.05),(0,-0.40,0.02),sv,pah=0.01)
    k1((w+0.9,0.10,1.0),(0,h-0.05,0.25),sv,pah=0.02); [k1((0.07,0.12,0.75),(-w/2+0.3+i*0.6,h-0.16,0.36),sv) for i in range(int(w/0.6)+1)]; silindir(0.075,w+0.9,(0,h+0.02,0.80),SAC,(0,0,90),12)
    # kiremit çatı: gerçek sıralar
    KR_ = S.z.duz("7a3f2c",0.75,gur=0.25,ol=30.,kab=0.003)
    with yogun(0.6):
        bm = bmesh.new(); n = 46; m = 12; P = [[bm.verts.new((-w/2-0.45+(w+0.9)*i/n,h+1.9*j/m+0.035*abs(math.sin(i*math.pi/2+0.4))+0.03*(j%2),0.85-4.35*j/m)) for i in range(n+1)] for j in range(m+1)]
        for j in range(m):
            for i in range(n): bm.faces.new((P[j][i],P[j][i+1],P[j+1][i+1],P[j+1][i]))
        ekle(bm,KR_,eksen=0,ad="cati"); k1((0.5,1.6,0.5),(w*0.28,h+1.5,-2.4),S.z.siva("8d8272")); [silindir(0.08,0.35,(w*0.28+a*0.12,h+2.45,-2.4),KR_,n=12) for a in (-1,1)]
    yan(w,0,h,9,th); inis(w/2-0.12,0,h-0.05); kablo((-4.3,H0-0.15,0.06),(4.3,H0-0.12,0.06),0.05); canak(3.9,H0+HK+0.55,0.35,35)
def apartman_siva(ad,w=11.2,kat=5,renk="b08a4e",dukkan="eczane",tohum=33,sure="938b76"):
    grup(ad); rn = random.Random(tohum); H0 = 3.4; HK = 2.85; h = H0+kat*HK+0.75; gv = S.z.siva(renk); bt = S.z.siva(sure); d0 = [(-5.2,-2.6,0.,2.6),(-2.2,-1.1,0.,2.5),(-0.7,5.2,0.35,2.75)]
    if dukkan != "eczane": d0 = [(-5.2,-1.75,0.35,2.6),(-1.3,-0.2,0.,2.5),(0.25,2.75,0.,2.65),(3.1,5.3,0.,2.65)]
    with yogun(1.2):
        cephe(w,0,H0,d0,S.z.tas("9a8f7c"))
        if dukkan == "eczane":
            kepenk(-3.9,2.6,2.6,"5a5348",afis=2); tabela("KUNDURACI",-3.9,2.98,2.6,0.44,"3a2418","f0dcae",0.27,True,964); kapi(-1.65,1.1,2.5,renk="3b2a20"); eczane(2.25,5.9,0.35,2.75); k1((5.9,0.58,0.16),(2.25,3.05,0.08),ALU,pah=0.012); bm = bmesh.new(); V = [[bm.verts.new((2.25-2.89+5.78*i/54,3.05-0.235+0.47*j/8,0.168)) for i in range(55)] for j in range(9)]; [bm.faces.new((V[j][i],V[j][i+1],V[j+1][i+1],V[j+1][i])) for j in range(8) for i in range(54)]; o = ekle(bm,AMP,eksen=0,ad="pleksi"); yakd(o,970,hx("fff0dc"),0.85,ampullu(2.25,3.05,5.78,0.47)); o = yazi("ECZANE",(1.258,3.018,0.1695),0.46,AMP,0.001,font="WorkSans-Bold.ttf"); yakd(o,970,hx("ffc8a8"),0.85,lambda v: 0.42*ampullu(2.25,3.05,5.78,0.47)(v)); o = yazi("ECZANE",(1.25,3.03,0.176),0.46,S.z.duz("a80e10",0.4),0.012,font="WorkSans-Bold.ttf"); yak(o,970,hx("ff2414"),0.12)
            with ic((5.35,3.35,0.0)): k1((0.05,0.05,0.7),(0,0.3,0.35),DEM); hac_()
        else:
            kiraathane(-3.475,3.45,0.35,2.6); tabela("KIRAATHANE",-3.475,2.98,3.4,0.46,"1f3b2c","f8ecc4",0.32,True,962); kapi(-0.75,1.1,2.5,renk="2a2f3a",tip=1); kepenk(1.5,2.5,2.65,"3f5a4a",afis=1,yazi_=("KİRALIK",0.1,1.7,0.24,"d8c8a0",-3)); tabela("MANAV",1.5,3.0,2.5,0.44,"6a4a12","f8edc8",0.32,True,964); kepenk(4.2,2.2,2.65,"6a6f78",afis=2); tabela("ÇİLİNGİR",4.2,3.0,2.2,0.44,"22262c","e8d9a0",0.28,True,964)
            with ic((0.6,0,0.42)): kasalar((0,0,0),((0,0,4),(0.60,0.03,-5))); 
        zil(-1.0 if dukkan == "eczane" else -0.08,1.45) if dukkan == "eczane" else sayac(2.92-0.0,1.3) if False else None
    dl = []; xs = (-4.2,-1.5,1.5,4.2)
    for k in range(kat):
        for i,x in enumerate(xs): y = H0+k*HK; dl.append((x-0.65,x+0.65,y+0.95,y+2.35) if i in (0,3) else (x-0.7,x+0.7,y+0.12,y+2.35))
    cephe(w,H0,h,dl,gv)
    for k in range(kat):
        y = H0+k*HK; k1((w+0.08,0.14,0.08),(0,y+0.02,0.03),bt,pah=0.015)
        for i,x in enumerate(xs):
            kim = k*4+i+1; t_ = ODA_T[(k*3+i*2+tohum)%5]
            if i in (0,3):
                pencere(x,y+1.65,1.3,1.4,kim,AHC if (k+i)%3 == 0 else PVC,2,tip=t_); [k1((0.10,1.62,0.05),(x+s*0.71,y+1.66,0.02),bt,pah=0.01) for s in (-1,1)]; k1((1.66,0.13,0.10),(x,y+2.47,0.04),bt,pah=0.02)
                if (k*3+i+tohum)%4 == 1: klima(x+(1.15 if i == 0 else -1.15),y+0.55,-1.6)
                if (k+i+tohum)%4 == 0: [saksi(x-0.35+j*0.36,y+0.97,0.10,0.7) for j in range(2)]
            else:
                pencere(x,y+1.235,1.4,2.23,kim,PVC if k%2 else AHC,2,denizlik=False,ust=True,tip=t_)
                if (k+i+tohum)%2 == 1: 
                    balkon(x,y+0.12,2.1,0.85,DEM,tip=1)
                    if (k+tohum)%3 == 0: camasir((x,y+2.05,0.72),1.8,rn)
                    elif (k+tohum)%3 == 1: [saksi(x-0.75+j*0.36,y+0.155,0.62,0.85) for j in range(2+(i%2))]
                else: balkon(x,y+0.12,1.7,0.30,DEM)
    [canak(x,H0+k*HK+0.7,0.25,a) for x,k,a in ((-2.9,2,30),(2.9,min(4,kat-1),45),(0.1,3,20))]; sacak(w,h-0.05,bt,0.5,0.2); inis(5.45,0,h-0.3); inis(-5.45,0,h-0.3); govde2(w,h,9,rn)
    boru([(0.0,h-0.5,0.02),(0.04,9,0.02),(-0.02,6,0.02),(0.0,H0-0.1,0.02)],0.013,KAUCUK,5); kablo((-5.5,H0-0.12,0.07),(5.3,H0-0.12,0.07),0.05)
def bina4(ad="bina4",w=9.4,kat=4):
    """1930'lar taş/sıva apartman: yuvarlak köşeli orta çıkma, silmeler, kemerli sahaf vitrini (loş lamba), kapı, kapalı 'tuhafiye'"""
    grup(ad); rn = random.Random(55); H0 = 3.7; HK = 3.15; h = H0+kat*HK+0.8; gv = S.z.siva("8a948f"); bt = S.z.siva("9a937f"); ts = S.z.tas("a89c84"); d0 = [(-4.6,-1.9,0.45,2.9),(-1.15,0.15,0.,2.8),(0.95,4.5,0.,2.8)]
    with yogun(1.2):
        cephe(w,0,H0,d0,ts); k1((w+0.08,0.42,0.06),(0,0.21,0.02),S.z.tas("6f695e"),pah=0.012) if False else [k1((b-a,0.42,0.06),((a+b)/2,0.21,0.03),S.z.tas("6f695e"),pah=0.012) for a,b in ((-4.73,-1.22),(0.22,0.95),(4.5,4.73))]
        sahaf(-3.25,2.7,0.45,2.9); tabela("SAHAF",-3.25,3.22,2.6,0.44,"4a1a1a","f2cf7a",0.32,True,963,tip="oyma"); kapi(-0.5,1.3,2.8,renk="4a2a1c",tip=1); [k1((0.16,3.0,0.12),(-0.5+s*0.80,1.5,0.05),bt,pah=0.015) for s in (-1,1)]; k1((2.0,0.18,0.24),(-0.5,3.02,0.10),bt,pah=0.03); k1((1.7,0.14,0.45),(-0.5,0.07,0.18),MERM,pah=0.01)
        kepenk(2.725,3.55,2.8,"7a4a38",afis=3,yazi_=("ZAMAN GEÇER",0.2,0.75,0.24,"cfd8d0",3)); tabela("TUHAFİYE",2.725,3.22,3.4,0.44,"5a1f4a","ffe0d0",0.32,True,964,tip="kutu"); zil(0.55,1.5)
    dl = []; xs = (-3.9,3.9); 
    for k in range(kat):
        for x in xs: dl.append((x-0.55,x+0.55,H0+k*HK+0.95,H0+k*HK+2.65))
    dl += [(-2.05,2.05,H0+k*HK+0.18,H0+k*HK+HK-0.14) for k in range(kat)]
    cephe(w,H0,h,dl,gv)
    for k in range(kat):
        y = H0+k*HK; k1((w+0.10,0.16,0.10),(0,y+0.02,0.04),bt,pah=0.02); k1((w+0.05,0.05,0.06),(0,y+0.80,0.025),bt,pah=0.01)
        for i,x in enumerate(xs):
            pencere(x,y+1.80,1.1,1.7,k*4+i*3+1,AHC,2,ust=True,tip=ODA_T[(k*2+i*3)%5]); [k1((0.14,1.95,0.07),(x+s*0.64,y+1.82,0.03),bt,pah=0.015) for s in (-1,1)]; k1((1.60,0.16,0.14),(x,y+2.80,0.06),bt,pah=0.03); k1((0.30,0.24,0.08),(x,y+2.84,0.10),bt,pah=0.03)
            if (k+i)%2: [saksi(x-0.30+j*0.32,y+0.99,0.08,0.7) for j in range(2)]
        # yuvarlak çıkma: beş kırıklı gövde, üç pencere
        R_ = 0.95; yy0, yy1 = y+0.10, y+HK-0.02
        P = [(-2.35,0.0),(-2.35,0.55),(-2.18,0.85),(-1.85,1.0),(1.85,1.0),(2.18,0.85),(2.35,0.55),(2.35,0.0)]
        dc = [(-1.62,-0.62,y+0.95,y+2.65),(-0.45,0.45,y+0.95,y+2.65),(0.62,1.62,y+0.95,y+2.65)]
        with ic((0,0,1.0)): cephe(3.70,yy0,yy1,dc,gv,kal=0.16); [pencere(xx,y+1.80,ww,1.7,k*4+2,AHC,1 if ww < 0.95 else 2,denizlik=False,ust=True,tip="yok") for xx,ww in ((-1.12,1.0),(0,0.9),(1.12,1.0))]; k1((3.75,0.08,0.10),(0,y+0.90,0.04),MERM,pah=0.02); [k1((0.12,1.8,0.06),(q,y+1.80,0.025),bt,pah=0.012) for q in (-1.72,-0.535,0.535,1.72)]
        with ic((0,0,0.84)), yogun(0.5):
            kutu_ic(4.2,yy0+0.05,yy1-0.1,0.,-2.3,DV["hardal" if k%2 else "yesil"],DV["beyaz"],AHS); avize(-0.35,y+2.55,-1.15,k*4+2,"ffb066",1.7,k%2); kutu((1.3,1.9,0.4),(1.2,y+1.1,-2.05),AHK,pah=0.02,seg=1); kutu((0.7,0.5,0.03),(-0.6,y+1.95,-2.28),PRC,pah=0.01,seg=1); kutu((0.6,0.4,0.02),(-0.6,y+1.95,-2.26),DV["mavi"],pah=0,seg=1)
            for xx,ww in ((-1.12,1.0),(0,0.9),(1.12,1.0)): perde(xx-ww/2-0.05,xx-ww*0.18,y+0.85,y+2.75,-0.05,PRD[("kahve","yesil","bordo","krem")[k%4]],0.45); perde(xx+ww*0.24,xx+ww/2+0.05,y+0.85,y+2.75,-0.05,PRD[("kahve","yesil","bordo","krem")[k%4]],0.45); perde(xx-ww*0.2,xx+ww*0.3,y+0.85,y+2.75,-0.10,TUL,0.75,0.02,16.) if (k+int(xx))%2 else None
        for s in (-1,1):
            bm = bmesh.new(); pp = [(s*1.85,1.0),(s*2.02,0.975),(s*2.18,0.88),(s*2.29,0.74),(s*2.35,0.55),(s*2.35,0.0)]; A = [bm.verts.new((a,yy0,b)) for a,b in pp]; B = [bm.verts.new((a,yy1,b)) for a,b in pp]
            for i in range(len(pp)-1): bm.faces.new((A[i],A[i+1],B[i+1],B[i]) if s > 0 else (A[i+1],A[i],B[i],B[i+1]))
            ekle(bm,gv,eksen=0,ad="yuvar")
        for yy,c in ((y+0.02,0.08),(y+HK-0.10,0.05)):
            nk = [(-2.35-c,0.0),(-2.35-c,0.58),(-2.20-c*0.8,0.90+c*0.4),(-1.88,1.0+c),(1.88,1.0+c),(2.20+c*0.8,0.90+c*0.4),(2.35+c,0.58),(2.35+c,0.0)]; bm = bmesh.new(); A = [bm.verts.new((a,yy-0.09,b)) for a,b in nk]; B = [bm.verts.new((a,yy+0.09,b)) for a,b in nk]; bm.faces.new(A[::1]); bm.faces.new(B[::-1]); [bm.faces.new((A[i],A[(i+1)%8],B[(i+1)%8],B[i])) for i in range(8)]; bmesh.ops.recalc_face_normals(bm,faces=bm.faces); kit._pah(bm,0.015,2); ekle(bm,bt,eksen=0,ad="silme")
    for q in (-1.72,0.62): boru([(q,H0-0.75,0.06),(q,H0-0.55,0.35),(q,H0-0.18,0.80),(q,H0-0.05,0.92)],0.09,bt,10)
    korkuluk_ust(w,h,bt); inis(w/2-0.14,0,h-0.4); klima(-5.0+2.35,H0+HK+0.55,-1.8) if False else None; canak(4.6,H0+2*HK+0.6,0.25,35); sacak(w,h-0.75,bt,0.45,0.22); govde2(w,h,9,rn); kablo((-4.6,H0-0.12,0.10),(4.6,H0-0.14,0.10),0.05); zil(0.55,1.85)
def korkuluk_ust(w,h,bt):
    k1((w,0.12,0.18),(0,h+0.10,-0.05),bt,pah=0.02); [torna([(0.05,0),(0.07,0.04),(0.045,0.12),(0.075,0.26),(0.05,0.40),(0.065,0.46),(0.05,0.50)],(-w/2+0.25+i*(w-0.5)/22,h-0.42,-0.05),bt,n=10) for i in range(23)]
def cephe_garaj():
    """tamirhanenin bulunduğu apartman (z=0 → oyunda 3,2). Garajın iç duvarı z -0,2'de: kapının arkası sığ"""
    grup("cephe"); rn = random.Random(9); w = 8.4; H0 = 3.3; HK = 2.9; kat = 3; h = H0+kat*HK+0.7; gv = S.z.siva("7e8a86"); bt = S.z.siva("88816f"); ts = S.z.tas("8a8275"); d0 = [(-2.25,2.25,0.,2.5),(-3.85,-2.75,0.,2.45),(2.95,3.7,1.15,2.35)]
    with yogun(1.35):
        cephe(w,0,H0-0.05,d0,ts,kal=0.2)
        for s in (-1,1): k1((0.09,2.5,0.03),(s*2.295,1.25,0.015),DEM); k1((0.012,2.5,0.10),(s*2.244,1.25,-0.05),DEM); kutu((0.13,0.95,0.09),(s*2.42,0.475,0.045),S.z.serit(),pah=0.012)
        k1((4.68,0.11,0.035),(0,2.555,0.017),DEM)
        tabela("TAMİRHANE",0,2.985,3.3,0.50,"0f3034","f8ecc4",0.36,True,960,kol=0.05,kq=0.42)
        # boşlukların iç yüzü taş: garaj duvarının boyalı kenarı dışarıdan görünmesin
        for x0,x1,y0,y1 in ((-3.85,-2.75,0.,2.45),(2.95,3.70,1.15,2.35)): [k1((0.05,y1-y0,0.205),((x0 if s < 0 else x1)-s*0.025,(y0+y1)/2,-0.100),ts,pah=0) for s in (-1,1)]; k1((x1-x0,0.05,0.205),((x0+x1)/2,y1-0.025,-0.100),ts,pah=0); (k1((x1-x0,0.05,0.205),((x0+x1)/2,y0+0.025,-0.100),ts,pah=0) if y0 > 0 else None)
        k1((1.22,2.56,0.02),(-3.3,1.24,-0.186),KARA,pah=0); k1((0.90,1.32,0.02),(3.325,1.75,-0.196),KARA,pah=0)
        for s in (-1,1): k1((0.020,2.5,0.17),(s*2.246,1.25,-0.10),DEM,pah=0.003); k1((0.13,2.5,0.016),(s*2.185,1.25,-0.022),DEM,pah=0.003); k1((0.13,2.5,0.016),(s*2.185,1.25,-0.178),DEM,pah=0.003)
        kapi(-3.3,1.1,2.45); k1((1.10,0.10,0.42),(-3.36,0.05,0.16),S.z.tas("7e7462"),pah=0.02); zil(-2.58,1.45); k1((0.20,0.15,0.012),(-2.58,1.80,0.008),S.z.boyali("1d3f86",0.3,.6)); yazi("17",(-2.58,1.80,0.018),0.10,S.z.duz("f0ece0",0.4),0.004,font="ui_bold.ttf"); k1((0.03,2.45,0.10),(-2.765,1.225,-0.15),KARA,pah=0); k1((0.03,2.45,0.10),(-3.835,1.225,-0.15),KARA,pah=0)
        pencere(3.325,1.75,0.75,1.2,0,AHC,1,tip="yok"); o = duzlem(0.75,1.2,(3.325,1.75,-0.185),PRD["yesil"]); [k1((0.018,1.2,0.018),(3.05+i*0.11,1.75,0.02),DEM,pah=0) for i in range(6)]; k1((0.7,0.022,0.02),(3.325,1.75,0.022),DEM,pah=0); sayac(2.72+0.0,0.95) if False else None
        with ic((2.78,0.95,0)): k1((0.42,0.52,0.20),(0.07,-0.1,0.10),S.z.boyali("c9c2ae",0.45,1.2),pah=0.012); k1((0.30,0.02,0.01),(0.07,-0.02,0.205),KARA); (lambda sr: [boru([(0.0,0.16,0.10),(0.0,0.9,0.07),(0.0,1.86,0.06),(0.0,1.98,0.055),(0.0,2.02,0.02),(0.0,2.02,-0.03)],0.016,sr,8), torna([(0.018,0),(0.040,0),(0.040,0.006),(0.018,0.010)],(0.0,2.02,0.0),sr,(90,0,0),14)]+[k1((0.055,0.020,0.075),(0,q,0.035),DEM) for q in (0.55,1.30)])(S.z.boyali("c79a22",0.45,1.4))
        with ic((3.86,1.72,0.004)): afis_(random.Random(4),0.30,0.42)
        # kedi evi: karton, mama kabı
        with ic((3.35,0,0.32),(0,-8,0)):
            th_ = [S.z.ahsap(c,0.75) for c in ("7a5a38","6a4c30","84643e")]; ky = S.z.boyali("7a2c22",0.6,1.4); KU_ = S.z.duz("0a0806",0.9)      # tahta çakma kulübe: beşik çatı, kemerli kapı, içinde battaniye
            [k1((0.115,0.30+0.12*(1-abs(q)/0.24),0.016),(q*1.0,0.03+(0.30+0.12*(1-abs(q)/0.24))/2,-0.19),th_[0],pah=0.004) for q in (-0.18,-0.06,0.06,0.18)]
            for s in (-1,1): [k1((0.016,0.094,0.38),(s*0.232,0.08+0.098*i_,0),th_[(i_+s)%3],(0,0,s*1.2*i_),pah=0.004) for i_ in range(3)]; [k1((0.31,0.014,0.125),(s*0.140,0.415-0.004*i_,-0.175+0.118*i_),ky,(0,0,-s*27),pah=0.004) for i_ in range(4)]; k1((0.035,0.30,0.035),(s*0.222,0.17,0.185),th_[1],pah=0.006); k1((0.05,0.03,0.42),(s*0.19,0.015,0),th_[2],pah=0.006)
            bm = bmesh.new(); n_ = 14; ic_ = [(-0.085,0.05)]+[(-0.085*math.cos(math.pi*i_/n_),0.17+0.085*math.sin(math.pi*i_/n_)) for i_ in range(n_+1)]+[(0.085,0.05)]
            def dis_(a,b): u = max(-0.215,min(0.215,a*3.2)); return (u,0.03 if b <= 0.05 else 0.33+0.11*(1-abs(u)/0.215))
            DI = [(-0.215,0.03)]+[(-0.215+0.43*i_/n_,0.33+0.11*(1-abs(-0.215+0.43*i_/n_)/0.215)) for i_ in range(n_+1)]+[(0.215,0.03)]; A_ = [bm.verts.new((a,b,0.192)) for a,b in ic_]; B_ = [bm.verts.new((a,b,0.192)) for a,b in DI]; C_ = [bm.verts.new((a,b,0.176)) for a,b in ic_]
            for i_ in range(len(A_)-1): bm.faces.new((A_[i_+1],A_[i_],B_[i_],B_[i_+1])); bm.faces.new((A_[i_],A_[i_+1],C_[i_+1],C_[i_]))
            [f.normal_update() for f in bm.faces]; [f.normal_flip() for f in bm.faces if abs(f.normal.z) > 0.5 and f.normal.z < 0]; ekle(bm,th_[1],duz=True,eksen=1,ad="on"); k1((0.43,0.05,0.016),(0,0.045,0.184),th_[0],pah=0.004); k1((0.44,0.40,0.004),(0,0.23,-0.178),KU_,pah=0); [k1((0.004,0.30,0.36),(s*0.222,0.19,0),KU_,pah=0) for s in (-1,1)]
            kutu((0.36,0.06,0.30),(0,0.055,0.01),S.z.bez("8a4a56"),pah=0.025,seg=2); boru([(-0.075,0.075,0.165),(-0.02,0.088,0.196),(0.045,0.082,0.204),(0.075,0.070,0.190)],0.016,S.z.bez("8a4a56"),7); o_ = yazi("KEDİ EVİ",(0,0.302,0.194),0.050,S.z.duz("e8dcc0",0.6),0.002,font="ui_bold.ttf"); yog(o_,2.0)
            torna([(0,0),(0.07,0),(0.085,0.045),(0.078,0.045),(0.062,0.012),(0,0.012)],(0.40,0,0.16),S.z.duz("3f7fa8",0.3),n=20); torna([(0,0.030),(0.070,0.030)],(0.40,0,0.16),S.z.duz("4a3a2a",0.9),n=16)
    inis(4.05,0,h-0.3,SAC); kablo((-4.1,H0-0.08,0.06),(4.1,H0-0.05,0.06),0.06); kablo((-4.1,H0-0.14,0.07),(2.9,H0-0.16,0.07),0.09,0.006); k1((w+0.02,0.17,0.30),(0,H0-0.02,0.12),bt,pah=0.02)
    dl = []; xs = (-2.9,0.0,2.9)
    for k in range(kat):
        for x in xs: y = H0+k*HK; dl.append((x-0.7,x+0.7,y+0.95,y+2.35) if x else (x-1.0,x+1.0,y+0.12,y+2.35))
    cephe(w,H0,h,dl,gv)
    for k in range(kat):
        y = H0+k*HK
        for i,x in enumerate(xs):
            kim = k*4+i+1; t_ = (("salon","kitap","mutfak"),("tv","salon","yatak"),("salon","tv","salon"))[k][i]
            if x: pencere(x,y+1.65,1.4,1.4,kim,AHC if k%2 else PVC,2,tip=t_); [k1((0.12,1.6,0.05),(x+s*0.77,y+1.65,0.02),bt,pah=0.01) for s in (-1,1)]; k1((1.8,0.14,0.10),(x,y+2.46,0.04),bt,pah=0.02)
            else: pencere(x,y+1.235,2.0,2.23,kim,PVC,2,denizlik=False,ust=True,tip=t_); balkon(x,y+0.12,2.7,1.0,DEM,tip=1)
        k1((w+0.05,0.12,0.07),(0,y+HK-0.02,0.03),bt,pah=0.01)
    klima(2.62,H0+0.46,-0.4); [saksi(-1.05+j*0.4,H0+0.155,0.80,0.95) for j in range(3)]; saksi(-3.2,H0+0.97,0.10,0.7); saksi(-2.8,H0+0.97,0.10,0.75); canak(1.05,H0+HK+1.15,1.0,30); camasir((0,H0+HK+2.02,0.9),2.3,rn)
    sacak(w,h-0.05,bt,0.45); yan(w,0,h,8,S.z.siva("8d877a")); govde2(w,h,8,rn) if False else None
    bm = bmesh.new(); bm.faces.new([bm.verts.new(q) for q in ((-w/2,h-0.35,0),(w/2,h-0.35,0),(w/2,h-0.35,-8),(-w/2,h-0.35,-8))]); yog(ekle(bm,GRI,duz=True,eksen=0),0.15)
    with yogun(0.4): cati_ustu(w,h-0.35,6,rn)
S.BINA.update({"bina1":bina1,"bina2":bina2,"bina1b":lambda: bina1("bina1b",b=True),"bina2b":lambda: bina2("bina2b",renk="3d5a58",sol="terzi"),"bina3":lambda: apartman_siva("bina3"),"bina4":bina4,"bina5":lambda: apartman_siva("bina5",renk="8a5a44",dukkan="kahve",tohum=34,sure="8a826f"),"cephe":cephe_garaj})
