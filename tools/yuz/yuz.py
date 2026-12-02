#!/usr/bin/env python3
"""G31 yüz aracı: kadro modeline yüz kemikleri (Jaw, dudak köşeleri, kaşlar, göz kapakları), dudak yarığı + koyu ağız içi
ve göz kapağı yaması ekler. GLB yerinde yazılır; kaynak HER ZAMAN tabandaki temiz git kopyasıdır (araç tekrar koşulabilir).

Kullanım:
  python3 tools/yuz/yuz.py [--kuru] [--kare] ad1 ad2 ...      (ad yoksa: bütün kadro)
  --kuru: GLB yazılmaz, yalnız ölçü ve kare (inceleme)
  --kare: docs/_kanit_yuz31/kare/nirengi/<ad>.png nirengi karesi

Yöntem (KARARLARIM 1): kemik ağırlıklı. Head'in çocuğu 7 kemik:
  Jaw (çene menteşesi: kulak önü, burun–ağız arası yükseklik), Agiz_R/Agiz_L (dudak köşeleri),
  Kas_R/Kas_L (kaş ortası), Kapak_R/Kapak_L (göz kapağı: göz ortasının gerisinde döner).
Topoloji eki (DÜZELTME 11): dudak çizgisinde köşe ikileme (alt dudak çeneye gider) + çene açılınca görünen koyu iç perde
(dinlenmede çökük); göz başına dinlenmede çökük ten rengi kapak yaması (kapak kemiği döndükçe gözün üstüne iner).
Ölçüt: model başına ≤ +60 üçgen. Head ağırlığı < 0,5 köşelere yüz ağırlığı verilmez.
Ölçüler tools/yuz/olcu.json'a; elle nirengi düzeltmesi aynı dosyanın "elle" alanında (piksel, 512'lik önden çizim)."""
import os, sys, json, subprocess, io
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import KOK, KADRO, ON, kaynat, doku, agirlik
from glb import acc, mat_trs, dunyalar
import bul as BUL

TABAN = "18036cdd9"
OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")
YUZ_KEMIK = ["Jaw", "Agiz_R", "Agiz_L", "Kas_R", "Kas_L", "Kapak_R", "Kapak_L"]
KAPAK_SEG = 4       # göz başına kapak yaması parça sayısı (2 üçgen/parça)
AGIZ_SEG_EN = 9     # dudak yolunda en çok parça


def git_oku(ad):
    yol = "assets/models/g/kadro/%s.glb" % ad
    try:
        b = subprocess.run(["git", "show", "%s:%s" % (TABAN, yol)], cwd=KOK, capture_output=True, check=True).stdout
    except subprocess.CalledProcessError:
        b = open(os.path.join(KOK, yol), "rb").read()   # tabanda yok (kadro8 sonrası): diskteki (yüzsüz olmalı)
    import struct
    jl = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jl])
    b0 = 20 + jl
    bl = struct.unpack("<I", b[b0:b0 + 4])[0]
    return j, bytearray(b[b0 + 8:b0 + 8 + bl])


def model(ad):
    j, b = git_oku(ad)
    if any(j["nodes"][x].get("name") in YUZ_KEMIK for x in j["skins"][0]["joints"]):
        raise RuntimeError("kaynak zaten yüzlü: " + ad)
    pr = j["meshes"][0]["primitives"][0]
    m = dict(j=j, b=b, ad=ad, pr=pr)
    for k, a in (("P", "POSITION"), ("N", "NORMAL"), ("UV", "TEXCOORD_0"), ("J", "JOINTS_0"), ("W", "WEIGHTS_0")):
        m[k] = acc(j, b, pr["attributes"][a]).astype(np.float64)
    m["J"] = m["J"].astype(np.int64)
    m["I"] = acc(j, b, pr["indices"]).reshape(-1, 3).astype(np.int64)
    sk = j["skins"][0]
    m["adlar"] = [j["nodes"][x]["name"] for x in sk["joints"]]
    ibm = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    m["ibm"] = ibm
    m["bag"] = np.array([np.linalg.inv(x) for x in ibm])
    return m


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def olcu_oku():
    if os.path.exists(OLCU):
        return json.load(open(OLCU))
    return {}


# ----------------------------------------------------------------------------------------------------------------------
# Nirengi

def nirengi3(m, elle):
    s, c, r = BUL.nirengi(m)
    for k in ("burun2", "goz2", "kas2", "agiz2"):
        if k in elle:
            s[k] = elle[k]
    s["elle"] = bool(elle)
    g = lambda p: BUL.geri(m, c, p[0], p[1])
    N = g(s["burun2"])
    goz = [g(p) for p in s["goz2"]]
    kas = [g(p) for p in s["kas2"]]
    ag = [g(p) for p in s["agiz2"]]
    s3 = dict(N=N, goz=goz, kas=kas, agiz=ag)
    return s, s3, c


