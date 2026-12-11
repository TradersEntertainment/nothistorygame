#!/usr/bin/env python3
"""Parmak kalınlığı onarımı (0.99.144, yeni Fatih). Tripo'nun Fatih g2 elinde parmaklar ince ve boru gibi düzdü: işaret–serçe
boğumları arası (bağ pozunda) 12,6–13,3 mm iken parmağın yan yarı kalınlığı 3,2–4,1 mm idi (model birimi, boy ≈ 1);
komşu parmakların derisi arasında boğum hizasında 4,8–6,7 mm boşluk kalıyordu (Nihat2 −0,2–4,9, Theodoros 1,8–6,6).
Okurken parmaklar arka yüzde yan yana dururken aralarından kâğıt görünüyor, el önden "açık pençe" gibi okunuyordu
(inceleme13, iki ajan + üç mercek: 4–5/10, sahibi: "çok açık").
Bu araç İşaret, Orta, Yüzük ve Serçe zincirlerine bağlı köşeleri bağ pozunda kemik ekseninden dışa doğru (eksene dik)
genişletir; parmak boyu, kemikler ve ağırlıklar değişmez. Kat kökte KAT_KOK, uçta KAT_UC (parmak uca doğru incelir);
parmak kökünde (ilk boğumun ilk KOK_RAMPA'sı) ve avuçla paylaşılan köşelerde (zincire toplam ağırlık UYE_EN..UYE_TAM)
kat 1'e iner. Komşu parmakların derisi arasında en az ARALIK kalana dek kat küçültülür (ikiye bölme). Normaller eksene
dik ölçeğin ters devriğiyle döner. Aynı konumdaki köşeler (UV dikişi) aynı biçimde taşınır.
Kullanım: parmak_kalin.py <girdi.glb> <çıktı.glb> [--kat=1.45,1.25] [--kuru]
Satırlar: KALIN yan=L|R once=.. sonra=.. (yarı kalınlık ve boşluk, mm) oran=..; son satır KALIN TAMAM ya da KALIN DUR."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from glb import oku, acc, dunyalar, yaz

PARMAK = ["Index", "Middle", "Ring", "Pinky"]
KAT_KOK = 1.45
KAT_UC = 1.25
KOK_RAMPA = 0.35          # ilk boğum boyunun bu kesrine dek kat 1'den tam kata
UYE_EN = 0.45             # zincire toplam ağırlığı bunun altındaki köşe taşınmaz
UYE_TAM = 0.85            # bunun üstünde tam kat
ARALIK = 0.0006           # model birimi; komşu parmak derileri arasında en az boşluk


def dur(msg):
    print("KALIN DUR " + msg)
    sys.exit(1)


def yerine_yaz(j, b, i, dizi):
    """dizi'yi accessor i'nin yerine (aynı adımla) yazar."""
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    if a["componentType"] != 5126:
        dur("float olmayan accessor")
    nc = dizi.shape[1]
    isz = 4 * nc
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    st = bv.get("byteStride", isz)
    veri = np.ascontiguousarray(dizi.astype(np.float32))
    for k in range(a["count"]):
        b[off + k * st:off + k * st + isz] = veri[k].tobytes()


def main(argv):
    girdi, cikti = argv[0], argv[1]
    kat = [KAT_KOK, KAT_UC]
    for a in argv[2:]:
        if a.startswith("--kat="):
            kat = [float(x) for x in a[6:].split(",")]
    kuru = "--kuru" in argv
    j, b = oku(girdi)
    G, _ = dunyalar(j)
    ix = {n.get("name"): i for i, n in enumerate(j["nodes"])}
    sk = j["skins"][0]
    jt = sk["joints"]
    IBM = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    for k, i in enumerate(jt):
        if np.abs(G[i] @ IBM[k] - np.eye(4)).max() > 1e-3:
            dur("bağ pozu dinlenme pozu değil (%s)" % j["nodes"][i]["name"])
    if len(j["meshes"]) != 1 or len(j["meshes"][0]["primitives"]) != 1:
        dur("tek ağ, tek primitive bekleniyor")
    for i, n in enumerate(j["nodes"]):
        if "mesh" in n and np.abs(G[i] - np.eye(4)).max() > 1e-6:
            dur("ağ düğümü birim değil")
    at = j["meshes"][0]["primitives"][0]["attributes"]
    V = acc(j, b, at["POSITION"]).astype(np.float64)
    N = acc(j, b, at["NORMAL"]).astype(np.float64) if "NORMAL" in at else None
    Jv = acc(j, b, at["JOINTS_0"]).astype(np.int64)
    Wv = acc(j, b, at["WEIGHTS_0"]).astype(np.float64)
    jk = {i: k for k, i in enumerate(jt)}
    # Aynı konumdaki köşeler bir öbek: öbeğin ilk köşesinin ağırlıkları
    anahtar = np.round(V * 1e6).astype(np.int64)
    _, ilk, ters = np.unique(anahtar, axis=0, return_index=True, return_inverse=True)
    ters = ters.reshape(-1)

    def P(nm):
        return G[ix[nm]][:3, 3]

    V2 = V.copy()
    N2 = N.copy() if N is not None else None
    for y in ["L_", "R_"]:
        if (y + "Middle1") not in ix:
            continue
        f0 = P(y + "Middle4") - P(y + "Middle1")
        f0 /= np.linalg.norm(f0)
        k0 = P(y + "Index1") - P(y + "Pinky1")
        k0 -= f0 * k0.dot(f0)
        k0 /= np.linalg.norm(k0)
        # Parmak başına: zincir noktaları, üye köşeler (öbek ilk köşesine göre), üyelik
        zin, uye, top = {}, {}, {}
        for f in PARMAK:
            nm = [y + f + str(s) for s in (1, 2, 3, 4)]
            if not all(x in ix for x in nm):
                continue
            pts = [P(x) for x in nm]
            zin[f] = pts
            kl = [jk[ix[x]] for x in nm if ix[x] in jk]
            w = np.zeros(len(V))
            for kk in kl:
                w += (Wv * (Jv == kk)).sum(1)
            w = w[ilk][ters]
            top[f] = w
            uye[f] = np.where(w >= UYE_EN)[0]
        if len(zin) < 4:
            continue

        def eksen(f, Q):
            """Q köşeleri için: eksen üzerindeki nokta, kökten uca kesir u, ilk boğumda t."""
            pts = zin[f]
            L = [np.linalg.norm(pts[s + 1] - pts[s]) for s in range(3)]
            boy = sum(L)
            en_d = np.full(len(Q), np.inf)
            C = np.zeros_like(Q)
            u = np.zeros(len(Q))
            t1 = np.ones(len(Q))
            bas = 0.0
            for s in range(3):
                a, d = pts[s], pts[s + 1] - pts[s]
                t = (Q - a) @ d / d.dot(d)
                tc = np.clip(t, 0.0, 1.0)
                dist = np.linalg.norm(Q - (a + np.outer(tc, d)), axis=1)
                tu = t if s == 2 else tc          # uç: son boğumun ötesi de eksende
                tu = np.maximum(tu, 0.0) if s == 0 else tu
                m = dist < en_d
                en_d[m] = dist[m]
                C[m] = a + np.outer(tu[m], d)
                u[m] = (bas + tu[m] * L[s]) / boy
                t1[m] = t[m] if s == 0 else 1.0
                bas += L[s]
            return C, np.clip(u, 0.0, 1.0), t1

        def kat_dizi(f, oran, Q, idx):
            C, u, t1 = eksen(f, Q)
            k = (kat[0] + (kat[1] - kat[0]) * u)
            k = 1.0 + (k - 1.0) * oran
            ramp = np.clip(t1 / KOK_RAMPA, 0.0, 1.0)
            uy = np.clip((top[f][idx] - UYE_EN) / (UYE_TAM - UYE_EN), 0.0, 1.0)
            return C, 1.0 + (k - 1.0) * ramp * uy

        def uygula(oran):
            out = {}
            for f in PARMAK:
                idx = uye[f]
                Q = V[idx]
                C, k = kat_dizi(f, oran, Q, idx)
                out[f] = (idx, C + (Q - C) * k[:, None], C, k)
            return out

        def yari_ve_bosluk(Vx):
            """parmak başına yan yarı kalınlık (%75) ve komşular arası en küçük deri boşluğu (orta ve uç boğum)"""
            yari, bos = {}, {}
            bulut = {}
            for f in PARMAK:
                pts = zin[f]
                ws, bl = [], []
                for s in (1, 2):
                    a, d = pts[s], pts[s + 1] - pts[s]
                    Q = Vx[uye[f]]
                    t = (Q - a) @ d / d.dot(d)
                    m = (t > 0.1) & (t < 0.95) & (top[f][uye[f]] > 0.7)
                    ws += list(np.abs((Q[m] - a - np.outer(t[m], d)) @ k0))
                    bl.append(Q[m])
                yari[f] = np.percentile(ws, 75) if ws else 0.0
                bulut[f] = np.concatenate(bl) if bl else np.zeros((0, 3))
            for a, c in [("Index", "Middle"), ("Middle", "Ring"), ("Ring", "Pinky")]:
                A, B = bulut[a], bulut[c]
                if len(A) == 0 or len(B) == 0:
                    bos[a + c] = np.inf
                    continue
                d = np.sqrt(((A[:, None, :] - B[None, :, :]) ** 2).sum(-1))
                bos[a + c] = d.min()
            return yari, bos

        y0, b0 = yari_ve_bosluk(V)
        esik = min(ARALIK, min(b0.values()))

        def tasi(oran):
            Vx = V.copy()
            for f, (idx, Q2, _, _) in uygula(oran).items():
                Vx[idx] = Q2
            return Vx

        lo, hi = 0.0, 1.0
        if min(yari_ve_bosluk(tasi(1.0))[1].values()) >= esik:
            lo = 1.0
        else:
            for _ in range(12):
                m = (lo + hi) / 2
                if min(yari_ve_bosluk(tasi(m))[1].values()) >= esik:
                    lo = m
                else:
                    hi = m
        son = uygula(lo)
        for f, (idx, Q2, C, k) in son.items():
            V2[idx] = Q2
            if N2 is not None:
                # Eksene dik k katı ölçeğin ters devriği: normalin eksene dik bileşeni 1/k
                pts = zin[f]
                n = N[idx]
                r = V[idx] - C
                rl = np.linalg.norm(r, axis=1, keepdims=True)
                rh = np.where(rl > 1e-9, r / np.maximum(rl, 1e-12), 0.0)
                # eksen yönü: köşenin boğumu (yaklaşık: kökten uca)
                ax = pts[3] - pts[0]
                ax = ax / np.linalg.norm(ax)
                na = (n @ ax)[:, None] * ax
                nr = n - na
                n2 = na + nr / k[:, None]
                N2[idx] = n2 / np.maximum(np.linalg.norm(n2, axis=1, keepdims=True), 1e-12)
        y1, b1 = yari_ve_bosluk(V2)
        print("KALIN yan=%s once yari=%s bosluk=%s" % (
            y[0], "/".join("%.1f" % (y0[f] * 1000) for f in PARMAK), "/".join("%.1f" % (v * 1000) for v in b0.values())))
        print("KALIN yan=%s sonra yari=%s bosluk=%s oran=%.2f kat=%.2f,%.2f" % (
            y[0], "/".join("%.1f" % (y1[f] * 1000) for f in PARMAK), "/".join("%.1f" % (v * 1000) for v in b1.values()),
            lo, kat[0], kat[1]))
    if kuru:
        print("KALIN TAMAM (kuru)")
        return
    yerine_yaz(j, b, at["POSITION"], V2)
    if N2 is not None:
        yerine_yaz(j, b, at["NORMAL"], N2)
    a = j["accessors"][at["POSITION"]]
    a["min"] = [float(x) for x in V2.astype(np.float32).min(0)]
    a["max"] = [float(x) for x in V2.astype(np.float32).max(0)]
    ex = j["asset"].setdefault("extras", {})
    ex["parmak_kalin"] = "%.2f,%.2f" % (kat[0], kat[1])
    yaz(cikti, j, b)
    print("KALIN TAMAM")


if __name__ == "__main__":
    main(sys.argv[1:])
