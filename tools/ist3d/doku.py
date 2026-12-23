#!/usr/bin/env python3
# doku.py — IST3D dokularını assets/ist3d/doku ve assets/ist3d/dunya'ya dizer, .import ayarlarını yazar (ŞARTNAME §3.1, §6).
#   python3 tools/ist3d/doku.py <teslim kökü> <katman PNG klasörü (P1 arac/katman.py çıktısı ya da cikti/kat)>
import json, os, shutil, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from i3d import dunya_yaz
T, KAT = sys.argv[1], sys.argv[2]
KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
D, W = KOK + "/assets/ist3d/doku", KOK + "/assets/ist3d/dunya"
os.makedirs(D, exist_ok=True); os.makedirs(W, exist_ok=True)
N = 1024
DIZI = """[remap]

importer="2d_array_texture"
type="CompressedTexture2DArray"

[deps]

source_file="res://assets/ist3d/doku/%s"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
slices/horizontal=4
slices/vertical=6
"""
IKI = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/ist3d/%s"

[params]

compress/mode=%d
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=2
compress/channel_pack=0
mipmaps/generate=%s
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border=false
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""
for ad, kip in (("renk", "RGB"), ("nrk", "RGBA")):
    s = Image.new(kip, (4 * N, 6 * N))
    for k in range(24):
        im = Image.open(f"{KAT}/{k:02d}_{ad}.png")
        assert im.size == (N, N), (k, im.size)
        s.paste(im.convert(kip), (k % 4 * N, k // 4 * N))
    s.save(f"{D}/ist_{ad}.png", compress_level=6)
    open(f"{D}/ist_{ad}.png.import", "w").write(DIZI % f"ist_{ad}.png")
for f, mod, mip in (("ist_ince.png", 2, "true"), ("ist_makro.png", 2, "true"), ("ist_palet.png", 0, "false")):
    shutil.copy(f"{T}/p1/devir/ist3d/p1/cikti/{f}", f"{D}/{f}")
    open(f"{D}/{f}.import", "w").write(IKI % ("doku/" + f, mod, mip))
# uzak sayfa: satır 0–3 sur ailesi (P2), 4–7 ev örgüleri (P4); 4096 × 2048
for ad, kip, bos in (("renk", "RGB", (150, 138, 116)), ("nrk", "RGBA", (128, 128, 217, 255))):
    s = Image.new(kip, (4096, 2048), bos)
    for y, yol in ((0, f"{T}/p2/devir/ist3d/p2/cikti/uzak_sur_{ad}.png"), (1024, f"{T}/p4/devir/ist3d/p4/cikti/uzak_ev_{ad}.png")):
        if os.path.exists(yol):
            im = Image.open(yol); assert im.size == (4096, 1024), (yol, im.size); s.paste(im.convert(kip), (0, y))
        else:
            print("EKSIK", yol)
    s.save(f"{D}/uzak_{ad}.png", compress_level=6)
    open(f"{D}/uzak_{ad}.png.import", "w").write(IKI % (f"doku/uzak_{ad}.png", 2, "true"))
dunya_yaz(f"{T}/p5/devir/ist3d/p5/cikti/dunya_31o.png", f"{W}/31o.png")
shutil.copy(f"{T}/p5/devir/ist3d/p5/cikti/dunya_31o.json", f"{W}/31o.json")
open(f"{W}/31o.png.import", "w").write(IKI % ("dunya/31o.png", 0, "false"))
for f in ("puf_a.png", "puf_b.png", "alev.png"):
    y = f"{T}/p5/devir/ist3d/p5/cikti/{f}"
    if os.path.exists(y):
        shutil.copy(y, f"{D}/{f}"); open(f"{D}/{f}.import", "w").write(IKI % ("doku/" + f, 2, "true"))
y = f"{T}/p5/devir/ist3d/p5/cikti/duman.json"
if os.path.exists(y):
    # P6 ton payı: akşam dumanı kiremit, gece dumanı lacivert okunuyordu (iki kör eleştirmen, 22:25). Yalnız P5'in o satırları DEĞİŞMEDİYSE uygulanır.
    d = json.load(open(y))
    for kip, eski, isik, golge in (("aksam", [1.0, 0.52, 0.33], [0.90, 0.62, 0.47], [0.130, 0.112, 0.128]), ("gece", [0.1489, 0.1947, 0.4173], [0.205, 0.215, 0.275], [0.0165, 0.0170, 0.0215])):
        if d["gun"][kip]["isik"] == eski:
            d["gun"][kip].update(isik=isik, golge=golge)
            print("duman", kip, "satırı P6'nın")
    # Ocak dumanının dibi (GOZ_ARA6 §5): alevin üstünde tek pufluk noktadan huni gibi başlıyordu. Taban alev eninin yarısı, ilk 50 cm saydam.
    o = d["tur"]["ocak_dumani"]
    if o["emission_sphere_radius"] == 0.07 and o["scale_curve"][0] == [0, 0.16]:
        o["emission_sphere_radius"] = 0.2
        o["scale_curve"] = [[0, 0.42], [0.08, 0.5], [0.2, 0.86], [0.35, 1.3], [0.6, 1.9], [1, 2.7]]
        o["alfa"] = [[0, 0], [0.05, 0.08], [0.1, 0.34], [0.18, 0.54], [0.3, 0.5], [0.45, 0.32], [0.75, 0.14], [1, 0]]
        print("ocak dumanının dibi P6'nın")
    json.dump(d, open(f"{os.path.dirname(D)}/duman.json", "w"), ensure_ascii=False, indent=1)
print({f: os.path.getsize(f"{D}/{f}") // 1024 for f in sorted(os.listdir(D)) if f.endswith(".png")})