def denetle(s, s3, m):
    """Yüz geometrisi tutarlı mı: bütün nirengiler yüzeyde, sıralama ve simetri. Dönüş: (tamam, neden)"""
    if s3["N"] is None or any(p is None for p in s3["goz"] + s3["kas"] + s3["agiz"]):
        return False, "nirengi yüzeyde değil"
    N = s3["N"]; G = s3["goz"]; K = s3["kas"]; A = s3["agiz"]
    ipd = abs(G[0][2] - G[1][2])
    if not (0.012 < ipd < 0.08):
        return False, "göz arası %.3f" % ipd
    if not (K[0][1] > G[0][1] and K[1][1] > G[1][1] and G[0][1] > N[1] - 0.2 * ipd and A[1][1] < N[1]):
        return False, "sıra (kaş>göz>burun>ağız) bozuk"
    if abs(G[0][1] - G[1][1]) > 0.2 * ipd:
        return False, "göz yükseklik farkı"
    # gözler ve ağız önden görünür derinlikte (burnun çok gerisinde değil: miğfer/kask camı)
    for p in G + A:
        if N[0] - p[0] > 1.2 * ipd:
            return False, "nirengi burnun çok gerisinde"
    # ten: ağız çevresi ve göz çevresi doku rengi (robot, kask camı)
    wh = agirlik(m, "Head")
    near = np.linalg.norm(m["P"] - A[1], axis=1) < 0.3 * ipd
    if (wh[near] < 0.5).mean() > 0.5:
        return False, "ağız Head ağırlıklı değil"
    return True, ""


# ----------------------------------------------------------------------------------------------------------------------
# Yapım

def yol_bul(m, kimlik, bas, son, hedef_y, aday, koyuluk=None, olcek=0.003):
    """Kaynaşık köşe grafında bas → son en kısa yol; kenar bedeli uzunluk + hedef çizgiden sapma."""
    import heapq
    P = m["P"]
    kom = {}
    for t in m["I"]:
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
            ka, kb = kimlik[a], kimlik[b]
            if ka == kb or ka not in aday or kb not in aday:
                continue
            kom.setdefault(ka, set()).add(kb)
            kom.setdefault(kb, set()).add(ka)
    temsil = {}
    for i, k in enumerate(kimlik):
        if k in aday and k not in temsil:
            temsil[k] = i
    def sap(k):
        p = P[temsil[k]]
        return abs(p[1] - hedef_y(p[2]))
    dist = {bas: 0.0}; geri = {}
    q = [(0.0, bas)]
    while q:
        d, k = heapq.heappop(q)
        if k == son:
            break
        if d > dist.get(k, 1e9):
            continue
        for n in kom.get(k, ()):
            L = np.linalg.norm(P[temsil[n]] - P[temsil[k]])
            kv = koyuluk(temsil[n], temsil[k]) if koyuluk else 0.5
            e = L * (0.35 + kv) * (1.0 + (sap(n) / olcek) ** 2)
            if d + e < dist.get(n, 1e9):
                dist[n] = d + e; geri[n] = k
                heapq.heappush(q, (d + e, n))
    if son not in dist:
        return None, temsil
    yol = [son]
    while yol[-1] != bas:
        yol.append(geri[yol[-1]])
    return yol[::-1], temsil


def koyu_uv(tex):
    t = np.asarray(tex).astype(float)
    from scipy.ndimage import uniform_filter
    f = np.stack([uniform_filter(t[..., c], 9) for c in range(3)], -1)
    V = f.max(-1)
    # ağız içi: koyu kırmızımsı (V 0,12–0,35 × 255, R belirgin baskın) en düzgün bölge; yoksa en koyu
    kir = (f[..., 0] > f[..., 1] * 1.35) & (f[..., 0] > f[..., 2] * 1.25) & (V > 30) & (V < 90)
    if kir.any():
        skor = np.where(kir, V, 1e9)
        y, x = np.unravel_index(np.argmin(skor), skor.shape)
    else:
        y, x = np.unravel_index(np.argmin(V), V.shape)
    return np.array([(x + 0.5) / t.shape[1], (y + 0.5) / t.shape[0]]), float(V[y, x])


def uv_nokta(m, c, px, py):
    t = c["tid"][int(round(py)), int(round(px))]
    if t < 0:
        return None
    bb = c["bar"][int(round(py)), int(round(px))]
    I = m["I"][t]
    return bb[0] * m["UV"][I[0]] + bb[1] * m["UV"][I[1]] + bb[2] * m["UV"][I[2]]


