# oda.py — Tolga'nın yatak odası (gece 03.00). Bedroom yerel koordinatları: x sağ, y yukarı, pencere duvarı z -1,8.
#   Gruplar: zemin (parke + kilim), oda (duvar, tavan, silmeler, kapı, pencere, petek), mob (yatak iskeleti, komodin, dolap, sandalye, masa),
#   ortu (bütün kumaşlar; benz.py benzetimi), esya (küçük eşya + baskılar), telefon, isikli, camlar, bardak (saydam su bardağı)
import sys; sys.path[0:0] = ['/root/is/blender/yatak']
from parca import *
import parca, sokak2, os
W, D, H = 4.0, 3.6, 2.6
SIM = KOK+"/sim/"
BYZ = ybo("d3cfc4", .46); PEN = ybo("d2d0c9", .40); PENK = ybo("85888c", .46); TVN = duvarb("c6c5bd", False); DV = duvarb("9fa9a4", False)
PET = dz("d3cfc4", .44, gur=.03, kab=.00006); ALT = dz("9a7436", .36, gur=.10); KROM = mtl("9aa0a6", .30); KRN = dz("54402f", .52, gur=.10); KARM = mtl("4a4c50", .5)
CEV = ahs("7a5230", .60, kont=.42, olc=1.9, lif=.75, kab=.00016, dalga=.55); MES = ahs("74492a", .64, kont=.55, olc=.72, kab=.00018, dalga=.60); KOY = ahs("5e4030", .58, kab=.00018, dalga=.5); SND = ahs("8a5e38", .56, kont=.36, olc=2.0, lif=.8, kab=.00016, dalga=.55); SYH = dz("17181b", .5); SYM = dz("23252a", .78); DER = dz("4a2f22", .52, gur=.16, kab=.0004, ol=70.); DER2 = dz("6d4a30", .55, gur=.12, kab=.0003, ol=70.)
def oku(ad): d = np.load(SIM+ad+".npz"); return d["V"], [tuple(int(i) for i in f if i >= 0) for f in d["F"]], d["L"], d
def var(ad): return os.path.exists(SIM+ad+".npz")
def K(s, p, m, r=(0,0,0), pah=.004, seg=3, **k): return kutu(s, p, m, r, pah=pah, seg=seg, **k)
def tekrar(o, f):
    for v in o.data.vertices: v.co = Vector(f(v.co))
    return o
def ekr(w, h, ad, p, r=(0,0,0), puruz=.82, bom=0., n=1, k=2.6, u=(0, 1, 0, 1)):
    """baskılı düz (ya da hafif bombeli) kâğıt; ön yüz +z; k: doku yoğunluğu"""
    nx = max(1, n); bm = bmesh.new(); G = [[bm.verts.new(((i/nx-.5)*w, (j/nx-.5)*h, bom*math.sin(math.pi*i/nx)*(0.4+0.6*j/nx) if bom else 0.)) for i in range(nx+1)] for j in range(nx+1)]
    [bm.faces.new((G[j][i], G[j][i+1], G[j+1][i+1], G[j+1][i])) for j in range(nx) for i in range(nx)]
    with yog(k): return resuv(kit.ekle(bm, resim(ad, puruz), p, r, eksen=0, ad="baski"), lambda c: (u[0]+(u[1]-u[0])*(c.x/w+.5), u[2]+(u[3]-u[2])*(c.y/h+.5)))
# ------------------------------------------------------------------ zemin
def zemin_():
    grup("zemin"); bm = bmesh.new(); bm.faces.new([bm.verts.new(v) for v in ((-W/2, 0, D/2), (W/2, 0, D/2), (W/2, 0, -D/2), (-W/2, 0, -D/2))]); ekle(bm, parke(), eksen=0, ad="parke")
def kilim_m():
    def f(m):
        d = m.ayir(m.attr("resuv").outputs["Vector"]); tz = m.mat('MULTIPLY', m.mat('SUBTRACT', m.gur(m.dunya, 90., 2), .5), .006); q = lambda v: m.mat('MULTIPLY', m.mat('FLOOR', m.mat('DIVIDE', v, .0125)), .0125)
        x, y = q(m.mat('ADD', d[0], tz)), q(m.mat('ADD', d[1], tz)); r = m.mat('ADD', m.mat('PINGPONG', x, .175), m.mat('PINGPONG', y, .175)); a = z.hx("6b2723")
        for k, h in ((.151, "7f7156"), (.177, "223a62"), (.237, "a86a2a"), (.263, "571f1e"), (.313, "81755b")): a = m.kar(m.ara(r, k-.001, k+.001), a, z.hx(h))
        b = m.mat('MAXIMUM', m.ara(m.mat('ABSOLUTE', x), .585, .587), m.ara(m.mat('ABSOLUTE', y), .415, .417)); s = m.ara(m.mat('PINGPONG', m.mat('ADD', x, y), .036), .017, .019); a = m.kar(b, a, m.kar(s, z.hx("2a1c1a"), z.hx("8a4a30")))
        sr = m.mat('SINE', m.mat('MULTIPLY', d[1], TAU/.0125)); g = m.gur(m.dunya, 2.2, 3); hv = m.gur(m.dunya, 60., 2); a = m.kar(m.ara(g, .4, .75, 0., .22), a, z.hx("7a6a55")); a = m.kar(m.ara(hv, .35, .75, 0., .26), a, z.hx("1c1412"))
        a = m.kar(.24, a, z.hx("4d443c")); return m.son(a, .95, 0., m.mat('ADD', m.mat('MULTIPLY', sr, .5), hv), .0011)
    return z._bir("kilim", f)
