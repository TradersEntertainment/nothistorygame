#!/usr/bin/env python3
"""topla.py <devir/ist3d> <devir/atolye/cikti> <proje> : Haliç görünüşünün (18B) hazır parçalarını assets/models/g/halic/ altına alır.
Öbür ekiplerin çıktısı DEĞİŞTİRİLMEZ; burada yalnız seçilir, yolları düzeltilir ve dokular uzaklığa göre küçültülür (yeni varlık bütçesi 60 MB).
Anıtlardan 1.–2. kademe alınır (Blakherna sarayı topa 38 m: onun 0. kademesi de)."""
import sys, os, json, struct, re, shutil
from PIL import Image
I, A, P = sys.argv[1:4]
YALNIZ_METIN = "metin" in sys.argv[4:]      # dokuları atla: yalnız betik, gölgelendirici ve ağlar
SECILI = [x for x in os.environ.get("DOKU", "").split(",") if x]      # DOKU=p12_f,uzak_sur : metin kipinde yalnız bu dokular
PAKET = [x for x in os.environ.get("PAKET", "").split(",") if x]      # PAKET=p8,p9 : yalnız bu paketler yenilenir (boş: hepsi)
def al(p): return not PAKET or p in PAKET
H = P + "/assets/models/g/halic/"
R = "res://assets/models/g/halic/"

DOKU = '''[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="%s"

[params]

compress/mode=%d
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=%d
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
'''


DIZI = '''[remap]

importer="2d_array_texture"
type="CompressedTexture2DArray"

[deps]

source_file="%s"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
slices/horizontal=3
slices/vertical=3
'''


def yer(d):
    os.makedirs(H + d, exist_ok=True)
    return H + d + "/"


def doku(kay, d, ad=None, boy=None, kip=2, nm=2, mip="true", kal=92):
    """kip 2: ekran kartı sıkıştırması, 0: kayıpsız · nm 1: normal haritası (iki kanal), 2: değil"""
    ad = ad or os.path.basename(kay)
    h = yer(d) + ad
    if YALNIZ_METIN and not any(ad.startswith(x) for x in SECILI): return
    if boy is None and os.path.splitext(kay)[1] == os.path.splitext(ad)[1]:
        shutil.copy(kay, h)
    else:
        im = Image.open(kay)
        if boy:
            im = im.resize(boy if isinstance(boy, tuple) else (boy, boy), Image.LANCZOS)
        kw = {"quality": kal, "method": 6} if h.endswith(".webp") else ({"quality": kal, "subsampling": 0} if h.endswith(".jpg") else {})
        if h.endswith(".webp") and im.mode == "RGBA":
            kw["exact"] = True      # alfa 0 iken renk kanalları korunur (alfa burada saydamlık değil veri)
        im.save(h, **kw)
    if not os.path.exists(h + ".import"):
        open(h + ".import", "w").write(DOKU % (R + d + "/" + ad, kip, nm, mip))


GK = "(LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? gunes_kat : 1.0))"


def metin(kay, d, degis=(), ad=None, gk=False):
    """gk: parça 2,344'lük güneşe göre ayarlı; bölümde askerler ve sur ~1,25'lik güneşle çizilir → güneş payı bu parçalarda `gunes_kat` ile çarpılır"""
    s = open(kay, encoding="utf-8").read()
    if gk:
        assert "LIGHT_COLOR" in s, kay
        s = s.replace("LIGHT_COLOR", GK); i = re.search(r"^uniform ", s, re.M).start(); s = s[:i] + "uniform float gunes_kat = 1.0;\n" + s[i:]
    for a, b in degis:
        if a not in s:
            print("UYARI: kalıp yok", kay, a[:60])
        s = s.replace(a, b)
    open(yer(d) + (ad or os.path.basename(kay)), "w", encoding="utf-8").write(s)


