#!/usr/bin/env python3
# doku.py — IST3D dokularını assets/ist3d/doku ve assets/ist3d/dunya'ya dizer, .import ayarlarını yazar (ŞARTNAME §3.1, §6).
#   python3 tools/ist3d/doku.py <teslim kökü> <katman PNG klasörü (P1 arac/katman.py çıktısı ya da cikti/kat)>
import json, os, shutil, sys
import numpy as np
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
    open(f"{D}/ist_{ad}.png.import", "w").write((DIZI % f"ist_{ad}.png").replace("high_quality=false", "high_quality=true" if ad == "nrk" else "high_quality=false"))      # eğim BC7: BC3'le aynı bellek, basamaksız
for f, mod, mip in (("ist_ince.png", 0, "true"), ("ist_makro.png", 2, "true"), ("ist_palet.png", 0, "false")):
    shutil.copy(f"{T}/p1/devir/ist3d/p1/cikti/{f}", f"{D}/{f}")
    open(f"{D}/{f}.import", "w").write(IKI % ("doku/" + f, mod, mip))                       # ist_ince sıkıştırmasız: 0,5 m'den bakınca BC3'ün 4 × 4 karesi taşta "pikselli" okunuyordu (+4 MB)
import tas_dil
tas_dil.palet_ek(f"{D}/ist_palet.png")                                                  # KARAR 6: taş, harç, tuğla tonları (48–59)
# yakın işçilik (P6): 2 × 2 katman, BC7 (BC3'ün eğim basamağı yakında görünürdü)
import isci
isci.uret(f"{D}/ist_isci.png")
open(f"{D}/ist_isci.png.import", "w").write((DIZI % "ist_isci.png").replace("slices/horizontal=4", "slices/horizontal=2").replace("slices/vertical=6", "slices/vertical=2").replace("high_quality=false", "high_quality=true"))
def is_isit(im):
    """P4'ün is gözleri nötr siyahtı, gök ışığında "mavi-siyah mürekkep" okunuyordu (ara 12): koyuluk kızıl-kahveye döner, en koyu yer %9'da durur, orta ton sararmış duman izi olur"""
    import numpy as np
    A = np.asarray(im).astype(np.float32) / 255
    for x0, y0, x1, y1 in ((3072, 512, 4096, 1024), (0, 768, 2560, 1024)):
        B = A[y0:y1, x0:x1]; L = B @ np.array([.30, .59, .11], np.float32); t = np.clip((L - .10) / .62, 0, 1); t = t * t * (3 - 2 * t); L2 = np.maximum(.085 + .915 * L, L)
        ton = np.stack([1.12 - .12 * t, 1.0 + 0 * t, .84 + .16 * t], -1); A[y0:y1, x0:x1] = np.clip(B / np.maximum(L, .02)[..., None] * t[..., None] + (1 - t[..., None]), 0, 1.4) * ton * L2[..., None]
    return Image.fromarray(np.rint(np.clip(A, 0, 1) * 255).astype(np.uint8))


# uzak sayfa: satır 0–3 sur ailesi (P2), 4–7 ev örgüleri (P4); 4096 × 2048
for ad, kip, bos in (("renk", "RGB", (150, 138, 116)), ("nrk", "RGBA", (128, 128, 217, 255))):
    s = Image.new(kip, (4096, 2048), bos)
    for y, yol in ((0, f"{T}/p2/devir/ist3d/p2/cikti/uzak_sur_{ad}.png"), (1024, f"{T}/p4/devir/ist3d/p4/cikti/uzak_ev_{ad}.png")):
        if os.path.exists(yol):
            im = Image.open(yol); assert im.size == (4096, 1024), (yol, im.size); im = im.convert(kip); s.paste(is_isit(im) if y and ad == "renk" else im, (0, y))
        else:
            print("EKSIK", yol)
    s.save(f"{D}/uzak_{ad}.png", compress_level=6)
    open(f"{D}/uzak_{ad}.png.import", "w").write(IKI % (f"doku/uzak_{ad}.png", 2, "true"))
# KARAR 7: güneş döndü; haritanın B kanalı (güneş gören zemin) P5'in kendi üreteciyle yeni yönde yeniden sayılır (P5 yenisini verince adım boşa düşer)
GUNES = [-46, 130]
_jd = json.load(open(f"{T}/p5/devir/ist3d/p5/cikti/dunya_31o.json")); _png = f"{T}/p5/devir/ist3d/p5/cikti/dunya_31o.png"
if _jd["gunes_donus"] != GUNES:
    sys.path.insert(0, f"{T}/p5/devir/ist3d/p5/arac")
    import dunya_yap
    _B, _G = dunya_yap.kutular_31o()
    _h, _ = dunya_yap.harita(_B, _G, _jd["x"], _jd["z"], _jd["px_m"], GUNES)
    _h = np.rint(np.clip(_h, 0, 1) * 255).astype(np.uint8); _e = np.asarray(Image.open(_png).convert("RGBA"))
    print("dunya_31o: güneş", _jd["gunes_donus"], "→", GUNES, "· R, G, A farkı en çok", np.abs(_h[..., [0, 1, 3]].astype(int) - _e[..., [0, 1, 3]]).max(), "· B ort %.3f → %.3f" % (_e[..., 2].mean() / 255, _h[..., 2].mean() / 255))
    _png = f"{W}/31o_p6.png"; Image.fromarray(_h, "RGBA").save(_png); _jd["gunes_donus"] = GUNES