def kur(m, s, s3, c, tex):
    P = m["P"]; nV = len(P)
    adl = m["adlar"]
    hi = adl.index("Head")
    wh = agirlik(m, "Head")
    Hb = m["bag"][hi]
    N = s3["N"]; G = s3["goz"]; K = s3["kas"]; A = s3["agiz"]
    ipd = abs(G[0][2] - G[1][2])
    zc = 0.5 * (G[0][2] + G[1][2])
    # sıralama: indeks 0 = sağ (R, +Z), 1 = sol
    if G[0][2] < G[1][2]:
        G = G[::-1]; K = K[::-1]
    if A[0][2] < A[2][2]:
        A = [A[2], A[1], A[0]]
    mc = A[1]
    agiz_yar = 0.5 * abs(A[0][2] - A[2][2])
    burun_agiz = max(N[1] - mc[1], 0.15 * ipd)
    kimlik = kaynat(P, 1e-6)
    on_mu = m["N"][:, 0] > -0.2
    # --- Jaw menteşesi
    jaw_p = np.array([Hb[0, 3] + 0.15 * (N[0] - Hb[0, 3]), mc[1] + 0.6 * burun_agiz, zc])
    yuz = (wh >= 0.5)
    # --- dudak yolu (kaynaşık köşeler): ağız bölgesindeki önden görünen köşeler; bedel: uzunluk, hedef eğriden sapma ve
    # dokunun koyuluğu (dudak arası koyu çizgi). Yol köşeden köşeye.
    def hedef_y(z):
        t = (z - zc) / max(agiz_yar, 1e-6)
        yk = 0.5 * (A[0][1] + A[2][1])
        return mc[1] + (yk - mc[1]) * t * t
    texa = np.asarray(tex).astype(float) / 255.0
    th, tw = texa.shape[:2]
    def koyuluk(i, j):
        uv = 0.5 * (m["UV"][i] + m["UV"][j])
        x = int(np.clip((uv[0] % 1.0) * tw, 0, tw - 1)); y = int(np.clip((uv[1] % 1.0) * th, 0, th - 1))
        return float(texa[y, x].max())
    bolge = yuz & (np.abs(P[:, 2] - zc) < agiz_yar * 1.35 + 0.12 * ipd) & (np.abs(P[:, 1] - mc[1]) < burun_agiz * 0.9) & \
        (P[:, 0] > mc[0] - 0.6 * ipd)
    aday = set(kimlik[bolge].tolist())
    def en_yakin(p):
        ids = np.nonzero(bolge)[0]
        k = ids[np.argmin(np.linalg.norm(P[ids] - p, axis=1))]
        return kimlik[k]
    yol, temsil = yol_bul(m, kimlik, en_yakin(A[0]), en_yakin(A[2]), hedef_y, aday, koyuluk, 0.08 * ipd)
    if yol is None or len(yol) < 3:
        return None, "dudak yolu yok"
    if len(yol) - 1 > AGIZ_SEG_EN * 2:
        return None, "dudak yolu çok uzun (%d)" % len(yol)
    ic_yol = yol[1:-1]
    yz = np.array([P[temsil[k]][2] for k in yol]); yy = np.array([P[temsil[k]][1] for k in yol])
    sr = np.argsort(yz)
    def yol_y(z):
        return np.interp(z, yz[sr], yy[sr])
    # Bölme (topolojik): yoldaki her iç köşenin yelpazesi, yol kenarlarıyla ikiye ayrılır; alttaki parçanın üçgenleri
    # o köşenin kopyasını kullanır (yırtık yok: her üçgen bütünüyle bir yanda).
    yol_ken = set()
    for a_, b_ in zip(yol[:-1], yol[1:]):
        yol_ken.add((min(a_, b_), max(a_, b_)))
    I = m["I"].copy()
    TK = kimlik[I]
    yeni_kose = {}
    ek_P = []; ek_N = []; ek_UV = []; ek_JW = []
    def kopya(i):
        if i not in yeni_kose:
            yeni_kose[i] = nV + len(ek_P)
            ek_P.append(P[i].copy()); ek_N.append(m["N"][i].copy()); ek_UV.append(m["UV"][i].copy())
            ek_JW.append(("dup", i))
        return yeni_kose[i]
    alt_say = 0
    for k in ic_yol:
        ts = np.nonzero((TK == k).any(1))[0]
        # yelpaze komşuluğu: k'yı içeren ortak kenar (yol kenarı değilse)
        kom = {t: [] for t in ts}
        ken = {}
        for t in ts:
            for cc in range(3):
                o = TK[t, cc]
                if o == k:
                    continue
                e = (min(k, o), max(k, o))
                if e in yol_ken:
                    continue
                ken.setdefault(e, []).append(t)
        for e, tl in ken.items():
            for x in tl:
                for y_ in tl:
                    if x != y_:
                        kom[x].append(y_)
        parca = []; gor = set()
        for t in ts:
            if t in gor:
                continue
            st = [t]; p_ = []
            gor.add(t)
            while st:
                u = st.pop(); p_.append(u)
                for v in kom[u]:
                    if v not in gor:
                        gor.add(v); st.append(v)
            parca.append(p_)
        def alt_mu(p_):
            ce = P[m["I"][p_]].mean(1)
            return float(np.mean(ce[:, 1] - yol_y(ce[:, 2])))
        if len(parca) >= 2:
            parca.sort(key=alt_mu)
            altlar = parca[0] if len(parca) == 2 else [t for p_ in parca if alt_mu(p_) < 0 for t in p_]
        else:
            altlar = [t for t in ts if P[m["I"][t]].mean(0)[1] < yol_y(P[m["I"][t]].mean(0)[2])]
        for t in altlar:
            alt_say += 1
            for cc in range(3):
                if TK[t, cc] == k:
                    I[t, cc] = kopya(I[t, cc])
    if alt_say == 0:
        return None, "dudak altı üçgen yok"
    # --- ağırlık payları (Head ağırlığından)
    nT = nV + len(ek_P)
    PP = np.concatenate([P, np.array(ek_P)]) if ek_P else P
    pay = {k: np.zeros(nT) for k in YUZ_KEMIK}
    # Jaw: çizginin hemen altından tam; dudak hizasında köşelere doğru mercek biçiminde söner (köşe kıpırdamaz), aşağıda
    # (çene) yanlara doğru çene genişliğinde söner.
    az = np.abs(PP[:, 2] - zc)
    dy = yol_y(PP[:, 2]) - PP[:, 1]
    lat_far = 1 - smooth(agiz_yar * 1.1, agiz_yar * 2.2, az)
    lens = 1 - smooth(agiz_yar * 0.45, agiz_yar * 1.02, az)
    near = 1 - smooth(0.0, 0.6 * burun_agiz, dy)
    alt = smooth(-0.02 * burun_agiz, 0.12 * burun_agiz, dy)
    arka = smooth(jaw_p[0] - 0.1 * ipd, jaw_p[0] + 0.25 * ipd, PP[:, 0])
    wj = alt * arka * lat_far * (near * lens + (1 - near))
    yol_raw = np.isin(kimlik, list(set(yol)))
    wj[:nV][yol_raw] = 0.0                       # üst dudak kenarı (yol) kıpırdamaz
    wj[nV:] = lens[nV:] * arka[nV:]              # alt dudak kenarı (kopyalar): mercek
    # Geçerlilik kaynaşık köşe grubunun EN KÜÇÜK Head ağırlığıyla (doku dikişinin kopyaları farklı ağırlıklı olabilir:
    # biri yüz ağırlığı alıp öteki almazsa dikiş açılır)
    wh_g = np.full(kimlik.max() + 1, 9.0)
    np.minimum.at(wh_g, kimlik, wh)
    wh_k = wh_g[kimlik]
    whT = np.concatenate([wh_k, np.array([wh_k[i] for _, i in ek_JW])]) if ek_JW else wh_k
    gecerli = whT >= 0.6      # 4 etki kırpması ve normalleşmeden sonra da Head + yüz ≥ 0,5 kalsın
    pay["Jaw"] = wj * gecerli
    # Dudak köşeleri: köşe çevresi (yanak dahil)
    for kn, Ap in (("Agiz_R", A[0]), ("Agiz_L", A[2])):
        d = PP - Ap
        r = np.sqrt((d[:, 2] / (agiz_yar * 0.95)) ** 2 + (d[:, 1] / (burun_agiz * 0.75)) ** 2 + (d[:, 0] / (0.6 * ipd)) ** 2)
        pay[kn] = (1 - smooth(0.0, 1.0, r)) * gecerli * 0.9
    # Kaşlar: kaş ortası çevresi (yana geniş), gözün üstü
    for kn, Kp, Gp in (("Kas_R", K[0], G[0]), ("Kas_L", K[1], G[1])):
        d = PP - Kp
        r = np.sqrt((d[:, 2] / (0.42 * ipd)) ** 2 + (d[:, 1] / (0.3 * ipd)) ** 2 + (d[:, 0] / (0.5 * ipd)) ** 2)
        ust = smooth(Gp[1] + 0.05 * ipd, Gp[1] + 0.2 * ipd, PP[:, 1])
        pay[kn] = (1 - smooth(0.0, 1.0, r)) * ust * gecerli
    # --- ağız iç perdesi: yol boyunca, üst (Head) ve alt (Jaw, kopyayla aynı mercek ağırlığı) sıra, içe δ; koyu kırmızı
    duv, koyu_d = koyu_uv(tex)
    delta = 0.06 * ipd
    ek_tri = []
    ust_sira = []; alt_sira = []
    for k in yol:
        i = temsil[k]
        p = P[i] - np.array([delta, 0, 0])
        lw = float((1 - smooth(agiz_yar * 0.45, agiz_yar * 1.02, abs(P[i][2] - zc))) * smooth(jaw_p[0] - 0.1 * ipd, jaw_p[0] + 0.25 * ipd, P[i][0]))
        ust_sira.append(len(ek_P)); ek_P.append(p.copy()); ek_N.append(np.array([1.0, 0, 0])); ek_UV.append(duv.copy()); ek_JW.append(("bas", None))
        alt_sira.append(len(ek_P)); ek_P.append(p.copy()); ek_N.append(np.array([1.0, 0, 0])); ek_UV.append(duv.copy()); ek_JW.append(("jaw", lw))
    for a_ in range(len(yol) - 1):
        u0, u1 = nV + ust_sira[a_], nV + ust_sira[a_ + 1]
        l0, l1 = nV + alt_sira[a_], nV + alt_sira[a_ + 1]
        ek_tri.append([u0, l0, u1]); ek_tri.append([u1, l0, l1])
    # --- göz kapağı yamaları
    kapak = []
    for yan, Gp, kn in ((0, G[0], "Kapak_R"), (1, G[1], "Kapak_L")):
        gw = 0.27 * ipd      # göz yarı genişliği
        gh = 0.12 * ipd      # göz yarı yüksekliği
        ust_i = []; kenar = []
        ok = True
        for k in range(KAPAK_SEG + 1):
            f = -1 + 2 * k / KAPAK_SEG
            z = Gp[2] + f * gw
            y = Gp[1] + gh * (1 - 0.55 * f * f)
            q = np.array([0, y, z]) @ ON.T
            px, py = BUL.ekran(c, q[0], q[1])
            p = BUL.geri(m, c, px, py)
            if p is None:
                ok = False; break
            kenar.append((p + np.array([0.012 * ipd, 0, 0]), None, None))
            continue
            kenar.append((p + np.array([0.012 * ipd, 0, 0]), uvu, uvk))
        # kapak rengi: göz ile kaş arasındaki ten (tek UV: atlas adaları arasında karışım olmasın)
        if ok:
            # Ten başvurusu: gözün altındaki yanak; aday: gözün üstü (kapak derisi) 1,2–2,4 gh ve yanlara; başvuruya en
            # yakın renk (kaş, kirpik, saç ve gözlük çerçevesi elenir)
            texa_ = np.asarray(tex).astype(float)
            def renk(uv):
                x = int(np.clip((uv[0] % 1.0) * texa_.shape[1], 0, texa_.shape[1] - 1))
                y = int(np.clip((uv[1] % 1.0) * texa_.shape[0], 0, texa_.shape[0] - 1))
                return texa_[max(y - 1, 0):y + 2, max(x - 1, 0):x + 2].reshape(-1, 3).mean(0)
            refs = []
            for dz in (-0.12, 0.0, 0.12):
                for dyh in (1.8, 2.4):
                    q = np.array([0, Gp[1] - dyh * gh, Gp[2] + dz * ipd]) @ ON.T
                    u = uv_nokta(m, c, *BUL.ekran(c, q[0], q[1]))
                    if u is not None:
                        refs.append(renk(u))
            uvt = None
            if refs:
                ref = np.median(np.array(refs), 0)
                en = 1e9
                for dz in (-0.15, -0.07, 0.0, 0.07, 0.15):
                    for dyh in (1.2, 1.5, 1.8, 2.1, 2.4):
                        q = np.array([0, Gp[1] + dyh * gh, Gp[2] + dz * ipd]) @ ON.T
                        u = uv_nokta(m, c, *BUL.ekran(c, q[0], q[1]))
                        if u is None:
                            continue
                        dd = np.linalg.norm(renk(u) - ref)
                        if dd < en:
                            en = dd; uvt = u
            ok = uvt is not None
        if not ok:
            kapak.append(None)
            continue
        kenar = [(p, uvt, uvt) for p, _, _ in kenar]
        t_i = []; b_i = []
        for ki, (p, uvu, uvk) in enumerate(kenar):
            # alt kenar: ortada tam, uçlarda yarım iner (badem biçimli kapanış; dikdörtgen bant değil)
            f = -1 + 2 * ki / KAPAK_SEG
            t_i.append(nV + len(ek_P)); ek_P.append(p.copy()); ek_N.append(np.array([1.0, 0, 0])); ek_UV.append(uvu); ek_JW.append(("bas", None))
            b_i.append(nV + len(ek_P)); ek_P.append(p.copy()); ek_N.append(np.array([1.0, 0, 0])); ek_UV.append(uvk); ek_JW.append(("kap", (kn, 1.0 - 0.5 * f * f)))
        for k in range(KAPAK_SEG):
            ek_tri.append([t_i[k], b_i[k], t_i[k + 1]]); ek_tri.append([t_i[k + 1], b_i[k], b_i[k + 1]])
        # kapak kemiği: göz ortasının gerisinde; üst kenar alt kenara inene dek döner
        r_ = 0.55 * ipd
        piv = np.array([Gp[0] - r_, Gp[1], Gp[2]])
        ust_y = np.mean([p[1] for p, _, _ in kenar]); alt_y = Gp[1] - gh * 1.1
        aci = np.arcsin(np.clip((ust_y - Gp[1]) / r_, -1, 1)) - np.arcsin(np.clip((alt_y - Gp[1]) / r_, -1, 1))
        kapak.append(dict(piv=piv, aci=float(aci)))
    # çene açısı: Jaw ağırlıklı köşelerin en çok inişi (ağırlıkla) boyun %2'si olsun (DÜZELTME 13: %1,5–3)
    wjv = pay["Jaw"][:nV]
    jaw_aci = 0.30
    sec = wjv > 0.05
    if sec.any():
        d = P[:nV][sec] - jaw_p
        boy = float(P[:, 1].max())
        def ini(t):
            return float((wjv[sec] * (d[:, 0] * np.sin(t) + d[:, 1] * (1 - np.cos(t)))).max())
        lo, hi_ = 0.12, 0.5
        for _ in range(40):
            mid = 0.5 * (lo + hi_)
            if ini(mid) < 0.02 * boy:
                lo = mid
            else:
                hi_ = mid
        jaw_aci = float(0.5 * (lo + hi_))
    return dict(jaw_aci=jaw_aci, I=I, ek_P=ek_P, ek_N=ek_N, ek_UV=ek_UV, ek_JW=ek_JW, ek_tri=ek_tri, pay=pay, jaw_p=jaw_p, G=G, K=K, A=A, N=N,
                ipd=ipd, zc=zc, agiz_yar=agiz_yar, burun_agiz=burun_agiz, kapak=kapak, yol=len(yol), koyu=koyu_d,
                nV=nV), ""


