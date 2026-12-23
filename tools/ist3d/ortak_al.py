#!/usr/bin/env python3
"""ortak_al.py (yazan S1): mstrbought dallarındaki bitmiş kit parçalarını assets/ist3d/ortak/<paket>/ altına alır.

  python3 tools/ist3d/ortak_al.py --ara <boş çalışma klasörü> [--paket p12,p14] [--parca ad,ad] [--godot yol] [--yalniz-liste]

mstrbought herkese açıktır ve SALT OKUNUR: ağaçsız (blob:none) çekilir, yalnız gereken dosyalar indirilir, hiçbir şey yazılmaz.
--ara: indirilen teslimlerin ve planın durduğu klasör (oyunun dışında; ikinci koşu yalnız değişeni çeker).
Çıktı: assets/ist3d/ortak/<paket>/… + surum.json (kayıt no, sınıf, ağ ve doku sıkıştırma ayarı, parça başına üçgen ve kutu).
--parca verilmezse ALINACAK listesi alınır. Seçilmeyen ama surum.json'da duran parçalar yerinde kalır; kaynaktan kalkan silinmez.
Ardından: godot --headless --path . --import   (dokuların .ctex'i; .res ve .scn içe aktarma istemez)
"""
import math, argparse, json, os, re, shutil, subprocess, sys

BU = os.path.dirname(os.path.abspath(__file__))
OYUN = os.path.normpath(BU + "/../..")
ORTAK = OYUN + "/assets/ist3d/ortak"
KAYNAK = "https://github.com/tradersentertainment/mstrbought"
UZAKLIK = {"p11": [45, 230, 700], "p12": [60, 250, 0], "ist3d": [25, 110, 430], "bitki": [25, 90, 430]}   # kademe sınırları (m; en yakın yüzden)

# Alınacak parçalar. "*": teslimdeki hepsi. P12'nin dört anıtı (havariyun, tekfur, polyeuktos, pantokrator) yeni şehrin ayak izine
# uymuyor (HABER_SEMT): ikinci sürümleri P17-D'den gelir. altin_kapi kara surunundur (P6). galata_bag P10'un toprağını ister.
PAKET = {
    "p12": {"aile": "p12", "haric": ["havariyun", "tekfur", "polyeuktos", "pantokrator", "altin_kapi", "galata_bag"]},
    "p14": {"aile": "p12", "haric": ["galata_bag"]},
    "p17": {"aile": "p12", "haric": []},
    "p9": {"aile": "bitki", "haric": []},
    "p11": {"aile": "p11", "haric": [], "yalniz": r"(gemi|kopru|esya|cadir_(kil|koni|can|catma|buyuk))$"},     # tekneler · fıçı köprüsü · ordugâh eşyası · çadırlar
    "p10": {"aile": "zemin", "haric": []},       # ağsız: arazi gölgelendiricisi ve katman dizileri (semt/semt_zemin.gd bağlar)
    "p4": {"aile": "ist3d", "haric": [], "haric_on": ["ev31_0", "ev31_1"]},      # 31o caddesinin yanık evleri orada kalır; sancaklar ortak
    "p5": {"aile": "ist3d", "haric": [], "haric_on": ["enkaz_temas_", "esya_temas_", "esya_tozu_"],     # 31'e özel parçalar ve ayrı temas gölgeleri kalır
           "yalniz": r"(esya_|enkaz_|yol_(doseme|toprak)25_|yol_kenar075_)"},
    "p15": {"aile": "ist3d", "haric": []},
    "p16": {"aile": "ist3d", "haric": ["zz_pano"], "haric_on": ["zz_"]},
}

IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/ist3d/ortak/%s"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=2
compress/channel_pack=0
mipmaps/generate=true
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

DIZI = """[remap]

importer="2d_array_texture"
type="CompressedTexture2DArray"

[deps]

source_file="res://assets/ist3d/ortak/%s"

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
"""
DIZI_BOY = 512            # P10 katmanı 1024² gelir (18,9 MB); 512² ile 4,5 MB, 2–4 m'lik döşemde 4–8 mm/piksel


