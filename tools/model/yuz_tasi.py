"""Bir modelin gövde ağını (mesh 0) ve ağız ağını (Agiz35 + kendi görseli) iki ayrı GLB'den tek dosyada toplar. Gövde ağını ve
yüzü ayrı ekipler onardığında ikisinin işi de kalır. Kullanılmayan veri atılır, kalan baytlar yeniden kodlanmaz.

python tools/model/yuz_tasi.py <govde.glb> <yuz.glb> <cikti.glb>
"""
import json
import struct
import sys


def oku(yol):
    b = open(yol, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    o = 20 + n
    m = struct.unpack("<I", b[o:o + 4])[0]
    return json.loads(b[20:20 + n]), b[o + 8:o + 8 + m]


def agiz(j):
    k = [i for i, m in enumerate(j["meshes"]) if m.get("name") == "Agiz35"]
    assert len(k) == 1, "Agiz35 ağı yok"
    return k[0]


def main(govde, yuz, cikti):
    j, b = oku(govde)
    k, c = oku(yuz)
    ga, ya = agiz(j), agiz(k)
    assert len(j["meshes"][ga]["primitives"]) == len(k["meshes"][ya]["primitives"]) == 1
    p, q = j["meshes"][ga]["primitives"][0], k["meshes"][ya]["primitives"][0]
    assert [j["nodes"][x]["name"] for x in j["skins"][0]["joints"]] == [k["nodes"][x]["name"] for x in k["skins"][0]["joints"]], "iskelet farklı"
    yeni_bv = {}      # yüz dosyasının görünümü → birleşik dosyadaki yeri; veri (dosya, sıra)
    kaynak = [(b, v) for v in j["bufferViews"]]

    def bv(i):
        if i not in yeni_bv:
            yeni_bv[i] = len(kaynak)
            kaynak.append((c, k["bufferViews"][i]))
        return yeni_bv[i]

    def acc(i):
        a = dict(k["accessors"][i])
        if "bufferView" in a:
            a["bufferView"] = bv(a["bufferView"])
        if "sparse" in a:      # karışım şekilleri seyrek yazılı
            a["sparse"] = {"count": a["sparse"]["count"], **{x: dict(a["sparse"][x], bufferView=bv(a["sparse"][x]["bufferView"]))
                                                            for x in ("indices", "values")}}
        j["accessors"].append(a)
        return len(j["accessors"]) - 1

    p["attributes"] = {ad: acc(i) for ad, i in q["attributes"].items()}
    p["indices"] = acc(q["indices"])
    p["targets"] = [{ad: acc(i) for ad, i in t.items()} for t in q.get("targets", [])]
    for alan in ("weights", "extras"):
        if alan in k["meshes"][ya]:
            j["meshes"][ga][alan] = k["meshes"][ya][alan]
    # Ağız dokusu
    dj = j["textures"][j["materials"][p["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
    dk = k["textures"][k["materials"][q["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
    j["images"][dj] = dict(k["images"][dk], bufferView=bv(k["images"][dk]["bufferView"]))

    # Kullanılmayan erişim ve görünümler atılır
    kul = {}

    def al(i):
        kul.setdefault(i, None)
        return i
    for m in j["meshes"]:
        for r in m["primitives"]:
            for i in list(r["attributes"].values()) + [r["indices"]] + [i for t in r.get("targets", []) for i in t.values()]:
                al(i)
    for s in j["skins"]:
        al(s["inverseBindMatrices"])
    for a in j.get("animations", []):
        for s in a["samplers"]:
            al(s["input"])
            al(s["output"])
    sira = {e: y for y, e in enumerate(sorted(kul))}
    for m in j["meshes"]:
        for r in m["primitives"]:
            r["attributes"] = {ad: sira[i] for ad, i in r["attributes"].items()}
            r["indices"] = sira[r["indices"]]
            if r.get("targets"):
                r["targets"] = [{ad: sira[i] for ad, i in t.items()} for t in r["targets"]]
    for s in j["skins"]:
        s["inverseBindMatrices"] = sira[s["inverseBindMatrices"]]
    for a in j.get("animations", []):
        for s in a["samplers"]:
            s["input"], s["output"] = sira[s["input"]], sira[s["output"]]
    j["accessors"] = [j["accessors"][i] for i in sorted(kul)]
    tutan = [a for a in j["accessors"] if "bufferView" in a] + j.get("images", []) \
        + [a["sparse"][x] for a in j["accessors"] if "sparse" in a for x in ("indices", "values")]
    bvk = sorted({t["bufferView"] for t in tutan})
    bs = {e: y for y, e in enumerate(bvk)}
    veri, gor = bytearray(), []
    for e in bvk:
        ham, v = kaynak[e]
        v = dict(v)
        o = v.get("byteOffset", 0)
        veri += b"\0" * (-len(veri) % 4)
        v["buffer"], v["byteOffset"] = 0, len(veri)
        veri += ham[o:o + v["byteLength"]]
        gor.append(v)
    for t in tutan:
        t["bufferView"] = bs[t["bufferView"]]
    veri += b"\0" * (-len(veri) % 4)
    j["bufferViews"], j["buffers"] = gor, [{"byteLength": len(veri)}]
    s = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
    s += b" " * (-len(s) % 4)
    with open(cikti, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(s) + len(veri)) + struct.pack("<I4s", len(s), b"JSON") + s
                + struct.pack("<I4s", len(veri), b"BIN\0") + bytes(veri))
    print("yazildi", cikti, 28 + len(s) + len(veri))


if __name__ == "__main__":
    main(*sys.argv[1:4])