dunya_yaz(_png, f"{W}/31o.png")
if _png.startswith(W):
    os.remove(_png)
json.dump(_jd, open(f"{W}/31o.json", "w"), ensure_ascii=False)
open(f"{W}/31o.png.import", "w").write(IKI % ("dunya/31o.png", 0, "false"))
for f in ("puf_a.png", "puf_b.png", "alev.png"):
    y = f"{T}/p5/devir/ist3d/p5/cikti/{f}"
    if os.path.exists(y):
        shutil.copy(y, f"{D}/{f}"); open(f"{D}/{f}.import", "w").write(IKI % ("doku/" + f, 2, "true"))
y = f"{T}/p5/devir/ist3d/p5/cikti/duman.json"
if os.path.exists(y):
    # P6 ton payı: akşam dumanı kiremit, gece dumanı lacivert okunuyordu (iki kör eleştirmen, 22:25). Yalnız P5'in o satırları DEĞİŞMEDİYSE uygulanır.
    d = json.load(open(y))
    for kip, eski, isik, golge in (("gunduz_duman", [1.0695, 0.9049, 0.7306], [0.97, 0.89, 0.79], [0.176, 0.170, 0.164]), ("aksam", [1.0, 0.52, 0.33], [0.80, 0.60, 0.50], [0.130, 0.116, 0.134]), ("gece", [0.1489, 0.1947, 0.4173], [0.30, 0.33, 0.45], [0.040, 0.044, 0.066])):
        if d["gun"][kip]["isik"] == eski:
            d["gun"][kip].update(isik=isik, golge=golge)
            print("duman", kip, "satırı P6'nın")
    # Ocak dumanı, alev ve kıvılcım (GOZ_ARA6 §5; ara7'nin iki kör eleştirmeni: "duman alevden kopuk, küt uçla havada başlıyor", "alev beyaza patlamış",
    # "kıvılcımlar eş boy"). Duman alevin gövdesinde ince doğar, ilk yarım metrede alevin rengini taşır, boyla açılır. P5'in ilk değerleri DEĞİŞMEDİYSE.
    o = d["tur"]["ocak_dumani"]
    if o["emission_sphere_radius"] == 0.07 and o["scale_curve"][0] == [0, 0.16]:
        o.update(emission_sphere_radius=0.12, yukseklik=0.44, amount=56, direction=[-0.10, 1, 0.05], gravity=[-0.05, 0, 0.02],
                 scale_curve=[[0, 0.26], [0.05, 0.34], [0.12, 0.52], [0.22, 0.86], [0.36, 1.3], [0.6, 1.9], [1, 2.7]],
                 alfa=[[0, 0], [0.03, 0.10], [0.08, 0.17], [0.15, 0.25], [0.24, 0.34], [0.36, 0.31], [0.52, 0.21], [0.75, 0.1], [1, 0]],
                 koyuluk=[[0, 0.27], [0.1, 0.23], [0.35, 0.29], [1, 0.50]], yangin_payi=[[0, 0.5], [0.05, 0.3], [0.1, 0.1], [0.16, 0], [1, 0]])
        t = d["tur"]["sutun"]; t.update(direction=[-0.16, 1, 0.05], gravity=[-0.045, 0, 0.014])      # rüzgâr sancaklarla bir: −x
        k = d["tur"]["kivilcim"]; k.update(amount=22, direction=[-0.10, 1, 0.05], gravity=[-0.2, 0.3, 0.06], spread=26, scale=[0.004, 0.021], initial_velocity=[0.5, 2.3])
        d["tur"]["ates"]["isik"].update(renk="ff8c3e", sonum=1.7)      # gece ay ışığıyla toplanınca pembe okunuyordu
        for q in d["gun"].values():
            q["alev_kat"] = round(q["alev_kat"] * 0.6, 2)
        print("ocak dumanı, alev ve kıvılcım P6'nın")
    json.dump(d, open(f"{os.path.dirname(D)}/duman.json", "w"), ensure_ascii=False, indent=1)
print({f: os.path.getsize(f"{D}/{f}") // 1024 for f in sorted(os.listdir(D)) if f.endswith(".png")})
