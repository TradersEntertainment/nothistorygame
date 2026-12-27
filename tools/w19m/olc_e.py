# W19-M: stüdyo (tests/_w19m/stu.gd) tepki ölçüsü. Kullanım: python3 olc_e.py <st dizini> [fps]
# Her model ve tepki için (log.txt EMOTE bas/son kareleri, kol.csv kişi uzayında el konumları):
#   kilit  : tepkinin kilit süresi (sn; çağrıdan sonra lock'un çağrı öncesinden büyük olduğu kareler; çağrıdan dönüş "cagri")
#   kalkis : çağrıdan sonraki ilk 0,9 sn'de el hızı tepesi (m/s) ve tepe karesi (çağrıya göre)
#   tepe   : kalkık evrede (el, tepki öncesi yerinden en büyük açılmasının %60'ından uzakta; baştan/sondan 3 kare atılır)
#            kalkık elin hız ortancası (m/s; 0 = donuk)
#   son    : dönüş ve bitiş penceresi (son-0,75 .. son+1,2 sn) el hızı tepesi (m/s), tek kare en büyük yer değiştirme (cm)
#            ve sıçrama (ikinci fark |p[i+1]-2p[i]+p[i-1]|, cm: tek karede çakılma bunu büyütür, düzgün hareket büyütmez)
#   T/Z    : son penceresinde kol omuz hizasında (|dy|<0,12 m) ve yatayda kol boyunun %80'inden uzun: yana (T) / öne (Z) kare sayısı
import sys, os, re, csv, collections
import numpy as np

d = sys.argv[1]
fps = float(sys.argv[2]) if len(sys.argv) > 2 else 30.0
rows = collections.defaultdict(list)
for r in csv.DictReader(open(os.path.join(d, "kol.csv"))):
    rows[r["model"]].append(r)
ev = collections.defaultdict(list)
for l in open(os.path.join(d, "log.txt"), errors="replace"):
    m = re.match(r"EMOTE (bas|son) (\d+) (\S+) (\S+) (\d+)", l)
    if m:
        ev[(m.group(3), m.group(4), int(m.group(5)))].append((m.group(1), int(m.group(2))))
P = {}
for m, v in rows.items():
    k = np.array([int(r["k"]) for r in v])
    p = {y: np.array([[float(r[y + c]) for c in "xyz"] for r in v]) for y in ["hL", "hR", "sL", "sR", "eL", "eR"]}
    p["lock"] = np.array([int(r["lock"]) for r in v])
    P[m] = (k, p)

def hiz(p):
    h = np.r_[0.0, np.linalg.norm(np.diff(p, axis=0), axis=1) * fps]
    return h

ozet = collections.defaultdict(dict)
print("%-15s %-10s %6s | %6s %4s | %6s | %6s %6s %6s %6s | %3s %3s" % ("model", "tepki", "kilit", "kalkis", "@k", "tepe", "son", "kare", "sicra", "gecis", "T", "Z"))
for (m, tur, no), e in sorted(ev.items(), key=lambda x: (x[0][2], x[0][0])):
    dd = dict(e)
    if "bas" not in dd or m not in P:
        continue
    k, p = P[m]
    b = dd["bas"]
    s = dd.get("son", k[-1])
    hz = {y: hiz(p[y]) for y in ["hL", "hR"]}
    hmax = np.maximum(hz["hL"], hz["hR"])
    i0 = np.searchsorted(k, b)
    i1 = np.searchsorted(k, b + int(0.9 * fps))
    ik = i0 + int(np.argmax(hmax[i0:i1]))
    kal = hmax[ik]
    # kalkık evre
    tepe = []
    for y in ["hL", "hR"]:
        ref = p[y][max(i0 - 1, 0)]
        js = np.searchsorted(k, s)
        dist = np.linalg.norm(p[y][i0:js + 1] - ref, axis=1)
        if len(dist) == 0 or dist.max() < 0.15:
            continue
        ust = np.where(dist > 0.6 * dist.max())[0]
        if len(ust) > 8:
            seg = hz[y][i0 + ust[0] + 3:i0 + ust[-1] - 2]
            if len(seg):
                tepe.append(np.median(seg))
    tp = max(tepe) if tepe else float("nan")
    j0 = np.searchsorted(k, s - int(0.75 * fps))
    j1 = np.searchsorted(k, s + int(1.2 * fps))
    jg = np.searchsorted(k, s + int(0.3 * fps))
    son = hmax[j0:j1].max() if j1 > j0 else float("nan")
    kare = max(np.linalg.norm(np.diff(p[y][j0:j1], axis=0), axis=1).max() for y in ["hL", "hR"]) * 100
    # sıçra: tepkinin kendi dönüşü (son-0,75 .. son+0,3 sn: kilit bırakılıp _dis_t bitene dek katman 2);
    # gecis: katman 2 -> 1 karışımı ve w2 = 0 dalına giriş (son+0,3 .. son+1,2 sn; adım 1, k1 alanı)
    sic = max(np.linalg.norm(p[y][j0 + 2:jg] - 2 * p[y][j0 + 1:jg - 1] + p[y][j0:jg - 2], axis=1).max() for y in ["hL", "hR"]) * 100
    gec = max(np.linalg.norm(p[y][jg:j1] - 2 * p[y][jg - 1:j1 - 1] + p[y][jg - 2:j1 - 2], axis=1).max() for y in ["hL", "hR"]) * 100
    nT = nZ = 0
    for a, sh, el in [("hL", "sL", "eL"), ("hR", "sR", "eR")]:
        boy = np.median(np.linalg.norm(p[el] - p[sh], axis=1) + np.linalg.norm(p[a] - p[el], axis=1))
        v = p[a][j0:j1] - p[sh][j0:j1]
        yat = np.hypot(v[:, 0], v[:, 2])
        ust = (np.abs(v[:, 1]) < 0.12) & (yat > 0.8 * boy)
        nT += int(np.sum(ust & (np.abs(v[:, 0]) >= np.abs(v[:, 2]))))
        nZ += int(np.sum(ust & (np.abs(v[:, 0]) < np.abs(v[:, 2]))))
    l0 = p["lock"][max(i0 - 1, 0)]
    js2 = np.searchsorted(k, s + 2)
    sure = np.sum(p["lock"][i0:js2] > l0) / fps
    print("%-15s %-10s %6.2f | %6.2f %4d | %6.2f | %6.2f %6.1f %6.1f %6.1f | %3d %3d" % (m, tur, sure, kal, k[ik] - b, tp, son, kare, sic, gec, nT, nZ))
    ozet[tur][m] = (sure, kal, k[ik] - b, tp, son, kare, sic, nT, nZ, gec)
print()
print("%-10s %8s %8s %8s %8s %8s %8s %8s %8s %4s %4s" % ("tepki", "kilit", "kalk.max", "@k fark", "tepe.min", "son.max", "kare.max", "sicra", "gecis", "T", "Z"))
for tur, mm in ozet.items():
    a = np.array(list(mm.values()), dtype=float)
    print("%-10s %8.2f %8.2f %8d %8.2f %8.2f %8.1f %8.1f %8.1f %4d %4d" % (tur, a[:, 0].mean(), a[:, 1].max(), int(a[:, 2].max() - a[:, 2].min()), np.nanmin(a[:, 3]) if not np.all(np.isnan(a[:, 3])) else float("nan"), a[:, 4].max(), a[:, 5].max(), a[:, 6].max(), a[:, 9].max(), a[:, 7].sum(), a[:, 8].sum()))
