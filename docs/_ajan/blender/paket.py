# paket.py [yer[:ad,ad]] ... : pişmiş mekân parçalarını oyunun içe aktaracağı biçime çevirir (devir/blender)
#   <ad>.glb (yalnız geometri + ışıyan malzemeler), <ad>_renk.jpg, <ad>_orm.jpg, <ad>_kabart.jpg, <ad>_isik.exr (yarım, ZIP) + .import
import json, struct, sys, os, glob
import numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
HED = os.environ.get("HED", "/home/user/nothistorygame/assets/models/g/mekan_b1/")
KAY = "/root/is/blender/"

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
meshes/generate_lods=%s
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


def glb(k, h):
    b = open(k, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    bi = b[20 + n + 8:]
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


def kutup(a, w, e):
    """panoramanın kutuplarında bir sütun bütün yönleri gösterir; küçük kademede masa eteğine ışınsal çizgi düşürüyordu: satır, enlemine göre yatay yumuşar"""
    b = a.reshape(e, w, 4).copy()
    th = (np.arange(e) + 0.5) / e * np.pi
    si = np.minimum(12.0 / np.sin(th) - 12.0, w / 3.0) * (np.sin(th) < 0.6) + 1e-3
    f = np.fft.rfftfreq(w)
    g = np.exp(-2.0 * (np.pi * f[None] * si[:, None]) ** 2)
    b[:, :, :3] = np.fft.irfft(np.fft.rfft(b[:, :, :3], axis=1) * g[:, :, None], n=w, axis=1)
    return b.reshape(-1, 4)


def exr(k, h, bit=0, carp=None, kutup_=False):
    """bit: yarım kesirin 10 basamağından kaçı kalsın (0: hepsi). 7 basamak = %0,8 adım: gözle görülmez, ZIP yarı yarıya küçülür"""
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
    a[:, :3] = np.clip(np.nan_to_num(a[:, :3]), 0.0, 60000.0)
    a[:, 3] = 1.0
    if kutup_:
        a = np.maximum(kutup(a, w, e), 0.0).astype(np.float32)
    if carp is not None:
        a[:, :3] *= carp[:, None]
    if bit:
        mt, us = np.frexp(a[:, :3])
        a[:, :3] = np.ldexp(np.round(mt * 2 ** (bit + 1)) / 2 ** (bit + 1), us)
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


def tavan(k, ad, diz=0.65):
    """ışığa çok yakın yüzler (pencere çerçevesi, denizlik) patlamasın: üç yönün en parlağı diz'in üstünde yumuşak doyar (en çok 2,2 x diz); üç yöne aynı çarpan, renk ve kabartma bozulmaz"""
    import bpy
    m = None
    for y in range(3):
        im = bpy.data.images.load(k + ad + "_is%d.exr" % y)
        a = np.empty(len(im.pixels), np.float32)
        im.pixels.foreach_get(a)
        a = a.reshape(-1, 4)[:, :3].max(1)
        m = a if m is None else np.maximum(m, a)
        bpy.data.images.remove(im)
    kn = k + ad + "_konum.npy"
    if ad == "oda" and os.path.exists(kn):      # pencere doğraması ve denizlik odanın en parlak şeyi olmasın: eşiği daha alçak
        p = np.load(kn).astype(np.float32).reshape(-1, 3)      # Blender: x, -z, y
        if len(p) == len(m):
            pen = (np.abs(p[:, 0] - 0.3) < 0.62) & (np.abs(p[:, 2] - 1.5) < 0.56) & (-p[:, 1] < -1.64)
            diz = np.where(pen, 0.050, diz).astype(np.float32)
            print("  pencere dokusu", int(pen.sum()))
    u = diz + 1.2 * diz * (1.0 - np.exp(-np.maximum(m - diz, 0.0) / (1.2 * diz)))
    return np.where(m > diz, u / np.maximum(m, 1e-6), 1.0).astype(np.float32)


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
            glb(g, h + ad + ".glb")
            imp(h + ad + ".glb", SAHNE % ("false" if yer == "yatak" else "true", "true" if ad in ("yol", "kaldirim") else "false"))
            for tur, hed, q, nm in (("renk", "renk", 92, 2), ("orm", "orm", 92, 2), ("normal", "kabart", 95, 1)):
                p = k + ad + "_" + tur + ".png"
                if not os.path.exists(p):
                    continue
                im = Image.open(p).convert("RGB")
                if tur == "orm" and im.size[0] > 2048:
                    im = im.resize((2048, 2048), Image.BOX)
                y = h + ad + "_" + hed + ".jpg"
                im.save(y, quality=q, subsampling=0)
                imp(y, DOKU % (2, "false", nm))
            cr = tavan(k, ad) if yer == "yatak" and os.path.exists(k + ad + "_is2.exr") else None
            for kt, ht in (("gi", "isik"), ("is0", "is0"), ("is1", "is1"), ("is2", "is2"), ("yayin", "yayin")):
                e = k + ad + "_" + kt + ".exr"
                if os.path.exists(e) and not (kt == "gi" and os.path.exists(k + ad + "_is0.exr")):
                    exr(e, h + ad + "_" + ht + ".exr", 7 if yer == "yatak" and ht[:2] == "is" else 0, cr if ht[:2] == "is" else None)
                    imp(h + ad + "_" + ht + ".exr", DOKU % (2, "false", 2))
            print("PAKET", yer, ad, round(sum(os.path.getsize(f) for f in glob.glob(h + ad + "[._]*")) / 1e6, 1), "MB", flush=True)
        for e in glob.glob(k + "yans*.exr"):
            if adlar and "yansi" not in adlar.split(","):
                continue
            exr(e, h + os.path.basename(e), kutup_=yer == "yatak")
            imp(h + os.path.basename(e), DOKU % (2, "false", 2))
        if os.path.exists(k + "arama.png") and (not adlar or "arama" in adlar.split(",")):
            Image.open(k + "arama.png").save(h + "arama.png")
            imp(h + "arama.png", DOKU % (0, "false", 2))
        if os.path.exists(k + "yerlesim.json"):
            open(h + "yerlesim.json", "w").write(open(k + "yerlesim.json").read())


main()
