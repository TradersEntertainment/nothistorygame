# glb.py — komşu ekiplerin .glb teslimini okur (P9 ağaç, P11 çadır): {ağ adı: {öznitelik: dizi, "I": üçgenler}}
import json, struct
import numpy as np

TIP = {5120: "<i1", 5121: "<u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
K = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def oku(yol):
    b = open(yol, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); bn = b[28 + n:]

    def ac(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t = np.dtype(TIP[a["componentType"]]); k = K[a["type"]]
        r = np.ndarray((a["count"], k), t, bn, v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride", 0) or t.itemsize * k, t.itemsize)).copy()
        return np.maximum(r.astype(float) / np.iinfo(t).max, -1) if a.get("normalized") else r
    M = {}
    for d in j["nodes"]:
        if "mesh" in d:
            m = j["meshes"][d["mesh"]]; p = m["primitives"][0]
            q = {k: ac(i) for k, i in p["attributes"].items()}; q["I"] = ac(p["indices"]).reshape(-1, 3).astype(int)
            o = np.array(d.get("scale", [1, 1, 1]), float); q["POSITION"] = q["POSITION"] * o + np.array(d.get("translation", [0, 0, 0]), float); q["olcek"] = float(o[0]); M[m["name"]] = q
    return M
