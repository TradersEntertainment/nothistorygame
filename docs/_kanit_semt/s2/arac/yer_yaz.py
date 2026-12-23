#!/usr/bin/env python3
"""yer_yaz.py: yer_s2a.gd ve yer_s2b.gd üreticisi (elle değiştirme; tablo burada). IZGARA, PARCA ortam değişkenleri (bkz. arsa.py)."""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import arsa
from arsa import Arsa, J, al, eser
KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../..")
E = {q[0]: q for q in J["eser"]}
A, B = [], []


def kay(L, id, semt, parca, e, n, don, carp="yok", dy=0.0, **k):
    L.append({"id": id, "semt": semt, "e": round(e, 2), "n": round(n, 2), "donus_y": round(don % 360, 2), "parca": parca, "k": 0, "bolum": k.get("bolum", []), "eski": k.get("eski", False), "bolge": k.get("bolge", ""),
              "yerel": k.get("yerel", []), "carp": carp, "tarih": k.get("tarih", ""), "otur": k.get("otur", "orta"), "dy": round(dy, 3), "gizle": k.get("gizle", []), **{q: k[q] for q in ("arsa", "su", "ic_ice", "olcek", "ton") if q in k}})


def yerine(L, semt, id, parca=None, yaninda=()):
    """bugünkü eserin tam yerine: aynı başlangıç noktası, aynı dönüş, aynı kot; eskisinin çizimi kapanır"""
    q = E[id]; x, y, z, a = q[1:5]; g = max(al(arsa.H, x, z), 0.0)
    kay(L, id, semt, parca or id, x / .35, -z / .35, math.degrees(a), dy=y - g, gizle=[id])
    for i, (ad, lx, ly, lz, d) in enumerate(yaninda):
        c, s = math.cos(a), math.sin(a); wx, wz = x + lx * c + lz * s, z - lx * s + lz * c
        kay(L, f"{id}_ek{i}", semt, ad, wx / .35, -wz / .35, math.degrees(a) + d, dy=y + ly - max(al(arsa.H, wx, wz), 0.0))


def nokta(L, id, semt, parca, x, z, yaw, y, carp):
    kay(L, id, semt, parca, x / .35, -z / .35, math.degrees(yaw), carp, y - max(al(arsa.H, x, z), 0.0))


# ---- Kol A: Galata (P14 aynı kimlikte), kule, saray
for semt, L in (("Galata (Pera)", ["galata_loca", "palazzo_comune", "san_domenico", "san_francesco", "san_michele", "san_benedetto", "galata_kulesi"]), ("Galata iskelesi", ["galata_ambar", "galata_rihtim", "galata_tersane"]),
                ("Galata sur dibi", ["galata_sur"]), ("Pera bağları", ["galata_bag", "galata_mezarlik"]), ("Blakhernai", ["blakherna"])):
    for ad in L: yerine(A, semt, ad)
yerine(A, "Galata (Pera)", "ceneviz_evi", "ceneviz_evi_c")
q = E["galata_rihtim"]; nokta(A, "galata_rihtim_yuk", "Galata iskelesi", "galata_rihtim_yuk", q[1], q[3], q[4], q[2], "yok")
# zincir: Eugenios takımı kendi yerinde; kuleden çıkan kol suda bugünkü zincir hattına bağlanır, hat Galata rıhtımına dek iner, uçtan Kastellion'a bir kol
yerine(A, "Prosphorion", "halic_eugenios", "eugenios_kulesi", [("cikrik_evi", 8.75, .4, -6.75, 0), ("zincir_ucu", 0, 0, 0, 0)])
z = E["zincir"]; zy = z[4]; d = (-math.sin(zy), -math.cos(zy)); Z = lambda t: (z[1] + d[0] * t, z[3] + d[1] * t)
KAZIK = []