def kilim_():
    grup("zemin")
    with ic((-0.2, 0, 0.2)):
        nx, nz = 78, 56; V, F = [], []
        for j in range(nz+1):
            for i in range(nx+1):
                x, zz = -.65+1.30*i/nx, -.48+.96*j/nz; kn = min(i, nx-i, j, nz-j); y = .0085+.005*max(0., noise.noise(Vector((x*3.2, zz*3.6, 2.))))+.016*math.exp(-((x-.44+.25*(zz+.48))/.055)**2)*max(0., 1-(zz+.48)/.42)*(1 if kn else .6); y += .0045+.011*math.exp(-((x+.30-.30*(zz+.48))/.050)**2)*max(0., (zz-.02)/.46)+.007*math.exp(-((zz-.30-.12*x)/.045)**2)*max(0., 1-abs(x-.52)/.22); V.append((x, y if kn > 1 else (.0085 if kn else .0005), zz+(.006*math.sin(x*7.) if j in (0, nz) else 0)))
        F = [(j*(nx+1)+i, (j+1)*(nx+1)+i, (j+1)*(nx+1)+i+1, j*(nx+1)+i+1) for j in range(nz) for i in range(nx)]
        with yog(1.25): o = agdan(V, F, kilim_m(), V, ad="kilim"); resuv(o, lambda c: (c.x, c.z))
        rn = random.Random(3); SC = kms("cbbd9c", tuy=.1)
        for s in (-1, 1):
            for i in range(56):
                zz = -.468+i*.936/55; a = rn.uniform(-.013, .013); u = rn.uniform(.05, .072); P = [Vector((s*.644, .0075, zz)), Vector((s*(.655), .0068, zz)), Vector((s*(.65+u*.55), .0044, zz+a*.5)), Vector((s*(.65+u), .0024, zz+a))]
                bm = bmesh.new(); H = []
                for q, (c, r1, r2) in enumerate(zip(P, (.0040, .0058, .0042, .0064), (.0030, .0044, .0032, .0022))): H.append([bm.verts.new((c.x, c.y+math.cos(TAU*k/6)*r2, c.z+math.sin(TAU*k/6)*r1)) for k in range(6)])
                for A, B in zip(H, H[1:]): [bm.faces.new((A[k], A[(k+1) % 6], B[(k+1) % 6], B[k])) for k in range(6)]
                bm.faces.new(H[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); ekle(bm, SC, eksen=0, ad="sacak")
# ------------------------------------------------------------------ oda kabuğu
KARTON = yuvar([(.098, 0), (.098, .012, .004), (.088, .018, .004), (.082, .030, .006), (.058, .046, .020), (.040, .074, .016), (.034, .086, .003), (.022, .092, .004), (.022, .104, .004), (.010, .112, .004), (0, .112)], .004)
SUPUR = yuvar([(.0, .0), (.019, 0), (.019, .066, .003), (.0145, .071, .003), (.0145, .078, .003), (.008, .092, .008), (0, .094)], .003)
KASA = yuvar([(0, -.022), (0, .012, .003), (.009, .012, .003), (.013, .018, .003), (.048, .021, .004), (.055, .029, .004), (.070, .029, .005), (.076, .020, .004), (.076, -.002)], .003)
def oda_():
    grup("oda")
    with ic((0, H/2, -D/2)): levha_delik(W+.06, H+.06, [(-.2, .8, 1.-H/2, 2.-H/2)], .20, DV, pah=.007, arka=.02)
    with ic((0, H/2, D/2), (0, 180, 0)): levha_delik(W+.06, H+.06, [(-1.72, -.78, -H/2-.05, 2.07-H/2)], .10, DV, pah=.004, arka=.02)
    for s in (-1, 1):
        with ic((s*W/2, H/2, 0), (0, -s*90, 0)): levha_delik(D+.06, H+.06, [], 0, DV, pah=0, arka=.01)
    with ic((0, H, 0), (90, 0, 0)): levha_delik(W+.06, D+.06, [], 0, TVN, pah=0, arka=.01)
    for p, r_, u in (((0, H, -D/2), 0, W), ((0, H, D/2), 180, W), ((-W/2, H, 0), 90, D), ((W/2, H, 0), -90, D)):
        with ic(p, (0, r_, 0)): cubuk(u, KARTON, BYZ, r=(90, 0, 0), m0=-1, m1=-1)
    for p, r_, u, a, b in (((0, 0, -D/2), 180, W, -1, -1), ((-W/2, 0, 0), -90, D, -1, -1), ((W/2, 0, 0), 90, D, -1, -1), ((-.6475, 0, D/2), 0, 2.705, -1, 0), ((1.8995, 0, D/2), 0, .201, 0, -1)):
        with ic(p, (0, r_, 0)): cubuk(u, SUPUR, BYZ, r=(-90, 0, 0), m0=a, m1=b, uc=(a == 0 or b == 0))
    # kapı: silmeli kasa, dört gerçek göbekli kanat, kol
    with yog(1.5), ic((1.25, 0, D/2), (0, 180, 0)):
        yy = 2.068; cubuk(.932, KASA, BYZ, (0, yy, 0), m0=1, m1=1); cubuk(yy, KASA, BYZ, (.466, yy/2, 0), (0, 0, -90), m0=1, m1=0); cubuk(yy, KASA, BYZ, (-.466, yy/2, 0), (0, 0, 90), m0=0, m1=1)
        for s in (-1, 1): K((.030, 2.07, .10), (s*.455, 1.035, -.055), BYZ, pah=.003)
        K((.94, .03, .10), (0, 2.057, -.055), BYZ, pah=.003); G = [(-.3225, -.05, -.795, -.115), (.05, .3225, -.795, -.115), (-.3225, -.05, .055, .895), (.05, .3225, .055, .895)]
        with ic((0, 1.021, -.028)):
            levha_delik(.874, 2.028, G, .0125, BYZ, pah=.003, arka=.036); BN = yuvar([(0, -.004), (.001, .0028, .002), (.007, .0035, .002), (.011, -.003, .003), (.017, -.006, .003), (.021, -.0125)], .002)
            for a, b, c, d in G:
                with ic(((a+b)/2, (c+d)/2, 0)): cerceve(b-a, d-c, BN, BYZ, ic_=True); gobek(b-a-.036, d-c-.036, BYZ, yuk=.0095, egim=.036, p=(0, 0, -.0125))
        K((.945, .012, .110), (0, .004, -.050), MES, pah=.004)
        with ic((.372, 1.02, -.028)):
            K((.044, .225, .009), (0, 0, .0045), KROM, pah=.004); torna([(0, 0), (.0145, 0), (.0145, .006), (.0115, .011), (.0095, .012), (.0095, .040), (0, .040)], (0, .045, .008), KROM, (90, 0, 0), 24); boru([(0, .045, .047), (-.012, .045, .052), (-.034, .046, .053), (-.085, .043, .051), (-.118, .037, .046)], .0088, KROM, 14)
            torna([(.0055, 0), (.0085, 0), (.0085, .0015), (.0055, .0015)], (0, -.045, .0088), KROM, (90, 0, 0), 20, kapali=True); K((.0045, .013, .0012), (0, -.052, .0092), SYH, pah=.0005); torna([(0, 0), (.0052, 0), (.0052, .0008), (0, .0008)], (0, -.045, .0088), SYH, (90, 0, 0), 16); [vida((0, q, .0088), KROM, .0042, (90, 0, 0)) for q in (-.096, .096)]
        [torna([(0, -.048), (.0055, -.047), (.0078, -.042), (.0078, .042), (.0055, .047), (0, .048)], (-.443, q, -.016), KROM, n=14) for q in (.25, 1.05, 1.85)]
    # elektrik düğmesi, priz ve yerde kıvrılan şarj kablosu
    with ic((.60, 1.12, D/2), (0, 180, 0)): K((.086, .086, .011), (0, 0, .0045), BYZ, pah=.0045, seg=4); K((.052, .058, .007), (0, 0, .0115), BYZ, (5, 0, 0), pah=.003)
    with ic((-.12, .30, -D/2)):
        K((.086, .086, .011), (0, 0, .0045), BYZ, pah=.0045, seg=4); torna([(.0215, 0), (.024, .0015), (.024, .003), (.0195, .003), (.0185, -.002)], (0, 0, .0092), BYZ, (90, 0, 0), 28, kapali=False); K((.040, .046, .046), (0, 0, .034), dz("d8d8d4", .4), pah=.008, seg=4)
    KB = dz("d2d2ce", .5); boru([(-.12, .284, -1.744), (-.12, .20, -1.728), (-.118, .06, -1.715), (-.10, .006, -1.69), (.02, .0045, -1.60), (.22, .0045, -1.50), (.44, .0045, -1.42), (.60, .0045, -1.28), (.66, .0045, -1.12), (.60, .0045, -1.00), (.50, .0045, -1.02), (.49, .0050, -1.13), (.58, .0095, -1.18), (.70, .0060, -1.10), (.78, .0045, -.985)], .0033, KB, 8, adim=6)
    with ic((.795, .0055, -.965), (0, 40, 0)): K((.0125, .0072, .026), (0, 0, 0), KB, pah=.003); K((.0085, .0030, .010), (0, 0, .017), KROM, pah=.0012)
    # tavan lambası (kapalı)
    with ic((-.2, 0, -.4)):
        torna([(0, H), (.058, H), (.058, H-.010), (.050, H-.022), (.020, H-.036), (0, H-.037)], (0,0,0), BYZ, n=36); boru([(0, H-.03, 0), (.002, H-.18, 0), (0, H-.36, 0)], .0034, SYH, 8); sd = kms("e2d8c2", tuy=.10); torna([(.074, H-.360), (.190, H-.562), (.1925, H-.560), (.0768, H-.358)], (0,0,0), sd, n=56, kapali=True); [simit(a, .0042, (0, b, 0), kms("8a7a5a"), n=56, m=8) for a, b in ((.0755, H-.359), (.1912, H-.561))]
        [boru([(0, H-.365, 0), (math.cos(q)*.076, H-.36, math.sin(q)*.076)], .003, KROM, 6, False) for q in (0, 2.09, 4.19)]; torna([(0, H-.36), (.018, H-.36), (.019, H-.40), (.016, H-.42), (0, H-.42)], (0,0,0), SYH, n=20); kure(.032, (0, H-.455, 0), dz("d8d8d0", .2, gur=.02))
# ------------------------------------------------------------------ pencere
def pencere_():
    grup("oda"); P = PEN; CK = yuvar([(0, -.034), (0, .020, .003), (.006, .024, .002), (.012, .024, .002), (.017, .034, .004), (.068, .034, .003), (.068, -.034, .003), (0, -.034)], .003); KN = yuvar([(0, -.026), (0, .012, .002), (.005, .017, .002), (.011, .020, .003), (.034, .024, .004), (.040, .018, .004), (.040, -.024, .003), (0, -.026)], .003)
    with ic((.3, 1.5, -D/2-.10)):
        cerceve(.894, .894, CK, P); K((.043, .92, .062), (0, 0, 0), P, pah=.006)
        with ic((-.2355, 0, .012)): cerceve(.342, .812, KN, P)
        with ic((.445, 0, .02), (0, -84, 0)):      # aralık kanat: sağdan menteşeli, içeri açık
            with ic((-.211, 0, 0)): cerceve(.342, .812, KN, PENK)      # açık kanat sabit çerçeveden bir ton koyu: camda üst üste binince ayrılsın
            K((.028, .072, .010), (-.402, -.02, .026), KROM, pah=.0045); boru([(-.402, -.02, .030), (-.402, -.02, .044), (-.402, -.030, .050), (-.402, -.105, .048)], .0068, KROM, 12); [K((.022, .050, .010), (-.402, q, .024), KROM, pah=.003) for q in (-.33, .33)]
        [torna([(0, -.034), (.0055, -.033), (.0068, -.028), (.0068, .028), (.0055, .033), (0, .034)], (.452, q, .040), KROM, n=14) for q in (-.33, .33)]; [K((.012, .055, .010), (-.0355, q, .044), KROM, pah=.003) for q in (0.,)]
    K((1.040, .032, .285), (.2400, .988, -1.7925), dz("aca89e", .72, gur=.07), pah=.009, seg=4)
    # korniş: duvara iki ayakla tutunur; sağ ucu dolabın üstündeki valize varmadan biter
    torna([(0, -.95), (.0115, -.95), (.0125, -.94), (.0125, .94), (.0115, .95), (0, .95)], (.055, 2.20, -1.66), KRN, (0, 0, 90), 20); [torna([(0, 0), (.013, 0), (.016, .006), (.013, .012), (.022, .024), (.026, .040), (.020, .056), (.008, .066), (0, .068)], (.055+s*.948, 2.20, -1.66), KRN, (0, 0, -90*s), 24) for s in (-1, 1)]
    for x in (-.30, .70): boru([(x, 2.205, -1.797), (x, 2.205, -1.70), (x, 2.196, -1.675), (x, 2.183, -1.66)], .0065, KRN, 10); torna([(0, 0), (.022, 0), (.024, .003), (.020, .008), (.010, .010), (0, .010)], (x, 2.205, -1.7985), KRN, (90, 0, 0), 24)
    for ad, xa, xb, kv in (("perde_sol", -.738, -.392, 8), ("perde_sag", .785, .938, 6)):
        [torna([(.0165+.0026*math.cos(TAU*k/8), .0026*math.sin(TAU*k/8)) for k in range(8)], (xa+(i+.25)*(xb-xa)/kv, 2.1865, -1.66), KRN, (0, 12, 90), 22, kapali=True) for i in range(kv)]
    # petek: tek parça oluklu ön yüz, seyrek üst ızgara
    with ic((.3, .47, -D/2+.080)):
        n, nr = 26, 6; w, h = .90, .56; V, F = [], []; YY = [(-h/2, -.010, 0), (-h/2+.002, -.003, 0), (-h/2+.008, 0, 0), (-h/2+.030, 0, 0), (-h/2+.040, 0, .35), (-h/2+.055, 0, .9), (-h/2+.075, 0, 1), (h/2-.075, 0, 1), (h/2-.055, 0, .9), (h/2-.040, 0, .35), (h/2-.030, 0, 0), (h/2-.008, 0, 0), (h/2-.002, -.003, 0), (h/2, -.010, 0)]
        XX = [(-w/2, -.010, 0), (-w/2+.003, -.003, 0), (-w/2+.010, 0, 0)]+[(-w/2+.018+(w-.036)*(i+q)/n, 0, a) for i in range(n) for q, a in ((.04, 0), (.20, .25), (.32, .9), (.50, 1.), (.68, .9), (.80, .25))]+[(w/2-.018, 0, 0), (w/2-.010, 0, 0), (w/2-.003, -.003, 0), (w/2, -.010, 0)]
        for y, zy, ay in YY:
            for x, zx, ax in XX: V.append((x, y, .036+min(zy, zx)+.0095*ax*ay))
        m = len(XX); F = [(j*m+i, j*m+i+1, (j+1)*m+i+1, (j+1)*m+i) for j in range(len(YY)-1) for i in range(m-1)]; o = agdan(V, F, PET, None, eksen=0, ad="petek"); keskin(o, 60)
        K((.90, .56, .018), (0, 0, -.034), PET, pah=.005); [K((.0075, .014, .058), (-.432+i*.0288, .274, .001), PET, pah=.0025, seg=2) for i in range(31)]; [K((.015, .566, .083), (s*.4515, 0, .0), PET, pah=.0045) for s in (-1, 1)]; K((.88, .010, .010), (0, .262, .030), PET, pah=.003)
        [boru([(q, -.28, 0), (q, -.34, 0), (q, -.36, -.02), (q, -.47, -.02)], .0095, PET, 14) for q in (-.40, .40)]; torna([(0, -.028), (.013, -.028), (.016, -.024), (.016, .024), (.013, .028), (0, .028)], (.474, -.235, 0), KROM, (0, 0, 90), 20); torna([(0, 0), (.019, 0), (.0225, .004), (.0225, .010), (.0195, .014), (.0215, .044), (.018, .051), (0, .052)], (.500, -.235, 0), PET, (0, 0, -90), 28)
    saksi_((-.092, 1.004, -1.765))      # yaprağın ucu sokak lambasının önüne taşıp kapıda anlamsız bir leke bırakıyordu
def saksi_(p):
    """denizlikte salon bitkisi: kıvrık, damarlı yapraklar"""
    grup("esya"); rn = random.Random(12)
    with ic(p):
        TP = dz("9a4f33", .78, gur=.12, kab=.0004, ol=24.); torna([(0, .004), (.036, .004), (.041, .010), (.052, .078), (.053, .082), (.059, .083), (.0605, .087), (.0605, .104), (.0585, .107), (.053, .107), (.0515, .104), (.049, .088), (0, .088)], (0,0,0), TP, n=44); torna([(0, 0), (.058, 0), (.066, .004), (.069, .014), (.066, .0145), (.062, .007), (0, .006)], (0,0,0), TP, n=44)
        torna([(0, .097), (.030, .098), (.0505, .094)], (0,0,0), dz("2a1d14", .95, gur=.3, kab=.004, ol=60.), n=24)
        for i in range(15):
            a = i*2.399+rn.uniform(-.2, .2); eg = rn.uniform(.35, 1.)*(.35+.65*i/14); L_ = rn.uniform(.085, .135); u0 = Vector((math.cos(a)*.012, .096, math.sin(a)*.012)); yn = Vector((math.cos(a), 0, math.sin(a))); boy = rn.uniform(.05, .13)*(1.1-.35*eg); P = [u0+yn*(boy*eg*t*t*.9)+Vector((0, boy*t*(1-.25*eg*t), 0)) for t in (0, .35, .7, 1.)]; boru([tuple(q) for q in P], .0031, dz("4a7040", .5), 7, adim=3)
            uc = P[-1]; yan = yn.cross(Vector((0, 1, 0))); nx, ny = 6, 9; V = []; UV = []; kv = rn.uniform(.6, 1.3); bs = math.radians(58-62*eg); en = L_*rn.uniform(.40, .50)
            q = uc.copy(); tn = bs; hat = []
            for j in range(ny+1): hat.append((q.copy(), tn)); tn -= kv*.16; q = q+(yn*math.cos(tn)+Vector((0, math.sin(tn), 0)))*(L_/ny)
            for j, (c, tn) in enumerate(hat):
                t = j/ny; w = en*(math.sin(math.pi*min(1., t*.93+.05)**.80))**.85; up = -yn*math.sin(tn)+Vector((0, math.cos(tn), 0))
                for k in range(nx+1): s = (k/nx-.5)*2; V.append(tuple(c+yan*(s*w)+up*(.30*w*abs(s)**1.4+.004*math.sin(t*17+k*2+i)*abs(s)))); UV.append((k/nx, t))
            F = [(j*(nx+1)+k, j*(nx+1)+k+1, (j+1)*(nx+1)+k+1, (j+1)*(nx+1)+k) for j in range(ny) for k in range(nx)]
            nf = nrm(V, F).sum(0)
            if nf[1] < 0 or (abs(nf[1]) < .3*np.linalg.norm(nf) and nf.dot(np.array(yn)) > 0): F = [f[::-1] for f in F]      # ilk kat üst yüz
            for ters in (0, 1):
                o = agdan(np.asarray(V)+(np.array((0, -.0006, 0)) if ters else 0), [f[::-1] for f in F] if ters else F, yaprak(("2f5a34", "2a5230", "3a6638")[i % 3]), V, ad="yaprak"); at = o.data.attributes.new("resuv", 'FLOAT_VECTOR', 'POINT'); at.data.foreach_set("vector", [q for u in UV for q in (*u, 0.)])
# ------------------------------------------------------------------ yatak
GOZ = (-1.2+1.32, .8, -1.15+.72)      # yastıktaki göz, yatak uzayında: bu yakındaki kumaş bir kat sık
def yakin(px): return lambda c, e: e/max(math.dist(c, GOZ), .12)*586 > px      # kareye düşen kenarı px'i aşan yüz
def dikis_pay(u, en, yk): t = max(0., min(1., (en+.004-u)/.008)); return yk*t*t*(3-2*t)      # u: kenara uzaklık; dikişten dışarısı bir kat daha dolgun
def alt_sil(o, f):
    """başka yüzeye yaslanan, hiç görünmeyen iç yüzleri atar (köşe normali önceden sabitlenir, kenar gölgesi değişmez). f(ortalama dikim koordinatı)"""
    bm = bmesh.new(); bm.from_mesh(o.data); a = bm.verts.layers.float_vector["loc"]; bmesh.ops.delete(bm, geom=[q for q in bm.faces if f(sum((v[a] for v in q.verts), Vector())/len(q.verts))], context='FACES'); bm.to_mesh(o.data); bm.free(); return o
def kose(V, L, k, n, r=.17):
    """battaniyenin köşesi sivri uç bırakmasın: köşe karesi çeyrek daireye taşınır, konum da çizgi de yüzeyin kendisinden okunur"""
    V = np.asarray(V, float); L = np.array(L, float); G = V.reshape(n[1]+1, n[0]+1, 3); D = L.copy()
    for i, (u, _, v) in enumerate(L):
        a = max(0., (u-(k[1]-r))/r, ((k[0]+r)-u)/r); b = max(0., (v-(k[3]-r))/r, ((k[2]+r)-v)/r)
        if a > 0 and b > 0: a2, b2 = a*math.sqrt(1-b*b/2), b*math.sqrt(1-a*a/2); D[i, 0] = u+math.copysign((a2-a)*r, u); D[i, 2] = v+(a2 and (b2-b)*r*(1 if v > (k[2]+k[3])/2 else -1))
    x = np.clip((D[:, 0]-k[0])/(k[1]-k[0])*n[0], 0, n[0]-1e-6); y = np.clip((D[:, 2]-k[2])/(k[3]-k[2])*n[1], 0, n[1]-1e-6); i, j = x.astype(int), y.astype(int); p, q = (x-i)[:, None], (y-j)[:, None]
    return bas_cek((G[j, i]*(1-p)+G[j, i+1]*p)*(1-q)+(G[j+1, i]*(1-p)+G[j+1, i+1]*p)*q), D
def kose_yumusat(V, F, L):
    """yastık köşesindeki ezik buruşukluk: köşeye yaklaştıkça ağır yumuşatma, uçta küçük yuvarlak kulak kalır"""
    y = __import__('benz').yumusat; L = np.asarray(L, float); q = np.hypot(np.abs(np.abs(L[:, 0])-.36), np.abs(np.abs(L[:, 2])-.25)); w = np.clip(1.25-q/.13, 0, 1); w = (w*w*(3-2*w))[:, None]; k = np.minimum(np.abs(np.abs(L[:, 0])-.36), np.abs(np.abs(L[:, 2])-.25)); w2 = np.clip(.55-k/.06, 0, .55)[:, None]; A = np.asarray(V, float); S1, S2 = y(A, F, 14, .55), y(A, F, 3, .5); A = A+(S2-A)*np.maximum(w2, .0); return A+(S1-A)*w
def kapitone(V, F, L, k):
    """yorgan: dikişle karelenmiş dolgu; kare ortası kabarır, dikiş hattı çukur kalır, dikişten küçük büzgüler çıkar. Çarşafın sardığı baş kenarı ve etek düz"""
    V = np.asarray(V, float); N = nrm(V, F); E = np.zeros(len(V)); CU, CV = .150, .205; ge = lambda t: max(0., min(1., t))**2*(3-2*max(0., min(1., t)))
    for i, (u, _, v) in enumerate(np.asarray(L, float)):
        a, b = (u/CU) % 1., ((v-k[2]-.30)/CV) % 1.; ka, kb = (.5-abs(a-.5))*CU, (.5-abs(b-.5))*CV; c = (1-abs(2*a-1)**2.8)*(1-abs(2*b-1)**3.2); iu, iv = math.floor(u/CU), math.floor((v-k[2])/CV); g = .82+.36*noise.noise(Vector((iu*1.7, iv*2.3, 3.)))
        bz = .0030*math.sin(TAU*v/.046+3*noise.noise(Vector((u*9, v*9, 1.))))*math.exp(-ka/.020)*(1-math.exp(-ka/.006))+.0030*math.sin(TAU*u/.050+3*noise.noise(Vector((u*9, v*9, 5.))))*math.exp(-kb/.020)*(1-math.exp(-kb/.006))
        w = ge((v-k[2]-.27)/.07)*ge((min(u-k[0], k[1]-u, k[3]-v)-.030)/.05); E[i] = (.0125*c*g+bz*.35)*w
    return __import__('benz').yumusat(V+N*E[:, None]*(1. if N[len(V)//2, 1] > 0 else -1.), F, 3, .45)
def dikis_ayir(V, F, L):
    """iki yüzü dikişte ortak köşeli kılıf: üst yüz kendi köşe kopyalarını alır, yoksa dikiş bandında doku iki ada arasında geriliyor"""
    V, L, F, k = [tuple(v) for v in V], [tuple(l) for l in L], [tuple(int(i) for i in f) for f in F], {}
    for n, f in enumerate(F):
        if max(L[i][1] for i in f) < .35: continue
        g = []
        for i in f:
            if L[i][1] < .35:
                if i not in k: k[i] = len(V); V.append(V[i]); L.append((L[i][0], .7, L[i][2]))
                i = k[i]
            g.append(i)
        F[n] = tuple(g)
    return np.array(V), F, np.array(L)
def bas_cek(V):
    """yatak takımının baş kenarı 4 cm ayak ucuna: telefon karesinin köşesinde tanınmayan beyaz bir çıkıntı kalıyordu; ayak ucuna doğru söner"""
    V = np.array(V, float); V[:, 2] += .042*np.clip((.75-V[:, 2])/1.10, 0, 1); return V
def yakin2(px, px2, x0, z1): a, b = yakin(px), yakin(px2); return lambda c, e: b(c, e) if c[0] > x0 and c[2] < z1 else a(c, e)      # telefon karesinin önündeki köşe bir kademe daha ince
def yatak_():
    bx, bz = -1.32, -.72
    with ic((bx, 0, bz)):
        grup("mob")
        for s in (-1, 1): cubuk(1.99, yuvar([(0, -.016), (.010, -.016, .004), (.160, -.016, .004), (.170, -.012, .004), (.170, .012, .004), (.160, .016, .004), (.010, .016, .004), (0, .012, .004), (0, -.016)], .004), MES, (s*.535, .17, 0), (0, 90*s, 0))
        # baş ve ayak tahtası: kemerli kayıt, tornalı ayaklar
        def kemer(w, y0, y1, dy, kal, zz, m=MES): n = 20; levha([(-w/2, y0), (w/2, y0)]+[(w/2-w*i/n, y1+dy*math.sin(math.pi*i/n)) for i in range(n+1)], kal, (0, 0, zz), m, pah=.007, eksen=0)
        def ayak(x, zz, h, top=True): K((.058, h, .058), (x, h/2, zz), MES, pah=.007, eksen=1); top and torna([(0, 0), (.026, 0), (.0285, .0015), (.029, .004), (.0265, .0065), (.0205, .0085), (.0185, .0105), (.0195, .0130)]+[(.0310*math.sin(a), .0400-.0310*math.cos(a)) for a in [math.radians(q) for q in range(40, 180, 14)]]+[(0, .0710)], (x, h-.001, zz), MES, n=36)
        [ayak(s*.535, -1.03, .985) for s in (-1, 1)]; [ayak(s*.518, 1.012, .485, False) for s in (-1, 1)]; kemer(1.03, .925, .985, .050, .034, -1.03); kemer(1.03, .565, .625, 0., .030, -1.03); [K((.050, .325, .017), (-.44+i*.11, .775, -1.03), MES, pah=.006, eksen=1) for i in range(9)]
        kemer(1.03, .455, .490, .012, .036, 1.025); levha_delik(1.03, .345, [(-.475, -.02, -.125, .125), (.02, .475, -.125, .125)], .010, MES, pah=.003, arka=.026, p=(0, .285, 1.038))
        [gobek(.44, .235, MES, yuk=.008, egim=.030, p=(s*.2475, .285, 1.028)) for s in (-1, 1)]; K((1.05, .03, 1.98), (0, .32, 0), KOY, pah=.004)
        grup("ortu"); NEV = kms("cfc9ba", tuy=.10, kir=.10, kuy=0.); CAR = kms("d8d3c7", tuy=.10, dikis="b9b3a4", kir=.20, kuy=0., bant=((.368, .0062, "5c7699"), (.3525, .0016, "5c7699"))); bat = np.load(SIM+"battaniye.npz")["kenar"] if var("battaniye") else (-.68, .82, -.40, 1.28)
        YOR = kms("2f4c76", "7d95b6", 1, .150, .26, kenar=(*[float(q) for q in bat], .034), dikis="9fb2cc", h3="c9b27a", tuy=.20); YAS = kms("d6d0c4", "9fb0c6", 1, .052, .20, kenar=(-9., .36, -9., 9., .040), dikis="-", tuy=.08, kir=.65, kuy=0.)
        KRS = ((.50, -.30, -.60, -.34, .0085, .012), (.52, -.52, -.52, .10, .0070, .010), (.30, -.40, -.46, .06, .0055, .009), (.44, -.92, -.16, .46, .0065, .010), (-.16, -.40, .30, .22, .0060, .010), (.51, -.72, -.20, .06, .0050, .008), (.10, -.86, .20, .30, .0045, .008), (.52, -.10, -.80, -.12, .0080, .012))
        def buz(c):      # şilte: gergin ama yaşanmış çarşaf; kırışığın bir yanı dik, öbür yanı yayvan (ışık tek yanından tutar)
            if c.y <= 0: n1 = noise.noise(Vector((c.x*3.1+c.z*1.7, c.z*5.2-c.x*2., 1.))); return (c.x*(1+.004*n1), c.y, c.z)
            kr = 0.
            for x0, z0, dx_, dz_, yk, en in KRS:
                uz = math.hypot(dx_, dz_); t = ((c.x-x0)*dx_+(c.z-z0)*dz_)/uz/uz; e = (-(c.x-x0)*dz_+(c.z-z0)*dx_)/uz+.018*math.sin(t*3.4+x0*9)+.010*noise.noise(Vector((c.x*7, c.z*7, x0*5))); g = 1.55*en*(.75+.6*t); q = e/(g if e > 0 else g*2.2); kr += 1.75*yk*math.exp(-q*q*.9)*max(0., min(1., 5.*t+.4))*max(0., min(1., (1.05-t)*2.2))
            n1 = noise.noise(Vector((c.x*3.1+c.z*1.7, c.z*5.2-c.x*2., 1.))); n2 = noise.noise(Vector((c.x*7., c.z*10., 4.))); r = 1-abs(noise.noise(Vector((c.x*5.+c.z*3.+.6*n1, c.z*4.-c.x*2., 7.)))); u_ = max(0., min(1., (.505-abs(c.x))/.05)); return (c.x*(1+.004*n1), c.y+(kr+.0009*r**3)*(.35+.65*u_)+.0045*n1+.0018*n2, c.z)
        with yog(.8): sl = yumru((1.02, .19, 1.99), (14, 14, 14), NEV, (0, .425, -.005), n=40, eksen=0)
        bm = bmesh.new(); bm.from_mesh(sl.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.y < -.8 or (f.normal.y > .8 and f.calc_center_median().z > .02 and abs(f.calc_center_median().x) < .47)], context='FACES')
        yk = lambda e, z1, x0: all(v.co.z < z1 and v.co.x > x0 and v.co.y > -.02 for v in e.verts); bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if yk(e, .06, -.30)], cuts=1, use_grid_fill=True); bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if yk(e, -.08, .10)], cuts=1, use_grid_fill=True); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        for v in bm.verts: v.co = Vector(buz(v.co))
        bm.to_mesh(sl.data); bm.free()
        if var("battaniye"):
            V, F, L, d = oku("battaniye"); V, L = kose(V, L, bat, [int(q) for q in d["n"]]); F = [f for f in F if not (V[list(f), 0].max() < -.60 and V[list(f), 1].max() < .46)]; V = kapitone(V, F, L, bat); V, F, L = incelt(V, F, L, yakin2(20., 9.5, .31, .0)); kumas_ekle(V, F, L, YOR, kal=.021, serit=7, ad="battaniye", pay=lambda l: dikis_pay(min(l[0]-bat[0], bat[1]-l[0], bat[3]-l[2]), .030, .0030)-.0062*max(0., min(1., (bat[2]+.34-l[2])/.08)))
        if var("carsaf"): V, F, L, d = oku("carsaf"); V = bas_cek(V); V, F, L = incelt(V, F, L, yakin2(26., 11., .36, .1)); kumas_ekle(V, F, L, CAR, kal=.0024, serit=3, ad="carsaf", pay=lambda l: dikis_pay(.515-l[2], .030, .0005))
        if var("yastik"):
            V, F, L, d = oku("yastik"); V = kose_yumusat(V, F, L); V, F, L = dikis_ayir(V, F, L); V, F, lk = incelt(V, F, L, yakin2(28., 9., .20, 9.)); alt_sil(kumas_ekle(V, F, lk, YAS, kal=.0026, serit=0, ad="yastik", kat=lambda l: .85 if l[1] > .1 else 0.), lambda l: l.y < .35 and -.345 < l.x < .285 and abs(l.z) < .232)
