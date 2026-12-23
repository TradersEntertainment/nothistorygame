# askida.py : dolap kapağına asılı takım: ceket (iki ön parça, klapa, yaka, kol, cepler), içinde gömlek ve kravat, tel çengelli askı.
#   Yerel çerçeve: x sağ, y yukarı (0 = boyun dibi), z odaya doğru (0 = kapağın yüzü). Biçim bütünüyle hesap; kat ve çekmeler terzi mantığıyla.
import math, numpy as np
from mathutils import Vector, noise
TAU = math.tau
def g_(x, y, z, o=1.): return noise.noise(Vector((x*o, y*o, z*o)))
def yum(a, b, x): t = min(1., max(0., (x-a)/(b-a))) if a != b else float(x > a); return t*t*(3-2*t)
def ar(x, X, Y): return float(np.interp(x, X, Y))
def izg(nx, nz): return [(j*(nx+1)+i, (j+1)*(nx+1)+i, (j+1)*(nx+1)+i+1, j*(nx+1)+i+1) for j in range(nz) for i in range(nx)]
ET, DG = -.735, -.345          # etek ucu, düğme
YS = (.02, -.05, -.17, -.345, -.55, -.74)
def dis_x(y): return ar(y, YS[::-1], (.200, .196, .184, .196, .203, .190))
def der(y): return ar(y, YS[::-1], (.040, .044, .048, .056, .046, .030))      # içi boş: göğüs yassı
def yuz(x, y):
    """gövdenin ön yüzü: göğüs dolgun, bel içeri, omuz askının üstünde yuvarlak"""
    q = min(1., abs(x)/dis_x(y)); z = .012+der(y)*(1-q**3.6)**.52 if q < 1 else .012
    return z
def omuz(x): return .006-.064*(abs(x)/.200)**1.15       # omuz çizgisinin yüksekliği
def ruloi(y): return .062*max(0., (y-DG)/(-DG))**.92      # klapanın katlandığı çizgi (yakaya doğru açılır)
def kat(s, x, y):
    """asılı ceketin çekmeleri: omuzdan eteğe inen uzun kat, düğmeden açılan yelpaze, etekte genişleyen dalga"""
    a = abs(x); h = 0.; e = yum(-.10, -.45, y)
    for x0, ey, en, g in ((.150, .030, .020, .0085), (.098, -.018, .017, .0060), (.052, .012, .014, .0040)): q = (a-x0-ey*(y+.4)-.006*math.sin(y*9.+x0*40+s))/(en*(1+.5*e)); h += g*(.25+.75*e)*math.exp(-q*q)
    dx, dy = a-.004, y-DG; r = math.hypot(dx, dy)
    for t0, g in ((.42, .0050), (.95, .0042), (-.50, .0050), (-1.05, .0036)): t = math.atan2(dy, dx)-t0; h += g*math.exp(-(t/.13)**2)*yum(.012, .05, r)*yum(.17, .07, r)
    return .80*h+.0016*g_(x*5+s*3., y*3., 1.7)      # sakin düşüş: iri dalga çizgiyi ve kenarı erimiş gösteriyordu
def on_kenar(s, y):
    """parçanın orta kenarı (s: +1 bakana göre sağ, üstte kalan)"""
    if y > DG: return ruloi(y)
    b = -.020 if s > 0 else -.016; t = max(0., (-.555-y)/(-.555-ET)); return b+.085*(1-math.sqrt(max(0., 1-t*t)))      # etekte yuvarlanan ön kesim
def parca(s, nu=26, nv=42):
    V, L = [], []
    for j in range(nv+1):
        t = j/nv
        for i in range(nu+1):
            u = i/nu; ue = (u*1.0)
            # üstte sütunlar omuz çizgisinden iner; altta etek hafif dışa kavisli
            x1 = .197; xb = .062+(x1-.062)*ue; yt = omuz(xb); ya = ET-.010*(1-ue)+.012*ue; y = yt+(ya-yt)*t; xe = on_kenar(s, min(y, 0.)); xo = dis_x(y); sar = max(0., (ue-.84)/.16); a = min(1., ue/.84); x = xe+(xo-xe)*a
            z = yuz(x, y)
            if t < .10: o = 1-t/.10; z = .030+(z-.030)*math.sqrt(max(0., 1-o*o))      # omzun üstü yuvarlanır
            z += kat(s, x, y)*yum(0., .10, t)*(1-.7*sar)+(.0058 if s > 0 else 0.)*yum(.16, .02, x)*yum(DG+.05, DG-.01, y)+.0040*yum(-.62, ET, y)*(1-sar)
            if sar: x, z = x+.006*math.sin(sar*math.pi/2)-.016*sar*sar, z*(1-sar)+.005*sar      # yan dikişten arkaya döner
            V.append((s*x, y, z)); L.append((s*(x+.012*sar)+.5*s+.0035*math.sin(y*6.), y, 0.))
    return np.array(V), izg(nu, nv), np.array(L), nu, nv