def kol(ad, P, gizle=()):
    """noktalardan geçen zincir kolu, 12 m dilimler; dilim −z yönünde uzanır"""
    M = [0.0]
    for a, b in zip(P, P[1:]): M.append(M[-1] + math.dist(a, b))
    def yer(u):
        u = min(max(u, 0), M[-1]); i = max(k for k in range(len(P) - 1) if M[k] <= u + 1e-9); t = (u - M[i]) / (M[i + 1] - M[i]); return P[i][0] + (P[i + 1][0] - P[i][0]) * t, P[i][1] + (P[i + 1][1] - P[i][1]) * t
    n = round(M[-1] / 12)
    for i in range(n):
        a, b = yer(i * M[-1] / n), yer((i + 1) * M[-1] / n); y = math.atan2(-(b[0] - a[0]), -(b[1] - a[1]))
        nokta(A, f"{ad}_{i:02d}", "Prosphorion", "zincir_12m", a[0], a[1], y, 0.0, "yok")
        if i % 2 == 1: nokta(A, f"{ad}_kazik_{i:02d}", "Prosphorion", "zincir_kazik", a[0] + (b[0] - a[0]) * .25, a[1] + (b[1] - a[1]) * .25, y, 0.0, "yok")
    if gizle: A[-1]["gizle"] = list(gizle)


def yay(a, b, c, n=8): return [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b[0] + t * t * c[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b[1] + t * t * c[1]) for t in (i / n for i in range(n + 1))]


q = E["halic_eugenios"]; c, s = math.cos(q[4]), math.sin(q[4]); uc = (q[1] - 13.75 * s, q[3] - 13.75 * c)
kol("zincir", [Z(-118), Z(79)], ("zincir",))
kol("zincir_kol_g", yay(uc, (uc[0] - 60 * s, uc[1] - 60 * c), Z(-46)))
KX, KZ = -103.0, -509.3                       # Kastellion: Galata deniz surunun güneydoğu köşesinde, sırtı 507. köşe kulesine yaslı; −z yüzü (su basamağı, zincir) güneye. Rıhtımın batısı bağlı filonun yeri, önü ambarın
kol("zincir_kol_k", yay(Z(2), Z(24), (KX, KZ + 13.75)))
nokta(A, "kastellion", "Kastellion", "kastellion", KX, KZ, math.pi, 0.0, "ekle"); A[-1]["su"] = True; nokta(A, "kastellion_ucu", "Kastellion", "zincir_ucu", KX, KZ, math.pi, 0.0, "yok")
# ---- Kol B
yerine(B, "Khora", "khora"); yerine(B, "Pammakaristos", "pammakaristos")
# P17'nin bugünkü ayak izine uyan gövdeleri (kemer.gd, kuzeybati_*.gd kurucularının ölçüsü). "ekle": bugünkü katıdan taşan gövde kendi kutusunu getirir
for semt, id, parca, carp in (("Pantokrator", "pantokrator", "pantokrator_v2", "yok"), ("Kaligaria", "tekfur", "tekfur_v2", "yok"), ("Petra", "petra", "petra_prodromos", "yok"), ("Havariyun", "polyeuktos", "polyeuktos_v2", "yok"),
                              ("Vefa", "vefa", "vefa", "yok"), ("Pantokrator", "pantepoptes", "pantepoptes", "yok"), ("Havariyun", "lips", "lips", "yok"), ("Vefa", "kalenderhane", "kalenderhane", "yok"), ("Ayakapı", "gul", "theodosia", "yok")):
    yerine(B, semt, id, parca); B[-1]["carp"] = carp
for ad, semt, alan, toh in (("venedik", "Venedik", ["halic_venedik"], 11), ("pisa", "Pisa", ["halic_pisa_amalfi", "halic_balik"], 12), ("ceneviz", "Neorion", ["halic_ceneviz"], 13)):
    R = [eser(i) for i in alan]; a = Arsa(ad, [(x, z_, r + 4) for x, z_, r in R], toh).dizi(R[0][0], R[0][1])
    for k in a.kayit(semt, "arsa_" + ad): kay(B, k["id"], semt, k["parca"], k["e"], k["n"], k["donus_y"], "ekle", k["dy"])
    print(ad, a.sayac)