def zemin_al(ck, p, dokular):
    """P10 toprağı: gölgelendirici (motorun güneşi kitin güneşine) ve dokular. 3 × 3 atlas yarıya iner (2 × 2 kutu: katman sınırı karışmaz)"""
    from PIL import Image
    import io
    hedef = "%s/%s" % (ORTAK, p)
    s = open(ck + "/zemin3d.gdshader", encoding="utf-8").read()
    for a, b, n in (("vec3 g = LIGHT_COLOR * (ATTENUATION", "vec3 g = LIGHT_COLOR * gunes_carpan * (ATTENUATION", 1),
                    ("uniform float son = 1.0;", "uniform vec3 gunes_carpan = vec3(1.0);\nuniform float cakil_pay = 0.75;      // serpme çakıl öbeğinin üst sınırı (şehirde kısık)\nuniform float son = 1.0;", 1),
                    ("gri * 0.25) * 0.75;", "gri * 0.25) * cakil_pay;", 1)):
        if s.count(a) != n:
            sys.exit("zemin3d.gdshader: beklenen satır değişmiş: %r × %d" % (a, s.count(a)))
        s = s.replace(a, b)
    s = s.replace("shader_type spatial;", "shader_type spatial;\n// Kaynak: mstrbought wip/ist3d-p10 + tools/ist3d/ortak_al.py (elle değiştirilmez)", 1)
    open(hedef + "/zemin3d.gdshader", "w", encoding="utf-8").write(s)
    for f in ("zemin3d_renk.webp", "zemin3d_normal.jpg"):
        r = Image.open(ck + "/" + f)
        r = r.resize((DIZI_BOY * 3, DIZI_BOY * 3), Image.BOX)
        b = io.BytesIO()
        r.save(b, "WEBP", quality=92, method=6, exact=True) if f.endswith("webp") else r.save(b, "JPEG", quality=94, subsampling=0)
        h = "%s/%s" % (hedef, f)
        if not os.path.exists(h) or open(h, "rb").read() != b.getvalue():
            open(h, "wb").write(b.getvalue())
        if not os.path.exists(h + ".import"):
            open(h + ".import", "w").write(DIZI % ("%s/%s" % (p, f)))
        dokular[p + "/" + f] = os.path.getsize(h)
    for f in ("zemin3d_makro_a.webp", "zemin3d_makro_b.webp"):
        doku(ck + "/" + f, p, dokular)


# P12 ailesinin malzemeleri: ad → (gölgelendirici, atlas paketi, atlas)
def p12_malzeme(paket):
    if paket == "p14":
        return {"p14_h": ("p14/p12.gdshader", "p14", "p14_h"), "p14_v": ("p14/p12.gdshader", "p14", "p14_u"),
                "p14_u": ("p14/p12_uzak.gdshader", "p14", "p14_u"), "p14_k": ("p14/p14_delik.gdshader", "p14", "p14_u")}
    d = {"p12_" + h: ("p12/p12.gdshader", "p12", "p12_" + h) for h in "abcd"}
    d["p12_e"] = ("p12/p12_kesik.gdshader", "p12", "p12_d")
    d["p12_h"] = ("p12/p12_kaya.gdshader", "p12", "p12_h")
    for h in "fg":
        d["p12_" + h] = ("p12/p12_uzak.gdshader", "p12", "p12_" + h)
    return d


def git(d, *a, oku=True):
    r = subprocess.run(["git", "-C", d, *a], capture_output=True, text=True)
    if r.returncode:
        sys.exit("git %s: %s" % (" ".join(a), r.stderr.strip()[-400:]))
    return r.stdout.strip()


def cek(ara, paket):
    """Dalın teslim klasörünü çeker; (klasör, kayıt no) döner. Dal yoksa None."""
    d = "%s/%s" % (ara, paket)
    dal = "wip/ist3d-" + paket
    kls = "devir/ist3d/" + paket
    if not os.path.isdir(d + "/.git"):
        os.makedirs(d, exist_ok=True)
        git(d, "init", "-q")
        git(d, "remote", "add", "origin", KAYNAK)
        git(d, "config", "remote.origin.promisor", "true")
        git(d, "config", "remote.origin.partialclonefilter", "blob:none")
        git(d, "sparse-checkout", "set", "--no-cone", "/%s/cikti/" % kls, "/%s/*.md" % kls, "/%s/arac/godot/" % kls)
    r = subprocess.run(["git", "-C", d, "fetch", "-q", "--depth=1", "--filter=blob:none", "origin", dal], capture_output=True, text=True)
    if r.returncode:
        print("  %s: dal yok ya da çekilemedi" % dal)
        return None
    git(d, "checkout", "-q", "--detach", "FETCH_HEAD")
    if not os.path.isdir("%s/%s/cikti" % (d, kls)):
        print("  %s: henüz teslim yok" % dal)
        return None
    return "%s/%s" % (d, kls), git(d, "rev-parse", "--short=8", "HEAD")


