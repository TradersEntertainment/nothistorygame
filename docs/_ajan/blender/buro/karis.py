# karis.py <agirlik.json> [ad,ad] : grup grup pişmiş ışığı (out/grup/<ad>_is<y>_<grup>.exr) ağırlıklarla toplar -> out/<ad>_is<y>.exr
#   ağırlık: sayı ya da [r,g,b]; "mob:yerhuz" gibi parça:grup anahtarı yalnız o parçada geçerlidir. Işık doğrusal toplandığı için sonuç, o ağırlıklarla baştan pişirmekle aynıdır.
import sys, os, json, glob, numpy as np; sys.path.insert(0, "/root/is/blender"); import kenar
os.environ["OPENCV_IO_ENABLE_OPENEXR"] = "1"; import OpenEXR as X
O = "/root/is/blender/buro/out/"; W = json.load(open(sys.argv[1])); ADLAR = sys.argv[2].split(",") if len(sys.argv) > 2 else sorted({os.path.basename(f).split("_is0_")[0] for f in glob.glob(O+"grup/*_is0_*.exr")})
def oku(p):
    c = X.File(p).channels(); return (c["RGB"].pixels if "RGB" in c else c["RGBA"].pixels[..., :3] if "RGBA" in c else np.stack([c[k].pixels for k in "RGB"], -1)).astype(np.float32)
TON_ = W.get("ton", {}); Y_ = np.array([.2126, .7152, .0722], np.float32)      # "ton": kenar.TON üstüne yazılacak değerler; "ton": null kapatır
for a in ADLAR:
    D = []
    for y in range(3):
        T = 0.
        for f in glob.glob(f"{O}grup/{a}_is{y}_*.exr"): g = f.rsplit("_", 1)[1][:-4]; T = T+oku(f)*np.array(W.get(f"{a}:{g}", W.get(g, 1.0)), np.float32)
        D.append(T)
    L = sum(np.maximum(T, 0) @ Y_ for T in D)/3
    for y, T in enumerate(D):
        if not os.environ.get("OUTSUZ"): X.File({"compression": X.ZIP_COMPRESSION, "type": X.scanlineimage}, {"RGB": np.ascontiguousarray(T, np.float32)}).write(f"{O}{a}_is{y}.exr")
        h = os.environ.get("HED")      # HED=<proje>/assets/models/g/mekan_b1/buro/ : oyunun okuduğu yarım EXR'yi de yaz (paket.py'nin 6 bit yuvarlaması)
        if h: T = T if TON_ is None else kenar.sogut(T, L, TON_); T = kenar.onar(T, f"{O}{a}.glb"); u = np.clip(T, 0, 60000).astype(np.float16).view(np.uint16).astype(np.uint32); u = (((u+8) >> 4) << 4).astype(np.uint16).view(np.float16); X.File({"compression": X.ZIP_COMPRESSION, "type": X.scanlineimage}, {"RGB": np.ascontiguousarray(u)}).write(f"{h}{a}_is{y}.exr")
print("KARIS", len(ADLAR), flush=True)
