#!/usr/bin/env python3
"""HIZ 44: yerel kitaplığı derler (yayın ve geliştirme). Yalnız standart kütüphane + derleyici ister.

  python3 tools/hiz/derle.py --platform linux|windows|macos --godotcpp DİZİN --uretim URET --cikti DOSYA [--ara DİZİN] [--is N]
  python3 tools/hiz/derle.py --platform ... --ince --api extension_api.json --arayuz DİZİN --uretim URET --cikti DOSYA

--ince: godot-cpp yerine kendi ince katmanımız (tools/hiz/ince). Gereken iki dosyayı motorun kendisi yazar: --dump-extension-api
(extension_api.json) ve --dump-gdextension-interface (gdextension_interface.h; --arayuz onun dizini).
godot-cpp'nin tamamı (950 sınıf) değil, yalnız kullanılan dosyaları derlenir. Hızlı matematik ve çarp-topla birleştirme YOK:
sonuç GDScript yoluyla aynı kalmalı (docs/_kanit_hiz44/GOREV_HIZ44.md, eşdeğerlik kapısı).
"""
import argparse, concurrent.futures as cf, glob, hashlib, os, re, subprocess, sys

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SINIF = ["object", "ref_counted", "os", "main_loop", "class_db_singleton"]      # kendi kodumuzun ve godot-cpp çekirdeğinin başvurduğu sınıflar
ORTAK = "-std=c++17 -O2 -fno-exceptions -fno-math-errno -ffp-contract=off -fno-strict-aliasing -fno-stack-protector -w -DNDEBUG -DGDEXTENSION -DTHREADS_ENABLED"
PLAT = {
    "linux": ("g++", "-fPIC -fvisibility=hidden -fno-plt -fcf-protection=none -fno-stack-clash-protection -DLINUX_ENABLED -DUNIX_ENABLED",
              "-shared -static-libgcc -static-libstdc++ -Wl,--gc-sections -s"),
    # -mno-ms-bitfields gerekmez; pthread/libgcc/libstdc++ içeri alınır: oyunun yanında başka DLL aranmasın
    "windows": ("x86_64-w64-mingw32-g++-posix", "-DWINDOWS_ENABLED -DWIN32_LEAN_AND_MEAN -DNOMINMAX",
                "-shared -static -static-libgcc -static-libstdc++ -Wl,--no-insert-timestamp -s"),
    "macos": ("clang++", "-fPIC -fvisibility=hidden -arch x86_64 -arch arm64 -mmacosx-version-min=10.13 -DMACOS_ENABLED -DUNIX_ENABLED",
              "-dynamiclib -arch x86_64 -arch arm64 -mmacosx-version-min=10.13 -Wl,-dead_strip"),
}


# sayaç yeri: hiz_sayac.hpp'deki KIP
SAYAC = {"Array": 0, "Dictionary": 0, "StringName": 0, "String": 1, "PackedByteArray": 2, "PackedInt32Array": 2, "PackedInt64Array": 2,
         "PackedFloat32Array": 2, "PackedFloat64Array": 2, "PackedStringArray": 2, "PackedVector2Array": 2, "PackedVector3Array": 2,
         "PackedColorArray": 2, "PackedVector4Array": 2}


def yaz_degisen(yol, metin):
    if not os.path.exists(yol) or open(yol, encoding="utf-8").read() != metin:
        os.makedirs(os.path.dirname(yol), exist_ok=True)
        open(yol, "w", encoding="utf-8").write(metin)


def bir(kalip, yeni, metin, ad):
    metin, n = re.subn(kalip, lambda m: yeni, metin)
    if n != 1:
        sys.exit("godot-cpp yaması tutmadı: %s (%d kez)" % (ad, n))
    return metin


