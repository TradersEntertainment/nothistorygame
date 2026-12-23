# paket.py [yer[:ad,ad]] ... : pişmiş mekân parçalarını oyunun içe aktaracağı biçime çevirir (devir/blender)
#   <ad>.glb (yalnız geometri + ışıyan malzemeler), <ad>_renk.jpg, <ad>_orm.jpg, <ad>_kabart.jpg, <ad>_isik.exr (yarım, ZIP) + .import
import json, struct, sys, os, glob
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kenar
Image.MAX_IMAGE_PIXELS = None
HED = os.environ.get("HED", "/home/user/nothistorygame/assets/models/g/mekan_b1/")
OLUK = {"oda": 0.80, "mob": 0.55}
NORMAL_BOY = {"oda": 2048, "mob": 2048, "zemin": 2048, "duvar": 2048, "yer": 1024, "esya": 2048}
INCE = {"oda": 1280, "mob": 1024, "duvar": 512}      # ince adası içeri çekilen parçalar ve ışık dokusunun boyu (kenar.py); yazılı küçük eşyaya dokunulmaz
GOLGE = float(os.environ.get("GOLGE", "0.10"))
KAY = os.environ.get("KAY", "/root/is/blender/")

DOKU = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=%d
compress/high_quality=%s
compress/lossy_quality=0.9
compress/hdr_compression=1
compress/normal_map=%d
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=1
roughness/src_normal=""
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""
SAHNE = """[remap]

importer="scene"
importer_version=1
type="PackedScene"

[params]

nodes/root_type=""
nodes/root_name=""
nodes/apply_root_scale=true
nodes/root_scale=1.0
nodes/import_as_skeleton_bones=false
nodes/use_node_type_suffixes=true
meshes/ensure_tangents=true
meshes/generate_lods=true
meshes/create_shadow_meshes=true
meshes/light_baking=0
meshes/lightmap_texel_size=0.2
meshes/force_disable_compression=%s
skins/use_named_skins=true
animation/import=false
animation/fps=30
animation/trimming=false
animation/remove_immutable_tracks=true
animation/import_rest_as_RESET=false
import_script/path=""
_subresources={}
gltf/naming_version=1
gltf/embedded_image_handling=1
"""


def imp(yol, met):
    if not os.path.exists(yol + ".import"):
        open(yol + ".import", "w").write(met)


def glb(k, h, ince=0):
    b = open(k, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    bi = bytearray(b[20 + n + 8:])
    if ince:
        print("  ince ada", kenar.ince(j, bi, ince))
    for m in j.get("materials", []):
        p = m.get("pbrMetallicRoughness", {})
        for t in ("baseColorTexture", "metallicRoughnessTexture"):
            p.pop(t, None)
        for t in ("normalTexture", "occlusionTexture", "emissiveTexture"):
            m.pop(t, None)
    for t in ("images", "textures", "samplers"):
        j.pop(t, None)
    eski, yeni, harita, govde = j["bufferViews"], [], {}, bytearray()
    for a in j["accessors"]:
        v = a.get("bufferView")
        if v is None:
            continue
        if v not in harita:
            q = dict(eski[v])
            o = q.get("byteOffset", 0)
            while len(govde) % 4:
                govde.append(0)
            q["byteOffset"] = len(govde)
            govde += bi[o:o + q["byteLength"]]
            harita[v] = len(yeni)
            yeni.append(q)
        a["bufferView"] = harita[v]
    while len(govde) % 4:
        govde.append(0)
    j["bufferViews"] = yeni
    j["buffers"] = [{"byteLength": len(govde)}]
    s = json.dumps(j, separators=(",", ":")).encode()
    s += b" " * (-len(s) % 4)
    open(h, "wb").write(b"glTF" + struct.pack("<II", 2, 28 + len(s) + len(govde)) + struct.pack("<I4s", len(s), b"JSON") + s + struct.pack("<I4s", len(govde), b"BIN\0") + bytes(govde))


def buro_ton():
    """agirlik.json'daki "ton" (yoksa kenar.TON; null ise kapalı)"""
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "buro", "agirlik.json")
    return json.load(open(p)).get("ton", {}) if os.path.exists(p) else {}


