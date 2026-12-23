# (b) ESKİ DÜNYA KESİMİ: sekiz küme; her biri v2 şehrinin bir parçası, eski dünyadaki yerine dönüp büyütülerek konur (biçim bükülmez)
import sys, math, json, numpy as np
import veri, parca, gor
from yigin import *
from sec import kaynak, yaz
import bak
BUT = int(sys.argv[1]) if len(sys.argv) > 1 else 15900
IS = gor.IS; v = veri.oku(IS); r = np.random.default_rng(29051453); Y = Yigin()
eh = lambda x, z: float(veri.ornek(v['eh'], v['er'], 8, np.array(x), np.array(z)))
h2 = lambda x, z: float(veri.ornek(v['h'], v['r'], v['adim'], np.array(x), np.array(z)))
A = np.array([[a[1] * .35, -a[2] * .35, a[3], a[4]] for a in v['capa']])
def donus(cx, cz):
    w = 1 / (60 + np.hypot(A[:, 0] - cx, A[:, 1] - cz)) ** 2; w /= w.sum(); p = A[:, :2] - w @ A[:, :2]; q = A[:, 2:] - w @ A[:, 2:]
    return math.atan2((w * (p[:, 0] * q[:, 1] - p[:, 1] * q[:, 0])).sum(), (w * (p[:, 0] * q[:, 0] + p[:, 1] * q[:, 1])).sum())
OL = 1.45                                      # evin, ağacın ve arsanın büyütmesi: 1–2 km'den surun üstünden okunur
# ad, dünyadaki yeri, yarıçap, tepe yüksekliği, v2 merkezi, ev sayısı, anıtlar [v2 kimliği | (dx, dz), P12 parçası, yükseklik]
KUME = [('ayasofya', (-560, -1480), 215, 30, 'ayasofya', 125, [('ayasofya', 'ayasofya', 74), ('aya_irini', 'ayairini', 36), ('augustaion', 'iustinianos_sutunu', 58)]),
        ('konstantin', (-470, -1300), 190, 28, 'konstantin', 150, [('konstantin', 'konstantin_sutunu', 58)]),
        ('tauri', (-390, -1130), 200, 32, 'tauri', 165, [('tauri', 'theodosius_sutunu', 60), ((-70, 40), 'kilise_hac', 24)]),
        ('havariyun', (-330, -760), 225, 38, 'havariyun', 175, [('havariyun', 'havariyun', 50), ('markianos', 'marcianus_sutunu', 34)]),
        ('pantokrator', (-540, -930), 170, 30, 'pantokrator', 135, [('pantokrator', 'pantokrator', 44)]),
        ('pammakaristos', (-575, -470), 175, 34, 'pammakaristos', 130, [('pammakaristos', 'pammakaristos', 34)]),
        ('khora', (-505, -150), 165, 26, 'khora', 95, [('khora', 'khora', 32), ('tekfur', 'tekfur', 30)]),
        ('arkadius', (250, -450), 235, 34, 'arkadius', 135, [('arkadius', 'theodosius_sutunu', 58), ('mokios', 'kilise_yikik', 24), ((60, 70), 'khora', 26)])]
