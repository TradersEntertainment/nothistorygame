# gok.py <P8 cikti> — P8'in göğünü oyuna koyar: betik scripts/world/ist/ist_gok.gd, gerisi assets/ist3d/gok/ (su dosyaları alınmaz; caddede su yok).
import os, shutil, sys
C, G = sys.argv[1], "assets/ist3d/gok"
os.makedirs(G, exist_ok=True)
shutil.copy(f"{C}/ist_gok.gd", "scripts/world/ist/ist_gok.gd")
for f in ("ist_gok.gdshader", "gun.json"):
    shutil.copy(f"{C}/{f}", f"{G}/{f}")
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
