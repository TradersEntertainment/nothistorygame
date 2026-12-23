#!/usr/bin/env python3
"""HIZ 44: yerel kitaplığı derler (yayın ve geliştirme). Yalnız standart kütüphane + derleyici ister.

  python3 tools/hiz/derle.py --platform linux|windows|macos --godotcpp DİZİN --uretim URET --cikti DOSYA [--ara DİZİN] [--is N]

godot-cpp'nin tamamı (950 sınıf) değil, yalnız kullanılan dosyaları derlenir. Hızlı matematik ve çarp-topla birleştirme YOK:
sonuç GDScript yoluyla aynı kalmalı (docs/_kanit_hiz44/GOREV_HIZ44.md, eşdeğerlik kapısı).
"""
import argparse, concurrent.futures as cf, glob, os, subprocess, sys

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


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--platform", required=True, choices=PLAT)
    a.add_argument("--godotcpp", required=True)
    a.add_argument("--uretim", required=True)
    a.add_argument("--cikti", required=True)
    a.add_argument("--ara")
    a.add_argument("--is", dest="kac", type=int, default=os.cpu_count())
    a.add_argument("--cxx")
    a.add_argument("--ek", default="")
    a.add_argument("--artimli", action="store_true", help="değişmeyen kendi dosyalarını yeniden derleme (geliştirme)")
    a = a.parse_args()
    g, u = os.path.abspath(a.godotcpp), os.path.abspath(a.uretim)
    if not os.path.isdir(os.path.join(g, "gen", "include")):
        sys.path.insert(0, g)
        import binding_generator
        binding_generator.generate_bindings(os.path.join(g, "gdextension", "extension_api.json"), True, "64", "single", g)
    cxx, bay, bag = PLAT[a.platform]
    cxx = a.cxx or os.environ.get("CXX") or cxx
    ara = a.ara or os.path.join(os.path.dirname(os.path.abspath(a.cikti)), "ara_" + a.platform)
    os.makedirs(ara, exist_ok=True)
    kay = sorted(glob.glob(os.path.join(KOK, "tools/hiz/src/*.cpp"))) + sorted(glob.glob(os.path.join(u, "*.cpp")))
    kut = sorted(glob.glob(g + "/src/core/*.cpp")) + sorted(glob.glob(g + "/src/variant/*.cpp")) + sorted(glob.glob(g + "/gen/src/variant/*.cpp"))
    kut += [g + "/src/godot.cpp", g + "/src/classes/wrapped.cpp", g + "/src/classes/editor_plugin_registration.cpp"]
    kut += [g + "/gen/src/classes/%s.cpp" % s for s in SINIF]
    ic = ["-I" + x for x in (os.path.join(KOK, "tools/hiz/src"), u, g + "/gdextension", g + "/include", g + "/gen/include")]
    bas = glob.glob(os.path.join(KOK, "tools/hiz/src/*.hpp")) + glob.glob(os.path.join(u, "*.hpp"))
    bayrak = ORTAK.split() + bay.split() + a.ek.split()

    def tek(k):
        # godot-cpp'de aynı adlı dosyalar var (core/object, classes/object): dizin adı da girer
        o = os.path.join(ara, ("k_" + os.path.basename(os.path.dirname(k)) + "_" if k in kut else "h_") + os.path.basename(k)[:-4] + ".o")
        if os.path.exists(o) and (k in kut or a.artimli and os.path.getmtime(o) > max(os.path.getmtime(x) for x in [k] + bas)):
            return o, ""
        s = subprocess.run([cxx] + bayrak + ic + ["-c", k, "-o", o + ".tmp"], capture_output=True, text=True)
        if s.returncode:
            return None, k + "\n" + s.stderr[-3000:]
        os.replace(o + ".tmp", o)
        return o, ""

    # büyükten küçüğe: en uzun dosya sona kalmasın
    is_ = sorted(kay + kut, key=lambda k: -os.path.getsize(k))
    with cf.ThreadPoolExecutor(a.kac) as h:
        son = list(h.map(tek, is_))
    hata = [m for o, m in son if o is None]
    if hata:
        sys.exit("\n".join(hata))
    s = subprocess.run([cxx] + a.ek.split() + ["-o", a.cikti] + [o for o, _ in son] + bag.split(), capture_output=True, text=True)
    if s.returncode:
        sys.exit("bağlama:\n" + s.stderr[-6000:])
    print("%s %d bayt" % (a.cikti, os.path.getsize(a.cikti)))


if __name__ == "__main__":
    main()
