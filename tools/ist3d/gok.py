# gok.py <P8 cikti> — P8'in göğünü oyuna koyar: betik scripts/world/ist/ist_gok.gd, gerisi assets/ist3d/gok/ (su dosyaları alınmaz; caddede su yok).
import os, shutil, sys
C, G = sys.argv[1], "assets/ist3d/gok"
os.makedirs(G, exist_ok=True)
shutil.copy(f"{C}/ist_gok.gd", "scripts/world/ist/ist_gok.gd")
for f in ("ist_gok.gdshader", "gun.json"):
    shutil.copy(f"{C}/{f}", f"{G}/{f}")
# Küçük kümeli yüksek bulut (öbek), P6 yaması (ara 9 kör turu: "yassı, eşit serpilmiş, kesilmiş kâğıt"): daha küçük öbek, ikinci ölçekte kabarma, kenarı tül, gövdesi alttan gri; öbekler
# geniş bir örtüyle toplanır, arada açık gök kalır. P8 aynısını verince düşer.
OBEK = [
    ("vec2 uo = pd * 0.37 +", "vec2 uo = pd * 0.50 +"),
    ("float o1 = textureLod(tul, uo, lod).g; ob = smoothstep(0.02, 0.56, o1) * (0.45 + 0.55 * o1) * obek * smoothstep(0.05, 0.30, y);",
     "vec2 u2 = uo * 2.7 + vec2(0.37, 0.11); float o1 = textureLod(tul, uo, lod).g, o2 = textureLod(tul, u2, lod + 0.5).g, kl = o1 * (0.70 + 0.45 * o2), ort = smoothstep(0.36, 0.64, vn2(pd * 0.62 + 6.0) * 0.72 + vn2(pd * 1.7 + 2.0) * 0.28);\n\t\t\tob = smoothstep(0.03, 0.74, kl) * obek * mix(0.18, 1.45, ort) * smoothstep(0.05, 0.30, y);"),
    ("oi = clamp(0.5 + 1.5 * (o1 - textureLod(tul, uo + gy * 0.0090, lod).g), 0.0, 1.0) - 0.30 * (o1 - 0.4);",
     "oi = clamp(0.80 + 1.7 * (o1 - textureLod(tul, uo + gy * 0.0130, lod).g) + 0.7 * (o2 - textureLod(tul, u2 + gy * 0.0150, lod + 0.5).g) - 0.62 * smoothstep(0.30, 0.95, o1), 0.0, 1.0);"),
]
y = f"{G}/ist_gok.gdshader"; s = open(y).read()
for a, b in OBEK:
    if s.count(a) == 1:
        s = s.replace(a, b)
    else:
        print("UYARI gök yaması tutmadı:", a[:60])
open(y, "w").write(s)
IKI = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://%s"

[params]

compress/mode=2
compress/high_quality=false
compress/normal_map=%d
mipmaps/generate=%s
roughness/mode=0
process/fix_alpha_border=false
detect_3d/compress_to=0
"""
for f, n, m in (("gok_bulut.png", 1, "false"), ("gok_bulut_yan.png", 1, "false"), ("gok_firtina.png", 1, "false"), ("gok_tul.png", 0, "true")):      # P8 ENTEGRASYON.md
    shutil.copy(f"{C}/{f}", f"{G}/{f}")
    y = f"{G}/{f}.import"
    if not os.path.exists(y) or f"compress/normal_map={n}" not in open(y).read() or "compress/mode=2" not in open(y).read():
        open(y, "w").write(IKI % (y[:-7], n, m))
print("gök", {f: os.path.getsize(f"{G}/{f}") // 1024 for f in sorted(os.listdir(G)) if f.endswith(".png")})
