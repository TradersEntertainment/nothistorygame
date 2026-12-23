#!/usr/bin/env python3
"""18B sur yüzü C'nin (sur_b1/sur_yuz_c) iki yuvarlak devşirme diski uzaktan "taşa takılmış düğme" okunuyordu.
Diskler duvar düzlemine indirilir, üstleri komşu taşlarla kapatılır; yerlerine gülle yarası işlenir: kırık taş çukuru, ışınsal çatlak, dökülen toz.
Kullanım: python3 sur_yara.py <depo kökü>   (girdi çıktının kendisi: önce `git checkout -- assets/models/g/sur_b1/sur_yuz_c*`)"""
import sys, json, struct
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
D = sys.argv[1] + "/assets/models/g/sur_b1/sur_yuz_c"
rng = np.random.default_rng(1453)
MX, MY = 2048 / 5.0, 2048 / 4.8            # piksel / metre
YARA = [(0.284, 0.727, 0.235, -0.06, 0.33, 1.0), (0.754, 0.722, -0.14, 0.10, 0.22, 0.8)]
# disk u, v · örtü kaynağının u kayması · yaranın diske göre x kayması (m) · yarıçap (m) · derinlik çarpanı

# ---- ağ: diskleri düzle
b = bytearray(open(D + ".glb", "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); o0 = 20 + n + 8
for m in j["meshes"]:
    p = m["primitives"][0]; a = j["accessors"][p["attributes"]["POSITION"]]; v = j["bufferViews"][a["bufferView"]]; o = o0 + v.get("byteOffset", 0) + a.get("byteOffset", 0)
    st = v.get("byteStride", 12) // 4
    P = np.frombuffer(b, "<f4", count=a["count"] * st, offset=o).reshape(-1, st)[:, :3].copy()
    an = j["accessors"][p["attributes"]["NORMAL"]]; vn = j["bufferViews"][an["bufferView"]]; on = o0 + vn.get("byteOffset", 0) + an.get("byteOffset", 0)
    for u, w, *_ in YARA:
        cx, cy = (1 - u) * 5, (1 - w) * 4.8; r = np.hypot(P[:, 0] - cx, P[:, 1] - cy)
        hal = (r > 0.34) & (r < 0.75) & (P[:, 2] < 0.02); z0 = float(np.median(P[hal, 2])); ic = r < 0.33
        print(m.get("name"), "disk", round(cx, 2), round(cy, 2), "tepe z", P[ic, 2].min(), "duvar z", z0, "köşe", int(ic.sum()))
        for i in np.where(ic & (P[:, 2] < z0 + 0.03))[0]:
            struct.pack_into("<f", b, o + i * st * 4 + 8, max(z0, float(P[i, 2]))); struct.pack_into("<3f", b, on + i * vn.get("byteStride", 12), 0.0, 0.0, -1.0)
open(D + ".glb", "wb").write(b)


def pur(s, tohum):
    r = np.random.default_rng(tohum); g = gaussian_filter(r.standard_normal((2048, 2048)), s, mode="wrap"); return g / g.std()


R = np.asarray(Image.open(D + "_renk.jpg").convert("RGB")).astype(float) / 255
O = np.asarray(Image.open(D + "_orm.jpg").convert("RGB")).astype(float) / 255
N = np.asarray(Image.open(D + "_normal.jpg").convert("RGB")).astype(float) / 255 * 2 - 1
yy, xx = np.mgrid[0:2048, 0:2048].astype(float)
# ---- 1 · disklerin üstü: aynı sıradan komşu taş (yatay kayma sıra çizgilerini korur)
for u, w, kay, *_ in YARA:
    r = np.hypot((xx - u * 2048) / MX, (yy - w * 2048) / MY); k = 1 - np.clip((r - 0.30) / 0.05, 0, 1); k = (k * k * (3 - 2 * k))[..., None]
    s = (np.arange(2048) + int(kay * 2048)) % 2048
    R = R * (1 - k) + R[:, s] * k; O = O * (1 - k) + O[:, s] * k; N = N * (1 - k) + N[:, s] * k
# ---- 2 · gülle yarası
ince, orta, iri = pur(1.3, 1), pur(5, 2), pur(16, 3)
for q, (u, w, kay, dx, rad, der) in enumerate(YARA):
    x0 = min(max(int(u * 2048 + dx * MX) - 520, 0), 1008); y0 = min(max(int(w * 2048) - 520, 0), 1008); K = np.s_[y0:y0 + 1040, x0:x0 + 1040]      # yalnız yaranın çevresi
    X = (xx[K] - u * 2048) / MX - dx; Y = -((yy[K] - w * 2048) / MY) - (-0.08 if q else 0.05); r = np.hypot(X, Y)
    og, ig, inc = orta[K], iri[K], ince[K]
    # köşeli kırık: Voronoi parçaları; ortası yaranın içinde kalan parça kopmuştur, kenar taş gibi köşeli çıkar
    say = 170; a = rng.uniform(0, 6.283, say); d = rad * 2.0 * np.sqrt(rng.uniform(0, 1, say)); C = np.stack([d * np.cos(a), d * np.sin(a)], 1)
    Xk, Yk = X + 0.006 * og + 0.004 * ig, Y + 0.006 * np.roll(og, 300, 0) + 0.004 * np.roll(ig, 300, 1)
    u1, no = cKDTree(C).query(np.stack([Xk, Yk], -1).reshape(-1, 2), k=2); no = no[:, 0].reshape(r.shape); kenar = (u1[:, 1] - u1[:, 0]).reshape(r.shape)
    rc = np.hypot(C[:, 0] * 0.92, C[:, 1]); kopuk = rc < rad * rng.uniform(0.72, 1.12, say); soyuk = ~kopuk & (rc < rad * rng.uniform(1.0, 1.65, say)) & (rng.uniform(0, 1, say) < 0.45)
    der_c = 0.105 * np.clip(1.15 - (rc / rad) ** 1.6, 0.12, 1) * rng.uniform(0.75, 1.2, say); eg = rng.normal(0, 0.55, (say, 2)); ton = rng.uniform(0.74, 1.16, say)
    ic = kopuk[no].astype(float); ic = np.clip(gaussian_filter(ic, 2.2) * 1.6 - 0.3, 0, 1); cuk = ic
    duz = der_c[no] + eg[no, 0] * (X - C[no, 0]) * 0.30 + eg[no, 1] * (Y - C[no, 1]) * 0.30
    H = -gaussian_filter(kopuk[no] * np.clip(duz, 0.012, 0.16) * der, 2.0) - 0.0022 * og * cuk
    soy = np.clip(gaussian_filter(soyuk[no].astype(float), 1.6) * 1.4 - 0.2, 0, 1); H -= 0.010 * soy
    # çatlaklar: düz parçalı, uca incelir, taş boyunca kırılır
    cat = np.zeros_like(r)
    for i in range(5):
        t = 6.283 * (i + rng.uniform(0.1, 0.9)) / 5; p0 = np.array([np.cos(t), np.sin(t)]) * rad * 0.85; boy = rad * rng.uniform(0.9, 2.0); par = int(rng.integers(4, 7)); en = rng.uniform(0.0025, 0.0045)
        for k in range(par):
            t += rng.normal(0, 0.42); p1 = p0 + np.array([np.cos(t), np.sin(t)]) * boy / par; dv = p1 - p0; L = np.hypot(*dv)
            s_ = np.clip(((X - p0[0]) * dv[0] + (Y - p0[1]) * dv[1]) / L ** 2, 0, 1); uz = np.hypot(X - p0[0] - s_ * dv[0], Y - p0[1] - s_ * dv[1]); e_ = en * (1 - (k + s_) / par * 0.8)
            cat = np.maximum(cat, np.clip(1.5 - uz / e_, 0, 1)); p0 = p1
    cat *= 1 - cuk; H -= 0.010 * cat
    gy, gx = np.gradient(H); gx *= MX; gy *= MY
    m = np.clip(cuk + soy + cat, 0, 1)[..., None]; nk = N[K]
    n2 = np.dstack([nk[..., 0] * (1 - 0.8 * cuk) - gx, nk[..., 1] * (1 - 0.8 * cuk) + gy, np.maximum(nk[..., 2], 0.35)]); N[K] = nk * (1 - m) + n2 * m
    # renk: taze kırık (açık, sıcak), parça parça ton; üst kenarın altında koyu ağız, dipte is
    taze = np.array([0.74, 0.64, 0.49]) * (ton[no] * (1 + 0.035 * og + 0.03 * inc) * (1 - 0.30 * np.clip(1 - kenar / 0.012, 0, 1)))[..., None]
    ust = gaussian_filter(np.roll(1 - kopuk[no].astype(float), int(rad * 0.30 * MY), 0), 9) * cuk; is_ = np.exp(-(r / (rad * 0.45)) ** 2)
    taze = taze * (1 - 0.62 * np.clip(ust, 0, 1))[..., None] * (1 - 0.38 * is_)[..., None]
    rk = R[K]; c = cuk[..., None]; rk = rk * (1 - c) + np.clip(taze, 0.02, 1) * c
    c = (0.55 * soy * (1 - cuk))[..., None]; rk = rk * (1 - c) + np.array([0.70, 0.61, 0.47]) * c
    rk *= 1 - 0.60 * cat[..., None]
    # is halesi ve aşağı dökülen toz
    rk *= 1 - 0.18 * (np.exp(-(r / (rad * 1.9)) ** 2) * np.clip(0.75 + 0.35 * ig, 0, 1.3) * (1 - cuk))[..., None]
    toz = np.clip(-Y / rad - 0.5, 0, 1) * np.exp(-np.clip(-Y - rad, 0, None) / 0.38) * np.exp(-(X / (rad * 0.60)) ** 2) * np.clip(0.55 + 0.30 * gaussian_filter(og, (24, 2)) * 3 + 0.2 * ig, 0, 1) * (1 - cuk)
    toz = np.clip(toz * 0.42, 0, 0.42)[..., None]; R[K] = rk * (1 - toz) + np.array([0.76, 0.69, 0.56]) * toz
    ok = O[K]; ok[..., 0] *= (1 - 0.35 * cuk * np.clip(ust + 0.4, 0, 1)) * (1 - 0.5 * cat); ok[..., 1] = ok[..., 1] * (1 - cuk) + 0.94 * cuk
N /= np.linalg.norm(N, axis=2, keepdims=True)
for a, ad in ((R, "_renk"), (O, "_orm"), (N * 0.5 + 0.5, "_normal")):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype("u1")).save(D + ad + ".jpg", quality=92, subsampling=0)
