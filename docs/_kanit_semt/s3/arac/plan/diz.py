#!/usr/bin/env python3
"""Semt dizicisi (S3): ic.json'daki rol listesini kitte O AN bulunan parçalarla yer_s3.gd'ye döker.
   diz.py veri.json yol.json kamera.json ic.py [resim klasörü]
Kurallar: katıya 0,25 m'den yakın parça konmaz; sokağın orta şeridi (en az 1,8 m), kapı eşiği (1,1 m) ve kameranın 3,5 m önü boş kalır;
ayak izinde zemin farkı 0,6 m'yi aşan yere oturmaz. Parçası olmayan rol atlanır ve BEKLEYEN satırında yazılır (yer tutucu yok)."""
import json, math, os, random, re, runpy, sys
from shapely.geometry import LineString, Point, Polygon, box
from shapely.affinity import rotate, translate
from shapely.strtree import STRtree
from shapely.ops import unary_union
from shapely.prepared import prep
KOK = __file__.rsplit("/docs/", 1)[0]
V, YOL, KAM = (json.load(open(p)) for p in sys.argv[1:4]); IC = runpy.run_path(sys.argv[4])
KIT = {}
for pk, v in json.load(open(os.environ.get("KIT_SURUM", KOK + "/assets/ist3d/ortak/surum.json")))["paket"].items():
    for ad, r in v["parca"].items(): KIT[ad] = (pk, r)
for ad, o in json.load(open(os.path.dirname(os.path.abspath(__file__)) + "/olcu_p17.json")).items():      # P17'nin kayıtta ölçüsü boş (istek 15)
    if ad in KIT and not KIT[ad][1].get("ek", {}).get("alt"): KIT[ad][1].setdefault("ek", {}).update(o)
def bul(rol):
    """rol → [parça]: düz ad ya da ROL sözlüğündeki düzenli ifade listesi (ilk eşleşen satır kazanır)"""
    if rol in KIT: return [rol]
    for d in IC["ROL"].get(rol, [rol]):
        a = [k for k in sorted(KIT) if re.fullmatch(d, k)]
        if a: return a
    return []
def kutu(ad):
    e = KIT[ad][1].get("ek", {}); a, u = e.get("alt", [-1, 0, -1]), e.get("ust", [1, 1, 1]); return a[0], a[2], u[0], u[2], u[1]