def lat_degeri(p, zc, agiz_yar):
    return float(1 - smooth(agiz_yar * 1.1, agiz_yar * 2.2, abs(p[2] - zc)))


def yaz_glb(m, Y, cikti):
    j, b = m["j"], m["b"]
    pr = m["pr"]
    sk = j["skins"][0]
    adl = m["adlar"]
    hi = adl.index("Head")
    hnode = sk["joints"][hi]
    Hb = m["bag"][hi]
    nV = Y["nV"]
    n_eski = len(sk["joints"])
    kemik_i = {k: n_eski + n for n, k in enumerate(YUZ_KEMIK)}
    # bağ matrisleri: Head yönelimi, yeni konum
    konum = {"Jaw": Y["jaw_p"], "Agiz_R": Y["A"][0], "Agiz_L": Y["A"][2], "Kas_R": Y["K"][0], "Kas_L": Y["K"][1]}
    for yan, kn in ((0, "Kapak_R"), (1, "Kapak_L")):
        kp = Y["kapak"][yan]
        konum[kn] = kp["piv"] if kp else Y["G"][yan]
    bag = {}
    taban = len(j["nodes"])
    for n, k in enumerate(YUZ_KEMIK):
        B = Hb.copy(); B[:3, 3] = konum[k]
        bag[k] = B
        L = np.linalg.inv(Hb) @ B
        tr, q, sc = mat_trs(L)
        j["nodes"].append({"name": k, "translation": [float(x) for x in tr], "rotation": [0.0, 0.0, 0.0, 1.0]})
        j["nodes"][hnode].setdefault("children", []).append(taban + n)
    # köşe dizileri
    P = np.concatenate([m["P"], np.array(Y["ek_P"])])
    Nn = np.concatenate([m["N"], np.array(Y["ek_N"])])
    UV = np.concatenate([m["UV"], np.array(Y["ek_UV"])])
    J = np.zeros((len(P), 4), np.int64); W = np.zeros((len(P), 4))
    J[:nV] = m["J"]; W[:nV] = m["W"]
    for e, (tur, x) in enumerate(Y["ek_JW"]):
        i = nV + e
        if tur == "dup":
            J[i] = m["J"][x]; W[i] = m["W"][x]
        elif tur == "bas":
            J[i] = [hi, 0, 0, 0]; W[i] = [1, 0, 0, 0]
        elif tur == "jaw":
            J[i] = [kemik_i["Jaw"], hi, 0, 0]; W[i] = [x, 1 - x, 0, 0]
        elif tur == "kap":
            J[i] = [kemik_i[x[0]], hi, 0, 0]; W[i] = [x[1], 1 - x[1], 0, 0]
    # paylar: Head ağırlığından aktarılır (ek perde/kapak köşeleri hariç: onlar elle)
    perde_bas = nV + sum(1 for t, _ in Y["ek_JW"] if t == "dup")
    pay = Y["pay"]
    top = sum(pay[k][:perde_bas] for k in YUZ_KEMIK)
    olc = np.where(top > 1, 1 / np.maximum(top, 1e-9), 1.0)
    maks_kayip = 0.0
    for i in range(perde_bas):
        if top[i] <= 1e-4:
            continue
        hk = np.nonzero((J[i] == hi) & (W[i] > 0))[0]
        if len(hk) == 0:
            continue
        hw = W[i, hk].sum()
        d = {}
        for jj, ww in zip(J[i], W[i]):
            if ww > 0 and jj != hi:
                d[jj] = d.get(jj, 0) + ww
        kalan = hw
        for k in YUZ_KEMIK:
            v = pay[k][i] * olc[i] * hw
            if v > 1e-4:
                d[kemik_i[k]] = d.get(kemik_i[k], 0) + v
                kalan -= v
        if kalan > 1e-5:
            d[hi] = d.get(hi, 0) + kalan
        sr = sorted(d.items(), key=lambda x: -x[1])
        if len(sr) > 4:
            maks_kayip = max(maks_kayip, sum(w for _, w in sr[4:]))
        sr = sr[:4]
        tw = sum(w for _, w in sr)
        J[i] = [x for x, _ in sr] + [0] * (4 - len(sr))
        W[i] = [w / tw for _, w in sr] + [0.0] * (4 - len(sr))
    I = np.concatenate([Y["I"], np.array(Y["ek_tri"], np.int64)]).reshape(-1)
    from glb import ekle
    at = pr["attributes"]
    at["POSITION"] = ekle(j, b, P.astype(np.float32), "VEC3", 5126, 34962)
    at["NORMAL"] = ekle(j, b, Nn.astype(np.float32), "VEC3", 5126, 34962)
    at["TEXCOORD_0"] = ekle(j, b, UV.astype(np.float32), "VEC2", 5126, 34962)
    njt = n_eski + len(YUZ_KEMIK)
    jt = 5121 if njt < 256 else 5123
    at["JOINTS_0"] = ekle(j, b, J.astype(np.uint8 if jt == 5121 else np.uint16), "VEC4", jt, 34962)
    at["WEIGHTS_0"] = ekle(j, b, W.astype(np.float32), "VEC4", 5126, 34962)
    ict = 5125 if len(P) > 65535 else 5123
    pr["indices"] = ekle(j, b, I.astype(np.uint32 if ict == 5125 else np.uint16), "SCALAR", ict, 34963)
    yeni_ibm = np.concatenate([m["ibm"], np.array([np.linalg.inv(bag[k]) for k in YUZ_KEMIK])], 0)
    sk["inverseBindMatrices"] = ekle(j, b, yeni_ibm.transpose(0, 2, 1).reshape(-1, 16).astype(np.float32), "MAT4", 5126)
    sk["joints"] = sk["joints"] + list(range(taban, taban + len(YUZ_KEMIK)))
    j.setdefault("extras", {})["g31_yuz"] = 1
    j2, b2 = sikistir(j, b)
    from glb import yaz
    yaz(cikti, j2, b2)
    return dict(kose_ek=len(P) - nV, ucgen_ek=len(Y["ek_tri"]), dort_kayip=float(maks_kayip))