_LORT = {}
def isik_parlak(k):
    """üç yönlü pişmiş ışığın (is0..2) ortalama parlaklığı, dosya sırasıyla; kenar.sogut'un eşiği için"""
    import bpy
    t = k[:-5]      # ...<ad>_is
    if t not in _LORT:
        _LORT.clear()
        T = 0.0
        for y in range(3):
            im = bpy.data.images.load(t + str(y) + ".exr")
            w, e = im.size
            a = np.empty(w * e * 4, np.float32)
            im.pixels.foreach_get(a)
            T = T + np.maximum(a.reshape(e, w, 4)[..., :3], 0) @ np.array([.2126, .7152, .0722], np.float32) / 3
            bpy.data.images.remove(im)
        _LORT[t] = T
    return _LORT[t]


def exr(k, h, bit=10, ag=None, ton=None):
    import bpy
    im = bpy.data.images.load(k)
    w, e = im.size
    a = np.empty(w * e * 4, np.float32)
    im.pixels.foreach_get(a)
    sc = bpy.context.scene
    st = sc.render.image_settings
    if hasattr(st, "media_type"):
        st.media_type = "IMAGE"
    st.file_format = "OPEN_EXR"
    st.color_depth = "16"
    st.color_mode = "RGB"
    st.exr_codec = "ZIP"
    sc.view_settings.view_transform = "Raw" if "Raw" in [i.name for i in type(sc.view_settings).bl_rna.properties["view_transform"].enum_items] else "Standard"
    o = bpy.data.images.new("t", w, e, float_buffer=True)
    a = a.reshape(-1, 4)
    if ton is not None:      # gölge serin, ışık sıcak (karis.py ile aynı adım)
        a[:, :3] = kenar.sogut(a[:, :3].reshape(e, w, 3), isik_parlak(k), ton).reshape(-1, 3)
    if ag:
        X = kenar.onar(a[:, :3].reshape(e, w, 3)[::-1], ag)
        if os.path.basename(ag) == "oda.glb":
            X, n_ = kenar.boyuna(X, ag); print("  boyuna", n_)
        a[:, :3] = X[::-1].reshape(-1, 3)
    a[:, :3] = np.clip(np.nan_to_num(a[:, :3]), 0.0, 60000.0)
    if bit < 10:      # yarım sayının son bitleri gürültü: yuvarlanınca ZIP dörtte bir küçülür (7 bit = en çok %0,4 hata)
        u = a[:, :3].astype(np.float16).view(np.uint16).astype(np.uint32)
        a[:, :3] = (((u + (1 << (9 - bit))) >> (10 - bit)) << (10 - bit)).astype(np.uint16).view(np.float16).astype(np.float32)
    a[:, 3] = 1.0
    o.pixels.foreach_set(a.ravel())
    o.save_render(h, scene=sc)
    # doğrula
    d = bpy.data.images.load(h)
    c = np.empty(w * e * 4, np.float32)
    d.pixels.foreach_get(c)
    f = float(np.abs(c.reshape(-1, 4)[:, :3] - a[:, :3]).max())
    print("  exr", w, "x", e, "enb", round(float(a[:, :3].max()), 2), "sapma", round(f, 4))
    for i in (im, o, d):
        bpy.data.images.remove(i)


def doldur(im, tur):
    """pişirmenin üçgen köşegeninde boş bıraktığı tekseller (pürüz ya da normal = 0) ve ada dışı: en yakın dolu teksel"""
    from scipy.ndimage import distance_transform_edt
    a = np.asarray(im)
    bos = (a[..., 1] == 0) if tur == "orm" else (a.max(-1) == 0)
    if tur == "renk" or not bos.any():
        return im
    i = distance_transform_edt(bos, return_distances=False, return_indices=True)
    return Image.fromarray(a[i[0], i[1]])