def katilar(v):
    o = []
    for x, y, z, tur, sek, bx, bz in v["kutu"]:
        if tur == "alan" or ":" not in sek: continue
        try: s = [float(q) / 1000 for q in sek.split(":")[1].split(",")]
        except ValueError: continue
        w, h, d = s if len(s) == 3 else (2 * s[0], s[1], 2 * s[0]) if len(s) == 2 else (0, 0, 0)
        ax = [float(q) / 1000 for q in bx.split(",")]; az = [float(q) / 1000 for q in bz.split(",")]
        p = Polygon([(x + ax[0] * a * w / 2 + az[0] * b * d / 2, z + ax[2] * a * w / 2 + az[2] * b * d / 2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        if p.area > 1e-4: o.append((p, y + h / 2, y - h / 2))
    return o
class Semt:
    def __init__(s, ad, t):
        s.ad, s.t, v = ad, t, V[t.get("plan", ad)]; s.v = v; s.R = v["yari"]; s.cx, s.cz = v["ort"]; s.n = int(s.R // 5) * 2 + 1; s.rng = random.Random(ad); s.son = []; s.bekle = {}; s.dus = []
        k = [q for q in katilar(v) if q[2] - s.h(*q[0].centroid.coords[0]) < 2.4 and q[1] - s.h(*q[0].centroid.coords[0]) > 0.12]
        s.kati = [q[0] for q in k]; s.duvar = [q[0] for q in k if q[1] - s.h(*q[0].centroid.coords[0]) > 1.7 and q[0].area > 1.2]
        s.esik = [q[0] for q in k if q[1] - s.h(*q[0].centroid.coords[0]) <= 2.6 and .5 < q[0].area < 9 and any(q[0].distance(w) < .15 for w in s.duvar if w is not q[0])]
        s.agac = STRtree(s.kati); s.yasak = unary_union([e.buffer(1.1) for e in s.esik]) if s.esik else Point(1e6, 0)
        A = box(s.cx - s.R, s.cz - s.R, s.cx + s.R, s.cz + s.R)
        y = [LineString(p).buffer(max(min(w * .28, 1.8), .9), cap_style=2) for p, w, _, _ in YOL["yol"] if len(p) > 1 and LineString(p).intersects(A)]
        s.yol = unary_union(y) if y else Point(1e6, 0)
        for g in ("g1", "g2"):
            q = KAM[t.get("plan", ad)].get(g)
            if q:
                e = (q["goz"][0] * .35, -q["goz"][1] * .35); b = (q["bak"][0] * .35, -q["bak"][1] * .35); L = math.dist(e, b)
                s.yasak = s.yasak.union(LineString([e, (e[0] + (b[0] - e[0]) / L * 7, e[1] + (b[1] - e[1]) / L * 7)]).buffer(1.6)).union(Point(e).buffer(3.5))
    def h(s, x, z):
        fx = min(max((x - s.cx) / 5 + s.n // 2, 0), s.n - 1.001); fz = min(max((z - s.cz) / 5 + s.n // 2, 0), s.n - 1.001); i, j = int(fx), int(fz); fx -= i; fz -= j; q = lambda a, b: s.v["h"][b * s.n + a]
        return (q(i, j) * (1 - fx) + q(i + 1, j) * fx) * (1 - fz) + (q(i, j + 1) * (1 - fx) + q(i + 1, j + 1) * fx) * fz
    def iz(s, ad, x, z, yon, ol):
        a = kutu(ad)
        if KIT[ad][0] == "p9": r = max(.3, min(a[2] - a[0], a[3] - a[1]) * .5 * (.42 if a[4] > 2.5 else .8)) * ol; return Point(x, z).buffer(r)
        return translate(rotate(box(a[0] * ol, a[1] * ol, a[2] * ol, a[3] * ol), -yon, origin=(0, 0)), x, z)     # Basis(UP, yon): x sağa, z aşağı düzlemde ters yön
    def yolda(s, p):
        """semt_arsa.gd'nin iki kuralı: hiçbir yol hücresinin ortası ayak izinde değil, konma noktası 6 m'den uzak"""
        H = YOL.get("hucre")
        if not H: return False
        g, x0, z0, S = H["g"], H["x0"], H["z0"], H["satir"]; a, b, c, d = p.bounds; R = prep(p.buffer(.05))
        for j in range(max(0, math.floor((b - z0) / g)), min(len(S), math.ceil((d - z0) / g) + 1)):
            for i in range(max(0, math.floor((a - x0) / g)), min(len(S[0]), math.ceil((c - x0) / g) + 1)):
                if S[j][i] == "1" and R.contains(Point(x0 + i * g, z0 + j * g)): return True
        return any(a - 7 < x < c + 7 and b - 7 < z < d + 7 and p.distance(Point(x, z)) < 6.2 for x, z in YOL["konma"])
    def uygun(s, p, pay=.25, yola=False, egim=.6, ot=False, komsu=None):
        if not ot and s.yolda(p): return False
        c = [s.h(*q) for q in p.exterior.coords]
        if max(c) - min(c) > egim or min(c) < .25: return False
        if not ot and (p.intersects(s.yasak) or (not yola and p.intersects(s.yol))): return False
        if any(q[1] is not komsu and p.distance(q[1]) < (.12 if ot else .2) and not (ot and q[2]) for q in s.son): return False
        return all(s.kati[i].distance(p) >= pay for i in s.agac.query(p.buffer(pay)))
    def koy(s, ad, x, z, yon, ol, p, ek, ot=False):
        s.son.append((ad, p, ot)); s.k.append(dict(parca=ad, x=round(x, 2), z=round(z, 2), donus_y=round(yon, 1), olcek=round(ol, 3), **ek))
    def sec(s, rol):
        a = bul(rol)
        if not a: s.bekle[rol] = s.bekle.get(rol, 0) + 1; return None
        s.sayac = getattr(s, "sayac", {}); i = s.sayac.get(rol, s.rng.randrange(len(a))); s.sayac[rol] = i + 1; return a[i % len(a)]
    def kur(s):
        s.k = []
        for q in s.t["diz"]:
            tur, rol, *g = q; ek = dict(g.pop()) if g and isinstance(g[-1], dict) else {}; ol = ek.pop("olcek", 1.0); r = ek.pop("ara", 7.0); yola = ek.pop("yola", False); egim = ek.pop("egim", .6); on = ek.pop("on", 0.0)
            if tur == "eser":                         # bugünkü anıtın yerine kitin parçası: yer ve çarpışma eskisinin; parça kitte yoksa eskisi kalır
                a = bul(rol)
                if a: s.k.append(dict(parca=a[0], x=g[1], z=g[2], donus_y=g[3], olcek=ol, carp="yok", gizle=[g[0]], **ek))
                continue
            if tur == "yasla":                        # sırtı en yakın duvara: yerel −z duvarda, +z dışarı bakar
                ad = s.sec(rol)
                if not ad: continue
                x, z = g; a = kutu(ad); en = None
                for w in s.duvar:
                    if w.distance(Point(x, z)) > r: continue
                    c = list(w.exterior.coords)
                    if not w.exterior.is_ccw: c = c[::-1]
                    for (x0, z0), (x1, z1) in zip(c, c[1:]):
                        L = math.hypot(x1 - x0, z1 - z0)
                        if L < 1.0: continue
                        nx, nz = (z1 - z0) / L, -(x1 - x0) / L; yon = math.degrees(math.atan2(nx, nz))
                        for t in [(i + .5) * .5 / L for i in range(int(L / .5))]:
                            X = x0 + (x1 - x0) * t + nx * (.28 + on - a[1] * ol); Z = z0 + (z1 - z0) * t + nz * (.28 + on - a[1] * ol); d = math.hypot(X - x, Z - z)
                            if d < r and (en is None or d < en[0]):
                                p = s.iz(ad, X, Z, yon, ol)
                                if s.uygun(p, .2, yola, egim): en = (d, X, Z, yon, p)
                if en: s.koy(ad, *en[1:4], ol, en[4], ek)
                else: s.dus.append((rol, g))
            elif tur == "acik":                       # en yakın boş yer; yon derece ya da [x, z] (oraya bakar)
                ad = s.sec(rol)
                if not ad: continue
                x, z, yon = g; bul_ = False
                for i in range(1, 260):
                    d = .35 * math.sqrt(i); f = i * 2.39996; X, Z = x + d * math.cos(f), z + d * math.sin(f)
                    if d > r: break
                    a = math.degrees(math.atan2(yon[0] - X, yon[1] - Z)) if isinstance(yon, (list, tuple)) else yon; p = s.iz(ad, X, Z, a, ol)
                    if s.uygun(p, .3, yola, egim): s.koy(ad, X, Z, a, ol, p, ek); bul_ = True; break
                if not bul_: s.dus.append((rol, g))
            elif tur == "sira":                       # parça boyunca çizgi: duvar, çit, omca (yerel x çizgi boyunca)
                # komşu modüller bitişiktir (birbirini elemez); eksen modülün başında da olsa ayak izi çizgiye ortalanır; "_uc": kopan her öbeğin iki ucuna duvar
                L = LineString(g[0]); u = 0.0; son = None; bas = None; ham = None
                def uc(yer, yon, tut):
                    if ek.get("_uc") and bul(ek["_uc"]): s.k.append(dict(parca=bul(ek["_uc"])[0], x=round(yer[0], 2), z=round(yer[1], 2), donus_y=round(yon, 1), olcek=round(ol, 3), carp="yok", **tut))
                tut = {k: v for k, v in ek.items() if k[0] != "_"}
                while u < L.length - .5:
                    ad = s.sec(rol)
                    if not ad: break
                    a = kutu(ad); b = (a[2] - a[0]) * ol * ek.get("_sik", .975); c0, c1 = L.interpolate(u), L.interpolate(min(u + b, L.length)); X, Z = (c0.x + c1.x) / 2, (c0.y + c1.y) / 2
                    f = math.atan2(c1.y - c0.y, c1.x - c0.x); yon = -math.degrees(f); m = (a[0] + a[2]) / 2 * ol; X -= m * math.cos(f); Z -= m * math.sin(f)
                    h = s.iz(ad, X, Z, yon, ol)
                    if ham is not None and h.intersection(ham).area > .27: u += .2; s.sayac[rol] -= 1; continue        # köşede iki duvar birbirinin içine girmesin (semt_arsa "yer")
                    p = h.buffer(-.12); mz = (a[1] + a[3]) / 2 * ol; ort = lambda c: (c.x - mz * math.sin(f), c.y + mz * math.cos(f))
                    if u + b * .6 < L.length and s.uygun(p, .05, yola, egim, komsu=son):
                        s.koy(ad, X, Z, yon, ol, p, tut)
                        uc(ort(c0), yon, tut)                                  # her derzde bölme duvarı: modüller arası 5 cm'lik yarıktan ışık sızmasın
                        son = p; ham = h; bas = (ort(c1), yon + 180)
                    elif son is not None: uc(*bas, tut); son = None
                    u += b
                if son is not None: uc(*bas, tut)
            elif tur == "izgara":                     # bostan: dikdörtgen içinde tarh ızgarası, her iki sıranın arasında su arkı
                x0, z0, x1, z1 = g[0]; ark = ek.pop("ark", None); A = 6.5; z = z0 + 3.2; sr = 0
                while z < z1 - 2.5:
                    x = x0 + 3.2
                    while x < x1 - 2.5:
                        ad = s.sec(rol) if s.rng.random() > .5 else (s.bul_ if getattr(s, "bul_", None) in KIT else s.sec(rol)); s.bul_ = ad      # aynı ürün öbek öbek
                        if not ad: break
                        yon = s.rng.randrange(4) * 90; p = s.iz(ad, x, z, yon, 1.0).buffer(-.15)
                        if s.uygun(p, .15, False, egim): s.koy(ad, x, z, yon, 1.0, p, dict(ek, carp="yok"))
                        x += A
                    sr += 1; z += A
                    if ark and sr % 2 == 0:
                        x = x0 + 3.0; a = s.sec(ark)
                        while a and x < x1 - 2:
                            p = s.iz(a, x, z - A / 2 + .55, 0, 1.0).buffer(-.1)
                            if s.uygun(p, .1, False, egim): s.koy(a, x, z - A / 2 + .55, 0, 1.0, p, dict(ek, carp="yok"))
                            x += 6.0
                        z += 1.2
            elif tur == "sac":                        # alana serpme: {"n", "ot"}; alan [x, z, yarıçap] listesi
                n = ek.pop("n"); ot = ek.pop("ot", False); ek.pop("_", 0); d = 0; ks = 0; AR = ek.pop("en_yakin", 0.0); yer = []
                if not bul(rol): s.bekle[rol] = s.bekle.get(rol, 0) + n; continue
                while d < n and ks < n * 40:
                    ks += 1; c = s.rng.choices(g, [q[2] ** 2 for q in g])[0]; f = s.rng.random() * math.tau; e = c[2] * math.sqrt(s.rng.random()); X, Z = c[0] + e * math.cos(f), c[1] + e * math.sin(f)
                    if AR and any(math.dist((X, Z), q) < AR for q in yer): continue
                    ad = s.sec(rol); o = ol * s.rng.uniform(.82, 1.18); a = s.rng.random() * 360; p = s.iz(ad, X, Z, a, o)
                    if s.uygun(p, .1 if ot else .35, ot, 1.2 if ot else egim, ot): s.koy(ad, X, Z, a, o, p, dict(ek, ton=round(s.rng.uniform(.3, .7), 2), **({"k": 1} if rol == "servi" and n > 20 and d % 3 else {})), ot); d += 1; yer.append((X, Z))        # sık koruda üç serviden ikisi orta kademeden (üçgen bütçesi)
        return s.k
ALCAK = re.compile(r"ot_|papatya|gelincik|balliba|sur_dibi_|yol_|kapari|galata_doseme")
sat, top, bek, sira = [], {}, {}, 0
for ad, t in IC["SEMT"].items():
    s = Semt(ad, t); k = s.kur(); top[ad] = len(k); sat.append("\t# %s" % t.get("not", ad))
    for q in k:
        pk = KIT[q["parca"]][0]; ot = bool(ALCAK.match(q["parca"])); kt = KIT[q["parca"]][1].get("ek", {}).get("carp"); carp = q.pop("carp", "yok" if ot or pk == "p9" else "ekle"); sira += 1
        r = {"id": "s3_%s_%d" % (ad, sira), "semt": t["ad"], "e": round(q["x"] / .35, 2), "n": round(-q["z"] / .35, 2), "donus_y": q["donus_y"], "parca": q["parca"], "k": q.get("k", 0), "bolum": [], "eski": False, "carp": carp, "tarih": ""}
        if q["olcek"] != 1.0: r["olcek"] = q["olcek"]
        if "ton" in q: r["ton"] = q["ton"]
        if carp == "yok" and not ot and "gizle" not in q: r["arsa"] = True      # gövdesi ya da tarhı var, çarpışması yok: yine yalnız --semt-arsa
        for a in ("gizle", "dy", "otur", "ic_ice"):
            if a in q: r[a] = q[a]
        sat.append("\t" + json.dumps(r, ensure_ascii=False) + ",")
    for a, n in s.bekle.items(): bek.setdefault(a, {})[ad] = n
    print("%-13s parça=%3d yersiz=%s" % (ad, len(k), [(a, g) for a, g in s.dus]))
    if len(sys.argv) > 5:
        from PIL import Image, ImageDraw
        im = Image.open("%s/%s.png" % (sys.argv[5], t.get("plan", ad))).convert("RGB"); d = ImageDraw.Draw(im, "RGBA"); P = 7.0; f = lambda c: [((x - s.cx + s.R) * P, (z - s.cz + s.R) * P) for x, z in c]
        for q, p, ot in s.son: d.polygon(f(p.exterior.coords), fill=(40, 170, 60, 110) if KIT[q][0] == "p9" else (200, 40, 160, 170), outline=(0, 0, 0)); (c := p.centroid, None if ot else d.text(f([(c.x, c.y)])[0], q[:14], fill=(0, 0, 0)))
        im.save("%s/diz_%s.png" % (sys.argv[5], ad))
bas = open(KOK + "/scripts/world/ist/semt/yer_s3.gd").read(); i, j = bas.index("\t# <diz.py"), bas.index("\t# diz.py>")
open(KOK + "/scripts/world/ist/semt/yer_s3.gd", "w").write(bas[:i] + "\t# <diz.py: elle değiştirme; kaynak docs/_kanit_semt/s3/arac/plan/ic.py\n" + "\n".join(sat) + "\n" + bas[j:])
print("TOPLAM", sum(top.values())); print("BEKLEYEN", json.dumps(bek, ensure_ascii=False))