def yamala(g, d):
    """godot-cpp'nin değer türlerinde kopya / yıkım / atama satır içine (hiz_sayac.hpp); özgün hâlleri yavaş yol olarak kalır"""
    kay = {}
    for k, kip in SAYAC.items():
        ad = "".join("_" + c.lower() if c.isupper() else c for c in k)[1:].replace("int32_", "int32_")
        h = open(g + "/gen/include/godot_cpp/variant/%s.hpp" % ad, encoding="utf-8").read()
        c = open(g + "/gen/src/variant/%s.cpp" % ad, encoding="utf-8").read()
        h = bir(r"\t%s\(const %s &p_from\);" % (k, k), "\tvoid _hiz_kopya(const %s &p_from);\n\tvoid _hiz_yik();\n"
                "\t_FORCE_INLINE_ %s(const %s &p_from) { if (unlikely((!hiz_sayac::kopya<%d, sizeof(opaque)>(&opaque, &p_from.opaque)))) _hiz_kopya(p_from); }" % (k, k, k, kip), h, k)
        h = bir(r"\t%s\(%s &&p_other\);" % (k, k), "\t_FORCE_INLINE_ %s(%s &&p_other) { std::swap(opaque, p_other.opaque); }" % (k, k), h, k)
        h = bir(r"\t~%s\(\);" % k, "\t_FORCE_INLINE_ ~%s() { if (unlikely(!hiz_sayac::yik<%d>(&opaque))) _hiz_yik(); }" % (k, kip), h, k)
        h = bir(r"\t%s &operator=\(const %s &p_other\);" % (k, k), "\t_FORCE_INLINE_ %s &operator=(const %s &p_other) {\n\t\t%s y(p_other);\n"
                "\t\tstd::swap(opaque, y.opaque);\n\t\treturn *this;\n\t}" % (k, k, k), h, k)
        h = bir(r"\t%s &operator=\(%s &&p_other\);" % (k, k), "\t_FORCE_INLINE_ %s &operator=(%s &&p_other) { std::swap(opaque, p_other.opaque); return *this; }" % (k, k), h, k)
        h = h.replace("namespace godot {", "#include <utility>\n#include \"hiz_sayac.hpp\"\nnamespace godot {", 1)
        c = bir(r"%s::%s\(const %s &p_from\) \{" % (k, k, k), "void %s::_hiz_kopya(const %s &p_from) {" % (k, k), c, k)
        c = bir(r"%s::~%s\(\) \{" % (k, k), "void %s::_hiz_yik() {" % k, c, k)
        for kal in (r"%s::%s\(%s &&p_other\) \{.*?\n\}\n", r"%s &%s::operator=\(const %s &p_other\) \{.*?\n\}\n", r"%s &%s::operator=\(%s &&p_other\) \{.*?\n\}\n"):
            c = bir("(?s)" + kal % (k, k, k), "", c, k)
        kay["include/godot_cpp/variant/%s.hpp" % ad], kay["src/%s.cpp" % ad] = h, c
    h = open(g + "/include/godot_cpp/variant/variant.hpp", encoding="utf-8").read()
    c = open(g + "/src/variant/variant.cpp", encoding="utf-8").read()
    h = bir(r"\tVariant\(\);", "\t_FORCE_INLINE_ Variant() {}", h, "Variant")      # opaque{0}: NIL
    c = bir(r"(?s)Variant::Variant\(\) \{.*?\n\}\n", "", c, "Variant")
    h = bir(r"\tVariant\(const Variant &other\);", "\tvoid _hiz_kopya(const Variant &other);\n\tvoid _hiz_yik();\n"
            "\t_FORCE_INLINE_ Variant(const Variant &other) { if (unlikely(!hiz_sayac::v_kopya(&opaque, &other.opaque))) _hiz_kopya(other); }", h, "Variant")
    h = bir(r"\tVariant\(Variant &&other\);", "\t_FORCE_INLINE_ Variant(Variant &&other) { std::swap(opaque, other.opaque); }", h, "Variant")
    h = bir(r"\t~Variant\(\);", "\t_FORCE_INLINE_ ~Variant() { if (unlikely(!hiz_sayac::v_yik(&opaque))) _hiz_yik(); }", h, "Variant")
    h = bir(r"\tVariant &operator=\(const Variant &other\);", "\t_FORCE_INLINE_ Variant &operator=(const Variant &other) {\n\t\tVariant y(other);\n"
            "\t\tstd::swap(opaque, y.opaque);\n\t\treturn *this;\n\t}", h, "Variant")
    h = bir(r"\tVariant &operator=\(Variant &&other\);", "\t_FORCE_INLINE_ Variant &operator=(Variant &&other) { std::swap(opaque, other.opaque); return *this; }", h, "Variant")
    h = h.replace("namespace godot {", "#include <utility>\n#include \"hiz_sayac.hpp\"\nnamespace godot {", 1)
    c = bir(r"Variant::Variant\(const Variant &other\) \{", "void Variant::_hiz_kopya(const Variant &other) {", c, "Variant")
    c = bir(r"Variant::~Variant\(\) \{", "void Variant::_hiz_yik() {", c, "Variant")
    for kal in (r"Variant::Variant\(Variant &&other\) \{.*?\n\}\n", r"Variant &Variant::operator=\(const Variant &other\) \{.*?\n\}\n", r"Variant &Variant::operator=\(Variant &&other\) \{.*?\n\}\n"):
        c = bir("(?s)" + kal, "", c, "Variant")
    kay["include/godot_cpp/variant/variant.hpp"], kay["src/variant.cpp"] = h, c
    for y, m in kay.items():
        yaz_degisen(os.path.join(d, y), m)
    return {os.path.basename(y): os.path.join(d, y) for y in kay if y.startswith("src/")}


