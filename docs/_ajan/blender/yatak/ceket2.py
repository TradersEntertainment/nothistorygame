# ceket2.py : ikiye katlanıp sandalyenin arkalığından atılmış takım ceketi → sim/ck_govde, ck_kol, kravat (+ck_* yama yerleri)
#   Sandalyenin yerel çerçevesi (dış yüz -z). Kalıp (u, v): u ceketin eni, v boyu; v=0 kayıtın tepesinde, v>0 dışa sarkan etek yanı.
#   u = -.150 ön kenar, u = +.135 yan kat; oradan ceketin sırtı alttan geri döner.
import sys, os; sys.path[0:0] = ["/root/is/blender/yatak", "/root/is/blender/garaj"]
from kumas import *
KY, KZ, RK = .0, -.2575, .0105      # kayıtın orta düzlemi, yarı kalınlığı
UF, EG = .135, .075                  # yan katın yeri, atılışın eğikliği (rad)
def ustten(x, v, kt):
    """kayıtın üstünden sarkan yol: kt = kayıta uzaklık (kat)"""
    r = RK+.0045+kt; y0 = tepe(max(-.17, min(.17, x)))-RK*.4; h = r*math.pi/2
    if abs(v) < h: a = v/r; return y0-RK+r*math.cos(a)+.002, KZ-r*math.sin(a)
    return y0-RK-(abs(v)-h)+.002, KZ-math.copysign(r, v)
def don(u, v): return u*math.cos(EG)-v*math.sin(EG), v*math.cos(EG)+u*math.sin(EG)*.0
def etek(A, F, tur=6, k=.5):
    """yalnız kenar çizgisi boyunca yumuşatır: serbest kenar tırtıklı kalmasın (keskin köşe korunur)"""
    e = {}
    for f in F:
        for a, b in zip(f, f[1:]+f[:1]): e[(a, b)] = 1
    ko = {}
    for a, b in e:
        if (b, a) not in e: ko.setdefault(a, []).append(b); ko.setdefault(b, []).append(a)
    ix = [i for i in ko if len(ko[i]) == 2]; n0 = np.array([ko[i][0] for i in ix]); n1 = np.array([ko[i][1] for i in ix]); A = A.copy(); kos = np.einsum('ij,ij->i', A[n0]-A[ix], A[n1]-A[ix])/np.maximum(np.linalg.norm(A[n0]-A[ix], axis=1)*np.linalg.norm(A[n1]-A[ix], axis=1), 1e-9); w = np.where(kos > -.3, .15, 1.)[:, None]
    for _ in range(tur): A[ix] += (((A[n0]+A[n1])/2-A[ix])*k*w)
    return A
def govde():
    temiz(); sandalye_carpan()
    # ön parça: ön kenar düz iner, etekte yuvarlanır; sırt parçası bir parmak uzundur
    ET, OM = .415, -.330; ub = UF+.225
    cok = [(-.150, OM), (.0, OM-.012), (UF, OM+.03), (UF+.11, OM), (ub, OM-.005), (ub, ET+.014), (UF+.10, ET+.018), (UF, ET+.012), (.05, ET+.006), (-.055, ET+.002)]+[(-.150+.075*(1-math.sin(math.radians(a))), ET-.075+.075*math.cos(math.radians(a))) for a in (12, 30, 48, 66, 82)]
    P, F, _ = kesim(cok, .0105); P = np.asarray(P); F = [tuple(int(i) for i in f if i >= 0) for f in F]; V = []
    rn = [( -.095, .030, .016), (-.020, .022, .010), (.055, .030, .015), (.118, .020, .010)]
    for u, v in P:
        # yan katta kumaş alta döner: üst kat (ön) dışta, alt kat (sırt) kayıta yakın
        R2 = .0060; s = u-UF
        if s <= 0: x_, kt = u, .0125
        elif s < math.pi*R2: a = s/R2; x_, kt = UF+R2*math.sin(a), .0065+R2*math.cos(a)
        else: x_, kt = UF-(s-math.pi*R2), .0005
        x, w = don(x_, v); y, z = ustten(x, w, kt)
        t = max(0., (abs(w)-.03)/.38); d = 0.
        for x0, e, g in rn: q = (x_-x0*(1+.25*t))/(e*(1+.5*t)); d += g*t**.7*math.exp(-q*q)
        d += .006*g_(x*8., w*4., 2.)*min(1., t*4); z += (-1 if w > 0 else 1)*d*(1. if s <= 0 else (.75 if s < math.pi*R2 else .55)); x *= 1-.050*min(1., t*2)*(1 if w > 0 else .6)
        V.append((x, y, z))
    V = np.array(V); R = np.stack([P[:, 0], P[:, 1]*0+.0, P[:, 1]], 1); pin = {i: .9 for i, (u, v) in enumerate(P) if abs(don(u if u <= UF else 2*UF-u, v)[1]) < .013}
    A = coz(V, F, R, int(os.environ.get("KR", 70)), pin, None, hava=3., kutle=.30, ger=50., kes=12., bukul=float(os.environ.get("BUK", 3.0)), kend=.0042, mes=.0035, sur=14., sonum=9., kalite=9, ad="ck_govde")
    kul = sorted({i for f in F for i in f}); m_ = {k: i for i, k in enumerate(kul)}; A = A[kul]; P = P[kul]; F = [tuple(m_[i] for i in f) for f in F]      # üçgensiz kalan köşe serbest düşüyordu
    A = etek(yumusat(etek(A, F, 8), F, 2, .35), F, 6); kaydet("ck_govde", A, F, [(u, -v, 0.) for u, v in P], P=P)