def glb(kay, d, tut=lambda n: True, ad=None, malz=True):
    """GLB'den yalnız tut(düğüm adı) olan ağları bırakır; kullanılmayan tampon dilimlerini atar"""
    b = open(kay, "rb").read(); n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n]); bi = b[20 + n + 8:]
    kal = [i for i, q in enumerate(j["nodes"]) if "mesh" in q and tut(q["name"])]
    mm = {}; nodes = []; meshes = []
    for i in kal:
        q = dict(j["nodes"][i]); q.pop("children", None)
        if q["mesh"] not in mm:
            mm[q["mesh"]] = len(meshes); meshes.append(j["meshes"][q["mesh"]])
        q["mesh"] = mm[q["mesh"]]; nodes.append(q)
    acc = {}; view = {}; na = []; nv = []; out = bytearray()

    def al(i):
        if i in acc:
            return acc[i]
        a = dict(j["accessors"][i])
        if "bufferView" in a:
            v = a["bufferView"]
            if v not in view:
                w = dict(j["bufferViews"][v]); o = w.get("byteOffset", 0)
                while len(out) % 4: out.append(0)
                w["byteOffset"] = len(out); out.extend(bi[o:o + w["byteLength"]])
                view[v] = len(nv); nv.append(w)
            a["bufferView"] = view[v]
        acc[i] = len(na); na.append(a)
        return acc[i]
    for m in meshes:
        for p in m["primitives"]:
            p["attributes"] = {k: al(v) for k, v in p["attributes"].items()}
            if "indices" in p: p["indices"] = al(p["indices"])
            if not malz: p.pop("material", None)
    y = {"asset": j["asset"], "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes,
         "accessors": na, "bufferViews": nv, "buffers": [{"byteLength": len(out)}]}
    if malz and "materials" in j:
        y["materials"] = [{"name": q["name"]} for q in j["materials"]]
    for k in ("extensionsUsed", "extensionsRequired"):
        if k in j: y[k] = j[k]
    s = json.dumps(y, separators=(",", ":")).encode(); s += b" " * (-len(s) % 4)
    while len(out) % 4: out.append(0)
    h = yer(d) + (ad or os.path.basename(kay))
    open(h, "wb").write(b"glTF" + struct.pack("<II", 2, 28 + len(s) + len(out)) + struct.pack("<I4s", len(s), b"JSON") + s + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))
    print("GLB", os.path.basename(h), len(nodes), "düğüm", os.path.getsize(h) // 1024, "KB")


# ---- P8 gök ve su
if al("p8"):
    k = I + "/p8/cikti/"
    metin(k + "ist_gok.gdshader", "gok"); metin(k + "water.gdshader", "gok", [("		float dz = texture(derinlik, SCREEN_UV).r;\n", """		// Çok örneklemeli kenar pikselinde derinlik öndeki cismin olur: su kendini saydam sayar, cismin çevresinde arkadaki göğün beyaz çizgisi kalırdı.
		// Dört komşudan en uzağı alınır (derinlik ters: uzak = 0).
		vec2 px_ = 1.0 / VIEWPORT_SIZE;
		float dz = texture(derinlik, SCREEN_UV).r;
		dz = min(min(min(dz, texture(derinlik, SCREEN_UV + vec2(px_.x, 0.0)).r), texture(derinlik, SCREEN_UV - vec2(px_.x, 0.0)).r), min(texture(derinlik, SCREEN_UV + vec2(0.0, px_.y)).r, texture(derinlik, SCREEN_UV - vec2(0.0, px_.y)).r));
""")], ad="su.gdshader"); shutil.copy(k + "gun.json", yer("gok") + "gok_gun.json")
    metin(k + "ist_gok.gd", "gok", [("class_name IstGok\n", ""), ('const YOL := "res://assets/shaders/"', 'const YOL := "%sgok/"' % R), ('"gun.json"))', '"gok_gun.json"))')])
    for a, m in (("gok_bulut", "false"), ("gok_bulut_yan", "false"), ("gok_tul", "true")): doku(k + a + ".png", "gok", nm=1 if m == "false" else 0, mip=m)
    for a in ("su_dalga", "su_leke"): doku(k + a + ".png", "gok", kip=0, nm=0)
# ---- P10 zemin (karşı kıyı 60 m ötede: yarı çözünürlük)
if al("p10"):
    k = I + "/p10/cikti/"
    metin(k + "zemin3d.gdshader", "zemin", gk=True); metin(k + "arazi3d.gd", "zemin"); metin(k + "zemin3d_bagla.gd", "zemin", [('"res://cikti/"', '"%szemin/"' % R)])
    for a, q in (() if YALNIZ_METIN else (("zemin3d_renk", ".webp"), ("zemin3d_normal", ".jpg"))):
        open(yer("zemin") + a + q + ".import", "w").write(DIZI % (R + "zemin/" + a + q))
        # her dilim ayrı küçültülür: komşu katman kenardan sızmasın
        im = Image.open(k + a + q); b = im.size[0] // 3; y = Image.new(im.mode, (1536, 1536))
        for t in range(9):
            x0, y0 = t % 3, t // 3
            y.paste(im.crop((x0 * b, y0 * b, x0 * b + b, y0 * b + b)).resize((512, 512), Image.LANCZOS), (x0 * 512, y0 * 512))
        y.save(H + "zemin/" + a + q, **({"quality": 92, "method": 6, "exact": True} if q == ".webp" else {"quality": 92, "subsampling": 0}))
    for a in ("a", "b"): doku(k + "zemin3d_makro_%s.webp" % a, "zemin", nm=0)
# ---- P11 ordugâh, köprü, gemi
if al("p11"):
    YAKIN = {"esya": ("FiciIstifi", "Kagni"), "kopru": ("KopruTop", "KopruNamlu", "KopruBasi"), "sancak": ("Sancak",)}
    k = I + "/p11/cikti/"
    for a in ("ist_kumas", "ist_esya", "ist_iz", "ist_alev", "ist_duman"): metin(k + a + ".gdshader", "ordu", gk=a in ("ist_kumas", "ist_esya", "ist_iz"))
    metin(k + "oba.gd", "ordu"); shutil.copy(k + "cadir_ayak.json", yer("ordu"))
    # Teslimde ist_su_izi.gdshader ve gemi_su.json yok (geri_bildirim.md): su izi kapatılır, tekne ölçüsü halic3d.gd'de elle verilir
    metin(k + "ordugah3d.gd", "ordu", [('const SU_IZI := preload("ist_su_izi.gdshader")\n', ""),
        ('	if ad == "su_izi" and not _mat.has(ad): var s := ShaderMaterial.new(); s.shader = SU_IZI; s.render_priority = -5; _mat[ad] = s; _yaz(s)      # sudan (-10) sonra, dumandan önce\n', ""),
        ('"_nrk.png"', '"_nrk.webp"'),
        (', dosya, mat)\n\treturn _ag.get(k)\n', ', dosya, mat)\n\treturn _ag.get(k, _ag.get(k.trim_suffix("_k0") + "_k1"))      # yakın kademesi alınmayan parça\n'),
        ('	if _su.is_empty(): _su = JSON.parse_string(FileAccess.get_file_as_string(dizin() + "gemi_su.json"))\n', "")])
    for a in ("cadir_koni", "cadir_can", "cadir_catma", "cadir_buyuk", "cadir_kil", "cadir_barinak", "esya", "gemi", "kopru", "sancak"):
        glb(k + a + ".glb", "ordu", lambda n, a=a: not n.endswith("_k0") or n.startswith(YAKIN.get(a, "?")))      # karşı kıyıya geçilmez (≥ 60 m): yakın kademe yalnız gözün takıldığı parçalarda

    for a in ("esya", "kumas"):
        doku(k + a + "_renk.jpg", "ordu"); doku(k + a + "_nrk.png", "ordu", ad=a + "_nrk.webp", kal=94)
# ---- P9 ağaçlar (1.–2. kademe; surun hemen ardındaki bahçede göze 15–45 m duran üç türün yakın kademesi de)
if al("p9"):
    k = I + "/p9/cikti/"
    metin(k + "bitki3d.gd", "bitki", [("bitki_nrm.png", "bitki_nrm.webp"), ("lod = clampi(lod, 0, 1 if", "lod = clampi(lod, 0 if tur in [\"servi\", \"fistik_cami\"] else 1, 1 if"), ("agac(tur, 0, cesit)", "agac(tur, 1, cesit)")]); metin(k + "ist_bitki.gdshader", "bitki", [("	ALBEDO = r; SPECULAR = 0.0;", "	r = mix(vec3(dot(r, vec3(0.30, 0.59, 0.11))), r, mix(1.0, cicek_doy, yaprak * cic));      // 18B: erguvan karenin en doygun rengi olmasın\n	ALBEDO = r; SPECULAR = 0.0;"),
        ("uniform float islak = 0.0;", "uniform float cicek_doy = 1.0;\nuniform float islak = 0.0;")], gk=True)
    for a in ("servi", "zeytin", "cinar", "fistik_cami", "erguvan", "incir", "badem", "cali", "defne_cali", "katirtirnagi", "sarmasik"): glb(k + a + ".glb", "bitki", lambda n, a=a: not n.endswith("_k0") or a in ("servi", "fistik_cami"))
    doku(k + "bitki_renk.jpg", "bitki"); doku(k + "bitki_nrm.png", "bitki", ad="bitki_nrm.webp", kal=94)
# ---- P12 anıtlar (1.–2. kademe)
if al("p12"):
    k = I + "/p12/cikti/"; g = I + "/p12/arac/godot/"
    metin(g + "p12.gdshaderinc", "anit", gk=True); metin(g + "p12.gdshader", "anit", [("res://p12.gdshaderinc", R + "anit/p12.gdshaderinc")]); metin(g + "p12_uzak.gdshader", "anit", [("res://p12.gdshaderinc", R + "anit/p12.gdshaderinc")])
    for a in ("tekfur", "blakherna", "khora", "pammakaristos", "pantokrator", "havariyun", "ayasofya", "galata_kulesi"): glb(k + a + ".glb", "anit", lambda n, a=a: n.endswith("_k1") or n.endswith("_k2") or (a == "blakherna" and n.endswith("_k0")))      # Blakherna sarayı topun 38 m arkasında: yakın kademesi de gerekir
    for a in "abcd":
        doku(k + "p12_%s_renk.webp" % a, "anit", boy=1024, kal=90); doku(k + "p12_%s_nrk.webp" % a, "anit", boy=1024, kal=84)
    for a in "fg":
        doku(k + "p12_%s_renk.webp" % a, "anit", boy=2048, kal=83); doku(k + "p12_%s_nrk.webp" % a, "anit", boy=2048, kal=82)
    doku(k + "p12_leke.webp", "anit")
# ---- Atölye: yan surlar
if al("atolye"):
    glb(A + "/uzak_sur.glb", "sur", malz=False)
    for a in ("renk", "orm", "normal"): doku(A + "/uzak_sur_%s.jpg" % a, "sur", ad="uzak_sur_%s.webp" % a, nm=1 if a == "normal" else 2, kal=90)
top = sum(os.path.getsize(os.path.join(d, f)) for d, _, l in os.walk(H) for f in l)
print("TOPLAM %.1f MB" % (top / 1e6))