def sinif(t):
    """TESLIM.md / durum.md içindeki ADAY ya da KABUL; ikisi de yoksa TESLIM (not var) ya da ARA"""
    m = ""
    for f in ("TESLIM.md", "teslim.md", "durum.md"):
        if os.path.exists(t + "/" + f):
            m += open(t + "/" + f, encoding="utf-8").read()
    for s in ("KABUL", "ADAY"):
        if re.search(r"^\W*%s\b" % s, m, re.M):
            return s
    return "TESLIM" if any(os.path.exists(t + "/" + f) for f in ("TESLIM.md", "teslim.md")) else "ARA"


def golge(kaynak, hedef, paket):
    """Gölgelendiriciyi alır: include yolu ortak klasöre, motorun güneşi kitin güneşine (gunes_carpan; P6 golgelendirici.py ile aynı kural)"""
    s = open(kaynak, encoding="utf-8").read()
    s = s.replace('#include "res://', '#include "res://assets/ist3d/ortak/%s/' % paket)
    if "void light()" in s:
        for a in ("uniform float son = 1.0;", "void light() {\n"):
            if s.count(a) != 1:
                sys.exit("%s: beklenen satır değişmiş: %r × %d" % (kaynak, a, s.count(a)))
        s = s.replace("LIGHT_COLOR", "lc_")
        s = s.replace("uniform float son = 1.0;", "uniform vec3 gunes_carpan = vec3(1.0); uniform float son = 1.0;")
        s = s.replace("void light() {\n", "void light() {\n\tvec3 lc_ = LIGHT_IS_DIRECTIONAL ? LIGHT_COLOR * gunes_carpan : LIGHT_COLOR;\n")
    open(hedef, "w", encoding="utf-8").write("// Kaynak: mstrbought wip/ist3d-%s + tools/ist3d/ortak_al.py (elle değiştirilmez)\n" % paket + s if not s.startswith("shader_type") else s.replace("\n", "\n// Kaynak: mstrbought wip/ist3d-%s + tools/ist3d/ortak_al.py (elle değiştirilmez)\n" % paket, 1))


def doku(kaynak, paket, dokular):
    """Dokuyu bayt bayt kopyalar, .import'unu yazar (var olan .import'un uid'i kalsın diye yalnız yoksa)"""
    ad = os.path.basename(kaynak)
    h = "%s/%s/%s" % (ORTAK, paket, ad)
    if not os.path.exists(h) or open(h, "rb").read() != open(kaynak, "rb").read():
        shutil.copyfile(kaynak, h)
    if not os.path.exists(h + ".import"):
        open(h + ".import", "w").write(IMPORT % ("%s/%s" % (paket, ad)))
    dokular[paket + "/" + ad] = os.path.getsize(h)


