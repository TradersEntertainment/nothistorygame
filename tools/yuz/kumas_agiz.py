"""GİYSİ VERİSİ AĞZI EZMESİN. Modelin ağzı yeniden kesilince koş: kumas_esle.py yenile <ad..> ardından
     python tools/yuz/kumas_agiz.py olc|yaz <ad..|hepsi>
Giysi verisi (assets/models/g/kadro/kumas/<ad>.json) kumaş köşeleriyle birlikte eski ağzın köşe ağırlıklarını da taşıyor; oyun bu
kayıtları GLB'nin yeni ağırlığının üstüne yazıyordu (üst dudak çeneyle iniyor, ağız köşesi yırtılıyordu). Burada:
  - ağız kemiği payı GLB'dekinden 0,05'ten çok ayrılan ağırlık kaydı silinir (GLB'nin kendi ağırlığı geçerli olur),
  - yeni modelde karşılığı kalmamış baş köşeleri veriden çıkarılır (eşleşme oranı %90'ın altına düşüp bütün veri kapanmasın).
Kumaşın kayıtlarına dokunmaz. Dönem ya da kişi koşulu yoktur."""
import sys, json, struct
sys.path.insert(0, "C:/oyun/arac/kadro")
ARG = sys.argv[1:]
sys.argv = ["kumas_agiz"]
import kumas_esle as k
import numpy as np

AGIZ = {"Jaw", "Agiz_R", "Agiz_L", "DudakUst", "DudakAlt"}
BAS = AGIZ | {"Head", "NeckTwist01", "NeckTwist02"}
FARK = .05


def yukle(yol):
    b = open(yol, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]
    T = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}; C = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

    def al(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; c = C[a["type"]]; t = np.dtype(T[a["componentType"]])
        s = v.get("byteStride", 0) or t.itemsize * c
        return np.ndarray((a["count"], c), t, B, v.get("byteOffset", 0) + a.get("byteOffset", 0), (s, t.itemsize)).copy()
    r = []
    for d in j["nodes"]:
        if "mesh" in d and "skin" in d:
            ad = [j["nodes"][q]["name"] for q in j["skins"][d["skin"]]["joints"]]
            for p in j["meshes"][d["mesh"]]["primitives"]:
                w = al(p["attributes"]["WEIGHTS_0"]).astype(float)
                r.append((al(p["attributes"]["POSITION"]).astype(float), al(p["attributes"]["JOINTS_0"]), w / w.sum(1, keepdims=True).clip(1e-9), ad))
    return r


def ayikla(ad, yaz=False):
    d, h = k.veri(ad); a = k.anahtarlar(d, h); n = d["n"]
    V, J, W, K = max(yukle(k.F + ad + ".glb"), key=lambda m: (k.bul(m[0], a) >= 0).sum()); b = k.bul(V, a)
    hep = {}
    for i, t in enumerate(map(tuple, k.yv(V * 1e4))): hep.setdefault(t, []).append(i)
    o = n * 6; ag = []; sil = 0; en = 0.; kemik = [{} for _ in range(n)]
    for i in range(d["nw"]):
        r = struct.unpack_from("<H8B", h, o); o += 10; q = r[0]; top = sum(r[5:]) or 1; x = {}
        for s, w in zip(r[1:5], r[5:]):
            if w: x[d["kemik"][s]] = x.get(d["kemik"][s], 0) + w / top
        kemik[q] = x; f = 0.
        for c in (hep.get(tuple(k.yv(V[b[q]] * 1e4)), []) if b[q] >= 0 else []):
            y = {}
            for s, w in zip(J[c], W[c]): y[K[s]] = y.get(K[s], 0) + w
            f = max(f, max(abs(x.get(e, 0) - y.get(e, 0)) for e in AGIZ))
        if f > FARK: sil += 1; en = max(en, f)
        else: ag.append(r)
    kay = [struct.unpack_from("<H3h", h, o + i * 8) for i in range(d["nd"])]; o += d["nd"] * 8
    isa = [struct.unpack_from("<H", h, o + i * 2)[0] for i in range(d["ng"])]; o += d["ng"] * 2
    at = [struct.unpack_from("<3H", h, o + i * 6) for i in range(d["na"])]; o += d["na"] * 6
    bo = [struct.unpack_from("<4H", h, o + i * 8) for i in range(d["nb"])]; o += d["nb"] * 8
    assert o == len(h), (ad, o, len(h))
    # karşılığı kalmamış baş köşesi: ağırlığının %90'ı baş, boyun ve ağız kemiklerindeyse çıkar (kumaş köşesi kalır, eksikliği raporda görünür)
    git = {q for q in range(n) if b[q] < 0 and sum(w for e, w in kemik[q].items() if e in BAS) > .9}
    if yaz and (sil or git):
        yeni = {}; [yeni.setdefault(q, len(yeni)) for q in range(n) if q not in git]
        ag = [(yeni[r[0]],) + r[1:] for r in ag if r[0] in yeni]; kay = [(yeni[r[0]],) + r[1:] for r in kay if r[0] in yeni]
        isa = [(q & ~0xfff) | yeni[q & 0xfff] for q in isa if (q & 0xfff) in yeni]
        at = [tuple(yeni[q] for q in r) for r in at if all(q in yeni for q in r)]
        bo = [tuple(yeni[q] for q in r[:3]) + r[3:] for r in bo if all(q in yeni for q in r[:3])]
        c = b"".join([bytes(a[sorted(yeni)].astype("<i2").tobytes())] + [struct.pack("<H8B", *r) for r in ag] + [struct.pack("<H3h", *r) for r in kay]
                     + [struct.pack("<H", q) for q in isa] + [struct.pack("<3H", *r) for r in at] + [struct.pack("<4H", *r) for r in bo])
        d.update(n=len(yeni), nw=len(ag), nd=len(kay), ng=len(isa), na=len(at), nb=len(bo), boy=len(c), veri=k.kap(c))
        k.yaz(ad, d)
    return sil, en, len(git), int((b < 0).sum()), n


if __name__ == "__main__":
    if not ARG or ARG[0] not in ("olc", "yaz"): sys.exit(__doc__)
    kat = json.load(open(k.K + "kumas_katalog.json")); say = 0
    for ad in (sorted(kat) if ARG[1:] == ["hepsi"] else ARG[1:]):
        if ad not in kat or ad == "buro_kose" or ad.startswith("hitler"): continue
        try: s, en, g, y, n = ayikla(ad, ARG[0] == "yaz")
        except FileNotFoundError: continue
        if s or g: say += 1; print("KUMAS_AGIZ %s ezilen=%d en_cok=%.2f cikan=%d eslesmeyen=%d/%d" % (ad, s, en, g, y, n), flush=True)
    print("KUMAS_AGIZ bitti: %d model" % say)