def godotcpp_kaynak(g, u, ara):
    """godot-cpp'den derlenecek dosyalar, başlık yolları, özetlenen başlıklar"""
    kut = sorted(glob.glob(g + "/src/core/*.cpp")) + sorted(glob.glob(g + "/src/variant/*.cpp")) + sorted(glob.glob(g + "/gen/src/variant/*.cpp"))
    kut += [g + "/src/godot.cpp", g + "/src/classes/wrapped.cpp", g + "/src/classes/editor_plugin_registration.cpp"]
    kut += [g + "/gen/src/classes/%s.cpp" % s for s in SINIF]
    yama = yamala(g, os.path.join(ara, "yama"))
    kut = [yama.get(os.path.basename(k), k) if "/variant/" in k else k for k in kut]
    ic = ["-I" + x for x in (os.path.join(ara, "yama", "include"), os.path.join(KOK, "tools/hiz/src"), u, g + "/gdextension", g + "/include", g + "/gen/include")]
    bas = glob.glob(os.path.join(ara, "yama/include/godot_cpp/variant/*.hpp")) + glob.glob(os.path.join(KOK, "tools/hiz/src/*.hpp")) + glob.glob(os.path.join(u, "*.hpp"))
    return kut, ic, bas


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--platform", required=True, choices=PLAT)
    a.add_argument("--godotcpp")
    a.add_argument("--ince", action="store_true")
    a.add_argument("--api")
    a.add_argument("--arayuz")
    a.add_argument("--uretim", required=True)
    a.add_argument("--cikti", required=True)
    a.add_argument("--ara")
    a.add_argument("--is", dest="kac", type=int, default=os.cpu_count())
    a.add_argument("--cxx")
    a.add_argument("--ek", default="")
    a.add_argument("--artimli", action="store_true", help="değişmeyen kendi dosyalarını yeniden derleme (geliştirme)")
    a = a.parse_args()
    if not (a.ince and a.api and a.arayuz) and not a.godotcpp:
        sys.exit("--godotcpp DİZİN ya da --ince --api DOSYA --arayuz DİZİN gerek")
    g, u = a.godotcpp and os.path.abspath(a.godotcpp), os.path.abspath(a.uretim)
    if not a.ince and not os.path.isdir(os.path.join(g, "gen", "include")):
        sys.path.insert(0, g)
        import binding_generator
        binding_generator.generate_bindings(os.path.join(g, "gdextension", "extension_api.json"), True, "64", "single", g)
    cxx, bay, bag = PLAT[a.platform]
    cxx = a.cxx or os.environ.get("CXX") or cxx
    ara = a.ara or os.path.join(os.path.dirname(os.path.abspath(a.cikti)), "ara_" + a.platform)
    os.makedirs(ara, exist_ok=True)
    kay = sorted(glob.glob(os.path.join(KOK, "tools/hiz/src/*.cpp"))) + sorted(glob.glob(os.path.join(u, "*.cpp")))
    if a.ince:
        inc, yer = os.path.join(KOK, "tools/hiz/ince"), os.path.join(ara, "ince")
        s = subprocess.run([sys.executable, "-X", "utf8", os.path.join(inc, "uret.py"), "--api", a.api, "--cikti", yer] + kay
                           + sorted(glob.glob(os.path.join(KOK, "tools/hiz/src/*.hpp"))) + sorted(glob.glob(os.path.join(u, "*.hpp"))))
        if s.returncode:
            sys.exit("ince katman üretilemedi")
        kut = sorted(glob.glob(inc + "/*.cpp")) + [os.path.join(yer, "ince_yerlesik.cpp")]
        ic = ["-I" + x for x in (inc + "/include", yer, os.path.join(KOK, "tools/hiz/src"), u, os.path.abspath(a.arayuz))]
        bas = glob.glob(inc + "/include/**/*.hpp", recursive=True) + glob.glob(yer + "/*.hpp") + glob.glob(os.path.join(KOK, "tools/hiz/src/*.hpp")) + glob.glob(os.path.join(u, "*.hpp"))
        bas.append(os.path.join(a.arayuz, "gdextension_interface.h"))
    else:
        kut, ic, bas = godotcpp_kaynak(g, u, ara)
    bayrak = ORTAK.split() + bay.split() + a.ek.split()

    def ozet(d):
        return hashlib.sha256(open(d, "rb").read()).hexdigest()
    ozd = {x: ozet(x) for x in bas}

    def tek(k):
        # godot-cpp'de aynı adlı dosyalar var (core/object, classes/object): dizin adı da girer
        o = os.path.join(ara, ("k_" + os.path.basename(os.path.dirname(k)) + "_" if k in kut else "h_") + os.path.basename(k)[:-4] + ".o")
        # içerik özetiyle: tarihe bakmak yanıltıyor (nesne, kaynak yeniden üretilirken derlenmiş olabilir)
        gor = [x for x in bas if a.ince and "uretilen" not in os.path.basename(x) or k not in kut or x.endswith("hiz_sayac.hpp") or "/yama/" in x]
        oz = hashlib.sha256(" ".join([cxx] + bayrak + [ozd[x] for x in gor] + [ozet(k)]).encode()).hexdigest()
        if os.path.exists(o) and (k in kut or a.artimli) and os.path.exists(o + ".oz") and open(o + ".oz").read() == oz:
            return o, ""
        if os.path.exists(o + ".oz"):
            os.remove(o + ".oz")
        s = subprocess.run([cxx] + bayrak + ic + ["-c", k, "-o", o + ".tmp"], capture_output=True, text=True)
        if s.returncode:
            return None, k + "\n" + s.stderr[-3000:]
        os.replace(o + ".tmp", o)
        open(o + ".oz", "w").write(oz)
        return o, ""

    # büyükten küçüğe: en uzun dosya sona kalmasın
    is_ = sorted(kay + kut, key=lambda k: -os.path.getsize(k))
    with cf.ThreadPoolExecutor(a.kac) as h:
        son = list(h.map(tek, is_))
    hata = [m for o, m in son if o is None]
    if hata:
        sys.exit("\n".join(hata))
    s = subprocess.run([cxx] + a.ek.split() + ["-o", a.cikti] + [o for o, _ in son] + [b for b in bag.split() if b != "-s" or "-g" not in a.ek], capture_output=True, text=True)
    if s.returncode:
        sys.exit("bağlama:\n" + s.stderr[-6000:])
    print("%s %d bayt" % (a.cikti, os.path.getsize(a.cikti)))


if __name__ == "__main__":
    main()