CAY, KURU, TOP, YOL_ = (lin(q) for q in ('77894a', '929758', '94805f', 'b0a07c'))
meta = []; kt = []
for ki, (ad, (wx, wz), R, H, mer, nev, an) in enumerate(KUME):
    Y.grup = ki; bas = sum(len(q) for q in Y.V); e0 = next(q for q in v['eser'] if q[0] == mer); cx, cz = e0[1], e0[3]; th = donus(cx, cz); co, si = math.cos(th), math.sin(th); hm = h2(cx, cz); ph = r.uniform(0, 6.28, 3); y0 = max(eh(wx, wz), 1.)
    def dun(x, z): dx, dz = (x - cx) * OL, (z - cz) * OL; return wx + co * dx - si * dz, wz + si * dx + co * dz
    def v2n(X, Z): dx, dz = X - wx, Z - wz; return cx + (co * dx + si * dz) / OL, cz + (-si * dx + co * dz) / OL
    def Rt(a): return R * (1 + .17 * math.sin(2 * a + ph[0]) + .10 * math.sin(3 * a + ph[1]) + .05 * math.sin(5 * a + ph[2]))
    def zem(X, Z):
        d = math.hypot(X - wx, Z - wz) / Rt(math.atan2(Z - wz, X - wx)); t = np.clip((1 - d) / .78, 0, 1); t = t * t * (3 - 2 * t); kiyi = np.clip((X + 712) / 70, 0, 1) * np.clip((-Z - 14) / 55, 0, 1); g = max(eh(X, Z), -1.5); x, z = v2n(X, Z)
        return g + kiyi * t * (H + np.clip((h2(x, z) - hm) * 1.5, -14, 12) + 1.5 * math.sin(X * .043 + ph[0]) * math.sin(Z * .051)) - (1 - min(t * 6, 1)) * 2.5
    # arazi: halkalar × dilimler
    hl = [0, .22, .42, .6, .76, .9, 1.02]; nd = 22; Pn = []
    for a in hl: Pn.append([(wx + math.cos(k * 2 * math.pi / nd) * Rt(k * 2 * math.pi / nd) * a, wz + math.sin(k * 2 * math.pi / nd) * Rt(k * 2 * math.pi / nd) * a) for k in range(nd)])
    G = [[np.array([p[0], zem(*p), p[1]]) for p in q] for q in Pn]
    def yer(X, Z):      # ızgaranın altında kalmasın diye biraz gömülü
        return zem(X, Z) - .8
    n_ = lambda p: (lambda g: g / np.linalg.norm(g))(np.array([zem(p[0] - 9, p[2]) - zem(p[0] + 9, p[2]), 18, zem(p[0], p[2] - 9) - zem(p[0], p[2] + 9)]))
    Nn = [[n_(p) for p in q] for q in G]; renk = lambda p: (lambda k, m: (CAY * (1 - k) + KURU * k) * (1 - m) + TOP * m)(.5 + .5 * math.sin(p[0] * .03 + ph[1]) * math.sin(p[2] * .037), np.clip(.85 - math.hypot(p[0] - wx, p[2] - wz) / R, 0, .38))
    for j in range(len(hl) - 1):
        for i in range(nd):
            k = (i + 1) % nd
            for T in (((j, i), (j + 1, i), (j + 1, k)), ((j, i), (j + 1, k), (j, k))):
                V = np.array([G[a][b] for a, b in T])
                if V[:, 1].max() < .2 or np.linalg.norm(np.cross(V[1] - V[0], V[2] - V[0])) < .1: continue
                Y.ekle([V], [[Nn[a][b] for a, b in T]], [[renk(p) for p in V]], ZEMIN, [[.35 if hl[a] < .6 else .8 for a, b in T]], [V[:, [0, 2]]])
    Y.grup = ki + 100; ek = []          # anıtların ayak izi: ev girmez
    for m, pr, boy in an:
        if isinstance(m, tuple): x, z, yw = cx + m[0], cz + m[1], -math.pi / 2
        else: e = next(q for q in v['eser'] if q[0] == m); x, z, yw = e[1], e[3], e[4]
        X, Z = dun(x, z); d = math.hypot(X - wx, Z - wz)
        if d > R * .75: X, Z = wx + (X - wx) * R * .72 / d, wz + (Z - wz) * R * .72 / d
        V, N_, C_, Hf = parca.oku(pr); s = boy / V[..., 1].max(); T = np.where(np.isin(Hf, list('fg')), DUVAR, DUZ); U = np.stack([V[..., 0] + V[..., 2], np.full(V.shape[:2], 60.) - V[..., 1]], -1) / (s * .45)
        koy(Y, (V, N_, np.repeat(np.clip(C_[:, None] * 1.25, 0, 1), 3, 1), T, np.clip(.72 + .28 * N_[..., 1], .5, 1), U), X, zem(X, Z) - .3 * s, Z, yw - th, s); rr = np.abs(V.reshape(-1, 3)[:, [0, 2]]).max() * s; ek.append((X, Z, rr))
    Y.grup = ki; sira = {}
    for e in v['ev']:
        if math.hypot(e[0] - cx, e[1] - cz) * OL < R * 1.1: sira.setdefault(e[6], []).append(e)
    L = list(sira.values()); r.shuffle(L); n = 0
    for S_ in L:
        if n >= nev: break
        S_ = sorted(S_, key=lambda e: e[0] * math.cos(e[2]) - e[1] * math.sin(e[2])); B_ = []; i = 0
        while i < len(S_):          # komşu iki üç ev tek kırık dam çizgisi: uzakta sıra okunur, üçgen azalır
            k = int(r.integers(1, 4)); g = [S_[i]]
            while len(g) < k and i + len(g) < len(S_):
                q = S_[i + len(g)]
                if math.hypot(q[0] - g[-1][0], q[1] - g[-1][1]) > (q[3] + g[-1][3]) * .5 + 1.5 or abs(math.sin(q[2] - g[0][2])) > .2: break
                g.append(q)
            i += len(g); a_, b_ = g[0], g[-1]; B_.append([(a_[0] + b_[0]) / 2, (a_[1] + b_[1]) / 2, a_[2], math.hypot(a_[0] - b_[0], a_[1] - b_[1]) + (a_[3] + b_[3]) / 2, max(q[4] for q in g), sum(q[5] for q in g) / len(g), a_[6], a_[7]])
        for e in B_:
            X, Z = dun(e[0], e[1]); d = math.hypot(X - wx, Z - wz) / Rt(math.atan2(Z - wz, X - wx))
            if d > .93 or X < -672 or Z > -40 or any(math.hypot(X - a, Z - b) < c + 7 for a, b, c in ek): continue
            koy(Y, [q for q in ev(e[7].split('~')[0], e[3], e[4], e[5], r)], X, yer(X, Z), Z, e[2] - th, OL); n += 1
            if r.random() < .20: q = r.uniform(0, 6.28); agac_kucuk(Y, str(r.choice(['servi', 'cinar', 'dut', 'meyve', 'servi'])), X + math.cos(q) * 15, yer(X, Z), Z + math.sin(q) * 15, r.uniform(8, 13) * OL, r)
    for k in range(16):      # yamaç ağaçları, sırtta servi
        q, d = r.uniform(0, 6.28), r.uniform(.3, .95); X, Z = wx + math.cos(q) * Rt(q) * d, wz + math.sin(q) * Rt(q) * d
        if X > -672 and Z < -40 and all(math.hypot(X - a, Z - b) > c for a, b, c in ek): agac_kucuk(Y, str(r.choice(['servi', 'cinar', 'mese', 'zeytin'])), X, yer(X, Z), Z, r.uniform(8, 13) * OL, r)
    kl = [q for q in range(9)]
    for k in kl:
        q, d = r.uniform(0, 6.28), r.uniform(.02, .62); X, Z = wx + math.cos(q) * Rt(q) * d, wz + math.sin(q) * Rt(q) * d
        if X > -672 and Z < -40: koy(Y, [([(X, zem(X, Z) + r.uniform(7, 13), Z)] * 3, np.array([1, .6, .25]), KANDIL, 1, [(-.5, 0), (1.5, 0), (.5, 1.75)])], 0, 0, 0, 0)
    meta.append([ad, float(wx), float(eh(wx, wz)), float(wz), 14.0, float(R)]); kt += [ki] * (sum(len(q) for q in Y.V) - bas); print(ad, 'y0 %.1f' % y0, 'ev', n, 'üçgen', len(kt) and kt.count(ki), 'dönüş %.0f' % math.degrees(th))