BAS = {"yer_s2a": "S2 Kol A yer kayıtları (kanca-1 sözleşmesi): zincirin iki ucu, Galata, kuzey yaka, eski dünyada oynanan yerler.", "yer_s2b": "S2 Kol B yer kayıtları (kanca-1 sözleşmesi): suru içi Haliç kıyısı ve tepeler."}
NOT = {"yer_s2a": "", "yer_s2b": "## Polyeuktos P17-D'nin ölçüye uyan hâlini bekliyor: P12'nin ayak izi bugünkünden 1,2–1,5 kat ayrı.\n"}
# yardımcının kendi ozel_*.gd'sine aldığı kayıtlar: docs/_kanit_semt/s2/yardim/devir_*.txt (satır başına bir kimlik ya da "önek*")
import glob, fnmatch
DEVIR = [s.strip() for f in glob.glob(f"{KOK}/docs/_kanit_semt/s2/yardim/devir_*.txt") for s in open(f) if s.strip()]
for L in (A, B): L[:] = [q for q in L if not any(fnmatch.fnmatch(q["id"], d) for d in DEVIR)]
# kayda giren dosyada yalnız S1'in aldığı parçalar durur (KAYIT=1): eksik parça semtin bütün kaydını düşürür
if os.environ.get("KAYIT"):
    import subprocess
    SJ = json.loads(subprocess.run(["git", "-C", KOK, "show", "HEAD:assets/ist3d/ortak/surum.json"], capture_output=True, text=True).stdout); VAR = {a for p in SJ["paket"].values() for a in p["parca"]}
    for L in (A, B):
        eksik = {q["semt"] for q in L if q["parca"].split("/")[-1] not in VAR}; print("bekleyen semtler", sorted(eksik), sorted({q["parca"] for q in L} - VAR)); L[:] = [q for q in L if q["parca"].split("/")[-1] in VAR]
for ad, L in (("yer_s2a", A), ("yer_s2b", B)):
    assert len({q["id"] for q in L}) == len(L), "yinelenen kimlik"
    with open(f"{KOK}/scripts/world/ist/semt/{ad}.gd", "w") as f:
        f.write(f"extends RefCounted\n## {BAS[ad]}\n## docs/_kanit_semt/s2/arac/yer_yaz.py yazar, elle değiştirilmez. `gizle`: o kimlikteki bugünkü eserin çizimi kapanır, çarpışması kalır; `dy`: toprağa göre kot farkı (istek.md, S1).\n{NOT[ad]}const YER := [\n")
        for q in L: f.write("\t" + json.dumps(q, ensure_ascii=False) + ",\n")
        f.write("]\n")
    print(ad, len(L))
if os.environ.get("HARITA"):
    import harita
    for ad, e, n, r in (("zincir", -330, 1130, 190), ("kastellion", -380, 1450, 60)):
        KU = arsa.C["galata_iskele"] + arsa.C["prosphorion"]; kl = []
        for q in A:
            x, z_ = q["e"] * .35, -q["n"] * .35; iz = {"kastellion": [-17.5, -13.1, 17.5, 20.5], "zincir_12m": [-2, -12, 2, 0], "eugenios_kulesi": [-18.6, -10.7, 18.6, 1.4], "galata_rihtim": [-18.7, -8.7, 18.7, 16.1]}.get(q["parca"])
            if iz: kl.append({"iz": list(arsa.don(arsa.kose(iz), x, z_, math.radians(q["donus_y"])).exterior.coords)})
        harita.ciz(e, n, r, f"{os.environ['HARITA']}/yer_{ad}.png", kl, 860 / 2 / r, KU)