def sikistir(j, b):
    """Kullanılmayan accessor ve bufferView'ları atar (eski köşe dizileri dosyada kalmasın)."""
    ref = set()
    for me in j["meshes"]:
        for pr in me["primitives"]:
            ref.update(pr["attributes"].values())
            if "indices" in pr:
                ref.add(pr["indices"])
            for t in pr.get("targets", []):
                ref.update(t.values())
    for sk in j.get("skins", []):
        if "inverseBindMatrices" in sk:
            ref.add(sk["inverseBindMatrices"])
    for an in j.get("animations", []):
        for sm in an["samplers"]:
            ref.add(sm["input"]); ref.add(sm["output"])
    aes = {}; yeni_acc = []
    for i, a in enumerate(j["accessors"]):
        if i in ref:
            aes[i] = len(yeni_acc); yeni_acc.append(a)
    j["accessors"] = yeni_acc
    for me in j["meshes"]:
        for pr in me["primitives"]:
            pr["attributes"] = {k: aes[v] for k, v in pr["attributes"].items()}
            if "indices" in pr:
                pr["indices"] = aes[pr["indices"]]
            for t in pr.get("targets", []):
                for k in list(t):
                    t[k] = aes[t[k]]
    for sk in j.get("skins", []):
        if "inverseBindMatrices" in sk:
            sk["inverseBindMatrices"] = aes[sk["inverseBindMatrices"]]
    for an in j.get("animations", []):
        for sm in an["samplers"]:
            sm["input"] = aes[sm["input"]]; sm["output"] = aes[sm["output"]]
    kul = set()
    for a in j["accessors"]:
        if "bufferView" in a:
            kul.add(a["bufferView"])
        if "sparse" in a:
            kul.add(a["sparse"]["indices"]["bufferView"]); kul.add(a["sparse"]["values"]["bufferView"])
    for im in j.get("images", []):
        if "bufferView" in im:
            kul.add(im["bufferView"])
    yeni = bytearray(); es = {}; bvs = []
    for i, bv in enumerate(j["bufferViews"]):
        if i not in kul:
            continue
        while len(yeni) % 4:
            yeni.append(0)
        o = bv.get("byteOffset", 0)
        veri = b[o:o + bv["byteLength"]]
        nb = dict(bv); nb["byteOffset"] = len(yeni)
        yeni.extend(veri)
        es[i] = len(bvs); bvs.append(nb)
    j["bufferViews"] = bvs
    for a in j["accessors"]:
        if "bufferView" in a:
            a["bufferView"] = es[a["bufferView"]]
        if "sparse" in a:
            a["sparse"]["indices"]["bufferView"] = es[a["sparse"]["indices"]["bufferView"]]
            a["sparse"]["values"]["bufferView"] = es[a["sparse"]["values"]["bufferView"]]
    for im in j.get("images", []):
        if "bufferView" in im:
            im["bufferView"] = es[im["bufferView"]]
    return j, yeni