Y.bitir(); kt = np.array(kt)
np.savez(IS + 'eski_ham.npz', **{k: getattr(Y, k) for k in 'VNCTOUG'})
# görünürlük: her küme kendi çevresinden (16 yön, alçak ve yüksek bakış), öbür kümeler olmadan
tut = np.zeros(len(Y.V), bool); PAY = np.array([.14, .125, .135, .165, .115, .10, .09, .13])
for ki, k in enumerate(KUME):
    m = np.where(kt == ki)[0]; V = Y.V[m]; en = np.zeros(len(m), np.int64); t = Y.T[m]
    for a in range(16):
        for d, h in ((900, 14), (800, 70)):
            g = (k[1][0] + math.cos(a * math.pi / 8) * d, h, k[1][1] + math.sin(a * math.pi / 8) * d); id, _, _ = gor.ciz(V, g, (k[1][0], 40, k[1][1]), 2000, 700, 14); u, c = np.unique(id[id >= 0], return_counts=True); en[u] = np.maximum(en[u], c)
    e = kaynak(V); top = np.zeros(len(m), np.int64); np.maximum.at(top, e, en); en = top[e]; z = np.isin(t, (4, 6)); hep = (z & (en > 0)) | (t == 6); n = int(BUT * PAY[ki]) - hep.sum(); p = np.where(hep, -1, en * np.where(t == 3, .6, 1.)); o = np.argsort(-p, kind='stable')
    s = np.zeros(len(m), bool); s[o[:n]] = p[o[:n]] > 0; s |= hep; tut[m[s]] = True; print(k[0], 'görünen', (en > 0).sum(), 'kalan', s.sum(), 'eşik', p[o[min(n, len(o)) - 1]])
yaz(Y, tut, 'eski.bin', kt.astype(np.float32)); son = kt[tut]
an_ = Y.G[tut] >= 100
for ki in range(len(KUME)): q = np.where(son == ki)[0]; a = np.where((son == ki) & an_)[0]; meta[ki] += [int(q[0]) * 3, int(q[-1] + 1) * 3, int(a[0]) * 3, int(a[-1] + 1) * 3, float(KUME[ki][3])]      # dizin aralığı, içindeki anıtların aralığı, tepe yüksekliği
json.dump(meta, open(IS + 'eski_kume.json', 'w')); Y.sec(tut); np.savez(IS + 'eski_son.npz', **{k: getattr(Y, k) for k in 'VNCTOUG'})
