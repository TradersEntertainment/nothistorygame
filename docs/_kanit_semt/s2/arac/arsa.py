#!/usr/bin/env python3
"""arsa.py: bugün boş duran arsaya sokak ve ev dizer → yer kayıtları (carp "ekle", yalnız --semt-arsa ile).
   IZGARA=<izgara.gd ve carp_dok.gd çıktısı> PARCA=<parça ağaçları> python3 arsa.py [semt…]
   Sokak eş yükselti çizgisini izler, ev yamacın yukarı yanında durur, önü yokuş aşağı (Haliç'e) bakar: önü sokağa basar, arkası toprağa gömülür.
   Katı kutuya, yola, suya, kapı önüne ve sur dibindeki savunma yoluna girmez. Her ev için: ön köşelerin toprağı eşikten en çok 0,5 m aşağıda (temel 0,6 m), arkası en çok GOM m gömülü."""
import json, math, os, random, sys
import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from shapely.geometry import Polygon, box
from shapely.strtree import STRtree
D = os.environ["IZGARA"]; BURA = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, BURA)
J = json.load(open(D + "/izgara.json")); C = json.load(open(D + "/carp.json")); nx, nz, x0, z0, G = J["nx"], J["nz"], J["x0"], J["z0"], 2.0
occ = np.fromfile(D + "/occ.bin", np.uint8).reshape(nz, nx); H = np.fromfile(D + "/h.bin", "<f4").reshape(nz, nx).astype(float); SU = np.fromfile(D + "/su.bin", np.uint8).reshape(nz, nx)
HY = gaussian_filter(H, 1.6)      # sokak çizgisi için yumuşak kot
SU_U = distance_transform_edt(SU == 0) * G; YOL_U = distance_transform_edt(occ != 1) * G


def al(A, x, z): return float(map_coordinates(A, [[(z - z0) / G - .5], [(x - x0) / G - .5]], order=1, mode="nearest")[0])
def egim(x, z, d=2.0): return (al(HY, x + d, z) - al(HY, x - d, z)) / (2 * d), (al(HY, x, z + d) - al(HY, x, z - d)) / (2 * d)
def w2(e, n): return e * .35, -n * .35
def don(iz, x, z, y):      # parça yereli → dünya (Godot: +z → (sin y, cos y))
    c, s = math.cos(y), math.sin(y); return Polygon([(x + a * c + b * s, z - a * s + b * c) for a, b in iz])


# --- parçalar: rol → [ad, ayak izi (dikdörtgenler), cephe boyu, derinlik ön/arka]
def ayak(paket, ad):
    P = json.load(open(f"{os.environ['PARCA']}/{paket}/devir/ist3d/{paket}/cikti/parcalar.json"))
    for k in ("parcalar", "parca"):
        if isinstance(P, dict) and k in P: P = P[k]
    for q in (P.values() if isinstance(P, dict) else P):
        if q.get("ad") == ad: return q["ayak_izi"]
    raise SystemExit("ayak izi yok " + ad)


CEV = ayak("p14", "ceneviz_evi_a"); AMB = ayak("p14", "galata_ambar")
ROL = {"ceneviz": (["ceneviz_evi_a", "ceneviz_evi_b", "ceneviz_evi_c", "ceneviz_evi_d"], CEV), "ambar": (["galata_ambar"], AMB)}
GOM = 2.4


def kose(r): return [(r[0], r[1]), (r[2], r[1]), (r[2], r[3]), (r[0], r[3])]


