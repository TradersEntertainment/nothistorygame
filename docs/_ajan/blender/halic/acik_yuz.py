#!/usr/bin/env python3
"""Sur ailesinde pişirirken komşu taşa değen yüzlerin ortam gölgesi 0. Dizide komşusu olmayan (diş ucu, köşe) yüz oyunda kapkara çıkıyordu.
18B'deki gerçek dizilişte (sur_18b_veri.gd) her karanlık doku noktasından (5 pikselde bir) yarım küreye ışın atılır; açıkta kalanın ortam gölgesi açıklığı kadar yükselir,
rengi pişirmede yediği koyuluktan geri alınır. Kapalı kalan (derz içi) nokta değişmez.
Kullanım: python3 acik_yuz.py <depo kökü> [<ad> …]   (trimesh, embreex, numpy, scipy, pillow)"""
import sys, re, json, struct
import numpy as np, trimesh
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, zoom
K = sys.argv[1]; D = K + "/assets/models/g/sur_b1/"
veri = {}
for m in re.finditer(r'"(\w+)/(\w+)": (\[\[.*\]\])', open(K + "/scripts/world/ist/sur_18b_veri.gd").read()): veri.setdefault(m[1], {})[m[2]] = json.loads(m[3])
def oku(ad):
    b = open(D + ad + ".glb", "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); bn = b[28 + n:]; O = {}
    def al(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]]; c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0); s = v.get("byteStride", 0) or np.dtype(t).itemsize * c
        return np.ndarray((a["count"], c), t, bn, o, (s, np.dtype(t).itemsize)).copy()
    for x in j["nodes"]:
        if "mesh" in x:
            p = j["meshes"][x["mesh"]]["primitives"][0]; O[x["name"]] = (al(p["attributes"]["POSITION"]).astype(float), al(p["attributes"]["TEXCOORD_0"]).astype(float), al(p["indices"]).reshape(-1, 3).astype(int))
    return O
def xf(V, q):
    a = np.radians(q[3]); c, s = np.cos(a), np.sin(a); return np.c_[V[:, 0] * c + V[:, 2] * s, V[:, 1], -V[:, 0] * s + V[:, 2] * c] + np.array(q[:3])
AG = {a: oku(a) for a in veri if not a.startswith(("leke", "bitki"))}; VV, FF, n = [], [], 0; YER = {}
for a in AG:
    for ad, L in veri[a].items():
        if ad not in AG[a]: continue
        V, U, I = AG[a][ad]
        for q in L: W = xf(V, q); VV.append(W); FF.append(I + n); YER.setdefault(a, []).append((ad, W)); n += len(W)
M = trimesh.Trimesh(np.vstack(VV), np.vstack(FF), process=False); isin = trimesh.ray.ray_pyembree.RayMeshIntersector(M); print("dizi üçgen", len(M.faces))
r = np.random.default_rng(3); IS = 20; u = r.random((IS, 2)); yk = np.c_[np.sqrt(u[:, 0]) * np.cos(6.2832 * u[:, 1]), np.sqrt(u[:, 0]) * np.sin(6.2832 * u[:, 1]), np.sqrt(1 - u[:, 0])]
SEC = sys.argv[2:]; B = 5      # verilirse yalnız bu dokular yazılır; örnek aralığı 5 piksel
for a in YER:
    if SEC and a not in SEC: continue
    A = {k: np.asarray(Image.open(D + a + k + ".jpg").convert("RGB")).astype(float) for k in ("_renk", "_orm")}; H, G = A["_orm"].shape[:2]; ao = A["_orm"][..., 0]
    h, g = H // B, G // B; koyu = zoom(ao[:h * B, :g * B].reshape(h, B, g, B).min((1, 3)), 1) < 60; E = np.full((h, g), np.nan); K = {}
    for ad in {x for x, _ in YER[a]}:
        V, U, I = AG[a][ad]; im = Image.new("I", (g, h), 0); dr = ImageDraw.Draw(im); P = U * [g, h]
        for t, f in enumerate(I): dr.polygon([tuple(q) for q in P[f] - 0.5], fill=t + 1)
        no = np.asarray(im); y, x = np.nonzero((no > 0) & koyu); f = I[no[y, x] - 1]; c = np.c_[x + 0.5, y + 0.5]; p0, p1, p2 = P[f[:, 0]], P[f[:, 1]], P[f[:, 2]]
        d = (p1[:, 0] - p0[:, 0]) * (p2[:, 1] - p0[:, 1]) - (p1[:, 1] - p0[:, 1]) * (p2[:, 0] - p0[:, 0]); d[np.abs(d) < 1e-9] = 1e-9
        b1 = ((c[:, 0] - p0[:, 0]) * (p2[:, 1] - p0[:, 1]) - (c[:, 1] - p0[:, 1]) * (p2[:, 0] - p0[:, 0])) / d; b2 = ((p1[:, 0] - p0[:, 0]) * (c[:, 1] - p0[:, 1]) - (p1[:, 1] - p0[:, 1]) * (c[:, 0] - p0[:, 0])) / d
        b1, b2 = np.clip(b1, 0, 1), np.clip(b2, 0, 1); K[ad] = (y, x, f, np.c_[np.clip(1 - b1 - b2, 0, 1), b1, b2])
    for ad, W in YER[a]:
        y, x, f, bc = K[ad]
        if not len(y): continue
        T = W[f]; nn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); nn /= np.maximum(np.linalg.norm(nn, axis=1), 1e-12)[:, None]
        t = np.cross(nn, np.where(np.abs(nn[:, :1]) > 0.8, [[0, 1, 0]], [[1, 0, 0]])); t /= np.maximum(np.linalg.norm(t, axis=1), 1e-9)[:, None]; bt = np.cross(nn, t)
        c = (T * bc[..., None]).sum(1) + nn * 0.004; yon = (t[:, None] * yk[None, :, :1] + bt[:, None] * yk[None, :, 1:2] + nn[:, None] * yk[None, :, 2:]).reshape(-1, 3); c2 = np.repeat(c, IS, 0)
        yer, ri, _ = isin.intersects_location(c2, yon, multiple_hits=False); d = np.full(len(c2), 9.0); d[ri] = np.linalg.norm(yer - c2[ri], axis=1); E[y, x] = np.fmax(E[y, x], np.clip(d / 0.6, 0, 1).reshape(-1, IS).mean(1))
    var = np.isfinite(E); pay = gaussian_filter(var.astype(float), 0.8); w = np.where(pay > 0.02, gaussian_filter(np.nan_to_num(E), 0.8) / np.maximum(pay, 0.02), 0)
    w = np.pad(np.clip(zoom(w, B, order=1), 0, 1), ((0, H - h * B), (0, G - g * B))); w = np.where(w > 0.10, w, 0)      # derzin içi karanlık kalır
    hedef = 235 * np.clip(w * 1.1, 0, 1) * (ao < 75); art = np.clip((hedef - ao) / 235, 0, 1); art = np.maximum(art, gaussian_filter(art, 0.8) * (ao < 200))
    A["_orm"][..., 0] = np.maximum(ao, hedef); A["_renk"] *= (1 + 0.42 * art)[..., None]
    for k in A: Image.fromarray(np.clip(A[k] + 0.5, 0, 255).astype("u1")).save(D + a + k + ".jpg", quality=93, subsampling=0)
    print(a, "örnek", int(var.sum()), "açılan piksel %.1f%%" % (100 * (art > 0.05).mean()), flush=True)