def klapa(s, nu=8, nv=30):
    """dışa katlanan ön kenar: düğmeden köşeye genişler; kat yerinde yuvarlanır"""
    V, L = [], []
    for j in range(nv+1):
        t = j/nv; y0 = DG+.004+(-.100-DG)*t; w = .082*math.sin(min(1., t/.93)*math.pi/2)**.85*(1 if t < .93 else 1-.05*(t-.93)/.07)
        for i in range(nu+1):
            u = i/nu; x = ruloi(y0)+w*u; y = y0-.020*u*t*t+(.012*u**4*yum(.8, 1., t)); k = math.sin(min(1., u/.22)*math.pi/2); z = yuz(x, y)+kat(s, x, y)*.6-.004+(.0135-.0035*u)*k+.0035*math.sin(math.pi*u)*(1-t*.4); V.append((s*(x-.0035*(1-k)), y, z+(.0058 if s > 0 else 0.)*yum(DG+.12, DG, y))); L.append((s*(u*w+.9), y, 0.))
    return np.array(V), izg(nu, nv), np.array(L), nu, nv
def yaka(nu=7, nv=54):
    """üst yaka: önde klapaya çentikle biner, boynun arkasından dolaşır"""
    V, L = [], []
    for j in range(nv+1):
        t = j/nv*2-1; s = 1. if t >= 0 else -1.; a = abs(t)      # a: 0 ense, 1 ön uç
        for i in range(nu+1):
            u = i/nu
            if a < .42: f = a/.42*math.pi/2; ic = np.array((.060*math.sin(f), .034-.010*(1-math.cos(f)), .012+.032*(1-math.cos(f)))); ds = np.array((.070*math.sin(f), .006-.012*(1-math.cos(f)), .007+.034*(1-math.cos(f))))
            else:
                q = (a-.42)/.58; yi = .024-.1235*q; xi = .060*(1-q)+ruloi(yi if yi < 0 else 0.)*q if yi < 0 else .060; ic = np.array((xi, yi, 0.)); w = .010+.030*math.sin(min(1., q*1.25)*math.pi/2); ds = np.array((xi+w+.007*q, yi-.028*(1-q)-.0045*q, 0.)); z0 = .044+(yuz(xi, min(yi, -.01))+.014-.044)*yum(0., .55, q); ic[2] = z0+.004; ds[2] = .041+(yuz(ds[0], min(ds[1], -.012))+.0135-.041)*yum(0., .50, q)
            p = ic*(1-u)+ds*u; p[2] += .006*math.sin(math.pi*min(1., u*1.3))*(1 if u < .77 else .8); V.append((s*p[0], p[1], p[2])); L.append((t*.21, -u*.05, 0.))
    return np.array(V), izg(nu, nv), np.array(L), nu, nv
def kol(s, nu=24, nv=38):
    """içi boş kol: omuz dikişinden süzülür, dirsekte öne kırık, dirsek içinde eğik kırışıklar"""
    V, L = [], []; n0 = 10
    for j in range(nv+1):
        if j <= n0: f = (j/n0)**1.15*math.pi/2; c = 1-math.cos(f); k = max(.03, math.sin(f)); y = -.043-.089*c; t = 0.
        else: t = (j-n0)/(nv-n0); y = -.132-.468*t; k = 1.
        cx = .187+(.010 if s > 0 else .006)*yum(0., .55, t)-(.026 if s > 0 else .018)*yum(.50, 1.05, t)+.006*k; cz = .0375+.012*yum(.1, .5, t)+.012*yum(.55, 1., t); W = (.0530-.0090*t)*k**.9; H = (.0225+.0035*yum(0., .4, t)-.0030*t)*(.45+.55*k if k < 1 else 1.)*min(1., k*3)
        for i in range(nu+1):
            a = TAU*i/nu; co, si = math.cos(a), math.sin(a); x = cx+W*math.copysign(abs(co)**.86, co); z = cz+H*math.copysign(abs(si)**.80, si); h = 0.
            for t0, e, g in ((.28, .9, .0070), (.36, -.9, .0100), (.44, .8, .0110), (.52, -.7, .0085), (.60, .5, .0050), (.10, .8, .0045), (.84, -.6, .0050), (.91, .4, .0040)): d = (t-t0-e*.055*co-.012*math.sin(co*3+s))/.024; h += .45*g*math.exp(-d*d)*(.35+.65*max(0., .35-co))
            h += .0065*math.exp(-((co-.10-.30*math.sin(t*4+s))/.20)**2)*(si > 0)*yum(.0, .25, t)*yum(1., .7, t); h *= k; x += co*h*.18; z += max(0., si)*h*.8+(.0030*g_(x*9, y*7, 2.+s) if si > 0 else 0.)*k; y_ = y-(.016*max(0., co)**1.5)*(1-t)*k*(j <= n0+4); V.append((s*x, y_, max(z, .0035))); L.append((s*(1.4+i/nu*.30), y, 0.))
    return np.array(V), izg(nu, nv), np.array(L), nu, nv