def kol():
    """boş kol: yassı boru, omuz ucu oturağın yanında kalır, gövdenin üstünden atlayıp dışa sarkar"""
    temiz(); sandalye_carpan(); A, F, _ = oku("ck_govde"); ag_c(A, F, kal=.003, ic=.006, sur=16.)
    n, m = 36, 74; uz = .700; v0 = -.170; V, L, pin = [], [], {}; vs = [v0+uz*j/m for j in range(m+1)]
    dis = lambda x, y: min([-.285]+[float(z) for z in A[(abs(A[:, 0]-x) < .10) & (abs(A[:, 1]-y) < .04)][:, 2]])
    icz = lambda x, y: max([-.225]+[float(z) for z in A[(abs(A[:, 0]-x) < .10) & (abs(A[:, 1]-y) < .04)][:, 2]])
    # orta çizgi: gövdenin üstünden ölçülür, sonra yumuşatılır
    yol = []
    for v in vs:
        x = .076-.10*max(0., v)*math.exp(-(v/.30)**2)+.050*max(0., (v-.26)/.22)**1.6; r = RK+.0045+.040; h = r*math.pi/2; y0 = tepe(max(-.17, min(.17, x)))-RK*1.4+.002
        if abs(v) < h: a = v/r; y, z = y0+r*math.cos(a), KZ-r*math.sin(a)
        else: y = y0-(abs(v)-h); z = dis(x, y)-.026 if v > 0 else icz(x, y)+.026
        yol.append((x, y, z))
    yol = np.array(yol)
    for _ in range(4): yol[1:-1] = (yol[:-2]+2*yol[1:-1]+yol[2:])/4
    for j in range(m+1):
        t = j/m; q = yol[j]; tn = yol[min(j+1, m)]-yol[max(j-1, 0)]; tn /= np.linalg.norm(tn); en = np.array((1., 0, 0)); en = en-tn*en.dot(tn); en /= np.linalg.norm(en); nr = np.cross(en, tn)
        W = .069-.013*t; H = .0125
        for i in range(n+1):
            a = TAU*i/n; c, s = math.cos(a), math.sin(a); cx = math.copysign(abs(c)**.8, c); h = 0.
            for t0, eg, gu in ((.40, .7, .007), (.47, -.8, .010), (.545, .7, .010), (.61, -.5, .006), (.80, -.6, .004), (.87, .4, .003)): d_ = (t-t0-eg*.045*cx)/.020; h += gu*math.exp(-d_*d_)
            V.append(q+en*cx*W+nr*(s*H+math.copysign(1, s)*h*abs(s)**.5)); L.append((.8+i/n*.32, -uz*t, 0.))
        if abs(vs[j]) < .022: pin.update({len(V)-1-k: .8 for k in range(n+1)})
    Fk = izgara(n, m); V = np.array(V); V[n::n+1] = V[0::n+1]; Fk = [tuple((k//(n+1))*(n+1)+(k % (n+1)) % n for k in f) for f in Fk]
    B = coz(V, Fk, V, int(os.environ.get("KRK", 40)), pin, None, hava=6., kutle=.16, ger=90., kes=22., bukul=2.2, kend=0., mes=.0035, sur=10., sonum=14., kalite=12, ad="ck_kol"); B = yumusat(B, Fk, 2, .35); C = B.reshape(m+1, n+1, 3); yn = V.reshape(m+1, n+1, 3)
    # yassı borunun iki yüzü yer yer birbirinin içinden geçiyordu: karşılıklı noktalar en az 4,5 mm ayrılır
    for _ in range(3):
        for j in range(m+1):
            a_ = C[min(j+1, m), :n].mean(0)-C[max(j-1, 0), :n].mean(0); e_ = C[j, 0]-C[j, n//2]; nr = np.cross(e_, a_); nr /= np.linalg.norm(nr); nr *= np.sign(nr.dot(yn[j, n//4]-yn[j, 3*n//4])) or 1.
            for i in range(1, n//2):
                k = n-i; f = (C[j, i]-C[j, k]).dot(nr); g = .0045*min(1., math.sin(math.pi*i/(n/2))*2.2)
                if f < g: C[j, i] += nr*(g-f)/2; C[j, k] -= nr*(g-f)/2
        B = yumusat(C.reshape(-1, 3), Fk, 1, .3); C = B.reshape(m+1, n+1, 3)
    B = B.copy()
    for j in range(m+1): B[j*(n+1)+n] = B[j*(n+1)]
    kaydet("ck_kol", B, izgara(n, m), L, n=n, m=m)
def kravat():
    """ceketin üstüne atılmış kravat: önde uzun geniş uç, oturak yanında dar uç"""
    temiz(); sandalye_carpan(); n, m = 6, 96
    for ad in ("ck_govde", "ck_kol"): A, F, _ = oku(ad); F = [tuple((k//37)*37+(k % 37) % 36 for k in f) for f in F] if ad == "ck_kol" else F; ag_c(A, F, kal=.003, ic=.006, sur=16.)
    G = np.concatenate([oku(a)[0] for a in ("ck_govde", "ck_kol")]); V, L = [], []; uz = .74; v0 = -.30; xo = -.052
    pin = []
    for j in range(m+1):
        t = j/m; v = v0+uz*t; g = .0165+.027*max(0., (t-.40)/.52) if t < .93 else (.0435*(1-(t-.93)/.07)+.0012); x = xo+.05*v+.009*math.sin(v*9.+.6)
        yk = G[abs(G[:, 0]-x) < .045]; tp = yk[:, 1].max(); r = .034; h = r*math.pi/2
        if abs(v) < h: a = v/r; y, z = tp-r+.012+r*math.cos(a), KZ-r*math.sin(a)
        else: y = tp-r+.012-(abs(v)-h); q = yk[abs(yk[:, 1]-y) < .03][:, 2]; z = (min(q.min() if len(q) else -.29, -.285)-.014) if v > 0 else (max(q.max() if len(q) else -.22, -.225)+.014)
        for i in range(n+1): k = (i/n-.5)*2; V.append((x+k*g, y, z-.0015*k*k)); L.append((k*g, -uz*t, 0.))
        if abs(v) < .018: pin += [len(V)-1-k for k in range(n+1)]
    V = np.array(V).reshape(m+1, n+1, 3)
    for _ in range(3): V[1:-1, :, 1:] = (V[:-2, :, 1:]+2*V[1:-1, :, 1:]+V[2:, :, 1:])/4
    V = V.reshape(-1, 3); Fk = izgara(n, m); B = coz(V, Fk, None, 60, pin, None, kutle=.08, ger=50., kes=20., bukul=.8, kend=0., mes=.004, sur=8., ad="kravat"); B = yumusat(B, Fk, 1, .3); kaydet("kravat", B, Fk, L, n=n, m=m)
if __name__ == "__main__":
    for k in sys.argv[1].split(","): globals()[k]()
