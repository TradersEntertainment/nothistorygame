"""G38: SarEl tutuş tablosu. Her kol modelinin gerçek derisi (kemik ağırlıklarıyla) r yarıçaplı bir silindirin çevresinde
kapatılır: silindirin avuçtaki yeri, dört parmağın kök ve uç kıvrımı, başparmağın yönü ve kıvrımı. Deri silindire en çok
GIR kadar girer (et basılır). Çıktı: scripts/player/sar_tablo.gd
  python3 tools/kol/sar_uydur.py [kol,...]      (depo kökünden; numpy)"""
import itertools, math, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "model"))
from glb import oku
KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
GIR = 0.0018
YARI = [0.0125, 0.0165, 0.021, 0.028, 0.035, 0.047, 0.08, 0.15, 0.2]
PARMAK = ["Isaret", "Orta", "Yuzuk", "Serce"]
TIP = {5121: "u1", 5123: "<u2", 5126: "<f4", 5125: "<u4"}
EN = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def oku_acc(j, b, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    t, n = np.dtype(TIP[a["componentType"]]), EN[a["type"]]
    st = v.get("byteStride", t.itemsize * n)
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    if st == t.itemsize * n:
        x = np.frombuffer(b, t, a["count"] * n, o).reshape(-1, n)
    else:
        x = np.stack([np.frombuffer(b, t, n, o + k * st) for k in range(a["count"])])
    x = x.astype(np.float64)
    if a.get("normalized"):
        x /= {5121: 255.0, 5123: 65535.0}[a["componentType"]]
    return x


def qm(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def rx(a):
    a = math.radians(a)
    return np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])


def euler_yxz(x, y, z):
    x, y, z = map(math.radians, (x, y, z))
    X = np.array([[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]])
    Y = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    Z = np.array([[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]])
    return Y @ X @ Z


class El:
    def __init__(s, kol):
        j, b = oku(os.path.join(KOK, "assets/models/g/kol/iskeletli/%s.glb" % kol))
        dug = j["nodes"]
        ust = {c: i for i, n in enumerate(dug) for c in n.get("children", [])}
        sk = j["skins"][0]
        s.ad = [dug[i]["name"] for i in sk["joints"]]
        s.ix = {a: i for i, a in enumerate(s.ad)}
        s.ust = [s.ad.index(dug[ust[i]]["name"]) if i in ust and dug[ust[i]].get("name") in s.ad else -1 for i in sk["joints"]]
        s.R = [qm(dug[i].get("rotation", [0, 0, 0, 1])) for i in sk["joints"]]
        s.T = [np.array(dug[i].get("translation", [0, 0, 0]), float) for i in sk["joints"]]
        s.ib = oku_acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
        P, J, W = [], [], []
        for m in j["meshes"]:
            for q in m["primitives"]:
                P.append(oku_acc(j, b, q["attributes"]["POSITION"])), J.append(oku_acc(j, b, q["attributes"]["JOINTS_0"]).astype(int)), W.append(oku_acc(j, b, q["attributes"]["WEIGHTS_0"]))
        s.P, s.J, s.W = np.concatenate(P), np.concatenate(J), np.concatenate(W)
        s.W /= s.W.sum(1, keepdims=True)
        s.bas = np.array([s.J[i][np.argmax(s.W[i])] for i in range(len(s.P))])
        g = s.kemik({})
        s.el = np.linalg.inv(g[s.ix["El"]])        # avuç uzayı
        s.poz0 = s.deri({})

    def kemik(s, q):
        g = [None] * len(s.ad)
        def k(i):
            if g[i] is None:
                m = np.eye(4)
                m[:3, :3] = s.R[i] @ q.get(s.ad[i], np.eye(3))
                m[:3, 3] = s.T[i]
                g[i] = (k(s.ust[i]) @ m) if s.ust[i] >= 0 else m
            return g[i]
        return [k(i) for i in range(len(s.ad))]

    def deri(s, q, sec=None):
        g = np.stack(s.kemik(q)) @ s.ib
        g = (np.linalg.inv(s.kemik({})[s.ix["El"]]) if not hasattr(s, "el") else s.el) @ g
        P, J, W = (s.P, s.J, s.W) if sec is None else (s.P[sec], s.J[sec], s.W[sec])
        h = np.concatenate([P, np.ones((len(P), 1))], 1)
        return np.einsum("nk,nkab,nb->na", W, g[J], h)[:, :3]

    def grup(s, adlar):
        return np.where(np.isin(s.bas, [s.ix[a] for a in adlar if a in s.ix]))[0]


