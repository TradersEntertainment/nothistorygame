#!/usr/bin/env python3
"""HIZ ince katmanın üretilen yarısı: motorun kendi API dökümünden (--dump-extension-api) yalnız KULLANILAN yerleşik sınıf
yöntemleri, kurucular, işleçler ve genel işlevler. Kullanılanlar kaynaklarda (tools/hiz/src + çeviri çıktısı) aranır.

  python3 tools/hiz/ince/uret.py --api extension_api.json --cikti DİZİN KAYNAK...

Çıktı: ince_yerlesik.hpp / ince_yerlesik.cpp (String, Array, Dictionary, Packed*Array ... + UtilityFunctions), ince_tur.hpp (Variant türleri).
"""
import argparse, json, os, re

SIRA = ["String", "StringName", "NodePath", "RID", "Callable", "Signal", "Dictionary", "Array", "PackedByteArray", "PackedInt32Array", "PackedInt64Array",
        "PackedFloat32Array", "PackedFloat64Array", "PackedStringArray", "PackedVector2Array", "PackedVector3Array", "PackedColorArray", "PackedVector4Array"]
# başvuru sayacının yeri (hiz_sayac.hpp KIP); listede olmayan motora gider
SAYAC = {"Array": 0, "Dictionary": 0, "StringName": 0, "NodePath": 0, "String": 1}
OGE = {"PackedByteArray": "uint8_t", "PackedInt32Array": "int32_t", "PackedInt64Array": "int64_t", "PackedFloat32Array": "float", "PackedFloat64Array": "double",
       "PackedStringArray": "String", "PackedVector2Array": "Vector2", "PackedVector3Array": "Vector3", "PackedColorArray": "Color", "PackedVector4Array": "Vector4"}
DEGER = {"Vector2", "Vector2i", "Rect2", "Rect2i", "Vector3", "Vector3i", "Vector4", "Vector4i", "Plane", "Quaternion", "AABB", "Basis", "Transform3D", "Color"}
SAYI = {"int": "int64_t", "float": "double", "bool": "bool"}
ISLEC = {"==": ("OP_EQUAL", "bool"), "!=": ("OP_NOT_EQUAL", "bool"), "+": ("OP_ADD", None), "<": ("OP_LESS", "bool")}


def yilan(ad):
    return re.sub(r"(?<!^)(?=[A-Z])", "_", ad).lower()


def tur_adi(ad):
    """TYPE_VECTOR3 -> VECTOR3; sınıf adıyla çakışanlar AABB_NO, RID_NO. İşleç adları (OP_...) olduğu gibi"""
    return {"TYPE_MAX": "VARIANT_MAX", "TYPE_AABB": "AABB_NO", "TYPE_RID": "RID_NO"}.get(ad, ad[5:] if ad.startswith("TYPE_") else ad)