def noktasil(im, maske, esik=22):
    """ortak kenar çizgisinde (dikis.py) aykırı kalan teksel: 5x5 ortanca. maske None: bütün doku (bir piksellik iplik)"""
    from scipy.ndimage import median_filter
    if maske is not None and not os.path.exists(maske):
        return im
    a = np.asarray(im)
    m = np.ones(a.shape[:2], bool) if maske is None else np.asarray(Image.open(maske).resize((a.shape[1], a.shape[0]), Image.NEAREST)) > 0
    o = np.stack([median_filter(a[..., i], 5) for i in range(3)], -1)
    d = np.abs(a.astype(np.int16) - o.astype(np.int16)).max(-1) > esik
    a = np.where((m & d)[..., None], o, a)
    return Image.fromarray(a)


def terbiye(im):
    """büronun renk ayarı (kör tur): ahşap bir tutam söner (ton 8-34 derece), kırmızılar vurgu kalacak kadar söner; yeşil, mavi, krem aynı"""
    a = np.asarray(im).astype(np.float32) / 255
    mx, mn = a.max(-1), a.min(-1)
    d = mx - mn + 1e-6
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    h = np.where(h > 180, h - 360, h)
    s = d / np.maximum(mx, 1e-4)
    yum = lambda x, p, q: np.clip((x - p) / (q - p), 0, 1) ** 2 * (3 - 2 * np.clip((x - p) / (q - p), 0, 1))
    ah = yum(h, 6, 13) * (1 - yum(h, 28, 40)) * yum(s, 0.30, 0.50)      # ahşap
    ki = yum(h, -30, -15) * (1 - yum(h, 6, 13)) * yum(s, 0.35, 0.55)      # kırmızı
    h2 = (h + 0.5 * ah) % 360      # ışık nötrleşince (kenar.sogut) sarıya kaydırma yeşile kaçırıyordu: 6 derece → 0,5
    s2 = s * (1 - 0.10 * ah - 0.08 * ki)
    k = (np.stack([(5 + h2 / 60) % 6, (3 + h2 / 60) % 6, (1 + h2 / 60) % 6], -1))
    o = mx[..., None] * (1 - s2[..., None] * np.clip(np.minimum(k, 4 - k), 0, 1))
    L = np.array([0.2126, 0.7152, 0.0722], np.float32)      # parlaklık değişmesin
    o *= ((a ** 2.2 @ L + 1e-5) / (o ** 2.2 @ L + 1e-5))[..., None] ** (1 / 2.2)
    return Image.fromarray((np.clip(o, 0, 1) * 255 + 0.5).astype(np.uint8))