def uydur(e, r):
    # Avuç: El kemiği; kaftanlı kolda avuç da kola bağlı (bileği yok): parmak kökünden 6 cm geriye kadar
    pz = np.percentile(e.poz0[e.grup([p + "1" for p in PARMAK])][:, 2], 96)
    px = e.poz0[e.grup([p + "1" for p in PARMAK])][:, 0]
    ap = e.poz0[e.grup(["El", "Kol"])]
    ap = ap[(ap[:, 2] < pz + 0.06) & (ap[:, 0] > px.min()) & (ap[:, 0] < px.max())]
    grup = [[e.grup([p + b] + (["Altinci" + b] if p == "Serce" else [])) for b in "123"] for p in PARMAK]
    def q_par(i, k1, k2):
        d = {}
        for a in [PARMAK[i]] + (["Altinci"] if i == 3 else []):
            d[a + "1"], d[a + "2"], d[a + "3"] = rx(k1), rx(k2), rx(k2 * 0.67)
        return d
    en = None
    re = r - GIR
    for cz in np.arange(pz - 0.03, pz + 0.034, 0.008):
        dz = ap[:, 2] - cz
        y = ap[np.abs(dz) < re]
        # parmak kökü derisi de avuç sayılır (sap avucun önündeyken)
        kd = np.concatenate([e.poz0[grup[i][0]] for i in range(4)])
        kd = kd[kd[:, 2] > pz - 0.012]
        y = np.concatenate([y, kd[np.abs(kd[:, 2] - cz) < re]])
        if len(y) < 5:
            continue
        cy = np.percentile(y[:, 1] - np.sqrt(re * re - (y[:, 2] - cz) ** 2), 1.0)
        def uzak(v):
            return np.hypot(v[:, 1] - cy, v[:, 2] - cz)
        kiv, bos = [], 0.0
        for i in range(4):
            g = [q[::2] for q in grup[i]]
            hep = np.concatenate(g)
            n1, n2 = len(g[0]), len(g[0]) + len(g[1])
            ey = None
            for k1 in range(0, -97, -6):
                for k2 in range(0, -109, -6):
                    v = e.deri(q_par(i, k1, k2), hep)
                    d = uzak(v)
                    if d.min() < re - 0.0004:
                        break            # sapın içinden geçerek kapanamaz
                    if ((v[n1:, 2] > pz + 0.004) & (v[n1:, 1] > np.min(ap[:, 1]) - 0.0015)).any():
                        continue
                    # Boğumların ORTALAMA uzaklığı: en yakın köşeye bakınca parmak sapın önünde katlanıp ucuyla değiyordu
                    p = 0.8 * (d[:n1].mean() - re) + 1.0 * (d[n1:n2].mean() - re) + 1.0 * (d[n2:].mean() - re)
                    if i > 0:
                        p += 0.00004 * (abs(k1 - kiv[-1][0]) + abs(k2 - kiv[-1][1]))
                    p += 0.0006 * max(0, -k1 - 84)
                    if ey is None or p < ey[0]:
                        ey = (p, k1, k2)
            if ey is None:
                ey = (0.1, 0, 0)
            bos += ey[0]
            kiv.append([ey[1], ey[2]])
        bos += 2.5 * abs(cz - (pz + np.interp(r, [0.0165, 0.035, 0.08], [0.013, 0.008, 0.0])))   # sap parmak kökünün az gerisinde: başparmak yakın yüzünden dolaşabilsin
        if en is None or bos < en[0]:
            en = (bos, cy, cz, kiv)
    _, cy, cz, kiv = en
    # Başparmak: sapın yakın yüzünden (bilek yanı) dolaşır, ucu işaret/orta parmağın üstüne iner
    N0 = euler_yxz(-20, 10, -30)
    bg = e.grup(["Bas1", "Bas2", "Bas3"])[::3]
    ub = np.isin(e.bas[bg], [e.ix["Bas3"]])
    ob = np.isin(e.bas[bg], [e.ix["Bas2"]])
    ig = np.concatenate([e.deri(q_par(i, *kiv[i]), np.concatenate(grup[i]))[::3] for i in (0, 1)])
    ix = e.poz0[grup[0][0]][:, 0].mean()
    ox = e.poz0[grup[1][0]][:, 0].mean()
    hx = ix - 0.35 * (ox - ix)                 # ucun hedef yeri: işaretin hemen yanı
    ince = np.interp(r, [0.047, 0.1], [1.0, 0.0])    # kalın yükte el neredeyse düz yüzeyde: başparmak da yüzeye yatar
    hy = np.array([-0.35, 0.95]) * ince + np.array([0.9, 0.45]) * (1 - ince)
    hy /= np.linalg.norm(hy)
    Rg = (e.el @ e.kemik({})[e.ix["Bas1"]])[:3, :3]
    def donus(x):
        a, b, t = x[:3]                          # avuç uzayında: aşağı (x çevresinde), yana (y çevresinde), kendi ekseninde burulma
        return Rg.T @ euler_yxz(a, b, 0) @ Rg @ euler_yxz(0, 0, t)
    def puan(x):
        a, b, tw, k, u = x
        if not -75 <= a <= 20 or not -45 <= b <= 40 or not -32 <= tw <= 32 or not -42 <= k <= 5 or not -55 <= u <= 5:
            return 9.0
        q0 = donus(x)
        v = e.deri({"Bas1": q0, "Bas2": rx(k), "Bas3": rx(u)}, bg)
        d = np.hypot(v[:, 1] - cy, v[:, 2] - cz)
        gir = np.maximum(0.0, re - d)
        t = v[ub]
        m = t.mean(0)
        yon = np.array([m[1] - cy, m[2] - cz])
        yon /= np.linalg.norm(yon) + 1e-9
        cakis = np.sqrt(((t[::3, None, :] - ig[None, :, :]) ** 2).sum(2)).min()
        p = 25 * gir.max() + 60 * gir.mean() + 3 * (d[ub].mean() - re) + 1.5 * max(0.0, d[ob].mean() - re) + 30 * max(0.0, 0.003 - cakis)
        p += 0.16 * (1 - yon @ hy) + 1.6 * abs(m[0] - hx)
        m2 = v[ob].mean(0)                       # orta boğum da yakın yüzde: parmakların altından tünel açamaz
        p += 5 * ince * max(0.0, cz + 0.55 * r - m2[2])
        return p + 0.0003 * max(0, abs(a) - 35) + 0.0005 * max(0, abs(b) - 10) + 0.0004 * max(0, abs(tw) - 20) + 0.00012 * (abs(k + 15) + abs(u + 25))
    ad = []
    for x in itertools.product(range(-75, 21, 15), range(-45, 46, 15), range(-30, 31, 15), (0, -20, -40), (0, -25, -50)):
        ad.append((puan(x), x))
    ad.sort(key=lambda a: a[0])
    ys = None
    for a in ad[:60:6]:                         # en iyi on ayrı başlangıçtan yerel iniş
        p, x = a
        for adim in (8, 4, 2):
            oldu = True
            while oldu:
                oldu = False
                for n in range(5):
                    for y in (-adim, adim):
                        w = tuple(c + (y if o == n else 0) for o, c in enumerate(x))
                        q = puan(w)
                        if q < p - 1e-6:
                            p, x, oldu = q, w, True
        if ys is None or p < ys[0]:
            ys = (p, x)
    M = N0 @ donus(ys[1])                        # HandRig: Bas1 = N0⁻¹ · düğümün dönüşü (YXZ)
    yon = [math.degrees(math.asin(np.clip(-M[1, 2], -1, 1))), math.degrees(math.atan2(M[0, 2], M[2, 2])), math.degrees(math.atan2(M[1, 0], M[1, 1]))]
    return [round(r, 4), round(float(cy), 4), round(float(cz), 4), kiv, [int(round(c)) for c in yon], ys[1][3], ys[1][4], round(float(ys[0]), 4), ys[1]]