def gomlek(nu=20, nv=26):
    V, L = [], []
    for j in range(nv+1):
        y = -.004-.40*j/nv; w = min(max(.020, ruloi(y))+.026, .050+.6*max(0., -y-.012))
        for i in range(nu+1): x = -w+2*w*i/nu; z = min(yuz(x, y), .012+der(min(y, -.05)))-.0125+.0022*g_(x*16, y*12, 6.)+.0016*math.exp(-(x/.013)**2); V.append((x, y, z)); L.append((x, y, 0.))
    return np.array(V), izg(nu, nv), np.array(L), nu, nv
def gyaka(s, nu=8, nv=24):
    """gömlek yakası kanadı: ensede yassı bant, önde sivri uç"""
    V, L = [], []
    for j in range(nv+1):
        q = -.62+1.62*j/nv; t = max(0., q); f = q*math.pi/2; e = max(0., -q)/.62; X = .054*math.cos(f if q > 0 else e*math.pi/2); y0 = .040-.052*t**1.5
        ic = np.array((max(X, .006 if q > 0 else 0.), y0, .014+.044*math.sin(t*math.pi/2)**1.2-.002*e)); uc = np.array(((.058+.004*t-.010*max(0., t-.7)/.3)*(1. if q > 0 else math.cos(e*math.pi/2)), .012-.092*t**1.25, .018+.050*math.sin(t*math.pi/2)-.010*e))
        for i in range(nu+1): u = i/nu; p = ic*(1-u)+uc*u; p[2] += .010*math.sin(math.pi*min(1., .15+u*.75))*(.4+.6*t)*(1-e); V.append((s*p[0], p[1], p[2])); L.append((s*t*.2, -u*.07, 0.))
    return np.array(V), izg(nu, nv), np.array(L), nu, nv
def kravat(nu=10, nv=40):
    """düğüm + aşağı genişleyen yüz; uç ceketin düğmesinin altında kaybolur"""
    V, L = [], []; Z = lambda y: .012+der(min(y, -.05))-.0095
    for j in range(nv+1):
        t = j/nv; y = -.052-.330*t; w = .0125+.022*yum(0., .9, t)+.004*math.sin(min(1., t/.12)*math.pi)
        for i in range(nu+1): q = i/nu*2-1; V.append((w*q+.004*math.sin(t*3.2), y, Z(y)+.0095-.0050*abs(q)**2.4-.0035*math.exp(-(q/.30)**2)*yum(.35, .02, t))); L.append((w*q, y, 0.))
    A = (np.array(V), izg(nu, nv), np.array(L), nu, nv); V, L = [], []; n, m = 20, 9
    for j in range(m+1):
        t = j/m; y = -.014-.046*t; w = .0225-.0085*t; k = math.sin(math.pi*(.10+.80*t))**.35
        for i in range(n+1): a = TAU*i/n; V.append((w*k*math.copysign(abs(math.cos(a))**.8, math.cos(a)), y+.004*math.cos(a)*(.5-t), .073+.0115*k*math.copysign(abs(math.sin(a))**.8, math.sin(a)))); L.append((w*math.cos(a), y+.35, 0.))
    return A, (np.array(V), izg(n, m), np.array(L), n, m)
