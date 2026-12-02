#!/usr/bin/env python3
"""poz_dene.py <ad> [cizim_dizini] — iskeletli kol GLB'sini numpy'de pozlar (HandRig._senkron'un aynısı) ve ölçer.

Pozlar: HandRig.curl(c) (c = 0, −45, −85) ve GRIPS'ten seçilmiş tutuşlar (avuç dönüşü: burulma ön kola, bükülme bileğe).
Ölçüt (DÜZELTME 14b): el köşelerinde kenar uzaması (poz / rest) ≤ 1,5. DÜZELTME 4: z 180 tutuşlarında bilek kesiti
alanı (rest'e oranı) ≥ %85. Satır: "POZ <ad> <poz> uzama=… bilek_alan=…"."""
import os, sys, json
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ortak import KOK, KOLLAR, oku, acc, ciz  # noqa: E402
from glb import yerel, dunyalar  # noqa: E402

PARMAK = ["Isaret", "Orta", "Yuzuk", "Serce"]
UC_ORAN = 0.67


def q2m(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def m2q(R):
    tr = np.trace(R)
    if tr > 0:
        S = np.sqrt(tr + 1.0) * 2
        return np.array([(R[2, 1] - R[1, 2]) / S, (R[0, 2] - R[2, 0]) / S, (R[1, 0] - R[0, 1]) / S, 0.25 * S])
    i = int(np.argmax(np.diag(R)))
    j, k = (i + 1) % 3, (i + 2) % 3
    S = np.sqrt(1.0 + R[i, i] - R[j, j] - R[k, k]) * 2
    q = np.zeros(4)
    q[i] = 0.25 * S
    q[j] = (R[j, i] + R[i, j]) / S
    q[k] = (R[k, i] + R[i, k]) / S
    q[3] = (R[k, j] - R[j, k]) / S
    return q


def eul(d):
    """Godot rotation_degrees (YXZ) → 3x3."""
    x, y, z = np.radians(d)
    Rx = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    Ry = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    Rz = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return Ry @ Rx @ Rz


def yukle(ad):
    j, b = oku(os.path.join(KOK, "assets", "models", "g", "kol", "iskeletli", ad + ".glb"))
    pr = j["meshes"][0]["primitives"][0]
    P = acc(j, b, pr["attributes"]["POSITION"]).astype(float)
    UV = acc(j, b, pr["attributes"]["TEXCOORD_0"]).astype(float)
    J = acc(j, b, pr["attributes"]["JOINTS_0"]).astype(int)
    W = acc(j, b, pr["attributes"]["WEIGHTS_0"]).astype(float)
    if "JOINTS_1" in pr["attributes"]:
        J = np.c_[J, acc(j, b, pr["attributes"]["JOINTS_1"]).astype(int)]
        W = np.c_[W, acc(j, b, pr["attributes"]["WEIGHTS_1"]).astype(float)]
    I = acc(j, b, pr["indices"]).reshape(-1, 3)
    sk = j["skins"][0]
    ibm = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    adlar = [j["nodes"][n]["name"] for n in sk["joints"]]
    ebeveyn = {}
    for i, n in enumerate(j["nodes"]):
        for c in n.get("children", []):
            ebeveyn[c] = i
    rest = [yerel(j["nodes"][n]) for n in sk["joints"]]
    ust = [sk["joints"].index(ebeveyn[n]) if ebeveyn.get(n) in sk["joints"] else -1 for n in sk["joints"]]
    return dict(P=P, UV=UV, J=J, W=W, I=I, ibm=ibm, ad=adlar, rest=rest, ust=ust, j=j, b=b)


def poz(m, palm_deg, fingers=None, spread=None, thumb=None, curl=None):
    """HandRig düğüm dönüşleri → kemik küresel matrisleri. thumb: GRIPS 4'lüsü ya da None."""
    nod = {}
    palm = eul(palm_deg)
    if curl is not None:
        k = np.clip(curl / -85.0, 0, 1.2)
        fk = [eul([curl * (0.85 + 0.04 * i), (1.5 - i) * 4.0 * (1 - k), 0]) for i in range(4)]
        fu = [min(curl * 1.15, -8.0)] * 4
        t0 = eul([-20 - 10 * k, 10 - 65 * k, -30]); t1 = eul([curl * 0.35, 0, 0]); t2 = eul([curl * 0.4, 0, 0])
    else:
        fk = [eul([fingers[i][0], spread[i], 0]) for i in range(4)]
        fu = [fingers[i][1] for i in range(4)]
        t = thumb
        t0 = eul([-20 + t[1], 10 + t[0], -30]); t1 = eul([t[2], 0, 0]); t2 = eul([t[3], 0, 0])
    # burulma / bükülme
    q = m2q(palm)
    tw = np.array([0, 0, q[2], q[3]]); tw = tw / np.linalg.norm(tw) if np.linalg.norm(tw) > 1e-6 else np.array([0, 0, 0, 1.0])
    TW = q2m(tw)
    nod["Kol"] = TW
    nod["El"] = TW.T @ palm
    for i, a in enumerate(PARMAK):
        for aa in [a] + (["Altinci"] if a == "Serce" else []):
            nod[aa + "1"] = fk[i]
            nod[aa + "2"] = eul([fu[i], 0, 0])
            nod[aa + "3"] = eul([fu[i] * UC_ORAN, 0, 0])
    N0 = eul([-20, 10, -30])
    nod["Bas1"] = N0.T @ t0
    nod["Bas2"] = t1
    nod["Bas3"] = t2
    G = []
    for i, a in enumerate(m["ad"]):
        L = m["rest"][i].copy()
        R = L[:3, :3] @ nod.get(a, np.eye(3))
        L[:3, :3] = R
        G.append(L if m["ust"][i] < 0 else G[m["ust"][i]] @ L)
    return G


def deri(m, G):
    M = np.stack([G[i] @ m["ibm"][i] for i in range(len(G))])
    P4 = np.c_[m["P"], np.ones(len(m["P"]))]
    out = np.zeros((len(P4), 3))
    for k in range(m["W"].shape[1]):
        out += m["W"][:, k:k + 1] * np.einsum("nij,nj->ni", M[m["J"][:, k]], P4)[:, :3]
    return out


def uzama(m, Q):
    I = m["I"]
    e = np.concatenate([I[:, [0, 1]], I[:, [1, 2]], I[:, [2, 0]]])
    l0 = np.linalg.norm(m["P"][e[:, 0]] - m["P"][e[:, 1]], axis=1)
    l1 = np.linalg.norm(Q[e[:, 0]] - Q[e[:, 1]], axis=1)
    s = l0 > 2e-4
    el = (m["P"][e[:, 0], 2] < 0.02)
    return float((l1[s & el] / l0[s & el]).max())


def bilek_alan(m, Q, G):
    """Bilek kesiti (z ≈ +0,02, ön kolda) alanı: köşeleri Kol kemiğinin yereline al, 2B dışbükey kabuk."""
    from scipy.spatial import ConvexHull
    s = np.abs(m["P"][:, 2] - 0.03) < 0.006
    r0 = ConvexHull(m["P"][s][:, :2]).volume
    kol = G[m["ad"].index("Kol")]
    yer = (np.linalg.inv(kol) @ np.c_[Q[s], np.ones(s.sum())].T).T[:, :2]
    return float(ConvexHull(yer).volume / r0)


GRIPS = {
    "thermos": ([8, -12, -80], [[-80, -75], [-82, -75], [-84, -75], [-86, -75]], [0, 0, 0, 0], [-30, -25, -35, -30]),
    "phone": ([50, 20, 180], [[-6, -12], [-6, -12], [-7, -12], [-8, -12]], [3, 0, -3, -6], [-40, 10, -10, -10]),
    "remote": ([8, -12, -80], [[-60, -62], [-62, -62], [-64, -62], [-66, -62]], [0, 0, 0, 0], [-30, -25, -35, -30]),
    "cube": ([50, 20, 180], [[-55, -70], [-58, -70], [-60, -70], [-62, -70]], [3, 0, -3, -6], [-60, -20, -40, -30]),
    "lighter": ([8, -12, -80], [[-88, -85], [-92, -85], [-95, -85], [-98, -85]], [0, 0, 0, 0], [-45, -30, -60, -50]),
}


def main():
    ad = sys.argv[1]
    dz = sys.argv[2] if len(sys.argv) > 2 else None
    m = yukle(ad)
    pozlar = [("acik", dict(palm_deg=[0, 0, 0], curl=0.0)), ("curl45", dict(palm_deg=[0, 0, 0], curl=-45.0)),
              ("curl85", dict(palm_deg=[0, 0, 0], curl=-85.0))]
    for g, (r, f, sp, t) in GRIPS.items():
        pozlar.append((g, dict(palm_deg=r, fingers=f, spread=sp, thumb=t)))
    if dz:
        os.makedirs(dz, exist_ok=True)
        from PIL import Image
        tex = None
    for n, kw in pozlar:
        G = poz(m, **kw)
        Q = deri(m, G)
        sat = "POZ %s %s uzama=%.2f bilek_alan=%.2f" % (ad, n, uzama(m, Q), bilek_alan(m, Q, G))
        print(sat)
        if dz:
            from ortak import doku
            import io
            if tex is None:
                from PIL import Image
                j, b = m["j"], m["b"]
                im = j["images"][0]; bv = j["bufferViews"][im["bufferView"]]
                tex = np.asarray(Image.open(io.BytesIO(bytes(b[bv["byteOffset"]:bv["byteOffset"] + bv["byteLength"]]))).convert("RGB"))
            uv = m["UV"][m["I"]].mean(1)
            col = tex[np.clip((uv[:, 1] % 1) * tex.shape[0], 0, tex.shape[0] - 1).astype(int),
                      np.clip((uv[:, 0] % 1) * tex.shape[1], 0, tex.shape[1] - 1).astype(int)] / 255.0
            for k, R in enumerate([np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float), np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float)]):
                ciz(Q, m["I"], col, R, os.path.join(dz, f"{ad}_{n}_{k}.png"), boy=(500, 500),
                    merkez=(R @ np.array([0, 0, -0.08]))[:2], olcek=0.14)


if __name__ == "__main__":
    main()
