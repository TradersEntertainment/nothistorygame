"""Küçük GLB okuyucu/yazıcı (numpy)."""
import json, struct
import numpy as np

CT = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8, 5122: np.int16, 5120: np.int8}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def oku(yol):
    b = open(yol, "rb").read()
    jl = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jl])
    b0 = 20 + jl
    bl = struct.unpack("<I", b[b0:b0 + 4])[0]
    return j, bytearray(b[b0 + 8:b0 + 8 + bl])


def acc(j, b, i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    ct = CT[a["componentType"]]
    nc = NC[a["type"]]
    isz = np.dtype(ct).itemsize * nc
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    st = bv.get("byteStride", isz)
    raw = np.frombuffer(bytes(b), dtype=np.uint8, count=st * (a["count"] - 1) + isz, offset=off)
    out = np.lib.stride_tricks.as_strided(raw, shape=(a["count"], isz), strides=(st, 1)).copy().view(ct).reshape(a["count"], nc)
    return out


def ekle(j, b, dizi, tip, ct, hedef=None):
    """dizi'yi BIN sonuna ekler (4 bayt hizalı), yeni bufferView + accessor döndürür."""
    while len(b) % 4:
        b.append(0)
    veri = np.ascontiguousarray(dizi.astype(CT[ct])).tobytes()
    off = len(b)
    b.extend(veri)
    bv = {"buffer": 0, "byteOffset": off, "byteLength": len(veri)}
    if hedef:
        bv["target"] = hedef
    j["bufferViews"].append(bv)
    a = {"bufferView": len(j["bufferViews"]) - 1, "componentType": ct, "count": int(dizi.shape[0]), "type": tip}
    if ct == 5126 and tip in ("VEC3",):
        a["min"] = [float(x) for x in dizi.min(0)]
        a["max"] = [float(x) for x in dizi.max(0)]
    j["accessors"].append(a)
    return len(j["accessors"]) - 1


def yaz(yol, j, b):
    while len(b) % 4:
        b.append(0)
    j["buffers"][0]["byteLength"] = len(b)
    js = json.dumps(j, separators=(",", ":")).encode("utf-8")
    while len(js) % 4:
        js += b" "
    toplam = 12 + 8 + len(js) + 8 + len(b)
    with open(yol, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, toplam))
        f.write(struct.pack("<II", len(js), 0x4E4F534A))
        f.write(js)
        f.write(struct.pack("<II", len(b), 0x004E4942))
        f.write(bytes(b))


def yerel(n):
    if "matrix" in n:
        return np.array(n["matrix"], dtype=float).reshape(4, 4).T
    M = np.eye(4)
    s = n.get("scale", [1, 1, 1])
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    M[:3, :3] = R @ np.diag(s)
    M[:3, 3] = n.get("translation", [0, 0, 0])
    return M


def dunyalar(j):
    """Her düğümün sahne (global) matrisi."""
    G = {}
    ebeveyn = {}
    for i, n in enumerate(j["nodes"]):
        for c in n.get("children", []):
            ebeveyn[c] = i
    def g(i):
        if i in G:
            return G[i]
        M = yerel(j["nodes"][i])
        if i in ebeveyn:
            M = g(ebeveyn[i]) @ M
        G[i] = M
        return M
    for i in range(len(j["nodes"])):
        g(i)
    return G, ebeveyn


def mat_trs(M):
    """4x4 → translation, rotation (xyzw), scale."""
    t = M[:3, 3].copy()
    A = M[:3, :3]
    s = np.linalg.norm(A, axis=0)
    R = A / s
    if np.linalg.det(R) < 0:
        s[0] = -s[0]; R[:, 0] = -R[:, 0]
    tr = np.trace(R)
    if tr > 0:
        S = np.sqrt(tr + 1.0) * 2
        w = 0.25 * S; x = (R[2, 1] - R[1, 2]) / S; y = (R[0, 2] - R[2, 0]) / S; z = (R[1, 0] - R[0, 1]) / S
    elif R[0, 0] > R[1, 1] and R[0, 0] > R[2, 2]:
        S = np.sqrt(1.0 + R[0, 0] - R[1, 1] - R[2, 2]) * 2
        w = (R[2, 1] - R[1, 2]) / S; x = 0.25 * S; y = (R[0, 1] + R[1, 0]) / S; z = (R[0, 2] + R[2, 0]) / S
    elif R[1, 1] > R[2, 2]:
        S = np.sqrt(1.0 + R[1, 1] - R[0, 0] - R[2, 2]) * 2
        w = (R[0, 2] - R[2, 0]) / S; x = (R[0, 1] + R[1, 0]) / S; y = 0.25 * S; z = (R[1, 2] + R[2, 1]) / S
    else:
        S = np.sqrt(1.0 + R[2, 2] - R[0, 0] - R[1, 1]) * 2
        w = (R[1, 0] - R[0, 1]) / S; x = (R[0, 2] + R[2, 0]) / S; y = (R[1, 2] + R[2, 1]) / S; z = 0.25 * S
    q = np.array([x, y, z, w]); q /= np.linalg.norm(q)
    return t, q, s