# ---- mont: ense askısından tek kancaya takılı; omuzlar çöker, kumaş kancadan yelpaze gibi açılır. (0,0) = kancanın ucu
MB = .86                       # boy
MT = (0., .035, .10, .20, .34, .55, .80, 1.)
def m_en(t): return ar(t, MT, (.026, .050, .098, .142, .160, .163, .170, .176))
def m_der(t): return ar(t, MT, (.030, .046, .068, .086, .092, .088, .082, .072))
def m_kat(s, a, t):
    """a: 0 ön kenar, 1 duvar. Kancadan çıkan, aşağıda genişleyen katlar"""
    h = 0.; e = yum(.05, .45, t)
    for a0, k, en, g in ((.30, .10, .075, .016), (.58, -.06, .070, .019), (.12, .16, .050, .009), (.82, .02, .060, .012)) if s > 0 else ((.24, .14, .070, .015), (.50, .05, .080, .020), (.74, -.05, .060, .014), (.08, .12, .045, .007)):
        q = (a-a0-k*(t-.5)-.018*math.sin(t*7+a0*30+s))/(en*(.75+.5*e)); h += g*(.55+.45*e)*(math.exp(-q*q)-.42*math.exp(-((q-1.5)/.8)**2))
    for t0, eg, g in ((.40, .16, .0055), (.47, -.13, .0060), (.70, .10, .0035)): q = (t-t0-eg*(a-.4)-.012*math.sin(a*11+s))/.016; h -= g*math.exp(-q*q)*yum(.05, .3, a)*yum(1., .7, a)      # bel büzgüsünün iki yanında kırık
    return h+.0040*g_(a*4.+s*3, t*6., 2.2)+.0014*g_(a*12, t*17., 5.+s)
def m_nok(s, a, t):
    w, d = m_en(t), m_der(t); f = a*math.pi/2; b = 1-.05*math.exp(-((t-.44)/.035)**2); x = w*b*math.sin(f)**.92; z = .010+(d*b-.010)*max(0., math.cos(f))**.62; h = m_kat(s, a, t)*yum(0., .10, t)*(1-yum(.86, 1., a))
    ak = .050*yum(.20, .02, t)*0+.016*yum(.72, 1., t); x0 = ak*(1-a)**2      # etekte önler aralanır
    return np.array((s*(x+x0+h*.35*math.sin(f)), -.008-MB*t-.020*a*yum(.9, 1., t)-.075*(1-math.cos(f*.9))*yum(.0, .12, t)*yum(.62, .1, t), z+h*max(.25, math.cos(f))+(.007 if s > 0 else 0.)*yum(.16, .03, a)))
def m_on(s, nu=34, nv=52):
    V = [m_nok(s, i/nu, (j/nv)) for j in range(nv+1) for i in range(nu+1)]; L = [(s*(.004+i/nu*.30)+.7*s, -j/nv*MB, 0.) for j in range(nv+1) for i in range(nu+1)]
    return np.array(V), izg(nu, nv), np.array(L), nu, nv
def m_arka(nu=8, nv=20):
    """arkadaki astar: aralanan önlerin arasından görünen koyu iç"""
    V = [((i/nu*2-1)*m_en(max(.1, j/nv))*.93, -.03-MB*.975*j/nv, .012) for j in range(nv+1) for i in range(nu+1)]; return np.array(V), izg(nu, nv), np.array(V)*np.array((1, 1, 0)), nu, nv
def m_kapuson(s, nu=14, nv=30):
    """kapüşonun ağzı: ensenin iki yanından fermuarın başına inen dolgun, kıvrık kenar"""
    V, L = [], []
    for j in range(nv+1):
        t = j/nv; q = yum(0., 1., t); cx = .016+.064*math.sin(math.pi*min(1., t*1.05))**.8*(1-.25*t); cy = .020-.235*t; tt = max(0., (-cy-.008)/MB); cz = m_der(max(.02, tt))*(.62+.42*q)+.010; r = .010+.019*math.sin(math.pi*min(1., .10+t*.86))**.7
        for i in range(nu+1): a = TAU*i/nu; rr = r*(1+.16*math.sin(3*a+t*9+s)+.10*math.sin(t*21+a)); V.append((s*(cx+rr*1.25*math.cos(a)), cy+.010*math.sin(a)*(1-t), max(.008, cz+rr*.92*math.sin(a)))); L.append((s*(2.2+i/nu*.16), cy, 0.))
    return np.array(V), izg(nu, nv), np.array(L), nu, nv
def m_kol(s):
    V, F, L, nu, nv = kol(s, 24, 38); V = V.copy(); y = V[:, 1].copy(); d = np.clip((-y-.047)/.55, 0, 1); V[:, 0] = s*(np.abs(V[:, 0])*.98-.066-(.022 if s > 0 else .034)*d-.040*(1-np.clip(d*2.2, 0, 1))**2+.010*np.sin(d*5.+(0 if s > 0 else 1.6))*d); V[:, 1] = y*(1.05 if s > 0 else 1.00)-.108+.010*np.clip(1-d*3, 0, 1); V[:, 2] = V[:, 2]*1.45+.030+(.022 if s > 0 else .010)*np.sin(d*2.6); return V, F, L, nu, nv