def kutular(l):
    """P17'nin carpisma satırları → [x, y, z, en, boy, derinlik, dönüş°] (merkez). Silindir 0,9 yarıçaplı iki çapraz kutu,
    merdiven rampası basamak basamak kutu (yürünür), çokgen kendi zarfı."""
    o = []
    def ek(x0, y0, z0, x1, y1, z1, d=0.0):
        o.append([round(v, 3) for v in ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0, d)])
    for c in l:
        if isinstance(c, list):                               # P15, P16: [x0, y0, z0, x1, y1, z1] ya da ["tür", …]
            if not isinstance(c[0], str):
                ek(*c)
            elif c[0] == "silindir":                          # x, y, z, yarıçap, boy
                for d in (0.0, 45.0):
                    o.append([round(v, 3) for v in (c[1], c[2] + c[5] / 2, c[3], 1.56 * c[4], c[5], 1.56 * c[4], d)])
            elif c[0] == "besik":                             # beşik çatı: üç basamaklı kutu, sırtı son alanın ekseninde
                x0, y0, z0, x1, y1, z1 = c[1:7]
                for i in range(3):
                    a, h = i / 3 * 0.5, (y1 - y0) / 3
                    kx, kz = (0, a * (z1 - z0)) if c[7] == "x" else (a * (x1 - x0), 0)
                    ek(x0 + kx, y0 + i * h, z0 + kz, x1 - kx, y0 + (i + 1) * h, z1 - kz)
            elif c[0] == "merdiven":                          # x, y, z, yön x, yön z, en, basamak, rıht, basış
                x, y, z, dx, dz, w, n, rh, bs = c[1:10]
                for i in range(int(n)):
                    t, h = (i + 0.5) * bs, (i + 1) * rh
                    o.append([round(v, 3) for v in (x + dx * t, y + h / 2, z + dz * t, bs + 0.02, h, w, -math.degrees(math.atan2(dz, dx)))])
            else:
                sys.exit("carpisma türü bilinmiyor: %r" % c[0])
            continue
        if "kutu" in c:
            ek(*c["kutu"], d=float(c.get("aci", 0.0)))
        elif "silindir" in c:
            s = c["silindir"]
            y = s[3:5] if len(s) >= 5 else c.get("y", [0.0, 1.0])
            r = s[2] * 0.78
            for d in (0.0, 45.0):
                o.append([round(v, 3) for v in (s[0], (y[0] + y[1]) / 2, s[1], 2 * r, y[1] - y[0], 2 * r, d)])
        elif "rampa" in c:
            pt, w = c["rampa"], float(c.get("en", 1.8))
            if not isinstance(pt[0], list):                   # düz yazım: [x0, y0, z0, x1, y1, z1], çıkış uzun kenar boyunca
                x0, y0, z0, x1, y1, z1 = pt
                if abs(z1 - z0) > abs(x1 - x0):
                    pt, w = [[(x0 + x1) / 2, y0, z0], [(x0 + x1) / 2, y1, z1]], abs(x1 - x0)
                else:
                    pt, w = [[x0, y0, (z0 + z1) / 2], [x1, y1, (z0 + z1) / 2]], abs(z1 - z0)
            n, h = int(c.get("basamak", math.ceil(abs(pt[-1][1] - pt[0][1]) / 0.28))), sum(abs(q[1] - r[1]) for q, r in zip(pt, pt[1:]))
            for a, b in zip(pt, pt[1:]):                      # ara sahanlıklı merdiven: her kol kendi payı kadar basamak
                if a[1] < b[1]:
                    a, b = b, a                               # a üst uç
                m = max(1, round(n * (a[1] - b[1]) / max(h, 0.01)))
                dx, dz, dip = b[0] - a[0], b[2] - a[2], min(q[1] for q in pt)
                for i in range(m):
                    t, y = (i + 0.5) / m, a[1] - (a[1] - b[1]) * i / m
                    if y - dip > 0.02:
                        o.append([round(v, 3) for v in (a[0] + dx * t, (y + dip) / 2, a[2] + dz * t, math.hypot(dx, dz) / m + 0.02, y - dip, w, -math.degrees(math.atan2(dz, dx)))])
        elif "cokgen" in c:
            p, y = c["cokgen"], c.get("y", [0.0, 3.0])
            ek(min(q[0] for q in p), y[0], min(q[1] for q in p), max(q[0] for q in p), y[1], max(q[1] for q in p))
    return o


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ara", required=True)
    ap.add_argument("--paket", default=",".join(PAKET))
    ap.add_argument("--parca", default="")
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    ap.add_argument("--yalniz-liste", action="store_true")
    a = ap.parse_args()
    ara = os.path.abspath(a.ara)
    os.makedirs(ara, exist_ok=True)
    istenen = set(filter(None, a.parca.split(",")))
    sj = ORTAK + "/surum.json"
    S = json.load(open(sj, encoding="utf-8")) if os.path.exists(sj) else {"surum": 1, "paket": {}, "malzeme": {}, "doku": {}}
    S["ayar"] = {"ag": "ArrayMesh; .res/.scn FLAG_COMPRESS (zstd); öznitelik 16 bit yalnız hata payı içindeyse (sikisik), köşe rengi 8 bit",
                 "lod": "motor üretimi kapalı", "doku": "VRAM (S3TC; renk BC1/BC3, nrk BC3), mip açık, normal_map=2 (kapalı), detect_3d=0"}
    plan, bilgi = [], {}
    for p in a.paket.split(","):
        c = cek(ara, p)
        if c is None:
            continue
        t, kayit = c
        ck = t + "/cikti"
        aile = PAKET[p]["aile"]
        pj = {}
        if os.path.exists(ck + "/parcalar.json"):
            pj = json.load(open(ck + "/parcalar.json", encoding="utf-8"))
            if isinstance(pj, dict) and isinstance(pj.get("parca"), list):      # P17: {"parca": [...]}
                pj = pj["parca"]
                for x in pj:
                    c = x.get("carpisma")
                    if isinstance(c, list):
                        x["carp"] = kutular(c)
                    elif isinstance(c, str) and c.startswith("yok"):      # yürünür ya da yalnız görüntü: parça kutusuna da düşülmez
                        x["carpsiz"] = True
            if isinstance(pj, list):
                pj = {x["ad"]: x for x in pj if "ad" in x}
        if aile == "zemin":
            print("%s %s %s: arazi gölgelendiricisi" % (p, kayit, sinif(t)))
            if not a.yalniz_liste:
                os.makedirs("%s/%s" % (ORTAK, p), exist_ok=True)
                zemin_al(ck, p, S["doku"])
                S["paket"].setdefault(p, {"parca": {}}).update({"dal": "wip/ist3d-" + p, "kayit": kayit, "sinif": sinif(t)})
                json.dump(S, open(sj, "w", encoding="utf-8"), ensure_ascii=False, indent=1, sort_keys=True)
            continue
        alev = json.load(open(ck + "/alev.json", encoding="utf-8")) if os.path.exists(ck + "/alev.json") else {}
        if aile == "ist3d":
            adlar = sorted({re.sub(r"_(k\d|g)\.i3d$", "", f) for f in os.listdir(ck) if f.endswith(".i3d")})
        else:
            adlar = sorted(f[:-4] for f in os.listdir(ck) if f.endswith(".glb"))
        sec = [x for x in adlar if (x in istenen if istenen else x not in PAKET[p]["haric"] and not x.startswith(tuple(PAKET[p].get("haric_on", ["\0"])))
               and (not PAKET[p].get("yalniz") or re.match(PAKET[p]["yalniz"], x)))]
        if aile == "bitki" and istenen:
            sec = [x for x in adlar if x in istenen or any(i.startswith(x + "_") for i in istenen)]
        print("%s %s %s: %d parça%s" % (p, kayit, sinif(t), len(sec), " → " + " ".join(sec) if a.yalniz_liste else ""))
        if a.yalniz_liste or not sec:
            continue
        hedef = "%s/%s" % (ORTAK, p)
        os.makedirs(hedef, exist_ok=True)
        pk = S["paket"].setdefault(p, {"parca": {}})
        pk.update({"dal": "wip/ist3d-" + p, "kayit": kayit, "sinif": sinif(t)})
        for x in sec:
            k = pj.get(x, {})
            bilgi[(p, x)] = (aile, k, alev.get(x), kayit)
            q = {"aile": aile, "ad": x, "hedef": hedef, "paket": p, "ayak_izi": k.get("ayak_izi", [])}
            if aile == "ist3d":
                q["kaynak"] = {n: "%s/%s_%s.i3d" % (ck, x, n) for n in ("k0", "k1", "k2", "g") if os.path.exists("%s/%s_%s.i3d" % (ck, x, n))}
            else:
                q["kaynak"] = {"glb": "%s/%s.glb" % (ck, x)}
            plan.append(q)
        g = t + "/arac/godot/"
        if p in ("p12", "p14"):
            for f in (["p12.gdshaderinc", "p12.gdshader", "p12_uzak.gdshader"] + (["p12_kesik.gdshader", "p12_kaya.gdshader"] if p == "p12" else ["p14_delik.gdshader", "p14_golge.gdshader"])):
                golge(g + f, hedef + "/" + f, p)
            for f in sorted(os.listdir(ck)):
                if f.endswith(".webp"):
                    doku(ck + "/" + f, p, S["doku"])
            for ad, (gd, ap_, at) in p12_malzeme(p).items():
                m = {"golgelendirici": gd, "doku": {"renk": "%s/%s_renk.webp" % (ap_, at), "nrk": "%s/%s_nrk.webp" % (ap_, at), "leke": "p12/p12_leke.webp"}}
                if gd.endswith("_uzak.gdshader"):
                    m["doku"]["ince_doku"] = "p12/p12_a_renk.webp"
                S["malzeme"][ad] = m
            if p == "p14":      # temas gölgesi: dokusuz çarpma katmanı (COLOR.r koyuluk); kat 4 = parıltı açıkken
                S["malzeme"]["p14_s"] = {"golgelendirici": "p14/p14_golge.gdshader", "doku": {}}
        elif p == "p11":
            from PIL import Image
            for m_, on in (("esya", "esya"), ("kumas", "kumas")):
                golge(ck + "/ist_%s.gdshader" % m_, hedef + "/ist_%s.gdshader" % m_, p)
                for f in (on + "_renk.jpg", on + "_nrk.png"):       # 2048² → 1024² (dört doku 16 MB yerine 4,2 MB)
                    y = "%s/%s" % (ara, f)
                    Image.open(ck + "/" + f).resize((1024, 1024), Image.BOX).save(y, **({"quality": 94, "subsampling": 0} if f.endswith("jpg") else {}))
                    doku(y, p, S["doku"])
                S["malzeme"]["p11_" + m_] = {"golgelendirici": "p11/ist_%s.gdshader" % m_, "doku": {"renk": "p11/%s_renk.jpg" % on, "nrk": "p11/%s_nrk.png" % on}}
        elif p == "p9":
            golge(ck + "/ist_bitki.gdshader", hedef + "/ist_bitki.gdshader", p)
            for f in ("bitki_renk.jpg", "bitki_nrm.png"):
                doku(ck + "/" + f, p, S["doku"])
            S["malzeme"]["bitki"] = {"golgelendirici": "p9/ist_bitki.gdshader", "doku": {"bitki_renk": "p9/bitki_renk.jpg", "bitki_nrm": "p9/bitki_nrm.png"}}
    if not plan:
        return
    # paket paket çevir: aynı ad iki pakette olabilir
    for p in sorted({q["paket"] for q in plan}):
        alt = [q for q in plan if q["paket"] == p]
        py = "%s/plan_%s.json" % (ara, p)
        json.dump(alt, open(py, "w"))
        r = subprocess.run([a.godot, "--headless", "--path", OYUN, "-s", "tools/ist3d/ortak_cevir.gd", "--", "plan=" + py], capture_output=True, text=True)
        hata = [x for x in (r.stdout + r.stderr).split("\n") if "ORTAKCEVIR" in x or "SCRIPT ERROR" in x or "Parse Error" in x]
        print("\n".join(hata[:12]))
        if not os.path.exists(py + ".cikti"):
            sys.exit("çevirici çıktı vermedi:\n" + (r.stdout + r.stderr)[-1500:])
        C = json.load(open(py + ".cikti"))
        os.remove(py + ".cikti")
        for ad, c in sorted(C.items()):
            anahtar = c.get("glb") or next((x for (pp, x) in bilgi if pp == p and (x == ad or (PAKET[p]["aile"] == "bitki" and ad.startswith(x + "_")))), None)
            aile, k, al, kayit = bilgi[(p, anahtar)]
            ek = {n: c[n] for n in ("alt", "ust", "carp") if n in c}
            if k.get("carpsiz"):
                ek["carpsiz"] = True
            for n in ("alt", "ust", "carp"):                # k0'sız parça (P17'nin çoğu): ölçü kendi parcalar.json'undan
                if n in k and (n not in ek or n == "carp"):
                    ek[n] = k[n]
            for n in ("ayak_izi", "tepe", "su_y", "ates", "konma", "bayrak", "cephe_z", "ust_y"):
                if n in k:
                    ek[n] = k[n]
            if al:
                ek["alev"] = al
            if c.get("ek_dugum"):
                ek["ek_dugum"] = c["ek_dugum"]
            S["paket"][p]["parca"][ad] = {"ad": ad, "aile": aile, "kayit": kayit, "dosya": c["dosya"], "ucgen": {n: int(v) for n, v in c["ucgen"].items()},
                                          "kademe_m": UZAKLIK[aile], "ek": ek, "bayt": sum(os.path.getsize("%s/%s/%s" % (ORTAK, p, f)) for f in c["dosya"].values()),
                                          **({"malzeme": k.get("malzeme", "kit")} if aile == "ist3d" else {"malzeme": "bitki"} if aile == "bitki" else {"malzeme": c["malzeme"]} if aile == "p11" else {})}
        print("%s: %d parça, %.1f MB" % (p, len(C), sum(x["bayt"] for x in S["paket"][p]["parca"].values()) / 1048576))
    json.dump(S, open(sj, "w", encoding="utf-8"), ensure_ascii=False, indent=1, sort_keys=True)
    ag = sum(x["bayt"] for p in S["paket"].values() for x in p["parca"].values())
    print("ORTAKAL parca=%d ag_MB=%.2f doku_MB=%.2f" % (sum(len(p["parca"]) for p in S["paket"].values()), ag / 1048576, sum(S["doku"].values()) / 1048576))


if __name__ == "__main__":
    main()