def nirengi_kare(ad, s, c, Y, yol, neden=""):
    from PIL import Image, ImageDraw
    im = Image.fromarray(c["img"]); d = ImageDraw.Draw(im)
    def nok(p, col, r=3):
        d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], outline=col)
    nok(s["burun2"], (0, 255, 0))
    for p in s["goz2"]:
        nok(p, (0, 200, 255))
    for p in s["kas2"]:
        nok(p, (255, 255, 0))
    a = s["agiz2"]
    d.line([tuple(a[0]), tuple(a[1]), tuple(a[2])], fill=(255, 0, 0))
    if Y is not None:
        jp = BUL.piksel(c, Y["jaw_p"]); nok(jp, (255, 0, 255), 4)
    d.text((5, 5), "%s %s%s %s" % (ad, "ELLE" if s.get("elle") else ("OTO" if s["oto_guven"] else "ORAN"), " dis" if s["dis"] else "", neden),
           fill=(255, 255, 255))
    im.save(yol)


def isle(ad, kuru=False, kare=True):
    olc = olcu_oku()
    kay = olc.get(ad, {})
    elle = kay.get("elle", {})
    m = model(ad)
    from ortak import doku as _doku
    tex = _doku(m)
    if kay.get("yuz_yok_elle"):
        return dict(ad=ad, yuz=False, neden=kay["yuz_yok_elle"])
    s, s3, c = nirengi3(m, elle)
    ok, neden = denetle(s, s3, m)
    Y = None
    if ok:
        Y, neden = kur(m, s, s3, c, tex)
        ok = Y is not None
    if kare:
        d = os.path.join(KOK, "docs", "_kanit_yuz31", "kare", "nirengi")
        os.makedirs(d, exist_ok=True)
        nirengi_kare(ad, s, c, Y, os.path.join(d, ad + ".png"), "" if ok else "YUZ YOK: " + neden)
    sonuc = dict(ad=ad, yuz=bool(ok), neden=neden, yontem="kemik", elle_var=bool(elle),
                 oto=bool(s["oto_guven"]), dis=bool(s["dis"]))
    if not ok:
        return sonuc
    sonuc.update(jaw_aci=round(float(Y["jaw_aci"]), 4), ipd=round(float(Y["ipd"]), 5), agiz_yar=round(float(Y["agiz_yar"]), 5), burun_agiz=round(float(Y["burun_agiz"]), 5),
                 kapak=[None if k is None else round(k["aci"], 4) for k in Y["kapak"]], dudak_yol=Y["yol"],
                 koyu=round(Y["koyu"], 1))
    if not kuru:
        r = yaz_glb(m, Y, os.path.join(KADRO, ad + ".glb"))
        sonuc.update(r)
    else:
        sonuc.update(ucgen_ek=len(Y["ek_tri"]))
    return sonuc


def main(argv):
    kuru = "--kuru" in argv
    adlar = [a for a in argv if not a.startswith("--")]
    if not adlar:
        adlar = sorted(f[:-4] for f in os.listdir(KADRO) if f.endswith(".glb"))
    olc = olcu_oku()
    for ad in adlar:
        try:
            r = isle(ad, kuru)
        except Exception as e:
            import traceback; traceback.print_exc()
            r = dict(ad=ad, yuz=False, neden="hata: %s" % e)
        kay = olc.get(ad, {})
        for k in ("elle", "yuz_yok_elle", "boyali", "dogrulandi"):
            if k in kay:
                r[k] = kay[k]
        olc[ad] = r
        print("YUZTOOL %s yuz=%s %s ucgen_ek=%s kapak=%s" % (ad, r["yuz"], r.get("neden", ""), r.get("ucgen_ek"), r.get("kapak")))
    json.dump(olc, open(OLCU, "w"), ensure_ascii=False, indent=1, sort_keys=True)


if __name__ == "__main__":
    main(sys.argv[1:])