def ic_yastik_():
    return      # kılıfın ağzı artık yassı kapanıyor, iç yastık görünmüyor
    grup("ortu")
    with ic((-1.32, 0, -.72)): V, F, L, d = oku("yastik_ic"); agdan(V, [f[::-1] for f in F], kms("efeadd", tuy=.06), L, ad="yastik_ic", uv=np.asarray(L)[:, (0, 2)])
def komodin_():
    grup("mob")
    with ic((-.45, 0, -1.5)):
        cubuk(.45, yuvar([(-.200, -.012), (-.200, .006, .004), (-.194, .012, .004), (.194, .012, .004), (.200, .006, .004), (.200, -.002, .003), (.193, -.008, .003), (.188, -.012), (-.200, -.012)], .003), CEV, (0, .488, 0), (-90, 0, 0), uc=True)
        [K((.020, .40, .366), (s*.207, .278, -.002), CEV, pah=.004, eksen=1) for s in (-1, 1)]; K((.41, .40, .012), (0, .278, -.178), CEV, pah=.002); K((.41, .018, .36), (0, .085, 0), CEV, pah=.003); K((.40, .014, .34), (0, .300, 0), CEV, pah=.002)
        for yy, hh in ((.3855, .160), (.1965, .196)):
            with ic((0, yy, .174)): levha_delik(.390, hh, [(-.165, .165, -hh/2+.030, hh/2-.030)], .006, CEV, pah=.0025, arka=.016); gobek(.316, hh-.074, CEV, yuk=.006, egim=.018, p=(0, 0, -.006), eksen=0); torna([(0, 0), (.0135, 0), (.0145, .002), (.0085, .007), (.0075, .014), (.0135, .021), (.0160, .027), (.0135, .0325), (0, .034)], (0, 0, -.002), ALT, (90, 0, 0), 28)
        for sx in (-1, 1):
            for sz in (-1, 1): torna([(0, 0), (.010, 0), (.0115, .004), (.0165, .050), (.0205, .062), (.0215, .070), (.0185, .076), (0, .078)], (sx*.18, 0, sz*.15), CEV, n=22)
        grup("esya"); saat_(); kitap("roman", (.125, .030, .185), (.1290, .5155, .066), (0, -4, 0))      # telefonun üst ucu kitabın sırtına yaslanır (yatak_model.gd)
        for i, (a, b, c, yk) in enumerate(((-.02, -.13, 0, 0), (.012, -.142, 0, 0), (-.004, -.128, .0024, 1))): torna([(0, 0), (.0118, 0), (.0124, .0004), (.0124, .0018), (.0118, .0022), (.0105, .0019), (0, .0019)], (a, .5002+c, b), dz("9a9ea4", .36, gur=.05) if i % 2 else ALT, n=30)
SAAT = ((-.125, .5, -.095), (0, -50, 0))
SEG = {"a": (0, .0170, 0), "b": (.0088, .0085, 1), "c": (.0088, -.0085, 1), "d": (0, -.0170, 0), "e": (-.0088, -.0085, 1), "f": (-.0088, .0085, 1), "g": (0, 0, 0)}
RAK = ((-.0530, "abcdef"), (-.0225, "abgcd"), (.0225, "abcdef"), (.0530, "abcdef"))
def saat_on():
    """saat ekranının çerçevesi: gövdenin ön yüzü 14° arkaya yatık"""
    return ic((0, .0395, .0288), (-14, 0, 0))
def dilim(x, y, dik, mat, zz=0., u=.0145, e=.0034):
    a, b = u/2, e/2; P = [(-a, 0), (-a+b, -b), (a-b, -b), (a, 0), (a-b, b), (-a+b, b)]; levha([(-q, p) for p, q in P] if dik else P, .0008, (x, y, zz), mat, pah=0)