class Arsa:
    def __init__(s, ad, alan, tohum, engel=()):
        s.ad = ad; s.alan = alan; s.R = random.Random(tohum); s.L = []; s.yol = []; s.sayac = {}
        K = []
        for a, q in C.items():
            for k in q:
                p = Polygon(k["p"])
                if not p.is_valid or p.area > 900 or p.area < .02: continue
                cx, cz = p.centroid.x, p.centroid.y
                if not any(math.hypot(cx - x, cz - z) < r + 30 for x, z, r in alan): continue
                if k["y"][1] < al(H, cx, cz) + .25 or k["y"][0] > al(H, cx, cz) + 4: continue
                K.append(p)
        for q in J["ev"]:
            K.append(don(kose((-q[4] / 2, -q[5] / 2, q[4] / 2, q[5] / 2)), q[0], q[1], q[2]))
        s.K = K + [Polygon(p) for p in engel]; s.agac = STRtree(s.K); s.kon = []

    def icinde(s, x, z): return any(math.hypot(x - a, z - b) < r for a, b, r in s.alan) and al(SU_U, x, z) > 6

    def bos(s, p, pay=.5):
        b = p.buffer(pay)
        if any(s.K[i].intersects(b) for i in s.agac.query(b)): return False
        if any(k.intersects(p.buffer(.05)) for k in s.kon): return False
        for x, z in list(p.exterior.coords) + [(p.centroid.x, p.centroid.y)]:
            if not s.icinde(x, z) or al(YOL_U, x, z) < 1.6: return False
        return True

    def sokak(s, x, z, yon, boy):
        """eş yükselti boyunca yürü (yon ±1): 0,5 m adım, kot sapması düzeltilir"""
        h0 = al(HY, x, z); L = [(x, z)]; d0 = None
        for _ in range(int(boy / .5)):
            gx, gz = egim(x, z); g = math.hypot(gx, gz)
            if g < .02: break
            d = (-gz / g * yon, gx / g * yon)
            if d0: d = (d[0] * .25 + d0[0] * .75, d[1] * .25 + d0[1] * .75); q = math.hypot(*d); d = (d[0] / q, d[1] / q)
            f = max(-.35, min(.35, (h0 - al(HY, x, z)) / g * .15)); x += d[0] * .5 + gx / g * f; z += d[1] * .5 + gz / g * f; d0 = d
            if not s.icinde(x, z): break
            L.append((x, z))
        return L

    def dene(s, rol, x, z, y, gom=GOM, ad=None):
        adlar, iz = ROL[rol]; P = [don(kose(r), x, z, y) for r in iz]
        if not all(s.bos(p) for p in P): return None
        on = max(r[3] for r in iz); KO = [(a, b) for r in iz for a, b in kose(r)]; c, q = math.cos(y), math.sin(y)
        h = {k: al(H, x + k[0] * c + k[1] * q, z - k[0] * q + k[1] * c) for k in KO}; onh = [al(H, x + a * c + on * q, z - a * q + on * c) for a in (-2.4, 0, 2.4)]
        esik = max(onh) + .04
        if esik - min(list(h.values()) + onh) > .5 or max(h.values()) - esik > gom: return None
        ad = ad or s.R.choice([a for a in adlar if a != getattr(s, "son", "")] or adlar); s.son = ad
        for p in P: s.kon.append(p)
        s.L.append({"parca": ad, "x": x, "z": z, "yaw": y, "dy": esik - al(H, x, z), "iz": P}); s.sayac[rol] = s.sayac.get(rol, 0) + 1
        return P

    def sira(s, yolu, rol="ceneviz", ilk=0.0, gecit=(4, 6), uzak=5.4):
        """yolun yukarı yanına ev sırası: ev gövdesinin önü yol ekseninden `uzak` − derinlik/2 kadar içeride"""
        iz = ROL[rol][1]; sag = max(r[2] for r in iz); sol = -min(r[0] for r in iz); on = max(r[3] for r in iz); u = ilk; say = 0; hedef = s.R.randint(*gecit); M = [0.0]
        for a, b in zip(yolu, yolu[1:]): M.append(M[-1] + math.dist(a, b))
        while u < M[-1] - 3:
            i = min(range(len(M)), key=lambda k: abs(M[k] - u)); a, b = yolu[max(0, i - 6)], yolu[min(len(yolu) - 1, i + 6)]
            tx, tz = b[0] - a[0], b[1] - a[1]; q = math.hypot(tx, tz) or 1; tx /= q; tz /= q; gx, gz = egim(*yolu[i], 3.0)
            nx_, nz_ = (-tz, tx) if -tz * gx + tx * gz > 0 else (tz, -tx)          # yokuş yukarı
            y = math.atan2(-nx_, -nz_); o = on + 1.9 + s.R.uniform(0, .35)
            if s.dene(rol, yolu[i][0] + nx_ * o, yolu[i][1] + nz_ * o, y + math.radians(s.R.uniform(-1.5, 1.5))):
                say += 1; u += sag + sol + s.R.uniform(.25, .6)
                if say >= hedef: u += s.R.uniform(1.8, 2.6); say = 0; hedef = s.R.randint(*gecit)
            else: u += .75
        return s

    def dizi(s, x, z, ara=13.0, adet=8, boy=90, rol="ceneviz"):
        """(x, z)'den yokuş yukarı ve aşağı `ara` m arayla sokaklar"""
        N = [(x, z)]
        for yon in (1, -1):
            a, b = x, z
            for _ in range(adet):
                for _ in range(int(ara / .5)):
                    gx, gz = egim(a, b); g = math.hypot(gx, gz) or 1; a += gx / g * .5 * yon; b += gz / g * .5 * yon
                if not s.icinde(a, b): break
                N.append((a, b))
        for a, b in N:
            sol = s.sokak(a, b, -1, boy)[::-1]; Y = sol + s.sokak(a, b, 1, boy)[1:]
            if len(Y) > 12: s.yol.append(Y); s.sira(Y, rol, s.R.uniform(0, 3))
        return s

    def kayit(s, semt, onek):
        O = []
        for i, q in enumerate(s.L):
            O.append({"id": f"{onek}_{i:02d}", "semt": semt, "e": round(q["x"] / .35, 2), "n": round(-q["z"] / .35, 2), "donus_y": round(math.degrees(q["yaw"]) % 360, 1), "parca": q["parca"], "dy": round(q["dy"], 2)})
        return O


def eser(ad): q = next(q for q in J["eser"] if q[0] == ad); return q[1], q[3], q[5]


if __name__ == "__main__":
    import harita
    V, P_, N_ = eser("halic_venedik"), eser("halic_pisa_amalfi"), eser("halic_balik")
    CZ = os.environ.get("HARITA", D)
    for ad, alan, bas, toh in (("venedik", [V], V, 11), ("pisa", [P_, N_], P_, 12), ("ceneviz", [eser("halic_ceneviz")], eser("halic_ceneviz"), 13)):
        if len(sys.argv) > 1 and ad not in sys.argv[1:]: continue
        A = Arsa(ad, [(x, z, r + 4) for x, z, r in alan], toh).dizi(bas[0], bas[1])
        print(ad, A.sayac, "sokak", len(A.yol))
        kay = [{"iz": list(p.exterior.coords)} for q in A.L for p in q["iz"]] + [{"iz": list(__import__("shapely.geometry", fromlist=["LineString"]).LineString(y).buffer(.3).exterior.coords), "renk": (220, 40, 40, 160)} for y in A.yol]
        harita.ciz(alan[0][0] / .35, -alan[0][1] / .35, 60, f"{CZ}/arsa_{ad}.png", kay, 7, C.get({"ceneviz": "neorion"}.get(ad, ad), []) + C["amalfi"])