def main():
    is_ = sys.argv[1:] or ["garaj", "sokak", "yatak"]
    for a in is_:
        yer, _, adlar = a.partition(":")
        k, h = KAY + yer + "/out/", HED + yer + "/"
        os.makedirs(h, exist_ok=True)
        for g in sorted(glob.glob(k + "*.glb")):
            ad = os.path.basename(g)[:-4]
            if adlar and ad not in adlar.split(","):
                continue
            glb(g, h + ad + ".glb", INCE.get(ad, 0) if yer == "buro" else 0)
            imp(h + ad + ".glb", SAHNE % ("true" if ad in ("yol", "kaldirim") else "false"))
            for tur, hed, q, nm in (("renk", "renk", 91, 2), ("orm", "orm", 88, 2), ("normal", "kabart", 92, 1)):
                p = k + ad + "_" + tur + ".png"
                if not os.path.exists(p):
                    continue
                im = doldur(Image.open(p).convert("RGB"), tur)
                if tur != "renk" or ad in OLUK:      # yazılı eşyanın rengine dokunma: ince harf aykırı sayılmasın
                    im = noktasil(im, None if tur == "renk" and ad == "oda" else k + ad + "_dikis.png", 40 if tur == "renk" else 22)
                tm = k + ad + "_temas.png"
                if tur == "renk" and os.path.exists(tm):      # eşyanın dibindeki temas gölgesi (temas_pis.py): en koyu yerde rengin %45'i kalır
                    t_ = np.asarray(Image.open(tm).convert("L").resize(im.size, Image.BICUBIC)).astype(np.float32)[..., None] / 255
                    im = Image.fromarray((np.asarray(im).astype(np.float32) * (1 - (1 - t_) * (np.array([0.36, 0.47, 0.52], np.float32) if yer == "buro" else np.array([0.52, 0.55, 0.57], np.float32))) + 0.5).astype(np.uint8))
                if tur == "renk" and yer == "buro" and ad in ("mob", "oda", "zemin", "esya", "duvar", "yer", "cekmece"):
                    im = terbiye(im)
                if tur == "orm" and im.size[0] > 2048:
                    im = im.resize((2048, 2048), Image.BOX)
                if tur == "orm" and yer == "buro" and ad in OLUK:      # oluktaki temas karartması + gölge + kir üst üste binince silme siyah çizgi okunuyordu
                    from scipy.ndimage import grey_closing
                    r_, g_, b_ = im.split()
                    q_ = np.asarray(r_).astype(np.float32)
                    q_ = np.maximum(q_ + OLUK[ad] * (grey_closing(q_, (3, 3)) - q_), 60)
                    im = Image.merge("RGB", (Image.fromarray(q_.astype(np.uint8)), g_, b_))
                if tur == "normal" and yer == "buro" and im.size[0] > NORMAL_BOY.get(ad, 4096):      # ek 6: klasör sınırı 95 MB
                    im = im.resize((NORMAL_BOY[ad],) * 2, Image.BOX)
                gl = k + ad + "_golge.png"
                if tur == "orm" and os.path.exists(gl):      # duran eşyanın yumuşak lamba gölgesi (golge_pis.py): orm.r lambayı en çok %70 keser
                    r_, g_, b_ = im.split()
                    s_ = np.asarray(Image.open(gl).convert("L").resize(im.size, Image.BICUBIC)).astype(np.float32) / 255
                    im = Image.merge("RGB", (Image.fromarray((np.asarray(r_).astype(np.float32) * (GOLGE + (1 - GOLGE) * s_) + 0.5).astype(np.uint8)), g_, b_))
                y = h + ad + "_" + hed + ".jpg"
                im.save(y, quality=88 if yer == "buro" and tur == "renk" and ad != "esya" else q, subsampling=0)
                imp(y, DOKU % (2, "false", nm))
            for kt, ht in (("gi", "isik"), ("is0", "is0"), ("is1", "is1"), ("is2", "is2"), ("yayin", "yayin")):
                e = k + ad + "_" + kt + ".exr"
                if os.environ.get("ISIKSIZ") and kt.startswith("is"):      # yarım boy yorumda ışığı karis.py yazar
                    continue
                if os.path.exists(e) and not (kt == "gi" and os.path.exists(k + ad + "_is0.exr")):
                    exr(e, h + ad + "_" + ht + ".exr", (6 if yer == "buro" else 7) if kt.startswith("is") else 10, g if yer == "buro" and kt.startswith("is") else None, buro_ton() if yer == "buro" and kt.startswith("is") else None)
                    imp(h + ad + "_" + ht + ".exr", DOKU % (2, "false", 2))
            print("PAKET", yer, ad, round(sum(os.path.getsize(f) for f in glob.glob(h + ad + "[._]*")) / 1e6, 1), "MB", flush=True)
        for e in glob.glob(k + "yans*.exr"):
            if adlar and "yansi" not in adlar.split(","):
                continue
            exr(e, h + os.path.basename(e))
            imp(h + os.path.basename(e), DOKU % (2, "false", 2))
        if os.path.exists(k + "arama.png") and (not adlar or "arama" in adlar.split(",")):
            Image.open(k + "arama.png").save(h + "arama.png")
            imp(h + "arama.png", DOKU % (0, "false", 2))
        if os.path.exists(k + "yerlesim.json"):
            open(h + "yerlesim.json", "w").write(open(k + "yerlesim.json").read())


main()