def saat_():
    with ic(*SAAT):
        P = yuvar([(.036, .004, .003), (.0385, .010, .006), (.0215, .078, .010), (-.026, .080, .014), (-.036, .010, .010), (-.034, .004, .003)], .006, 4); P = P[1:-1]; GV = dz("1c1d20", .46, gur=.03)
        bm = bmesh.new(); n = len(P); kat_ = [(-.0860, .90), (-.0845, .955), (-.0800, .99), (-.0740, 1.), (.0740, 1.), (.0800, .99), (.0845, .955), (.0860, .90)]; cz, cy = sum(p[0] for p in P)/n, sum(p[1] for p in P)/n; H_ = [[bm.verts.new((x, cy+(y-cy)*k, cz+(zz-cz)*k)) for zz, y in P] for x, k in kat_]
        for A, B in zip(H_, H_[1:]): [bm.faces.new((A[i], A[(i+1) % n], B[(i+1) % n], B[i])) for i in range(n)]
        bm.faces.new(H_[0]); bm.faces.new(H_[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); keskin(ekle(bm, GV, eksen=0, ad="saat"), 50)
        [torna([(0, 0), (.004, 0), (.005, .002), (.005, .004), (0, .004)], (a, 0, b), SYH, n=12) for a in (-.066, .066) for b in (-.024, .026)]; K((.070, .006, .018), (0, .0815, -.002), dz("34363b", .5), pah=.0028); [K((.016, .005, .012), (q, .0812, -.002), dz("34363b", .5), pah=.0022) for q in (-.062, .062)]
        with saat_on():
            cerceve(.1440, .0480, yuvar([(0, -.002), (0, .0020, .001), (.003, .0030, .001), (.0055, .0010, .001), (.0055, -.004)], .001), dz("2a2b2f", .38)); K((.1450, .0490, .003), (0, 0, -.0010), dz("0b0506", .14, gur=.01), pah=0)
            sn = dz("1d0a0a", .3, gur=.01); [dilim(x+SEG[q][0], SEG[q][1], SEG[q][2], sn, .0024) for x, _ in RAK for q in "abcdefg"]
def isikli():
    """ışıyan küçük parçalar (saat rakamları, dizüstünün uyku ışığı): dokusuz ayrı ağ"""
    grup("isikli")
    with ic((-.45, 0, -1.5)):
        with ic(*SAAT):
            with saat_on(): [dilim(x+SEG[q][0], SEG[q][1], SEG[q][2], "KIRMIZI", .0030) for x, c in RAK for q in c]; [levha([(a, b+q) for a, b in ((-.0019, -.0019), (.0019, -.0019), (.0019, .0019), (-.0019, .0019))], .0008, (0, 0, .0030), "KIRMIZI", pah=0) for q in (-.0075, .0075)]
    with ic((1.68, 0, .35)):
        with ic((-.06, .750, -.06), (0, -90, 0)): levha([(-.004, -.001), (.004, -.001), (.004, .001), (-.004, .001)], .0008, (-.12, .0095, .1172), "MAVI", pah=0)
def bardak():
    """su bardağı: kalın dipli cam + su (saydam grup; UV.x: 0 cam, .25 ağız halkası, .4 kalın dip, 1 su; UV.y: camda yükseklik 0..1)"""
    grup("bardak")
    with ic((-.318, .5002, -1.588)):      # komodinin arka kenarından 7 cm içeride
        torna([(.0312, .0150), (.0318, .024), (.0352, .100)], (0,0,0), "CAM", n=56); torna([(.0334, .100), (.0296, .0165)], (0,0,0), "CAM", n=56)
        torna([(.0352, .100), (.0350, .1012), (.0343, .1018), (.0336, .1012), (.0334, .100)], (0,0,0), "AGIZ", n=56)
        torna([(0, .0004), (.0268, .0004), (.0296, .0016), (.0308, .0050), (.0312, .0150)], (0,0,0), "DIP", n=56); torna([(.0296, .0165), (.0270, .0142), (0, .0128)], (0,0,0), "DIP", n=56)
        torna([(0, .0134), (.0268, .0148), (.0292, .0172), (.0318, .062), (.0326, .0630), (.0310, .0622), (0, .0620)], (0,0,0), "SU", n=56)
# ------------------------------------------------------------------ kitaplar
KAP = dict(roman=(12.5, 18.5, 3.), sigorta=(13.5, 19.5, 3.2), deniz=(13., 19., 2.4), sozluk=(14., 20., 4.), polis=(12.5, 18.5, 2.6))
def kitap(ad, s, p, r=(0,0,0), ezik=.0, puruz=.55):
    """yatık ciltli kitap: s (en, kalınlık, boy); sırtı -x'te. Kapak baskılı, sırt yuvarlak, yaprak ağzı içbükey, köşe ezik"""
    w0, h0, s0 = KAP[ad]; w, kal, h = s; m = resim("kapak_"+ad, puruz); T_ = w0+s0; c = .0026
    with ic(p, r), yog(1.7):
        kr = yuvar([(-w/2, -h/2, .002), (w/2, -h/2, .004), (w/2, h/2, .004), (-w/2, h/2, .002)], .004)+[]
        def kose(): n = 4; P = []; [P.extend([(cx+rr*math.cos(a0+math.pi/2*i/n), cy+rr*math.sin(a0+math.pi/2*i/n)) for i in range(n+1)]) for cx, cy, rr, a0 in ((-w/2+.0015, -h/2+.0015, .0015, math.pi), (w/2-.005, -h/2+.005, .005, 1.5*math.pi), (w/2-.005, h/2-.005, .005, 0.), (-w/2+.0015, h/2-.0015, .0015, .5*math.pi))]; return P
        for ust in (1, 0):
            o = levha(kose(), c, (0, (1 if ust else -1)*(kal/2-c/2), 0), m, (-90, 0, 0), pah=.0009); f = (lambda q: ((q.x+w/2)/w*w0/T_, q.y/h+.5)) if ust else (lambda q: (.012, .5+q.y/h*.05)); resuv(o, f)
            if ezik and ust: tekrar(o, lambda q: (q.x-ezik*.35*max(0., 1-(Vector((q.x-w/2, q.y+h/2)).length)/.030), q.y+ezik*.35*max(0., 1-(Vector((q.x-w/2, q.y+h/2)).length)/.030), q.z+ezik*max(0., 1-(Vector((q.x-w/2, q.y+h/2)).length)/.036)**1.5))
        P = [(-w/2+.0055-.0095*math.sin(math.pi*i/10)**.7, (.5-i/10)*(kal-.0002)) for i in range(11)]; bm = bmesh.new(); A = [bm.verts.new((x, y, h/2)) for x, y in P]; B = [bm.verts.new((x, y, -h/2)) for x, y in P]
        [bm.faces.new((A[i], B[i], B[i+1], A[i+1])) for i in range(10)]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bm.faces[0:1] and sum(f.normal.x for f in bm.faces) > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
        o = ekle(bm, m, eksen=2, ad="sirt"); resuv(o, lambda q: ((w0+(q.y/kal+.5)*s0)/T_, .5-q.z/h))
        bm = bmesh.new(); n = 8; ky = (kal-2*c)/2; X = lambda t: w/2-.0055-.0035*math.sin(math.pi*t); A = [bm.verts.new((X(i/n), ky-2*ky*i/n, h/2-.0035)) for i in range(n+1)]; B = [bm.verts.new((X(i/n), ky-2*ky*i/n, -h/2+.0035)) for i in range(n+1)]; a0, a1, b0, b1 = [bm.verts.new((-w/2+.002, y, zz)) for y, zz in ((ky, h/2-.0035), (-ky, h/2-.0035), (ky, -h/2+.0035), (-ky, -h/2+.0035))]
        [bm.faces.new((A[i], A[i+1], B[i+1], B[i])) for i in range(n)]; bm.faces.new([a0]+[a1][:0]+A[:0]+[a1]+A[::-1]); bm.faces.new([b0, b1]+B[::-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); ekle(bm, yaprak_sayfa(), eksen=2, ad="yaprak")
def dik_kitap(e, h, d, i, x, egik=0.):
    """raftaki dik kitap: basılı yuvarlak sırt +z'de"""
    m = resim("raf", .6); u0, u1 = i/16, (i+1)/16; r = Vector((x, 0, 0))
    with ic((x, 0, 0), (0, 0, egik)), yog(1.5):
        n = 8; P = [((k/n-.5)*e, d/2+.0065*math.sin(math.pi*k/n)**.7) for k in range(n+1)]; bm = bmesh.new(); A = [bm.verts.new((a, 0, b)) for a, b in P]; B = [bm.verts.new((a, h, b)) for a, b in P]; [bm.faces.new((A[k], A[k+1], B[k+1], B[k])) for k in range(n)]; o = ekle(bm, m, eksen=1, ad="sirt"); k_ = min(1., e/.030); resuv(o, lambda q: (u0+(u1-u0)*(.5+(q.x/e)*k_*.98), q.y/h))
        for s in (-1, 1): o = K((.0024, h, d), (s*(e/2-.0012), h/2, 0), m, pah=.0009, seg=2); resuv(o, lambda q: (u0+(u1-u0)*(.5+.40*s*0+.02*q.z), .5+q.y*.02 if False else .115))
        K((e-.005, h-.008, d-.004), (0, h/2, -.002), yaprak_sayfa(), pah=.001, seg=1)
# ------------------------------------------------------------------ dolap
def dolap_():
    grup("mob"); YAN = ahs("643c24", .95, kont=.55, olc=.72, kab=.00018, dalga=.60)      # ön yüzle aynı ahşap; cilası mat: eğik bakışta pencereyi yansıtıp soluk, saydam duruyordu
    with ic((1.45, 0, -1.5)):
        K((.965, 1.99, .50), (0, 1.060, -.015), MES, pah=.004, eksen=1); K((.96, .072, .48), (0, .036, -.015), KOY, pah=.004); TAC = yuvar([(0, 0), (.006, 0, .002), (.008, .012, .004), (.020, .020, .008), (.030, .036, .004), (.032, .050, .003), (0, .050)], .003)
        # taç silme (ön ve yanlar), gövde çerçevesi
        yy = 2.055; cubuk(.98, TAC, MES, (0, yy, .238), (90, 0, 0), m0=1, m1=1) if False else None
        with ic((0, yy, .262), (0, 180, 0)): cubuk(1.0, TAC, MES, r=(-90, 0, 0), m0=1, m1=1)
        for s in (-1, 1):
            with ic((s*.5, yy, -.008), (0, 180+90*s, 0)): cubuk(.54, TAC, MES, r=(-90, 0, 0), m0=1, m1=1)
        K((1.0, .050, .54), (0, 2.080, -.008), MES, pah=.002)
        for s in (-1, 1):
            hh = 1.945; u = .4835
            with ic((s*.2435, 1.0775, .259)):
                G = [(-.177, .177, -.900, -.055), (-.177, .177, .040, .900)]; levha_delik(u, hh, G, .0105, MES, pah=.0035, arka=.020, eksen=1); BN = yuvar([(0, -.003), (.001, .0025, .002), (.0065, .003, .002), (.011, -.003, .003), (.017, -.0105)], .002)
                for a, b, c, d in G:
                    with ic(((a+b)/2, (c+d)/2, 0)): cerceve(b-a, d-c, BN, MES, ic_=True); gobek(b-a-.030, d-c-.030, MES, yuk=.0085, egim=.032, p=(0, 0, -.0105))
            K((.020, .060, .004), (s*.0245, 1.055, .261), ALT, pah=.0018); torna([(0, 0), (.0065, 0), (.0065, .010), (.0125, .017), (.0150, .024), (.0125, .030), (0, .032)], (s*.0245, 1.068, .262), ALT, (90, 0, 0), 28)
            with ic((s*.4835, 1.060, -.012), (0, 90*s, 0)): levha_delik(.500, 1.985, [(-.175, .175, -.915, .915)], .009, YAN, pah=.0035, arka=.010, eksen=1); gobek(.340, 1.820, YAN, yuk=.007, egim=.030, p=(0, 0, -.009))      # tek göbek: ortadaki kayıt pencere ışığında ek yeri gibi duruyordu
        K((.006, 1.94, .006), (0, 1.0775, .250), KOY, pah=0)
        # üstünde eski valiz ve ağzı bantlı karton kutu
        grup("esya")
        with ic((-.16, 2.105, -.01), (0, -4, 0)):
            K((.60, .200, .38), (0, .112, 0), DER, pah=.034, seg=5); cubuk(.545, yuvar([(-.0045, -.002), (-.0045, .003, .002), (.0045, .003, .002), (.0045, -.002)], .002), DER2, (0, .118, .190)); [boru([(q-.0, .215, -.12), (q, .216, .06), (q, .206, .172), (q, .150, .1935), (q, .02, .192)], .001, DER2, 4) for q in ()]
            for q in (-.19, .19): V = [(q+e, *P_) for P_ in ((.2135, -.15), (.2150, 0.), (.2145, .13), (.205, .170), (.188, .188), (.160, .1935), (.10, .1945), (.03, .1935), (.012, .186)) for e in (-.017, .017)]; F = [(2*i, 2*i+2, 2*i+3, 2*i+1) for i in range(8)]; kumas_ekle(V, F, V, DER2, kal=.0045, serit=0, ad="kemer", eks=(0, 1)); K((.046, .038, .006), (q, .118, .1985), ALT, pah=.0025); K((.024, .016, .008), (q, .118, .2005), KARM, pah=.003)
            for sx in (-1, 1):
                for sy in (0, 1): kure(.0175, (sx*.284, .026+sy*.172, .174), ALT, s=(1.05, 1.05, 1.05), n=20)
            boru([(-.078, .118, .191), (-.076, .122, .212), (-.050, .128, .222), (.050, .128, .222), (.076, .122, .212), (.078, .118, .191)], .0088, DER, 12); [torna([(0, 0), (.011, 0), (.012, .003), (.008, .006), (0, .006)], (q, .118, .190), ALT, (90, 0, 0), 20) for q in (-.078, .078)]
        with ic((.345, 2.105, .0), (0, 9, 0)):
            krt_ = krt(); K((.290, .165, .31), (0, .0835, 0), krt_, pah=.004); [K((.143, .0035, .305), (s*.0735, .1685+.004, 0), krt_, (0, 0, s*1.6), pah=.0012, seg=2) for s in (-1, 1)]; K((.050, .0012, .312), (0, .1732, 0), dz("a07a45", .32), pah=.0004, seg=1); K((.050, .060, .0012), (0, .1425, .1552), dz("a07a45", .32), pah=.0004, seg=1)
    takim_((1.190, 1.850, -1.0950))
# ------------------------------------------------------------------ masa ve sandalye
def masa_():
    grup("mob"); rn = random.Random(9)
    with ic((1.68, 0, .35)):
        MK = yuvar([(-.300, -.014), (-.300, .008, .005), (-.294, .014, .005), (.294, .014, .005), (.300, .008, .005), (.300, -.004, .004), (.291, -.014), (-.300, -.014)], .004)
        with ic((0, .736, 0), (0, 90, 0)): cubuk(1.12, MK, CEV, r=(-90, 0, 0), uc=True)
        for sx in (-1, 1):
            for sz in (-1, 1): x, zz = sx*.262, sz*.515; K((.050, .155, .050), (x, .6445, zz), CEV, pah=.005, eksen=1); torna([(0, 0), (.0135, 0), (.0155, .006), (.0135, .020), (.0215, .420), (.0235, .500), (.0185, .520), (.0250, .540), (.0250, .550), (.0205, .5675), (0, .5675)], (x, 0, zz), CEV, n=24)
        [K((.020, .095, .98), (q, .672, 0), CEV, pah=.003, eksen=2) for q in (-.262, .266)]; [K((.47, .095, .020), (0, .672, s*.515), CEV, pah=.003, eksen=0) for s in (-1, 1)]
        with ic((-.2735, .672, .235), (0, -90, 0)): K((.452, .098, .006), (0, 0, -.0060), SYH, pah=.001); K((.440, .086, .015), (0, 0, -.0005), CEV, pah=.0045, seg=4, eksen=0); torna([(0, 0), (.010, 0), (.008, .006), (.007, .012), (.0125, .019), (.0125, .025), (0, .028)], (0, 0, -.002), ALT, (90, 0, 0), 24)
        grup("esya")
        with ic((-.06, .750, -.06), (0, -90, 0)):      # dizüstü: kapağı yarı inik, uyku ışığı
            GR = dz("6f747b", .46, gur=.03); KP = yuvar([(-.1675, -.116), (.1675, -.116, .010), (.1675, .116, .010), (-.1675, .116, .010), (-.1675, -.116, .010), (.1675, -.116)], .010, 4)[1:-1]; levha(KP, .0135, (0, .0085, 0), GR, (-90, 0, 0), pah=.003, eksen=0); K((.288, .0016, .108), (0, .0150, -.034), SYH, pah=.0006, seg=1); [K((.0165 if not (j == 4 and 4 <= i <= 9) else .0195, .0022, .0155), (-.133+i*.0190, .0162, -.078+j*.0205), dz("4a4d55", .62), pah=.0007, seg=2) for i in range(15) for j in range(5)]; K((.098, .0010, .062), (0, .0150, .070), mtl("5c6066", .38), pah=.0004, seg=1)
            with ic((0, .0165, -.110), (-24, 0, 0)):
                levha([(x, y*.96+.111) for x, y in KP], .0062, (0, 0, 0), GR, pah=.0024, eksen=0); K((.318, .202, .0016), (0, .113, .0030), dz("14161c", .30, gur=.02), pah=.0006, seg=1)
            [torna([(0, -.030), (.0055, -.030), (.0055, .030), (0, .030)], (s*.115, .0155, -.111), SYH, (0, 0, 90), 16) for s in (-1, 1)]
        with ic((.13, .750, -.385), (0, 14, 0)):      # masa lambası (kapalı); başı dizüstünün klavyesine bakar
            KR_ = dz("7a1f1c", .34, gur=.05); torna([(0, 0), (.074, 0), (.078, .003), (.079, .009), (.072, .018), (.030, .026), (.014, .030), (.012, .040), (0, .041)], (0,0,0), KR_, n=44); q = [(0, .036, 0), (-.020, .300, .020), (-.150, .345, .165)]; [boru([a, b], .0062, dz("8d9196", .42, gur=.04), 14, False) for a, b in zip(q, q[1:])]; kure(.0135, q[1], SYH); kure(.0135, q[2], SYH)
            with ic(q[2], (-24, -40, 0)): torna([(.021, .034), (.026, .030), (.034, .004), (.052, -.040), (.075, -.085), (.0775, -.0855), (.0775, -.083), (.055, -.037), (.037, .006), (.029, .033), (.021, .038)], (0, -.01, 0), KR_, n=44, kapali=True); torna([(0, .042), (.018, .040), (.022, .032), (.022, .020)], (0, -.01, 0), KR_, n=28); kure(.022, (0, -.055, 0), dz("d8d8d0", .2, gur=.02))
        boru([(.195, .756, -.45), (.26, .7545, -.47), (.292, .745, -.47), (.301, .70, -.47), (.300, .30, -.46), (.296, .008, -.44)], .0033, SYH, 8)
        with ic((.19, .750, .20)):
            FN = dz("d8d2c2", .24, gur=.04); torna([(0, 0), (.034, 0), (.0365, .002), (.040, .008), (.0405, .088), (.0398, .0925), (.0385, .0935), (.0370, .0925), (.0365, .088), (.0362, .010), (0, .009)], (0,0,0), FN, n=48); boru([(.0385, .076, 0), (.056, .080, 0), (.069, .068, 0), (.071, .048, 0), (.063, .026, 0), (.0385, .018, 0)], .0056, FN, 12)
            for a, h, e in ((.4, "b7862a", 13), (2.2, "24508a", 12), (3.9, "8a2420", 14), (5.2, "1c1c1e", 11)):
                with ic((math.cos(a)*.018, .012, math.sin(a)*.018), (math.sin(a)*e, 0, -math.cos(a)*e)): torna([(0, 0), (.0038, 0), (.0038, .142), (.0036, .145), (.0012, .157), (.0004, .160), (0, .1602)], (0,0,0), dz(h, .38, gur=.03), n=8)
        with ic((.10, .750, .42), (0, -84, 0)):
            for i, (h, a) in enumerate((("6d7a86", 2), ("3f5a48", -4), ("a88a4a", 3))):
                with ic((.003*i, .006+i*.0125, 0), (0, a, 0)): [K((.235, .0016, .315), (0, s*.0050, 0), krt(h), pah=.0006, seg=2) for s in (-1, 1)]; [K((.222, .0022, .300), (.004+rn.uniform(-.002, .002), q*.0026, rn.uniform(-.002, .002)), dz("d9d4c6", .85), (0, rn.uniform(-.8, .8), 0), pah=.0004, seg=1) for q in (-1, 0, 1)]; torna([(0, -.157), (.0050, -.157), (.0050, .157), (0, .157)], (-.1165, 0, 0), krt(h), (90, 0, 0), 14)
            [K((.21, .0009, .297), (rn.uniform(-.01, .01), .0392+i*.0011, rn.uniform(-.01, .01)), dz("dcd8cc", .85, gur=.03), (0, rn.uniform(-7, 7), 0), pah=.0002, seg=1) for i in range(5)]; ekr(.200, .287, "belge", (0, .0452, 0), (-90, 0, 4), k=1.4) if False else None
        with ic((-.10, .750, .26), (0, 28, 0)): zeka_kupu((0, .029, 0))
        with ic((-.17, .752, .44), (0, 20, 0)):
            torna([(0, 0), (.050, 0), (.054, .002), (.078, .010), (.081, .0125), (.078, .0130), (.054, .0052), (0, .0048)], (0, -.002, 0), dz("d2d0c8", .28, gur=.03), n=52); SI = z._bir("simit", lambda m: (lambda v, g: m.son(m.kar(m.ara(v, .22, .30), z.hx("e2c48a"), m.kar(m.ara(g, .3, .7), z.hx("8a4a1c"), z.hx("a8622a"))), .62, 0., m.ara(v, .18, .34, 1., 0.), .0012))(m.vor(m.loc, 110.), m.gur(m.loc, 18., 3)))
            bm = bmesh.new(); n, m_ = 56, 12; Hh = []
            for i in range(n):
                a = TAU*i/n; r1 = .0135+.0018*math.sin(a*9.); Hh.append([bm.verts.new(((.050+r1*math.cos(TAU*k/m_+a*4.5*0)+.0012*math.sin(a*9+TAU*k/m_*2))*math.cos(a), .0158+r1*math.sin(TAU*k/m_), (.050+r1*math.cos(TAU*k/m_)+.0012*math.sin(a*9+TAU*k/m_*2))*math.sin(a))) for k in range(m_)])
            [bm.faces.new((Hh[i][k], Hh[(i+1) % n][k], Hh[(i+1) % n][(k+1) % m_], Hh[i][(k+1) % m_])) for i in range(n) for k in range(m_)]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces); ekle(bm, SI, ad="simit")
        yumru((.060, .034, .102), (2.4, 2.4, 2.4), dz("3c3f46", .5), (-.16, .764, -.30), (0, 85, 0), n=8, f=lambda c: (c.x, c.y if c.y > 0 else c.y*.75, c.z))
        boru([(.10, .7575, -.20), (.20, .7565, -.25), (.285, .752, -.24), (.302, .72, -.24), (.300, .55, -.24), (.296, .10, -.30), (.20, .006, -.36)], .0033, SYH, 8)
    sandalye_()
def sandalye_():
    grup("mob"); MN = kms("4c5a45", tuy=.12)
    with ic((1.10, 0, .35), (0, 90, 0)):      # yerelde sırt -z'de (dünyada -x)
        for s in (-1, 1): torna([(0, 0), (.0105, 0), (.0125, .004), (.0150, .18), (.0135, .190), (.0170, .200), (.0170, .420), (.0150, .440), (0, .440)], (s*.182, 0, .175), SND, n=20); boru([(s*.190, 0., -.225), (s*.184, .22, -.203), (s*.178, .44, -.185), (s*.175, .66, -.208), (s*.172, .893, -.2540)], .0145, SND, 14, adim=5); K((.022, .040, .350), (s*.180, .425, -.005), SND, pah=.005, eksen=2)
        K((.41, .024, .335), (0, .447, .0375), SND, pah=.009); yumru((.395, .058, .325), (7, 2.6, 7), MN, (0, .478, .037), n=12, f=lambda c: (c.x, c.y*(1-.10*math.exp(-(c.x*c.x+c.z*c.z)/.012)) if c.y > 0 else c.y*.6, c.z), eksen=0)
        for q in (.62, .75, .88): zz = -.215-(q-.6)*.13; tekrar(K((.345, .058, .017), (0, q, zz), SND, pah=.006, eksen=0), lambda c: (c.x, c.y, c.z-.010*(1-(c.x/.172)**2)))
        levha([(-.170, .872), (.170, .872)]+[(.170-.340*i/24, .928+.074*max(0., math.cos(math.pi*(.170-.340*i/24)/.186/2))**1.3) for i in range(25)], .021, (0, 0, -.2575), SND, pah=.007, eksen=0); [boru([(s*.184, .18, -.205), (s*.183, .18, .176)], .0095, SND, 12, False) for s in (-1, 1)]; boru([(-.183, .24, .176), (.183, .24, .176)], .0095, SND, 12, False)
def yuzeyde(P, F, A, q, dis=0.):
    """kalıptaki (u, v) noktasının benzetimden çıkan yüzeydeki yeri (+ dışa `dis`)"""
    P3 = P[F]; N = nrm(A, [tuple(f) for f in F]); a, b, c = P3[:, 0], P3[:, 1], P3[:, 2]; D = (b[:, 0]-a[:, 0])*(c[:, 1]-a[:, 1])-(c[:, 0]-a[:, 0])*(b[:, 1]-a[:, 1]); r = []
    for u, v in q:
        w1 = ((u-a[:, 0])*(c[:, 1]-a[:, 1])-(c[:, 0]-a[:, 0])*(v-a[:, 1]))/D; w2 = ((b[:, 0]-a[:, 0])*(v-a[:, 1])-(u-a[:, 0])*(b[:, 1]-a[:, 1]))/D; k = int(np.argmax(np.minimum(np.minimum(w1, w2), 1-w1-w2))); w = np.array((1-w1[k]-w2[k], w1[k], w2[k])); n = w@N[F[k]]; r.append((w@A[F[k]]+n/np.linalg.norm(n)*dis, n/np.linalg.norm(n)))
    return r
def takim_(p):
    """dolap kapağına asılı takım (askida.py): gömlek, kravat, ceket; pirinç kancada tel çengelli askı"""
    import askida as q; CK = kms("7a7269", "a79e91", 1, .034, .070, tuy=.10); CKD = kms("6c655c", tuy=.10); AST = dz("7a2f3b", .60, gur=.10); GM = kms("d9d8d2", "a9bccf", 1, .016, .22, tuy=.05); KR = kms("8a2029", "d0a850", 3, .046, .15, tuy=.05, puruz=.66); DG = dz("15161a", .35); TEL = mtl("b9bcc0", .30)
    dis = lambda V, F: float((nrm(V, F)[:, 2]).sum()) < 0
    def ku(A, mat, kal=.0040, ic=None, ad="takim", kapali=False):
        V, F, L, nu, nv = A
        if kapali: N_ = nrm(V, F); G = V.reshape(nv+1, nu+1, 3); t = float((N_.reshape(nv+1, nu+1, 3)*(G-G.mean(1)[:, None])).sum()) < 0
        else: t = dis(V, F)
        kumas_ekle(V, F, L, mat, kal=kal, ic=ic, serit=0 if ic is None else 4, ad=ad, eks=(0, 1), ters=t)
    def dugme(p, r=.0092): torna([(0, 0), (.90*r, 0), (r, .0014), (.92*r, .0032), (.62*r, .0027), (0, .0025)], p, DG, (90, 0, 0), 18)
    with ic(p, (0, -36, -1.3)):      # askı kancada yatağa doğru dönmüş: yastıktan da ceket okunur
        grup("ortu"); ku(q.gomlek(), GM, .002); [ku(q.gyaka(s), GM, .0030, GM) for s in (-1, 1)]; a, b = q.kravat(); ku(a, KR, .0030); ku(b, KR, .0012, kapali=True)
        for s in (-1, 1): ku(q.parca(s), CK, .0046, AST); ku(q.klapa(s), CKD, .0036); ku(q.kol(s), CK, .0036, AST, kapali=True)
        ku(q.yaka(), CKD, .0044, CKD)
        for y in (q.DG, q.DG-.105): dugme((-.004, y, q.yuz(0, y)+.0105))
        for s in (-1, 1):      # cep kapağı, göğüs cebinin biyesi, gömlek manşeti
            def yama(x0, x1, y0, y1, egim, kal, mat, nu=14, nv=4):
                V = []; L = []
                for j in range(nv+1):
                    for i in range(nu+1): u, v = i/nu, j/nv; x = x0+(x1-x0)*u; y = y0+(y1-y0)*v+egim*(u-.5)-.004*v*(1-abs(2*u-1)**6); V.append((s*x, y, q.yuz(x, y)+q.kat(s, x, y)+.0045+.0015*math.sin(math.pi*v))); L.append((s*(x+.5), y, 0.))
                ku((np.array(V), q.izg(nu, nv), np.array(L), nu, nv), mat, kal)
            yama(.062, .172, -.470, -.515, -.010, .0036, CK)
            if s > 0: yama(.098, .166, -.205, -.222, .010, .0030, CKD, 10, 2)
            V, F, L, nu, nv = q.kol(s); R = V.reshape(nv+1, nu+1, 3)[-1]; c = R.mean(0); W = np.concatenate([c+(R-c)*k+np.array((0, dy, 0)) for k, dy in ((.84, .012), (.84, -.004), (.85, -.009))]); ku((W, q.izg(nu, 2), np.array([(i/nu*.3, -.012*j, 0.) for j in range(3) for i in range(nu+1)]), nu, 2), GM, .0024, GM, kapali=True)
            for k in range(3): z_ = R[int(nu*.10)]; dugme((s*abs(z_[0])*1.0, -.572+k*.017, z_[2]+.0022), .0062)
        grup("mob"); AHS_ = SND; TELK = [(0, .020, .026), (0, .052, .026)]+[(.0165*math.cos(a)-.0145, .0790+.0165*math.sin(a), .026) for a in [math.radians(-50+i*23) for i in range(12)]]; boru(TELK, .0026, TEL, 8)
        torna([(0, -.020), (.0135, -.018), (.0150, -.006), (.0125, .012), (.0060, .022), (0, .024)], (0, .012, .026), AHS_, n=20)      # ahşap askının boynu
    PR = mtl("b08a3c", .34); zk = -1.240; kx, ky, kz = p[0]+.006, p[1]+.093, p[2]+.026      # kapaktaki uzun kollu pirinç kanca
    torna([(0, 0), (.0190, 0), (.0205, .0020), (.0185, .0045), (.0080, .0065), (0, .0070)], (kx, ky-.004, zk), PR, (90, 0, 0), 28); boru([(kx, ky-.004, zk+.002), (kx, ky-.014, zk+.050), (kx, ky-.010, kz-.030), (kx, ky-.002, kz), (kx, ky+.018, kz+.016)], .0046, PR, 12, adim=4); kure(.0075, (kx, ky+.022, kz+.018), PR, n=16)
def ceket_():
    """ikiye katlanıp arkalığın üstünden atılmış takım ceketi (ceket2.py): ön kenar düğmeli, cep kapağı, düğmeli kol ağzı, klapa oturak yanında; üstünde kravat"""
    if not var("ck_govde"): return
    grup("ortu"); CK = kms("7a7269", "a79e91", 1, .034, .070, tuy=.10); CKD = kms("6c655c", tuy=.10); AST = dz("7a2f3b", .60, gur=.10); V, F, L, d = oku("ck_govde"); P = d["P"].astype(float); A = np.asarray(V, float); T_ = np.array(F, int)
    kumas_ekle(V, F, L, CK, kal=.0055, ic=AST, ad="ceket", eks=(0, 1), ters=CK_TERS); S_ = -1. if CK_TERS else 1.
    def dugme(p, y, r=.0098):
        q = Vector(y).to_track_quat('Y', 'X').to_euler('YXZ'); torna([(0, 0), (.90*r, 0), (r, .0014), (.92*r, .0032), (.62*r, .0027), (0, .0025)], tuple(np.asarray(p)+np.asarray(y)*.0002), dz("15161a", .35), tuple(math.degrees(a) for a in (q.x, q.y, q.z)), 18)
    for v in (.055, .165): (p, y), = yuzeyde(P, T_, A, [(-.128, v)], .0029*S_); dugme(p, y*S_)
    def yama(ad, sinir, nu, nv, mat, dis=.0062, kal=.0040):      # kalıbın üstüne oturan ikinci kat: sinir(s, t) -> (u, v)
        q = [sinir(i/nu, j/nv) for j in range(nv+1) for i in range(nu+1)]; W = np.array([p for p, _ in yuzeyde(P, T_, A, q, dis*S_)]); W = __import__('benz').yumusat(W, izg(nu, nv), 2, .4); kumas_ekle(W, izg(nu, nv), [(u, -v, 0.) for u, v in q], mat, kal=kal, serit=0, ad=ad, eks=(0, 1), ters=not CK_TERS)
    izg = lambda nx, nz: [(j*(nx+1)+i, (j+1)*(nx+1)+i, (j+1)*(nx+1)+i+1, j*(nx+1)+i+1) for j in range(nz) for i in range(nx)]
    yama("kapak", lambda s, t: (-.092+.140*s, .176+.016*s+t*(.050-.007*abs(2*s-1)**6)), 18, 6, CK)      # cep kapağı
    yama("klapa", lambda s, t: (-.150+s*(.012+.070*min(1., (1-t)*1.0+.0)), -.322+t*.285), 7, 26, CKD); yama("yaka", lambda s, t: (-.150+.150*s, -.330+.045*t), 14, 5, CKD, .0100)
    V, F, L, d = oku("ck_kol"); n, m = int(d["n"]), int(d["m"]); G = np.asarray(V).reshape(m+1, n+1, 3); N_ = nrm(V, F).reshape(m+1, n+1, 3); kumas_ekle(V, F, L, CK, kal=.0045, ic=AST, serit=6, ad="kol", eks=(0, 1), ters=bool((N_*(G-G.mean(1)[:, None])).sum() < 0))
    i = min((i for i in range(n)), key=lambda i: G[m-5, i, 2]+.35*abs(G[m-5, i, 0]-G[m-5, :, 0].min()-.022)); c = G.mean(1)
    for k in range(4): j = m-3-k*2; p = G[j, i]; y = N_[j, i]*np.sign(N_[j, i].dot(p-c[j])); dugme(p+y*.0022, y, .0072)
    KR = kms("8a2029", "d0a850", 3, .046, .15, tuy=.05, puruz=.66); V, F, L, d = oku("kravat"); kumas_ekle(V, F, L, KR, kal=.0036, serit=2, ad="kravat", eks=(0, 1), ters=True)
CK_TERS = False
def zeka_kupu(p):
    R6 = {(0, 1): "c9a21c", (0, -1): "d8d8d4", (1, 1): "b02a1c", (1, -1): "c8641c", (2, 1): "1e4f9a", (2, -1): "1f7a3a"}; rn = random.Random(4); a = .019; hh = list(R6.values())
    with ic(p):
        for i in range(3):
            for j in range(3):
                for k in range(3):
                    if (i, j, k) != (1, 1, 1): K((a*.985,)*3, ((i-1)*a, (j-1)*a, (k-1)*a), SYH, pah=.0016, seg=2)
        for ek in range(3):
            for s in (-1, 1):
                for i in range(3):
                    for j in range(3): q = [0, 0, 0]; q[ek] = s*(a*1.5); q[(ek+1) % 3] = (i-1)*a; q[(ek+2) % 3] = (j-1)*a; b = [a*.80]*3; b[ek] = .0012; K(b, q, dz(rn.choice(hh) if rn.random() < .55 else R6[(ek, s)], .32, gur=.02), pah=.0005, seg=1)
# ------------------------------------------------------------------ duvarlar
RSM = lambda en=.030, k=.020: yuvar([(0, -.001), (0, .010, .002), (.0045, .013, .002), (en*.35, .014, .002), (en*.55, k, .004), (en*.85, k, .004), (en, k*.72, .003), (en, -.001)], .003)
def duvar_():
    grup("esya")
    # başucunda nazar boncuğu (çapı 9 cm): üst üste dökülmüş dört cam halka, çivide sicimle asılı
    with ic((-.850, 1.475, -D/2)):
        q_ = .68; O = lambda *v: tuple(t*q_ for t in v); CM = lambda h: dz(h, .15, gur=.03, kab=.00003); SC = kms("b9a98a", tuy=.1); BR = lambda P, r, m, n: boru([O(*p) for p in P], r*q_, m, n)
        for h, P in (("173a8c", [(0, .001), (.060, .001), (.0655, .004), (.0665, .009), (.0635, .0135), (.050, .0165), (.037, .0175), (0, .0175)]), ("e2e6e6", [(0, .0160), (.0365, .0160), (.0372, .0178), (.0345, .0194), (.024, .0200), (0, .0200)]), ("5aa9dc", [(0, .0188), (.0235, .0188), (.0240, .0204), (.0215, .0217), (.012, .0221), (0, .0221)]), ("0b0d14", [(0, .0208), (.0108, .0208), (.0112, .0222), (.0095, .0233), (0, .0238)])):
            torna([O(*p) for p in P], O(0, -.0035 if h != "173a8c" else 0, 0), CM(h), (90, 0, 0), 40)
        [BR([(0, .142, .0135), (s*.0050, .112, .0125), (s*.0035, .082, .0115), (s*.0012, .0640, .0100)], .0016, SC, 6) for s in (-1, 1)]; torna([(0, -.004), (.0016, -.004), (.0016, .0125), (.0036, .0128), (.0034, .0140), (0, .0143)], O(0, .1415, 0), KARM, (90, 0, 0), 12)
        BR([(0, -.0640, .0095), (.0004, -.080, .0100), (0, -.112, .0100)], .0015, SC, 6); kure(.0072*q_, O(.0002, -.0745, .0098), CM("173a8c"), n=16); kure(.0050*q_, O(.0003, -.0868, .0100), CM("e2e6e6"), n=14)
        for i in range(7): q = TAU*i/7; BR([(0, -.0935, .0100), (math.cos(q)*.0030, -.103, .0105+math.sin(q)*.0026), (math.cos(q)*.0050, -.128-.002*(i % 3), .0110+math.sin(q)*.0040)], .0013, kms("22408a", tuy=.1), 5)
    with ic((W/2, 1.55, .35), (0, -90, 0)): cerceve(.526, .366, RSM(.036, .022), dz("4a3018", .50, gur=.08), (0, 0, .001)); ekr(.530, .370, "belge", (0, 0, .0055), puruz=.86)      # yazısını oyun koyar
    with ic((W/2, .905, -.715), (0, -90, 0)): saz_((0, 0, 0))
    with ic((W/2, 1.50, 1.22), (0, -90, 0)):       # sigorta takvimi
        ekr(.30, .42, "takvim", (0, 0, .0045), bom=.004, n=10); K((.30, .42, .0016), (0, 0, .0022), dz("c9c4b4", .85), pah=.0005, seg=1); [torna([(.0070+.0011*math.cos(TAU*k/6), .0011*math.sin(TAU*k/6)) for k in range(6)], (-.130+i*.0200, .2115, .0045), KROM, (0, 0, 90), 14, kapali=True) for i in range(14)]; boru([(-.045, .214, .005), (0, .240, .005), (.045, .214, .005)], .0016, KROM, 6); torna([(0, 0), (.0045, 0), (.0045, .003), (.0020, .006), (.0020, .012), (0, .012)], (0, .239, 0), KROM, (90, 0, 0), 14)
    for ad, w, h, zz, yy, eg, m in (("resim_kedi", .20, .26, -1.40, 1.600, .6, KOY), ("resim_kopru", .30, .21, -1.02, 1.665, -.8, CEV), ("resim_cay", .20, .26, -.66, 1.585, .4, KOY)):
        with ic((-W/2, yy, zz), (0, 90, eg)): cerceve(w-.004, h-.004, RSM(.024, .017), m, (0, 0, .001)); ekr(w, h, ad, (0, 0, .0050), k=2.)
    rn = random.Random(21)      # raf
    with ic((-W/2, 1.42, .15), (0, 90, 0)):
        cubuk(.95, yuvar([(-.002, -.011), (-.002, .011), (-.205, .011, .004), (-.212, .005, .004), (-.212, -.005, .004), (-.205, -.011, .004), (-.002, -.011)], .003), MES, r=(-90, 0, 0), uc=True)
        for s in (-1, 1): boru([(s*.36, -.017, .185), (s*.36, -.017, .040), (s*.36, -.024, .014), (s*.36, -.050, .0075), (s*.36, -.160, .0075)], .0062, KARM, 10); boru([(s*.36, -.018, .150), (s*.36, -.075, .075), (s*.36, -.135, .012)], .0050, KARM, 10)
        with ic((0, .0112, .098)):
            x = -.452
            for i, (e, h) in enumerate(((.030, .212), (.024, .195), (.034, .226), (.021, .188), (.028, .205), (.030, .218), (.019, .180), (.033, .232), (.026, .200), (.022, .192), (.029, .214), (.025, .206))): dik_kitap(e, h, .148+rn.uniform(-.006, .006), i, x+e/2); x += e+.0012
            sn = math.radians(11); dik_kitap(.024, .196, .146, 13, x+.196*math.sin(sn)*0+.0125+.042, 11)
            for q, (i, e) in enumerate(((12, .030), (15, .026))):
                with ic((.350, .0+(.015 if q == 0 else .043), .0), (0, 90+(4 if q else -6), 0)):
                    with ic((0, 0, 0), (0, 0, 90)): dik_kitap(e, .205, .148, i, 0) if False else None
        with ic((.285, .011, .10), (0, 25, 0)): yelkenli_()
        with ic((.420, .011, .095)): torna([(0, 0), (.026, 0), (.028, .003), (.026, .008), (.016, .014), (.014, .040), (.026, .052), (.040, .075), (.043, .100), (.038, .128), (.026, .142), (.0235, .146), (.0265, .154), (.025, .156), (.021, .148), (.030, .128), (0, .120)], (0,0,0), dz("3f6f78", .30, gur=.10), n=44)
def saz_(p):
    """duvarda asılı bağlama: dilimli armut tekne, ladin göğüs, uzun sap, geriye kırık burguluk, üç sıra tel. Yerel: y yukarı (0 teknenin dibi), z odaya"""
    grup("esya"); KO, AC, LD, SP_ = ahs("5a3420", .48, kab=.00010, dalga=.4), ahs("8f5f34", .48, kab=.00010, dalga=.4), ahs("c79a5c", .55, kont=.45, olc=2.4, kab=.00008, dalga=.25), ahs("4a2a1a", .50, kab=.00010, dalga=.4); TL = mtl("c8c2b0", .30); BT = .400; Y1 = .905
    en = lambda t: .0165+.0985*(math.sin(math.pi*min(1., max(0., t))**.60)**.85 if 0 < t < 1 else 0.)*(1-.0*t); de = lambda t: .020+.080*(math.sin(math.pi*min(1., max(0., t))**.66)**.8 if 0 < t < 1 else 0.); on = .112
    with ic(p):
        n, m = 18, 22; T_ = [.5-.5*math.cos(math.pi*(j/m)) for j in range(m+1)]; V = []
        for t in T_:
            w = en(t) if t > 0 else .004; h = de(t) if t > 0 else .010
            for i in range(n+1): a = math.pi*i/n; V.append((-w*math.cos(a), t*BT, on-h*math.sin(a)**.85))
        for q in (0, 1):      # dilimler: iki ayrı ağaç, ikişer kesit
            F = [(j*(n+1)+i, (j+1)*(n+1)+i, (j+1)*(n+1)+i+1, j*(n+1)+i+1) for j in range(m) for i in range(n) if (i//2) % 2 == q]; N_ = nrm(V, F); c = np.array((0, .15, on)); f = F[len(F)//2]; ters = N_[f[0]].dot(np.array(V[f[0]])-c) < 0; agdan(V, [g[::-1] for g in F] if ters else F, KO if q else AC, [(v[1], v[0], v[2]) for v in V], ad="tekne2")
        R = [(-en(t) if t else -.004, t*BT) for t in T_]; R = R+[(-x, y) for x, y in R[::-1]]; levha([(x*1.012, y) for x, y in R], .0034, (0, 0, on+.0012), SP_, pah=.0012, eksen=1); levha([(x*.955, .004+y*.985) for x, y in R], .0030, (0, 0, on+.0021), LD, pah=.0010, eksen=1)
        # sap ve klavye
        with ic((0, 0, on)): sp = [(.0165, .0), (.0150, -.0085), (.0100, -.0160), (0., -.0190), (-.0100, -.0160), (-.0150, -.0085), (-.0165, .0)]; H_ = [[(x*k, y, zz*k) for x, zz in sp] for y, k in ((BT*.93, 1.), (.62, .90), (Y1, .80))]; loft(H_, AC); levha([(-.0160, BT*.86), (.0160, BT*.86), (.0128, Y1), (-.0128, Y1)], .0036, (0, 0, .0018), SP_, pah=.0008, eksen=1)
        for y in (.422, .447, .474, .503, .534, .567, .602, .640, .680, .723, .769, .818, .868): w = .0160-.0032*(y-.344)/.561; K((w*2+.0015, .0012, .0012), (0, y, on+.0040), dz("d8d2be", .5), pah=0)
        K((.0265, .0050, .0075), (0, Y1, on+.0030), dz("e4dcc4", .4), pah=.001)
        with ic((0, Y1, on-.004), (-16, 0, 0)):
            levha([(-.0128, 0), (.0128, 0), (.0150, .060), (.0135, .128), (.0070, .140), (-.0070, .140), (-.0135, .128), (-.0150, .060)], .0150, (0, 0, 0), AC, pah=.0030, eksen=1); BR = [(0, 0), (.0030, 0), (.0024, .018), (.0036, .021), (.0085, .026), (.0098, .034), (.0062, .042), (0, .043)]
            for i, (x, y) in enumerate(((-.0070, .026), (.0070, .046), (-.0070, .068), (.0070, .090))): torna([(0, 0), (.0028, 0), (.0026, .012), (.0070, .017), (.0082, .024), (.0050, .031), (0, .032)], (x, y, .0070), SP_, (90, 0, 0), 14)
            for i, y in enumerate((.036, .072, .106)): torna(BR, (-.0125, y, 0), SP_, (0, 0, 90), 14)
        # alt eşik, tel takacağı, teller (üç sıra), askı ipi ve çivi
        K((.062, .0055, .0085), (0, .088, on+.0070), SP_, pah=.0016); K((.030, .010, .006), (0, .006, on+.0030), SP_, pah=.002)
        for x in (-1, 0, 1): boru([(x*.0085, .008, on+.0050), (x*.0110, .088, on+.0122), (x*.0072, Y1, on+.0075), (x*.0060, Y1+.055, on-.006)], .00150, TL, 5, False)
        boru([(0, Y1+.120, on-.040), (.006, Y1+.150, .060), (0, Y1+.172, .012), (-.006, Y1+.150, .060), (0, Y1+.120, on-.040)], .0022, kms("7a2a24", tuy=.2), 6); torna([(0, 0), (.0022, 0), (.0022, .020), (.0052, .0205), (.0050, .0230), (0, .0235)], (0, Y1+.166, 0), KRN, (90, 0, 0), 12)
def yelkenli_():
    bm = bmesh.new(); Hh = []; n = 14
    for j in range(17):
        t = j/16; x = -.105+.215*t; en = .021*math.sin(math.pi*min(1., .16+t*.84))**.6*(1. if t < .7 else 1-((t-.7)/.3)**2.2)+.0006; ust = .048+.010*(2*t-1)**2; alt = .018+.012*max(0., (t-.72)/.28)**2; Hh.append([bm.verts.new((x, alt+(ust-alt)*(q/7)**.8 if q <= 7 else alt+(ust-alt)*((14-q)/7)**.8, (en*(q/7)**.45)*(1 if True else 1) if q <= 7 else 0.)) for q in range(8)]+[bm.verts.new((x, alt+(ust-alt)*((7-q)/7)**.8, -en*((7-q)/7)**.45)) for q in range(0, 7)])
    m = len(Hh[0])
    for A, B in zip(Hh, Hh[1:]): [bm.faces.new((A[i], A[(i+1) % m], B[(i+1) % m], B[i])) for i in range(m)]
    bm.faces.new(Hh[0]); bm.faces.new(Hh[-1]); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); keskin(ekle(bm, CEV, eksen=0, ad="tekne"), 50)
    K((.110, .010, .052), (0, .005, 0), KOY, pah=.004); [torna([(0, .009), (.0032, .009), (.0032, .024), (0, .024)], (q, 0, 0), ALT, n=10) for q in (-.03, .035)]; torna([(0, .040), (.0032, .040), (.0024, .250), (0, .252)], (0,0,0), MES, n=10); boru([(.002, .064, 0), (.088, .070, 0)], .0022, MES, 8, False); BZ = kms("d3c7ab", tuy=.05)
    for P, by in ((((.005, .070), (.090, .076), (.005, .240)), .010), (((-.005, .062), (-.088, .060), (-.004, .215)), .008)):
        a, b, c = [Vector((*q, 0)) for q in P]; n = 7; V, F, ix = [], [], {}
        for i in range(n+1):
            for j in range(n+1-i): u, v = i/n, j/n; q = a*(1-u-v)+b*u+c*v; ix[(i, j)] = len(V); V.append((q.x, q.y, by*(1-u-v)*(u+v)*4*(.5+u)))
        F = [(ix[(i, j)], ix[(i+1, j)], ix[(i, j+1)]) for i in range(n) for j in range(n-i)]+[(ix[(i+1, j)], ix[(i+1, j+1)], ix[(i, j+1)]) for i in range(n) for j in range(n-i-1)]; kumas_ekle(V, F, V, BZ, kal=.0014, ad="yelken", eks=(0, 1))
def afis_():
    """kapı duvarı: çerçeveli İstanbul afişi, askılık (şemsiye, bez çanta), altında ayakkabı ve evrak çantası"""
    grup("esya")
    with ic((-.405, 1.52, D/2), (0, 180, 0)): cerceve(.616, .856, RSM(.028, .024), KOY, (0, 0, .001)); ekr(.620, .860, "afis", (0, 0, .0060), k=2.8)
    with ic((.285, 1.66, D/2), (0, 180, 0)):
        tekrar(K((.48, .086, .020), (0, 0, .010), MES, pah=.007), lambda c: c)
        for q in (-.17, 0., .17): torna([(0, 0), (.014, 0), (.016, .002), (.012, .005), (0, .005)], (q, .010, .0198), ALT, (90, 0, 0), 22); boru([(q, .010, .020), (q, .008, .046), (q, .016, .066), (q, .034, .072), (q, .046, .070)], .0060, ALT, 12); kure(.0098, (q, .050, .069), ALT, n=18); boru([(q, .006, .024), (q, -.012, .034), (q, -.020, .046), (q, -.012, .058)], .0052, ALT, 12); kure(.0072, (q, -.009, .0585), ALT, n=16)
        mont_((-.17, -.012, .010))
        if var("canta"):
            grup("ortu"); V, F, L, d = oku("canta"); L = np.array(L); CN = kms("c1b28e", tuy=.10); kat = lambda l: .5 if l[2] > 0 else 0.
            with ic((.17, .0085+.0065, .058)):
                o = kumas_ekle(V, F, L, CN, kal=.0030, serit=6, ad="canta", eks=(0, 1), kat=kat)
def mont_(p):
    """askılıkta kapüşonlu mont: kancaya ense askısından takılı (askida.py: m_*)"""
    import askida as q; MN = kms("56573f", tuy=.08, puruz=.86); MK = kms("454735", tuy=.08, puruz=.86); AS = kms("a8562c", tuy=.05); KOY_ = kms("26261f", tuy=.05); TEL = mtl("a8a49a", .36)
    def ku(A, mat, kal=.0046, ic=None, kapali=False):
        V, F, L, nu, nv = A; N_ = nrm(V, F)
        if kapali: G = V.reshape(nv+1, nu+1, 3); t = float((N_.reshape(nv+1, nu+1, 3)*(G-G.mean(1)[:, None])).sum()) < 0
        else: t = float(N_[:, 2].sum()) < 0
        kumas_ekle(V, F, L, mat, kal=kal, ic=ic, serit=0 if ic is None else 4, ad="mont", eks=(0, 1), ters=t)
    grup("ortu")
    with ic(p, (0, 0, 1.2)):
        ku(q.m_arka(), AS, .002)
        for s in (-1, 1): ku(q.m_on(s), MN, .0050, AS); ku(q.m_kol(s), MN, .0040, AS, kapali=True); ku(q.m_kapuson(s), MK, .0012, kapali=True)
        def yama(s, a0, a1, t0, t1, kal, mat, nu=16, nv=8, yk=.005):
            V = [q.m_nok(s, a0+(a1-a0)*i/nu, t0+(t1-t0)*j/nv)+np.array((s*.002, 0, yk+.002*math.sin(math.pi*j/nv)-.004*(abs(2*i/nu-1)**8))) for j in range(nv+1) for i in range(nu+1)]; L = [(s*(a0+(a1-a0)*i/nu)*.3+3., -(t0+(t1-t0)*j/nv)*q.MB, 0.) for j in range(nv+1) for i in range(nu+1)]; ku((np.array(V), q.izg(nu, nv), np.array(L), nu, nv), mat, kal)
        for s in (-1, 1): yama(s, .22, .62, .60, .80, .0040, MN); yama(s, .20, .64, .565, .635, .0046, MK, nv=5, yk=.0115)      # körüklü cep, kapağı
        yama(1, 0., .085, .235, .985, .0034, MK, nu=4, nv=40, yk=.0052)      # rüzgâr pervazı
        V = []; n = 40      # bel büzgü ipi
        for s in (-1, 1): c = [tuple(q.m_nok(s, .13+.02*k, .44+.030*k+.004*math.sin(k*2.1))+np.array((0, 0, .008))) for k in range(6)]; boru(c, .0022, KOY_, 6); kure(.0052, c[-1], KOY_, n=12)
        for t in (.30, .42, .545, .67, .80, .92): P = q.m_nok(1, .042, t); grup("esya"); torna([(0, 0), (.0072, 0), (.0080, .0014), (.0066, .0030), (.0030, .0034), (0, .0026)], (P[0], P[1], P[2]+.0095), TEL, (90, 0, 0), 16); grup("ortu")      # çıtçıtlar
        boru([(-.016, -.030, .030), (-.010, .004, .040), (0, .010, .044), (.010, .004, .040), (.016, -.030, .030)], .0030, KOY_, 8)      # ense askısı
def harita_(p, w=.80, h=.587):
    """duvara iğneli, katlanıp açılmış vapur haritası: kat yerleri kırık, sağ alt köşesi kalkık"""
    nx, ny = 32, 24; bm = bmesh.new(); kt = lambda u, n: abs(((u*n+1) % 2)-1)      # 0..1 testere
    def z(u, v):
        q = .0035+.0075*kt(u, 4)*(.6+.4*math.sin(v*5+1))+.0045*kt(v, 3); r = max(0., u+(1-v)-1.62)/.38; ig = min(math.hypot((u-a)*w, (v-b)*h) for a, b in ((.03, .96), (.97, .96), (.03, .05), (.55, .97))); return .0016+q*min(1., ig/.10)+.060*r**1.8
    G = [[bm.verts.new(((i/nx-.5)*w-.030*max(0., (i/nx+1-j/ny-1.62)/.38)**1.6*w*.5, (j/ny-.5)*h+.030*max(0., (i/nx+1-j/ny-1.62)/.38)**1.6*h*.5, z(i/nx, j/ny))) for i in range(nx+1)] for j in range(ny+1)]
    [bm.faces.new((G[j][i], G[j][i+1], G[j+1][i+1], G[j+1][i])) for j in range(ny) for i in range(nx)]; uv = {v.co.copy().freeze(): None for v in bm.verts}
    with ic(p, (0, 90, 1.1)):
        with yog(2.6): resuv(kit.ekle(bm, resim("harita", .84), (0, 0, 0), (0, 0, 0), eksen=0, ad="baski"), lambda c: (min(1., max(0., c.x/w+.5)), min(1., max(0., c.y/h+.5))))
        for a, b in ((.03, .96), (.97, .96), (.03, .05), (.55, .97)): raptiye(((a-.5)*w, (b-.5)*h, .0022), "a82a22" if a < .9 else "c9a21c")
def raptiye(p, h): torna([(0, .001), (.0016, .001), (.0016, .0060), (.0048, .0066), (.0052, .0078), (.0036, .0088), (.0034, .0125), (.0052, .0142), (.0048, .0156), (0, .0162)], p, dz(h, .34), (90, 0, 0), 18)
def kart(w, h, ad, u, p, r=0., egri=.010, k=2.8, ig="a82a22", n=5):
    """tek iğneyle tutturulmuş küçük kâğıt; alt ucu duvardan kalkar"""
    bm = bmesh.new(); G = [[bm.verts.new(((i/n-.5)*w, (j/n-1)*h, .0016+egri*(1-j/n)**1.7*(1+.35*math.sin(i/n*3+r)))) for i in range(n+1)] for j in range(n+1)]; [bm.faces.new((G[j][i], G[j][i+1], G[j+1][i+1], G[j+1][i])) for j in range(n) for i in range(n)]
    with ic(p, (0, 0, r)):
        with yog(k): resuv(kit.ekle(bm, resim(ad, .84), (0, 0, 0), (0, 0, 0), eksen=0, ad="baski"), lambda c: (u[0]+(u[1]-u[0])*(c.x/w+.5), min(1., max(0., c.y/h+1))))
        if ig: raptiye((0, -.012, .0018), ig)
def ani_():
    """Tolga'nın duvarları: vapur haritası ve bilet koçanları (sol duvar), ipte mandallı fotoğraflar (başucu), masanın üstünde notlar"""
    grup("esya"); harita_((-W/2, 1.735, 1.085)); al = lambda i, n: ((i+.004)/n, (i+.996)/n)
    with ic((-W/2, 1.335, 1.085), (0, 90, 0)):
        for i, x, y, r in ((1, -.250, .010, -5.), (3, -.105, -.012, 3.5), (5, .035, .012, -2.5)): kart(.088, .114, "biletler", al(i, 6), (x, y, 0), r, ig=("c9a21c", None, "2c6076", None, None, "a82a22")[i] or "3d6b78")
    with ic((0, 0, -D/2)):      # ip iki çividen sarkar; fotoğrafı mandal tutar
        A, B = (-1.780, 1.345), (-.735, 1.310); ip = lambda u: (A[0]+(B[0]-A[0])*u, A[1]+(B[1]-A[1])*u-.040*4*u*(1-u), .010+.004*math.sin(math.pi*u)); boru([ip(i/16) for i in range(17)], .0016, kms("c9b48a", tuy=.1), 6)
        for c in (A, B): torna([(0, -.004), (.0018, -.004), (.0018, .012), (.0042, .0124), (.0038, .0140), (0, .0144)], (c[0], c[1], 0), KARM, (90, 0, 0), 12)
        for i, u, r in ((2, .13, 2.), (3, .38, -3.), (4, .625, 1.5), (0, .865, -2.)):
            c = ip(u); kart(.100, .130, "biletler", al(i, 6), (c[0], c[1]+.006, .0085), r, .006, ig=None)
            for q in (-1, 1): K((.0095, .046, .0040), (c[0], c[1]+.004, .0112+q*.0030), dz("b98a52", .7), (q*3.5, 0, r), pah=.0012, seg=2)
    with ic((W/2, 0, 0), (0, -90, 0)):      # yapışkan notlar: üst kenarından yapışık, altı kalkık
        for i, z_, y, r in ((0, .395, 1.300, -3.), (2, .300, 1.312, 2.), (4, .345, 1.205, 4.), (1, .620, 1.292, -4.), (3, .710, 1.315, 3.), (5, .655, 1.196, -1.5)): kart(.090, .090, "notlar", al(i, 6), (z_, y, 0), r, .013, ig=None)
def semsiye_(p):
    SM = kms("1e2a24", tuy=.06)
    with ic((p[0], p[1], .060)):
        boru([(.006, .026, -.002), (.010, .044, 0), (-.004, .058, 0), (-.021, .050, 0), (-.027, .030, 0), (-.027, -.04, 0), (-.027, -.17, 0)], .0088, KOY, 14); torna([(.0094, -.10), (.0112, -.101), (.0112, -.112), (.0094, -.113)], (-.027, 0, 0), ALT, n=20, kapali=True)
        bm = bmesh.new(); n, m = 56, 26; Hh = []; PR = [(.0088, -.168), (.0135, -.176), (.0175, -.200), (.0245, -.28), (.0290, -.38), (.0300, -.46), (.0275, -.56), (.0215, -.66), (.0135, -.735), (.0075, -.762)]
        for j in range(m+1):
            t = j/m*(len(PR)-1); i0 = min(int(t), len(PR)-2); f = t-i0; r = PR[i0][0]*(1-f)+PR[i0+1][0]*f; y = PR[i0][1]*(1-f)+PR[i0+1][1]*f; T_ = min(1., (r-.008)/.012); Hh.append([bm.verts.new((-.027+(r*(1+.17*T_*math.cos(8*a+y*7.)*1.)+.0012*math.sin(3*a+y*30))*math.cos(a), y, (r*(1+.17*T_*math.cos(8*a+y*7.))+.0012*math.sin(3*a+y*30))*math.sin(a))) for a in [TAU*k/n for k in range(n)]])
        for A, B in zip(Hh, Hh[1:]): [bm.faces.new((A[i], A[(i+1) % n], B[(i+1) % n], B[i])) for i in range(n)]
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); ekle(bm, SM, eksen=1, ad="semsiye"); torna([(.0305, -.425), (.0352, -.428), (.0352, -.448), (.0305, -.451)], (-.027, 0, 0), SM, n=30, kapali=True); torna([(0, -.758), (.0075, -.758), (.0062, -.775), (.0042, -.835), (.0030, -.842), (0, -.843)], (-.027, 0, 0), KROM, n=16)
def ayakkabi_(p, r, s=1, h="6a4430"):
    """bağcıklı deri ayakkabı; burun +z, taban y=0, boy 0,29"""
    DR = dz(h, .34, gur=.12, kab=.0002, ol=26.); TB = dz("1c1512", .7)
    def en(t, k):      # iç/dış yarı en
        a = .036+.013*math.sin(math.pi*min(1., max(0., (t-.42)/.58))**.9)*1.05-.005*math.exp(-((t-.42)/.16)**2); u = 1. if t < .72 else math.sqrt(max(0., 1-((t-.72)/.285)**2)); b = 1. if t > .10 else math.sqrt(max(0., 1-((.10-t)/.105)**2)); return a*u*b*(1.06 if k*s > 0 else .94)
    with ic(p, r):
        n = 30
        def taban(y0, y1, pay, t0, t1, m, pah):
            P = []; N = 22; T_ = [t0+(t1-t0)*(.5-.5*math.cos(math.pi*i/N)) for i in range(N+1)]; P = [((en(t, 1)+pay), (t-.45)*.29+(pay if t > .9 else (-pay if t < .1 else 0))) for t in T_]+[(-(en(t, -1)+pay), (t-.45)*.29+(pay if t > .9 else (-pay if t < .1 else 0))) for t in T_[::-1][1:-1]]
            levha([(x, -zz) for x, zz in P], y1-y0, (0, (y0+y1)/2, 0), m, (-90, 0, 0), pah=pah, eksen=1)
        taban(.004, .013, .0045, 0.004, .996, TB, .002); taban(0, .024, .0035, .004, .27, TB, .003); hal = []; M_ = 26
        for i in range(M_+1):
            t = .004+.992*(.5-.5*math.cos(math.pi*i/M_)); zz = (t-.45)*.29; yk = (.074+.012*math.exp(-((t-.05)/.10)**2) if t < .42 else .034+.052*max(0., 1-((t-.42)/.36))**1.25*1.0)-(.0 if t < .85 else .010*((t-.85)/.15)**2); ha = []
            for k in range(n):
                a = TAU*k/n; c, q = math.cos(a), math.sin(a); e = en(t, c); daral = 1-.42*max(0., q)**2.2*(1 if t < .5 else max(.25, 1-(t-.5)*1.5)); y0 = .012; yy = y0+(yk*max(0., q)**.72 if q > 0 else 0.); ha.append((e*(abs(c)**.72)*(1 if c > 0 else -1)*daral, yy, zz))
            hal.append(ha)
        o = loft(hal, DR, eksen=2)
        # boğaz: koyu ağız, astarlı kenar, dil ve bağcık
        A = []; [A.append((math.cos(TAU*i/26)*.0235, .0835+.006*math.sin(TAU*i/26*1.+math.pi)*1.+.004*math.cos(TAU*i/26*2), -.078+math.sin(TAU*i/26)*.047)) for i in range(26)]; boru(A, .0042, dz("4a3226", .5), 8, kapali=True, adim=2); bm = bmesh.new(); bm.faces.new([bm.verts.new((x*.96, y-.001, zz)) for x, y, zz in A][::-1]); ekle(bm, dz("120c0a", .95), ad="agiz")
        for i in range(4): zz = -.024+i*.0165; y = .0835-.0105*i-.0016*i*i; boru([(-.017, y-.004, zz), (-.008, y+.0025, zz+.003), (.008, y+.0025, zz-.002), (.017, y-.004, zz+.001)], .0021, dz("1a1512", .85), 6)
        for u in (-1, 1): boru([(0, .087, -.027), (u*.012, .0935, -.024), (u*.026, .090, -.015), (u*.022, .083, -.010), (u*.006, .0845, -.022)], .0019, dz("1a1512", .85), 6); boru([(0, .087, -.027), (u*.010, .085, -.012), (u*.026, .074, -.002), (u*.036, .055, .006)], .0019, dz("1a1512", .85), 6)
def corap_(p, r, h, h2, ad, tersx=1.):
    """yere atılmış çorap (benzetim, kumas.py corap): iki kat ayrı ağ, ağız, topuk ve burun ayrı renk; ağzın içi görünür"""
    if not var(ad): return
    m = kms(h, tuy=.14); m2 = kms(h2, tuy=.14); V, F, L, d = oku(ad); V = V*np.array((tersx, 1, 1)); V[:, 1] = V[:, 1].min()+(V[:, 1]-V[:, 1].min())*(.60+.10*np.sin(V[:, 2]*46.+V[:, 0]*30.)); ey = d["ey"]; N = nrm(V, F)
    with ic(p, r):
        for k, mm in ((0, m), (1, m2)):
            for ust in (0, 1):
                G = [i for i, f in enumerate(F) if ey[i] == k and (i < len(F)//2) == (ust == 0)]
                if not G: continue
                kul = sorted({q for i in G for q in F[i]}); no = {q: i for i, q in enumerate(kul)}; FF = [tuple(no[q] for q in F[i]) for i in G]; FF = [f[::-1] for f in FF] if tersx < 0 else FF; W = V[kul]; l = [(L[q][0], 0, L[q][2]+(.6 if L[q][2] < -.3 else 0)) for q in kul]
                agdan(W, FF, mm, l, ad="corap", uv=[(q[0]*tersx*(1 if ust == 0 else -1), q[2]) for q in l])
                if k == 1:      # ağzın iç yüzü
                    agz = [f for f in FF if np.mean([l[q][2] for q in f]) < -.120]; k2 = sorted({q for f in agz for q in f}); n2 = {q: i for i, q in enumerate(k2)}
                    if agz: agdan(W[k2]-N[kul][k2]*.0012*(1 if True else 0), [tuple(n2[q] for q in f)[::-1] for f in agz], mm, [l[q] for q in k2], ad="corap_ic", uv=[(l[q][0]+.3, l[q][2]) for q in k2])
def evrak_(p, r):
    """duvara yaslı deri evrak çantası"""
    D2 = dz("5a3a24", .46, gur=.14, kab=.0003, ol=40.); D3 = dz("452a18", .48, gur=.10)
    with ic(p, r):
        yumru((.390, .290, .085), (9, 9, 5), D2, (0, .150, 0), n=16, f=lambda c: (c.x*(1-.05*(c.y/.145+1)/2), c.y+(.004*math.sin(c.x*14) if c.y > .1 else 0), c.z*(1.12-.30*(c.y/.145+1)/2)), eksen=0)
        n = 22; V, F = [], []; PR = [(.292, -.026), (.300, -.008), (.2995, .012), (.288, .034), (.262, .0435), (.225, .0480), (.190, .0510), (.168, .0530)]
        for j, (y, zz) in enumerate(PR):
            for i in range(n+1): x = (i/n-.5)*.378*(1-.014*j); dy = -.022*max(0., (j-5)/2)*(1-(2*i/n-1)**2)**.5; V.append((x, y+dy, zz))
        F = [(j*(n+1)+i, (j+1)*(n+1)+i, (j+1)*(n+1)+i+1, j*(n+1)+i+1) for j in range(len(PR)-1) for i in range(n)]; kumas_ekle(V, F, V, D2, kal=.0045, serit=2, ad="kapak", eks=(0, 1))
        for q in (-.10, .10): V = [(q+e, y, zz+.004) for y, zz in ((.270, .0415), (.225, .0480), (.175, .0535), (.130, .0545), (.105, .0545)) for e in (-.012, .012)]; kumas_ekle(V, [(2*i, 2*i+2, 2*i+3, 2*i+1) for i in range(4)], V, D3, kal=.004, serit=0, ad="kemer", eks=(0, 1)); cerceve(.022, .016, yuvar([(0, -.001), (0, .003), (.005, .003), (.005, -.001)], .001), ALT, (q, .140, .0600))
        boru([(-.070, .296, -.004), (-.066, .318, -.004), (-.045, .334, -.004), (.045, .334, -.004), (.066, .318, -.004), (.070, .296, -.004)], .0082, D3, 12); [torna([(.0085+.0022*math.cos(TAU*k/6), .0022*math.sin(TAU*k/6)) for k in range(6)], (q, .300, -.004), ALT, (0, 0, 90), 18, kapali=True) for q in (-.070, .070)]
def yer_():
    kilim_(); grup("esya"); yk = 0.
    for ad, a, (w, k, h), dx in (("sozluk", 0, (.150, .044, .215), 0.), ("deniz", 14, (.138, .028, .200), .004), ("polis", 31, (.130, .030, .190), -.003), ("sigorta", 20, (.140, .034, .200), .002)): kitap(ad, (w, k, h), (-.02+dx, yk+k/2+.0004, -1.42), (0, 180+a, 0)); yk += k+.0004
    kitap("deniz", (.130, .024, .190), (.72, .0124, -.52), (0, 205, 0), ezik=.007)
    with ic((-1.72, 0, 1.42)):                    # hasır sepet: hasır örgü, taşan çamaşır
        SP = hasir(); n, m = 80, 7; nk = 16
        for i in range(nk):
            y = .016+i*.0262; R0 = .163+.032*math.sin(y/.42*1.45); bm = bmesh.new(); Hh = []
            for a_ in range(n): a = TAU*a_/n; rr = R0+.0055*math.cos(10*a+math.pi*i); Hh.append([bm.verts.new(((rr+.0085*math.cos(TAU*k/m))*math.cos(a), y+.0140*math.sin(TAU*k/m), (rr+.0085*math.cos(TAU*k/m))*math.sin(a))) for k in range(m)])
            [bm.faces.new((Hh[q][k], Hh[(q+1) % n][k], Hh[(q+1) % n][(k+1) % m], Hh[q][(k+1) % m])) for q in range(n) for k in range(m)]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces); ekle(bm, SP, eksen=0, ad="orgu")
        [boru([(math.cos(a)*(.163+.032*math.sin(t*1.45)), .01+t*.415, math.sin(a)*(.163+.032*math.sin(t*1.45))) for t in (0, .33, .66, 1.)], .0062, SP, 8, True, 3) for a in [TAU*(i+.5)/20 for i in range(20)]]; simit(.1945, .0125, (0, .4275, 0), SP, n=64, m=10); torna([(0, .012), (.152, .012), (.186, .40), (.180, .40), (0, .30)], (0,0,0), SYM, n=36)
        grup("ortu")
        TS = kms("b7b1a4", tuy=.12); RB = kms("8d3f34", tuy=.12)      # gömlek altta, havlu ağızdan sarkar, tişört üstte (camasir.py)
        for ad, m_, k_ in (("cam_gomlek", kms("3d5570", "93a7bd", 1, .036, .16, tuy=.08), dict(serit=1)), ("cam_havlu", kms("9a5233", "dccbab", 4, .37, .15, tuy=.26, dikis="7d3f26"), dict(kal=.0056, serit=9, pay=lambda l: dikis_pay(min(.150-abs(l[0]), .275-l[2]), .012, .0012))), ("cam_tisort", TS, dict(serit=2))):
            if var(ad): V, F, L, d = oku(ad); kumas_ekle(V, F, L, m_, **{"kal": .003, "ad": ad, **k_})
        if var("cam_tisort"):
            boru([tuple(q) for q in np.load(SIM+"cam_yaka.npy")], .0058, RB, 8, False, 1, kapali=True); S_ = np.load(SIM+"cam_kol.npy"); loft(S_[:-6], TS); loft(S_[-7:], RB)
    corap_((.900, 0, -1.030), (0, 25, 0), "7a8590", "a03a2c", "corap1"); corap_((1.165, 0, -.830), (0, -64, 0), "7a8590", "a03a2c", "corap2", -1.)
    grup("esya"); ayakkabi_((-.105, 0, 1.625), (0, 187, 0), 1); ayakkabi_((-.232, 0, 1.635), (0, 172, 0), -1); evrak_((.215, 0, 1.700), (-9, 180, 0))
    with ic((-.050, .0095, .372), (0, 86, 0)): terlik_()      # yataktan kalkarken giyilecek gibi, kilimin üstünde yan yana
    with ic((-.085, .0095, .500), (0, 94, 0)): terlik_()
def terlik_():
    _t = sokak2.grup; sokak2.grup = lambda ad: None; e_ = sokak2.ekose; b_ = sokak2.z.bez; d_ = sokak2.z.duz; sokak2.z.bez = lambda *a, **k: kms("6b5a48", tuy=.16); sokak2.z.duz = lambda h, *a, **k: d_({"e6dcc6": "a89a80", "b89a72": "80684c"}.get(h, h), *a, **k); sokak2.ekose = lambda *a: kms("6e2622", "b98a78", 2, .046, .30, h3="2a1414", tuy=.18)
    try: sokak2.terlik()
    finally: sokak2.grup = _t; sokak2.ekose = e_; sokak2.z.bez = b_; sokak2.z.duz = d_
def terlik(): sokak2.terlik()
def telefon():
    grup("telefon"); KP = yuvar([(0, -.076), (.03725, -.076, .0105), (.03725, .076, .0105), (-.03725, .076, .0105), (-.03725, -.076, .0105), (0, -.076)], .0105, 5)[1:]; levha(KP, .0088, (0, 0, 0), mtl("2a2c30", .34), (-90, 0, 0), pah=.0024, eksen=0); levha([(x*.955, y*.975) for x, y in KP], .0010, (0, .0043, 0), dz("050506", .10, gur=.02), (-90, 0, 0), pah=.0003, eksen=0)
    levha([(x*.32-.0165, y*.17-.0560) for x, y in KP], .0018, (0, -.0050, 0), SYH, (-90, 0, 0), pah=.0006); K((.0014, .0030, .022), (.0374, 0, -.030), KROM, pah=.0006)
def camlar():
    """yalnız cam yüzeyleri: oyunda yağmur damlalı saydam malzeme"""
    grup("camlar"); m = z.cam("ffffff")
    from sokak import duzlem
    with ic((.3, 1.5, -D/2-.10)):
        duzlem(.36, .83, (-.2355, 0, .012), m)
        with ic((.445, 0, .02), (0, -84, 0)): duzlem(.36, .83, (-.21, 0, 0), m)
def perdeler_():
    grup("ortu"); PK = kms("8c5a64", "a67c7e", 1, .10, .30, tuy=.12, kir=.30)
    for ad in ("perde_sol", "perde_sag"):
        if var(ad):
            V, F, L, d = oku(ad); V = __import__('benz').yumusat(V, F, 2, .45)      # kıvrım sırtı ince tel gibi parlıyordu
            if ad == "perde_sol": V = np.array(V, float); V[:, 0] = -.39+(V[:, 0]+.39)*.727      # başlık direğinin dışında toplanır (direğe 11 cm biniyordu); pencere yanındaki kenarı yerinde
            with yog(.72): kumas_ekle(V, F, L, PK, kal=.0032, serit=2, ad=ad, eks=(0, 1))
def hepsi():
    for f in (zemin_, oda_, pencere_, perdeler_, yatak_, ic_yastik_, komodin_, dolap_, masa_, duvar_, ani_, afis_, yer_): f()