def main():
    kollar = sys.argv[1].split(",") if len(sys.argv) > 1 else ["kol_tolga", "kol_tolga_pijama", "kol_tolga_kaftan", "kol_hikmet", "kol_nihat"]
    from concurrent.futures import ProcessPoolExecutor
    out = {}
    with ProcessPoolExecutor(3) as ex:
        is_ = {(k, r): ex.submit(isle, k, r) for k in kollar for r in YARI}
        for (k, r), f in is_.items():
            out.setdefault(k, []).append(f.result())
            print(k, f.result(), flush=True)
    if len(sys.argv) > 1:
        return
    with open(os.path.join(KOK, "scripts/player/sar_tablo.gd"), "w") as f:
        f.write('## SarEl tutuş tablosu: tools/kol/sar_uydur.py üretir (elle değiştirme). Kol modeli → yarıçapa göre satırlar:\n'
                '## [r, sapın ortası y, z (avuç uzayı), dört parmak [kök, uç kıvrımı], başparmak yönü, iki boğumu]\nconst T := {\n')
        for k, l in out.items():
            f.write('\t"%s": [\n' % k)
            for a in l:
                f.write("\t\t[%s, %s, %s, %s, Vector3(%d, %d, %d), %d, %d],\n" % (a[0], a[1], a[2], a[3], *a[4], a[5], a[6]))
            f.write("\t],\n")
        f.write("}\n")


_E = {}
def isle(k, r):
    if k not in _E:
        _E[k] = El(k)
    return uydur(_E[k], r)


if __name__ == "__main__":
    main()