class U:
    def __init__(self, api, kullanilan):
        self.api, self.kul = api, kullanilan
        self.h, self.c, self.bag = [], [], []
        self.n = {"m": 0, "k": 0, "o": 0, "f": 0}
        self.v = {re.sub(r"_", "", e["name"][5:]).lower(): tur_adi(e["name"]) for g in api["global_enums"] if g["name"] == "Variant.Type" for e in g["values"]}

    def no(self, t):
        return "Variant::" + self.v[t.lower()]

    def bilinir(self, t):
        return t in SAYI or t in DEGER or t in SIRA or t == "Variant" or t.startswith(("enum::", "typedarray::"))

    def ad(self, t):
        if t.startswith("enum::"):
            return "int64_t"
        if t.startswith("typedarray::"):
            return "Array"
        return SAYI.get(t, t)

    def par(self, t):
        a = self.ad(t)
        return a if a in SAYI.values() else "const %s &" % a

    def yeni(self, k):
        self.n[k] += 1
        return "%s_[%d]" % (k, self.n[k] - 1)

    def varsayilan(self, t, d):
        a = self.ad(t)
        if a in ("int64_t", "double", "bool"):
            return d
        if a == "Variant":
            return "Variant()" if d == "null" else "Variant(%s)" % d
        if a in ("String", "StringName"):
            return a + "(" + d.lstrip("&") + ")" if d not in ('""', '&""') else a + "()"
        if a in DEGER:
            return d if "(" in d else a + "()"
        return a + "()"

    def arg(self, ps):
        """C++ parametreleri -> (hazırlık, dizi)"""
        on, dz = "", []
        for i, t in enumerate(ps):
            if self.ad(t) == "bool":
                on += "GDExtensionBool b%d = p%d; " % (i, i)
                dz.append("&b%d" % i)
            else:
                dz.append("&p%d" % i)
        return on + "const GDExtensionConstTypePtr a[%d] = { %s }; " % (len(dz) + 1, ", ".join(dz + ["nullptr"]))

    def don(self, t):
        a = self.ad(t) if t else "void"
        if a == "void":
            return a, "", "nullptr", ""
        if a == "bool":
            return a, "GDExtensionBool r = 0; ", "&r", " return r;"
        return a, "%s r%s; " % (a, " = 0" if a in ("int64_t", "double") else ""), "&r", " return r;"

    def yontem(self, k, m):
        ps = [x["type"] for x in m.get("arguments", [])]
        if m["is_vararg"] or not all(self.bilinir(t) for t in ps + ([m["return_type"]] if m.get("return_type") else [])):
            return
        y = self.yeni("m")
        self.bag.append('m_[%d] = yontem(%s, "%s", %dLL);' % (self.n["m"] - 1, self.no(k), m["name"], m["hash"]))
        on, r0, rp, r1 = self.don(m.get("return_type"))
        im, imd = [], []
        for i, x in enumerate(m.get("arguments", [])):
            p = "%s%sp%d" % (self.par(x["type"]), "" if self.par(x["type"])[-1] == "&" else " ", i)
            im.append(p)
            imd.append(p + (" = " + self.varsayilan(x["type"], x["default_value"]) if "default_value" in x else ""))
        s = " const" if m["is_const"] and not m["is_static"] else ""
        self.h.append("\t%s%s %s(%s)%s;" % ("static " if m["is_static"] else "", on, m["name"], ", ".join(imd), s))
        self.c.append("%s %s::%s(%s)%s { %s%s%s(%s, a, %s, %d);%s }" % (on, k, m["name"], ", ".join(im), s, self.arg(ps), r0, y,
                      "nullptr" if m["is_static"] else "_native_ptr()", rp, len(ps), r1))

    def sinif(self, k, b, boy):
        h, c, t = self.h, self.c, self.no(k)
        kip = SAYAC.get(k, 2 if k in OGE else None)
        if k == "RID":
            h.append("class RID {\n\tuint64_t id = 0;\n\npublic:\n\tRID() {}\n\tinline RID(const Variant &v);\n\tvoid *_native_ptr() const { return const_cast<uint64_t *>(&id); }\n"
                     "\tint64_t get_id() const { return (int64_t)id; }\n\tbool is_valid() const { return id != 0; }\n\tbool operator==(const RID &r) const { return id == r.id; }\n"
                     "\tbool operator!=(const RID &r) const { return id != r.id; }\n};")
            return
        h.append("class %s {\n\talignas(8) uint8_t opaque[%d]{};\n\tvoid kopya_(const %s &x);\n\tvoid yik_();\n\npublic:\n\tvoid *_native_ptr() const { return const_cast<uint8_t(*)[%d]>(&opaque); }" % (k, boy, k, boy))
        kn = self.yeni("k")
        self.bag.append("k_[%d] = kurucu(%s, 1);" % (self.n["k"] - 1, t))
        y = self.yeni("k")
        self.bag.append("y_[%d] = yikici(%s);" % (self.n["k"] - 1, t))
        y = y.replace("k_", "y_")
        if k in ("Array", "Dictionary"):      # boşu da motorda bir nesnedir
            k0 = self.yeni("k")
            self.bag.append("k_[%d] = kurucu(%s, 0);" % (self.n["k"] - 1, t))
            h.append("\t%s();" % k)
            c.append("%s::%s() { %s(_native_ptr(), nullptr); }" % (k, k, k0))
        else:
            h.append("\t_FORCE_INLINE_ %s() {}" % k)
        if kip is None:
            h.append("\t_FORCE_INLINE_ %s(const %s &x) { kopya_(x); }\n\t_FORCE_INLINE_ ~%s() { yik_(); }" % (k, k, k))
        else:
            h.append("\t_FORCE_INLINE_ %s(const %s &x) { if (unlikely((!hiz_sayac::kopya<%d, %d>(&opaque, &x.opaque)))) kopya_(x); }" % (k, k, kip, boy))
            h.append("\t_FORCE_INLINE_ ~%s() { if (unlikely(!hiz_sayac::yik<%d>(&opaque))) yik_(); }" % (k, kip))
        h.append("\t_FORCE_INLINE_ %s(%s &&x) { std::swap(opaque, x.opaque); }" % (k, k))
        h.append("\t_FORCE_INLINE_ %s &operator=(const %s &x) { %s y(x); std::swap(opaque, y.opaque); return *this; }" % (k, k, k))
        h.append("\t_FORCE_INLINE_ %s &operator=(%s &&x) { std::swap(opaque, x.opaque); return *this; }" % (k, k))
        h.append("\t%s(const Variant &v);" % k)
        c.append("void %s::kopya_(const %s &x) { const GDExtensionConstTypePtr a[1] = { x._native_ptr() }; %s(_native_ptr(), a); }" % (k, k, kn))
        c.append("void %s::yik_() { %s(_native_ptr()); }" % (k, y))
        c.append("%s::%s(const Variant &v) { v_ture(%s)(_native_ptr(), v._native_ptr()); }" % (k, k, t))
        for q in b["constructors"]:
            ps = [x["type"] for x in q.get("arguments", [])]
            if not ps or ps == [k] or not all(self.bilinir(p) for p in ps) or len(ps) > 1:
                continue
            z = self.yeni("k")
            self.bag.append("k_[%d] = kurucu(%s, %d);" % (self.n["k"] - 1, t, q["index"]))
            h.append("\t%s(%s);" % (k, ", ".join("%sp%d" % (self.par(p), i) for i, p in enumerate(ps))))
            c.append("%s::%s(%s) { %s%s(_native_ptr(), a); }" % (k, k, ", ".join("%sp%d" % (self.par(p), i) for i, p in enumerate(ps)), self.arg(ps), z))
        if k in ("String", "StringName", "NodePath"):
            h.append("\t%s(const char *x);" % k)
        if k == "String":
            h.append("\tstatic String utf8(const char *x, int64_t n = -1);\n\t_FORCE_INLINE_ String &operator+=(const String &x) { return *this = *this + x; }")
        if k == "StringName":
            h.append("\t_FORCE_INLINE_ bool operator==(const StringName &x) const { return *reinterpret_cast<void *const *>(&opaque) == *reinterpret_cast<void *const *>(&x.opaque); }\n"
                     "\t_FORCE_INLINE_ bool operator!=(const StringName &x) const { return !(*this == x); }")
        for o in b["operators"]:
            if o["name"] in ISLEC and o.get("right_type") == k and k != "StringName" and not (o["name"] == "<" and k != "String"):
                op, r = ISLEC[o["name"]]
                z = self.yeni("o")
                self.bag.append("o_[%d] = islec(Variant::%s, %s, %s);" % (self.n["o"] - 1, op, t, t))
                r = r or self.ad(o["return_type"])
                h.append("\t%s operator%s(const %s &x) const;" % (r, o["name"], k))
                c.append("%s %s::operator%s(const %s &x) const { %s r%s; %s(_native_ptr(), x._native_ptr(), &r); return r; }" % (
                    r, k, o["name"], k, "GDExtensionBool" if r == "bool" else r, " = 0" if r == "bool" else "", z))
        if k == "Array":
            h.append("\tVariant &operator[](int64_t i);\n\tconst Variant &operator[](int64_t i) const;\n\tvoid set_typed(uint32_t tur, const StringName &sinif, const Variant &betik);")
        if k == "Dictionary":
            h.append("\tVariant &operator[](const Variant &i);\n\tconst Variant &operator[](const Variant &i) const;")
        if k in OGE:
            e = OGE[k]
            h.append("\t_FORCE_INLINE_ const %s *ptr() const { return *reinterpret_cast<%s *const *>(&opaque[8]); }\n\t%s *ptrw_();" % (e, e, e))
            h.append("\t_FORCE_INLINE_ %s *ptrw() { // tek sahipse doğrudan; paylaşılıyorsa motor ayırır\n\t\t%s *d = *reinterpret_cast<%s **>(&opaque[8]);\n"
                     "\t\treturn likely(d && hiz_sayac::acik && *(reinterpret_cast<uint64_t *>(d) - hiz_sayac::COW_SAYAC) == 1) ? d : ptrw_();\n\t}" % (e, e, e))
            h.append("\t_FORCE_INLINE_ const %s &operator[](int64_t i) const { return ptr()[i]; }\n\t_FORCE_INLINE_ %s &operator[](int64_t i) { return ptrw()[i]; }" % (e, e))
            c.append("%s *%s::ptrw_() { return ptr() ? (%s *)internal::gdextension_interface_%s_operator_index(_native_ptr(), 0) : nullptr; }" % (e, k, e, yilan(k)))
        for m in b.get("methods", []):
            if m["name"] in self.kul:
                self.yontem(k, m)
        h.append("};")

    def genel(self, f):
        ps = [x["type"] for x in f.get("arguments", [])]
        t = f.get("return_type")
        y = self.yeni("f")
        self.bag.append('f_[%d] = genel("%s", %dLL);' % (self.n["f"] - 1, f["name"], f["hash"]))
        on, r0, rp, r1 = self.don(t)
        if f["is_vararg"]:
            self.h.append("\ttemplate <class... A>\n\tstatic %s %s(const A &...x) {\n\t\tconst Variant v[sizeof...(A) + 1] = { Variant(x)..., Variant() };\n\t\tconst GDExtensionConstTypePtr *a = nullptr;\n"
                          "\t\tGDExtensionConstTypePtr p[sizeof...(A) + 1];\n\t\tfor (size_t i = 0; i < sizeof...(A) + 1; i++) p[i] = v[i]._native_ptr();\n\t\ta = p;\n\t\t%sic::%s(%s, a, (int)sizeof...(A));\n\t\t%s\n\t}" % (
                              on, f["name"], r0, y, rp, r1.strip()))
            return
        im = ", ".join("%s%sp%d" % (self.par(p), "" if self.par(p)[-1] == "&" else " ", i) for i, p in enumerate(ps))
        self.h.append("\t_FORCE_INLINE_ static %s %s(%s) { %s%sic::%s(%s, a, %d);%s }" % (on, f["name"], im, self.arg(ps), r0, y, rp, len(ps), r1))


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--api", required=True)
    a.add_argument("--cikti", required=True)
    a.add_argument("kaynak", nargs="+")
    a = a.parse_args()
    api = json.load(open(a.api, encoding="utf-8"))
    metin = "\n".join(open(k, encoding="utf-8").read() for k in a.kaynak)
    kul = set(re.findall(r"(?:\.|->|::)([a-z_][a-z_0-9]*)\s*\(", metin)) | {"size", "resize", "append"}
    gen = set(re.findall(r"UtilityFunctions::(\w+)", metin))
    bos = "// ÜRETİLDİ: tools/hiz/ince/uret.py (motorun API dökümünden). Elle değiştirme.\n"
    # Variant türleri ve işleçleri
    s = [bos + "#pragma once\n"]
    for g in api["global_enums"]:
        if g["name"] in ("Variant.Type", "Variant.Operator"):
            s.append("enum %s {\n%s};" % (g["name"].split(".")[1], "".join("\t%s = %d,\n" % (tur_adi(e["name"]), e["value"]) for e in g["values"])))
    yaz(a.cikti, "ince_tur.hpp", "\n".join(s) + "\n")
    boy = {x["name"]: x["size"] for y in api["builtin_class_sizes"] if y["build_configuration"] == "float_64" for x in y["sizes"]}
    u = U(api, kul)
    b = {x["name"]: x for x in api["builtin_classes"]}
    for k in SIRA:
        u.sinif(k, b[k], boy[k])
    sh, u.h = u.h, []
    eksik = gen - {f["name"] for f in api["utility_functions"]}
    if eksik:
        raise SystemExit("motorda olmayan genel işlev: " + " ".join(sorted(eksik)))
    for f in api["utility_functions"]:
        if f["name"] in gen:
            u.genel(f)
    # API'nin sürümü: kitaplık başka motorda açılırsa kendini kapatır
    v = api["header"]
    yaz(a.cikti, "ince_yerlesik.hpp", bos + "#pragma once\n// ince_variant.hpp içinden, godot ad alanında\n" + "\n".join("class %s;" % k for k in SIRA) + "\n" + "\n".join(sh) + "\n")
    yaz(a.cikti, "ince_genel.hpp", bos + "#pragma once\n#include \"ince_variant.hpp\"\nnamespace godot {\nnamespace ic {\nextern GDExtensionPtrUtilityFunction f_[];\n}\nstruct UtilityFunctions {\n" + "\n".join(u.h) + "\n};\n} // namespace godot\n")
    p = u.n
    ob = next(x for x in api["classes"] if x["name"] == "Object")
    nt = next(m for m in ob["methods"] if m["name"] == "notification")["hash"]
    yaz(a.cikti, "ince_yerlesik.cpp", bos + "#include \"ince_genel.hpp\"\nnamespace godot {\nnamespace ic {\nGDExtensionPtrBuiltInMethod m_[%d];\nGDExtensionPtrConstructor k_[%d];\nGDExtensionPtrDestructor y_[%d];\n"
        "GDExtensionPtrOperatorEvaluator o_[%d];\nGDExtensionPtrUtilityFunction f_[%d];\nconst int64_t notification_ozeti = %dLL;\nconst uint32_t api_surum[2] = { %d, %d };\n"
        "bool yerlesik_bagla() {\n\tbool ok = true;\n" % (p["m"] + 1, p["k"] + 1, p["k"] + 1, p["o"] + 1, p["f"] + 1, nt, v["version_major"], v["version_minor"])
        + "".join("\t%s\n" % re.sub(r"^(\w)_\[(\d+)\] = (.*);$", r"ok &= (\1_[\2] = \3) != nullptr;", x) for x in sorted(u.bag, key=lambda x: x[0] not in "ky"))      # önce kurucu ve yıkıcılar: aramalar StringName kullanır
        + "\treturn ok;\n}\n} // namespace ic\nusing namespace ic;\n" + "\n".join(u.c) + "\n} // namespace godot\n")
    print("İNCE KATMAN yerleşik yöntem=%d kurucu/yıkıcı=%d işleç=%d genel işlev=%d" % (p["m"], p["k"], p["o"], p["f"]))


def yaz(d, ad, m):
    os.makedirs(d, exist_ok=True)
    y = os.path.join(d, ad)
    if not os.path.exists(y) or open(y, encoding="utf-8").read() != m:
        open(y, "w", encoding="utf-8", newline="\n").write(m)


if __name__ == "__main__":
    main()
