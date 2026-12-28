#!/usr/bin/env python3
"""HIZ 44: GDScript → C++ çeviricisi.

`tools/hiz/liste.txt` içindeki sıcak işlevleri GDScript kaynağından okur, türlerini çıkarır ve aynı işi yapan C++ üretir.
Kaynak tek kalır (GDScript). Çevrilemeyen işlev hata değildir: yerel kod onu GDScript'te çağırır.

  python3 tools/hiz/cevir.py --api .../extension_api.json --sabit sabit.json --cikti klasör [--ayrinti]
"""
import argparse
import hashlib
import json
import os
import re
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ayristir  # noqa: E402

KOK = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))


class Olmaz(Exception):
    pass


class X:
    """derlenmiş ifade: c kod, t tür, s saf (yan etkisiz), k sabit (derleme anında), g: türü bilinen yere doğrudan üreten işlev"""
    __slots__ = ("c", "t", "s", "k", "g")

    def __init__(self, c, t, s=True, k=False, g=None):
        self.c, self.t, self.s, self.k, self.g = c, t, s, k, g


DEGER = {"Vector2", "Vector2i", "Vector3", "Vector3i", "Vector4", "Vector4i", "Quaternion", "Basis", "Transform3D", "Transform2D", "AABB", "Plane",
         "Color", "Rect2", "Rect2i", "Projection"}
SAYI = {"int", "float", "bool"}
CT = {"bool": "bool", "int": "int64_t", "float": "double", "void": "void"}
PACKED = {"PackedByteArray": "int", "PackedInt32Array": "int", "PackedInt64Array": "int", "PackedFloat32Array": "float", "PackedFloat64Array": "float",
          "PackedStringArray": "String", "PackedVector2Array": "Vector2", "PackedVector3Array": "Vector3", "PackedColorArray": "Color",
          "PackedVector4Array": "Vector4"}
OPNO = {"==": 0, "!=": 1, "<": 2, "<=": 3, ">": 4, ">=": 5, "+": 6, "-": 7, "*": 8, "/": 9, "%": 12, "**": 13, "<<": 14, ">>": 15, "&": 16, "|": 17,
        "^": 18, "ic": 24}
TIPNO = {"bool": 1, "int": 2, "float": 3, "String": 4, "Vector2": 5, "Vector2i": 6, "Rect2": 7, "Rect2i": 8, "Vector3": 9, "Vector3i": 10,
         "Transform2D": 11, "Vector4": 12, "Vector4i": 13, "Plane": 14, "Quaternion": 15, "AABB": 16, "Basis": 17, "Transform3D": 18, "Projection": 19,
         "Color": 20, "StringName": 21, "NodePath": 22, "RID": 23, "Object": 24, "Callable": 25, "Signal": 26, "Dictionary": 27, "Array": 28,
         "PackedByteArray": 29, "PackedInt32Array": 30, "PackedInt64Array": 31, "PackedFloat32Array": 32, "PackedFloat64Array": 33,
         "PackedStringArray": 34, "PackedVector2Array": 35, "PackedVector3Array": 36, "PackedColorArray": 37, "PackedVector4Array": 38}

def cad(a):
    return re.sub(r"\W", "_", a)


def cdize(s):
    c = ['"']
    b = s.encode("utf-8")
    for x in b:
        if x in (34, 92):
            c.append("\\" + chr(x))
        elif 32 <= x < 127:
            c.append(chr(x))
        else:
            c.append("\\%03o" % x)
    return "".join(c) + '"'


def cfloat(d):
    if d != d:
        return "((double)NAN)"
    if d in (float("inf"), float("-inf")):
        return "((double)INFINITY)" if d > 0 else "(-(double)INFINITY)"
    r = repr(float(d))
    if "e" not in r and "." not in r:
        r += ".0"
    return r if d >= 0 else "(%s)" % r


def real(d):
    """float32 bileşen"""
    if d != d or d in (float("inf"), float("-inf")):
        return "(real_t)" + cfloat(d)
    return "(real_t)(%s)" % float(d).hex()


class Api:
    def __init__(self, yol):
        d = json.load(open(yol))
        self.sinif = {c["name"]: c for c in d["classes"]}
        for c in self.sinif.values():
            c["_m"] = {m["name"]: m for m in c.get("methods", [])}
            c["_p"] = {p["name"]: p for p in c.get("properties", [])}
            c["_s"] = {k["name"]: k["value"] for k in c.get("constants", [])}
            for e in c.get("enums", []):
                for v in e["values"]:
                    c["_s"][v["name"]] = v["value"]
            c["_e"] = {e["name"] for e in c.get("enums", [])}
        self.yerlesik = {c["name"]: c for c in d["builtin_classes"]}
        self.op = {}
        for c in self.yerlesik.values():
            c["_m"] = {m["name"]: m for m in c.get("methods", [])}
            c["_u"] = {m["name"]: m["type"] for m in c.get("members", [])}
            c["_s"] = {k["name"]: k for k in c.get("constants", [])}
            for o in c.get("operators", []):
                self.op[(c["name"], o["name"], o.get("right_type"))] = o["return_type"]
        self.islev = {f["name"]: f for f in d["utility_functions"]}
        self.tekil = {s["name"]: s["type"] for s in d["singletons"]}
        self.gsabit = {}
        for e in d["global_enums"]:
            for v in e["values"]:
                self.gsabit[v["name"]] = v["value"]
        self.genum = {e["name"] for e in d["global_enums"]}

    def ata(self, a):
        while a:
            yield a
            a = self.sinif.get(a, {}).get("inherits")

    def metot(self, s, ad):
        for a in self.ata(s):
            m = self.sinif[a]["_m"].get(ad)
            if m:
                return a, m
        return None, None

    def ozellik(self, s, ad):
        for a in self.ata(s):
            m = self.sinif[a]["_p"].get(ad)
            if m:
                return a, m
        return None, None

    def ssabit(self, s, ad):
        for a in self.ata(s):
            if ad in self.sinif[a]["_s"]:
                return self.sinif[a]["_s"][ad]
        return None

    def sayili(self, s):
        return s in self.sinif and self.sinif[s]["is_refcounted"]

    def tur(self, t):
        if t is None:
            return "void"
        if t.startswith("enum::") or t.startswith("bitfield::"):
            return "int"
        if t.startswith("typedarray::"):
            return "Array"
        if t.startswith("typeddictionary::"):
            return "Dictionary"
        if t in self.sinif:
            return "o:" + t
        if "," in t:
            return "o:Resource"
        return t


def dosyasi(yol):
    """iç sınıfın yolu `res://a.gd|Ad`: kaynağı dış betiğin dosyasıdır"""
    return yol.split("|")[0]


def ozet(yol):
    """satır sonundan (autocrlf) bağımsız md5; hiz.gd aynısını hesaplar"""
    return hashlib.md5(open(os.path.join(KOK, yol[6:]), "rb").read().replace(b"\r", b"")).hexdigest()


class Betik:
    """dis: iç sınıfsa (`class Ad:`) içinde durduğu betik. İç sınıf da bağımsız betik gibidir: kendi üye dizisi, işlevleri, aynası"""
    def __init__(self, ana, yol, dis=None):
        self.ana, self.yol, self.dis = ana, yol, dis
        self.icad = yol.rsplit("|", 1)[1] if dis else None
        self.d = dis.d["ic"][self.icad] if dis else ayristir.dosya(os.path.join(KOK, yol[6:]))
        self.ad = dis.ad + "_" + cad(self.icad) if dis else cad(os.path.basename(yol)[:-3])
        self.no = 0
        self.kul_uye, self.kul_st, self.kul_sb = {}, {}, {}      # ad -> tür
        e = self.d["extends"]
        self.ust = None
        if e.startswith("res://"):
            self.ust = ana.betik(e)
        elif e in ana.siniflar:
            self.ust = ana.betik(ana.siniflar[e])
        elif dis:
            t = ana.tur(e, dis)
            self.ust, e = (ana.betik(t[2:]), e) if t.startswith("s:") else (None, t[2:])
        self.motor = self.ust.motor if self.ust else e
        self.enum = {}
        for ad, u in self.d["enum"].items():
            if ad[0] == "_":
                self.enum.update(u)
        self.uye_tur, self.sab_tur = {}, {}

    @property
    def t(self):
        return "s:" + self.yol

    def sinifi(self, bolum, ad):
        b = self
        while b:
            if ad in b.d[bolum]:
                return b, b.d[bolum][ad]
            b = b.ust
        if self.dis and bolum in ("const", "svar"):      # iç sınıf dıştakinin sabit ve durağanlarını görür
            return self.dis.sinifi(bolum, ad)
        return None, None

    def ic_sinif(self, ad):
        """bu adla görünen iç sınıf (kendinde, üstlerinde, dışındakilerde)"""
        k = self
        while k:
            b = k
            while b:
                if ad in b.d["ic"]:
                    return self.ana.betik("%s|%s" % (b.yol, ad))
                b = b.ust
            k = k.dis
        return None


class Ana:
    def __init__(self, api, sabit, liste, ipucu):
        self.api, self.sabit, self.ipucu = api, sabit, ipucu
        self.betikler, self.siniflar = {}, {}
        self.oto = {}
        g = open(os.path.join(KOK, "project.godot"), encoding="utf-8").read()
        m = re.search(r"\[autoload\](.*?)(\n\[|\Z)", g, re.S)
        for a, y in re.findall(r'(\w+)="\*?(res://[^"]+)"', m.group(1)):
            self.oto[a] = y
        for kok, dl, dos in os.walk(os.path.join(KOK, "scripts")):
            for f in dos:
                if f.endswith(".gd"):
                    y = os.path.join(kok, f)
                    m = re.search(r"^class_name\s+(\w+)", open(y, encoding="utf-8").read(), re.M)
                    if m:
                        self.siniflar[m.group(1)] = "res://" + os.path.relpath(y, KOK).replace(os.sep, "/")
        self.liste = liste                  # {yol: [işlev...]}
        self.sn, self.vk, self.sk, self.mb, self.tk = {}, {}, {}, {}, {}
        self.da, self.gy = {}, {}      # bir kez kurulan sabit diziler; adı belli get() → betiklerdeki yeri
        self.kul_metot = {}                 # sınama: (tür, metot, argtürleri)
        self.csabit = {}                    # (betik adı, ad) -> tür (çalışma anında yüklenen)
        self.gerekce, self.geri = {}, {}
        self.atanan = None

    def betik(self, yol):
        if yol not in self.betikler:
            b = Betik(self, yol, self.betik(yol.rsplit("|", 1)[0]) if "|" in yol else None)
            for o in self.betikler.values():
                if o.ad == b.ad:
                    b.ad += "_%d" % len(self.betikler)
            b.no = len(self.betikler) + 1
            self.betikler[yol] = b
        return self.betikler[yol]

    def atanmis(self, ad):
        """static var bildiriminden başka bir yerde yazılıyor mu (bütün depo)"""
        if self.atanan is None:
            self.atanan = set()
            for k in ("scripts", "tests", "tools"):
                for kok, dl, dos in os.walk(os.path.join(KOK, k)):
                    for f in dos:
                        if f.endswith(".gd"):
                            s = open(os.path.join(kok, f), encoding="utf-8").read()
                            for m in re.finditer(r"(var\s+)?\b(_?\w+)\s*(?:\[[^\]\n]*\]\s*)?(?:=(?!=)|[-+*/%|&]=)", s):
                                if not m.group(1):
                                    self.atanan.add(m.group(2))
                            for m in re.finditer(r"""\bset\(\s*&?["'](\w+)["']""", s):
                                self.atanan.add(m.group(1))
        return ad in self.atanan

    def cevrilir(self, b, ad):
        return ad in self.liste.get(b.yol, ()) and (b.yol, ad) not in self.gerekce

    # --- tür ---
    def tur(self, a, b):
        """GDScript tür adı → iç tür"""
        if a is None:
            return "Variant"
        if a in ("bool", "int", "float", "String", "StringName", "NodePath", "RID", "Callable", "Signal", "Variant", "void") or a in DEGER or a in PACKED:
            return a
        if a == "Array" or a == "Dictionary":
            return a
        if a.startswith("Array["):
            return "Array[" + self.tur(a[6:-1], b) + "]"
        if a.startswith("Dictionary["):
            return "Dictionary"
        if a in self.siniflar:
            return "s:" + self.betik(self.siniflar[a]).yol
        if a in self.api.sinif:
            return "o:" + a
        if b:
            k, c = b.sinifi("const", a)
            if c:
                t = self.sabit_tur(k, a)
                if t.startswith("S:"):
                    return "s:" + t[2:]
            if a in b.d["enum"]:
                return "int"
            k = b.ic_sinif(a)
            if k:
                return k.t
        if "." in a:
            u, s = a.split(".", 1)
            k = b and (b.sinifi("const", u)[0] or b.ic_sinif(u))
            if k:      # KonusGovde.Bas: betik sabitinin (ya da iç sınıfın) iç sınıfı
                t = self.sabit_tur(k, u) if u in k.d["const"] else "S:" + k.yol
                if t.startswith("S:"):
                    return self.tur(s, self.betik(t[2:]))
            if u in self.api.sinif or s in self.api.genum:
                return "int"
            if u in self.siniflar:
                return self.tur(s, self.betik(self.siniflar[u]))
        if a in self.api.genum or a == "Error":
            return "int"
        raise Olmaz("bilinmeyen tür " + a)

    def ct(self, t):
        if t in CT:
            return CT[t]
        if t in PACKED:
            return "PA<%s>" % t
        if t.startswith("Array"):
            return "Array"
        if t.startswith("o:"):
            return "RO" if self.api.sayili(t[2:]) else "N"
        if t.startswith("s:"):
            return "M_%s *" % self.betik(t[2:]).ad
        if t == "null":
            return "Variant"
        if t[:2] in ("S:", "E:"):
            return "N"
        return t

    def sabit_tur(self, b, ad):
        """betik sabitinin türü (dökümden)"""
        s = self.sabit.get(b.yol, {}).get(ad)
        if not s:
            raise Olmaz("sabit dökümde yok: %s.%s" % (b.ad, ad))
        if s[0] == "betik":
            if not s[1]:
                raise Olmaz("iç sınıf sabiti " + ad)
            return "S:" + s[1]
        if s[0] == "nesne":
            return "o:" + s[1]
        if s[0] == "Array" and s[1] and s[1] not in ("Nil", "Object"):
            return "Array[" + s[1] + "]"
        return s[0]

    def uye_turu(self, b, ad):
        """üye/durağan değişkenin türü"""
        if ad in b.d["ozellik"] and ad in b.d["svar"]:
            raise Olmaz("get/set'li durağan " + ad)
        if ad in b.uye_tur:
            return b.uye_tur[ad]
        v = b.d["var"].get(ad) or b.d["svar"].get(ad)
        ip = self.ipucu.get(b.ad + "." + ad)
        if ip:
            t = self.ipucu_tur(ip, b)
        elif ad == "_yerel":
            t = "Variant"
        elif v["tur"]:
            t = self.tur(v["tur"], b)
        elif v["cikar"]:
            b.uye_tur[ad] = "Variant"
            t = Islev(self, b, None).ifade(v["e"]).t
            if t == "null":
                t = "Variant"
        else:
            t = "Variant"
        b.uye_tur[ad] = t
        return t

    def par_turu(self, b, f, p):
        ip = self.ipucu.get("%s.%s:%s" % (b.ad, f["ad"], p["ad"]))
        if ip:
            return self.ipucu_tur(ip, b)
        if p["tur"]:
            return self.tur(p["tur"], b)
        return Islev(self, b, None).ifade(p["e"]).t if p["cikar"] else "Variant"

    def ipucu_tur(self, ip, b):
        """res:betik ya da res:betik|İçSınıf (liste.txt'te işlevi olan) → iç tür; başka ad GDScript türüdür"""
        if not ip.startswith("res:"):
            return self.tur(ip, b)
        ad, _, ic = ip[4:].partition("|")
        return "s:" + next(y for y in self.liste if y.endswith("/" + ad + ".gd" + ("|" + ic if ic else "")))

    def islev_turu(self, b, f):
        return self.tur(f["ret"], b) if f["ret"] else "Variant"

    def SN(self, ad):
        return "sn[%d]" % self.sn.setdefault(ad, len(self.sn))

    def SK(self, d):
        return "sk[%d]" % self.sk.setdefault(d, len(self.sk))

    def VK(self, tur, d):
        return "vk[%d]" % self.vk.setdefault((tur, d), len(self.vk))

    def MB(self, sinif, m):
        self.mb[(sinif, m["name"])] = m["hash"]
        return "mb_%s_%s" % (sinif, m["name"])

    def TK(self, ad):
        self.tk[ad] = 1
        return "tk_" + ad

    # --- değişim ---
    def cev(self, x, t):
        f, c = x.t, x.c
        if f == t or (f.startswith("Array") and t == "Array"):
            return c
        if x.g and f == "Variant" and (t in SAYI or t in DEGER or t in PACKED or t in ("String", "StringName", "Array", "Dictionary") or t.startswith("Array[")
                                       or t[:2] == "o:" and self.ct(t) == "N"):
            return x.g(t)
        if f == "void":
            raise Olmaz("void değer kullanılıyor")
        if t.startswith("Array["):
            if f.startswith("Array"):
                return c
            if f == "Variant":
                return "Al<Array>::al(%s)" % c
        if t == "Variant":
            if f == "null":
                return "Variant()"
            if f.startswith("s:"):
                return "V(no(%s))" % c
            if f[:2] in ("S:", "E:"):
                if f[0] == "S":
                    return "V(bt_%s)" % self.betik(f[2:]).ad
                raise Olmaz("motor sınıfı değer olarak")
            return "V(%s)" % c
        if f == "Variant":
            if t.startswith("s:"):
                hb = self.betik(t[2:])
                if self.api.sayili(hb.motor) and "cag(" in c:      # yeni üretilmiş sayılan nesne giriş bitene dek yaşasın
                    c = "sakla(%s)" % c
                return "mir<M_%s>(ham(%s))" % (hb.ad, c)
            if t == "null":
                return c
            return "Al<%s>::al(%s)" % (self.ct(t), c)
        if f == "null":
            if t.startswith("o:"):
                return "%s(nullptr)" % self.ct(t) if self.ct(t) == "RO" else "(N)nullptr"
            if t.startswith("s:"):
                return "(M_%s *)nullptr" % self.betik(t[2:]).ad
            raise Olmaz("null → " + t)
        if f in SAYI and t in SAYI:
            if t == "bool":
                return "((%s) != 0)" % c
            return "(%s)(%s)" % (CT[t], c)
        if f == "String" and t in ("StringName", "NodePath"):
            m = re.fullmatch(r"sk\[(\d+)\]", c)
            if m and t == "StringName":
                return self.SN(list(self.sk)[int(m.group(1))])
            return "%s(%s)" % (t, c)
        if f in ("StringName", "NodePath") and t == "String":
            return "String(%s)" % c
        if f[:2] in ("o:", "s:") and t[:2] in ("o:", "s:"):
            if t.startswith("o:"):
                if f.startswith("s:"):
                    n = "no(%s)" % c
                    return "RO(%s)" % n if self.ct(t) == "RO" else n
                a, b = self.ct(f), self.ct(t)
                if a == b:
                    return c
                return "(%s).p" % c if a == "RO" else "RO(%s)" % c
            hb = self.betik(t[2:])
            if f.startswith("s:"):
                return "mir<M_%s>(no(%s))" % (hb.ad, c)
            return "mir<M_%s>(%s)" % (hb.ad, c)
        if f.startswith("Array") and t in PACKED:
            return "PA<%s>(%s(%s))" % (t, t, c)
        if f in PACKED and t.startswith("Array"):
            return "Array(*(%s).p)" % c
        if (f, t) in (("Vector3i", "Vector3"), ("Vector2i", "Vector2"), ("Vector3", "Vector3i"), ("Vector2", "Vector2i"), ("Quaternion", "Basis"),
                      ("Basis", "Quaternion")):
            return "%s(%s)" % (t, c)
        raise Olmaz("%s → %s" % (f, t))


CIKIS = "\t"


class Islev:
    """Tek işlevin çevirisi"""

    def __init__(self, ana, b, f):
        self.a, self.b, self.f = ana, b, f
        self.kap = [{}]
        self.gec = 0
        self.don = None

    def yeni(self, o="g"):
        self.gec += 1
        return "%s%d_" % (o, self.gec)

    # --- isim çözme ---
    def yerel(self, ad):
        for k in reversed(self.kap):
            if ad in k:
                if k[ad][1] == "YASAK":
                    raise Olmaz("lambda sonradan değişen yereli kullanıyor: " + ad)
                return k[ad]
        return None

    def sabit_ifade(self, b, ad):
        s = self.a.sabit.get(b.yol, {}).get(ad)
        t = self.a.sabit_tur(b, ad)
        if t.startswith("S:"):
            return X("bt_" + self.a.betik(t[2:]).ad, t, True, True)
        ham = bytes.fromhex(s[1]) if len(s) > 1 and t in ("bool", "int", "float", "Vector2", "Vector3", "Quaternion", "Color", "String", "StringName") else None
        if ham:
            bas = struct.unpack("<I", ham[:4])[0]
            u = ham[4:]
            if t == "bool":
                return X("true" if u[0] else "false", t, True, True)
            if t == "int":
                d = struct.unpack("<q", u)[0] if bas & 0x10000 else struct.unpack("<i", u)[0]
                return X("(int64_t)%dLL" % d if d >= 0 else "(-%dLL)" % -d, t, True, True)
            if t == "float":
                d = struct.unpack("<d", u)[0] if bas & 0x10000 else struct.unpack("<f", u)[0]
                return X(cfloat(d), t, True, True)
            if t in ("Vector2", "Vector3", "Quaternion", "Color"):
                n = len(u) // 4
                return X("%s(%s)" % (t, ", ".join(real(x) for x in struct.unpack("<%df" % n, u))), t, True, True)
            if t in ("String", "StringName"):
                n = struct.unpack("<I", u[:4])[0]
                d = u[4:4 + n].decode("utf-8")
                return X(self.a.SK(d) if t == "String" else self.a.SN(d), t, True, True)
        self.a.csabit[(b.ad, ad)] = (t, b.yol)
        return X("cs_%s->%s" % (b.ad, ad), t, True, True)

    def durağan(self, b, ad):
        t = self.a.uye_turu(b, ad)
        if ad in b.d["ozellik"]:
            raise Olmaz("özellikli durağan")
        if not self.a.atanmis(ad) and not t.startswith("s:"):
            b.kul_sb[ad] = t
            return X("sb_%s->%s" % (b.ad, ad), t, True)
        b.kul_st[ad] = t
        return X("st_%s->g_%s()" % (b.ad, ad), t, True)

    def uye_al(self, x, ad):
        """x.ad okunuşu"""
        a, t = self.a, x.t
        if t.startswith("s:"):
            b = a.betik(t[2:])
            k, v = b.sinifi("var", ad)
            if v:
                tt = a.uye_turu(k, ad)
                if ad in k.d["getli"]:      # okuyuş alıcı işlevi çalıştırır. Yalnız set'li üye düz okunur (GDScript de böyle yapar)
                    return X(a.cev(X("dal(V(no(%s)), %s)" % (x.c, a.SN(ad)), "Variant"), tt), tt, False)
                k.kul_uye[ad] = tt
                p = x.c if x.c == "self" else "nn(%s)" % x.c
                return X("%s->g_%s()" % (p, ad), tt, x.s)
            y = self.sinif_uyesi(b, ad)
            if y:
                return y
            if b.sinifi("func", ad)[1]:
                return self.islev_deger("no(%s)" % x.c, b, ad)
            return self.uye_al(X("(%s)" % a.cev(x, "o:" + b.motor), "o:" + b.motor, x.s), ad)
        if t.startswith("S:"):
            y = self.sinif_uyesi(a.betik(t[2:]), ad)
            if y:
                return y
            raise Olmaz("betik sınıfının üyesi yok: %s.%s" % (t, ad))
        if t.startswith("E:"):
            s = a.api.ssabit(t[2:], ad)
            if s is not None:
                return X("(int64_t)%dLL" % s, "int", True, True)
            if ad in a.api.sinif[t[2:]]["_e"]:
                return X("0", "EN:" + t[2:], True, True)
            if t[2:] in a.api.tekil:
                return self.ozellik_al(a.TK(t[2:]), a.api.tekil[t[2:]], ad, True)
            raise Olmaz("motor sınıfının üyesi %s.%s" % (t, ad))
        if t.startswith("EN:"):
            return X("(int64_t)%dLL" % a.api.ssabit(t[3:], ad), "int", True, True)
        if t.startswith("SE:"):
            yol, e = t[3:].rsplit("|", 1)
            return X("(int64_t)%dLL" % a.betik(yol).d["enum"][e][ad], "int", True, True)
        if t.startswith("o:"):
            p = x.c if a.ct(t) == "N" else "(%s).p" % x.c
            return self.ozellik_al(p, t[2:], ad, x.s)
        if t in a.api.yerlesik and t not in ("Dictionary", "Array", "String", "StringName"):
            u = a.api.yerlesik[t]["_u"].get(ad)
            if u:
                if t == "Basis":
                    return X("(%s).get_column(%d)" % (x.c, "xyz".index(ad)), "Vector3", x.s)
                if t in ("AABB", "Rect2") and ad == "end":
                    return X("(%s).get_end()" % x.c, u, x.s)
                c = "(%s).%s" % (x.c, ad)
                if t == "Color" and ad not in "rgba":      # h, s, v, r8…: motorun kendi alıcısı
                    return X(a.cev(X("dal(V(%s), %s)" % (x.c, a.SN(ad)), "Variant"), u), u, x.s)
                if u == "float":
                    c = "(double)" + c
                elif u == "int":
                    c = "(int64_t)" + c
                return X(c, u, x.s)
            raise Olmaz("%s.%s" % (t, ad))
        if t == "Dictionary":
            return self.sozluk_al(x, X(a.SK(ad), "String", True, True))
        if t == "Variant":
            return X("dal(%s, %s)" % (x.c, a.SN(ad)), "Variant", x.s)
        raise Olmaz("%s.%s" % (t, ad))

    def islev_deger(self, no, b, ad):
        """işlev adı değer olarak: Callable"""
        k, fn = b.sinifi("func", ad)
        return X("nesne_islev(%s, %s)" % ("bt_" + k.ad if fn["static"] else no, self.a.SN(ad)), "Callable")

    def sinif_uyesi(self, b, ad):
        """sabit, durağan, enum (sınıf düzeyi)"""
        k, v = b.sinifi("const", ad)
        if v:
            return self.sabit_ifade(k, ad)
        k, v = b.sinifi("svar", ad)
        if v:
            return self.durağan(k, ad)
        k = b
        while k:
            if ad in k.enum:
                return X("(int64_t)%dLL" % k.enum[ad], "int", True, True)
            if ad in k.d["enum"]:
                return X("0", "SE:%s|%s" % (k.yol, ad), True, True)
            k = k.ust
        k = b.ic_sinif(ad)
        if k:
            return X("bt_" + k.ad, "S:" + k.yol, True, True)
        if b.dis:
            return self.sinif_uyesi(b.dis, ad)
        return None

    def ozellik_al(self, p, sinif, ad, saf):
        a = self.a
        s, o = a.api.ozellik(sinif, ad)
        if not o:
            raise Olmaz("%s.%s motor özelliği yok" % (sinif, ad))
        ms, m = a.api.metot(sinif, o["getter"])
        if not m:
            raise Olmaz("alıcı yok " + o["getter"])
        t = a.api.tur(m["return_value"]["type"])
        ek = ", (int64_t)%d" % o["index"] if "index" in o else ""
        return X("cg<%s>(%s, %s%s)" % (a.ct(t), a.MB(ms, m), p, ek), t, saf)

    # --- ifadeler ---
    def ifade(self, e):
        return getattr(self, "e_" + e["k"])(e)

    def e_par(self, e):
        x = self.ifade(e["a"])
        return X("(%s)" % x.c, x.t, x.s, x.k)

    def e_sabit(self, e):
        t, d = e["tur"], e["d"]
        if t == "null":
            return X("Variant()", "null", True, True)
        if t == "bool":
            return X("true" if d else "false", t, True, True)
        if t == "int":
            return X("(int64_t)%dLL" % d, t, True, True)
        if t == "float":
            return X(cfloat(d), t, True, True)
        if t == "String":
            return X(self.a.SK(d), t, True, True)
        if t == "StringName":
            return X(self.a.SN(d), t, True, True)
        if t == "NodePath":
            return X("NodePath(%s)" % self.a.SK(d), t, True)
        raise Olmaz("sabit " + t)

    def e_self(self, e):
        if self.f is None or self.f["static"]:
            raise Olmaz("self yok")
        return X("self", self.b.t)

    def e_lambda(self, e):
        raise Olmaz("lambda değer olarak")

    def e_super(self, e):
        raise Olmaz("super")

    def e_await(self, e):
        raise Olmaz("await")

    def e_dugum(self, e):
        x = X("no(self)", "o:" + self.b.motor)
        return self.motor_cagri(x, "get_node", [X(self.a.SK(e["yol"]), "String", True, True)])

    def e_preload(self, e):
        y = e["a"].get("d", "")
        if y.endswith(".gd"):
            return X("bt_" + self.a.betik(y).ad, "S:" + y, True, True)
        raise Olmaz("işlev içinde preload")

    def e_ad(self, e):
        ad, a = e["ad"], self.a
        y = self.yerel(ad)
        if y:
            if y[1] == "LAMBDA":
                raise Olmaz("lambda değer olarak")
            return X(y[0], y[1])
        b = self.b
        k, v = b.sinifi("var", ad)
        if v:
            if self.f is not None and self.f["static"]:
                raise Olmaz("durağan işlevde üye " + ad)
            return self.uye_al(X("self", b.t), ad)
        y = self.sinif_uyesi(b, ad)
        if y:
            return y
        if b.sinifi("func", ad)[1]:
            if self.f is not None and self.f["static"] and not b.sinifi("func", ad)[1]["static"]:
                raise Olmaz("durağan işlevde örnek işlevi değeri " + ad)
            return self.islev_deger("no(self)", b, ad)
        if ad in a.api.tekil:
            return X(a.TK(ad), "E:" + ad, True, True)
        if ad in a.oto:
            return X("oto_%s()" % ad, a.betik(a.oto[ad]).t)
        if ad in a.siniflar:
            bb = a.betik(a.siniflar[ad])
            return X("bt_" + bb.ad, "S:" + bb.yol, True, True)
        s = a.api.ssabit(b.motor, ad)
        if s is not None:
            return X("(int64_t)%dLL" % s, "int", True, True)
        if a.api.ozellik(b.motor, ad)[1]:
            return self.ozellik_al("no(self)", b.motor, ad, True)
        if ad in a.api.gsabit:
            return X("(int64_t)%dLL" % a.api.gsabit[ad], "int", True, True)
        if ad in a.api.sinif:
            return X("0", "E:" + ad, True, True)
        if ad in a.api.yerlesik:
            return X("0", "T:" + ad, True, True)
        raise Olmaz("bilinmeyen ad " + ad)

    def e_uye(self, e):
        # Vector3.UP gibi yerleşik sabitler
        if e["a"]["k"] == "ad" and not self.yerel(e["a"]["ad"]) and e["a"]["ad"] in self.a.api.yerlesik:
            return self.yerlesik_sabit(e["a"]["ad"], e["ad"])
        if e["a"]["k"] == "ad" and e["a"]["ad"] in self.a.api.genum and not self.yerel(e["a"]["ad"]):
            return X("(int64_t)%dLL" % self.a.api.gsabit[e["ad"]], "int", True, True)
        return self.uye_al(self.ifade(e["a"]), e["ad"])

    def yerlesik_sabit(self, t, ad):
        k = self.a.api.yerlesik[t]["_s"].get(ad)
        if not k:
            raise Olmaz("%s.%s" % (t, ad))
        d = k["value"]
        if k["type"] == "int":
            return X("(int64_t)%sLL" % d, "int", True, True)
        if ad == "IDENTITY":
            return X("%s()" % t, t, True, True)
        s = [float(x) for x in re.search(r"\((.*)\)", d).group(1).split(",")]
        if t == "Basis" or t == "Transform3D":
            raise Olmaz("%s.%s" % (t, ad))
        return X("%s(%s)" % (t, ", ".join(real(x) if not t.endswith("i") else "%d" % x for x in s)), t, True, True)

    def e_dizi(self, e):
        el = [self.ifade(x) for x in e["e"]]
        return self.sirala(el, lambda c: "dz(%s)" % ", ".join(c), "Array", lambda x: self.a.cev(x, "Variant"))

    def e_sozluk(self, e):
        el = []
        for k, v in e["e"]:
            el += [self.ifade(k), self.ifade(v)]
        return self.sirala(el, lambda c: "sz(%s)" % ", ".join(c), "Dictionary", lambda x: self.vk(x))

    def vk(self, x):
        """Variant'a; sabit dizelerde hazır anahtar"""
        m = re.fullmatch(r"(sk|sn)\[(\d+)\]", x.c)
        if m:
            d = list(self.a.sk if m.group(1) == "sk" else self.a.sn)[int(m.group(2))]
            return self.a.VK("String" if m.group(1) == "sk" else "StringName", d)
        return self.a.cev(x, "Variant")

    @staticmethod
    def sanah(c):
        """sözlük anahtarı kodu: sabitse hazır karmasıyla"""
        m = re.fullmatch(r"vk\[(\d+)\]", c)
        return "Sb{%s}" % m.group(1) if m else c

    def sozluk_al(self, x, i, d=None):
        """x.get(i, d) / x[i]: motora gitmeden; varsayılan yalnız gerekince kurulur"""
        a = self.a
        if d is not None and d.t == "null":
            d = None
        arg = [x, i] + ([d] if d is not None else [])

        def cv(t):
            def f(z):
                if z is x:
                    return z.c
                if z is i:
                    return "(int64_t)(%s)" % z.c if z.t == "int" else self.vk(z)
                return a.cev(z, t) if t != "Variant" else self.vk(z)
            return f

        def uret(t):
            ct = a.ct(t)

            def kur(c):
                v = c[2] if d is not None else ("Variant()" if t == "Variant" else a.cev(X("Variant()", "Variant"), t))
                al = "*p_" if t == "Variant" else a.cev(X("(*p_)", "Variant"), t)
                return "[&]() -> %s { const Dictionary &d_ = %s; if (const Variant *p_ = sz_bul(d_, %s)) return %s; return %s; }()" % (ct, c[0], self.sanah(c[1]), al, v)
            return self.sirala(arg, kur, t, cv(t), saf=True).c
        r = self.sirala(arg, lambda c: "", "Variant", cv("Variant"), saf=True)
        return X(uret("Variant"), "Variant", r.s, False, uret)

    def sozluk_var(self, x, i):
        return self.sirala([x, i], lambda c: "(sz_bul(%s, %s) != nullptr)" % (c[0], self.sanah(c[1])), "bool",
                           lambda z: z.c if z is x else ("(int64_t)(%s)" % z.c if z.t == "int" else self.vk(z)), saf=True)

    def icinde(self, x, l):
        """x in [sabitler]"""
        a = self.a
        if x.t in ("String", "StringName") and all(z.t in ("String", "StringName") for z in l):
            ds = []
            for z in l:
                m = re.fullmatch(r"(sk|sn)\[(\d+)\]", z.c)
                ds.append(list(a.sk if m.group(1) == "sk" else a.sn)[int(m.group(2))])
            f, h = ("str_es", a.SK) if x.t == "String" else ("sn_es", a.SN)
            return X("[&]{ const auto &x_ = %s; return %s; }()" % (x.c, " || ".join("%s(x_, %s)" % (f, h(d)) for d in ds)), "bool", x.s)
        if x.t == "int" and all(z.t == "int" for z in l):
            return X("[&]{ int64_t x_ = %s; return %s; }()" % (x.c, " || ".join("x_ == %s" % z.c for z in l)), "bool", x.s)
        return X("dz_var(%s, %s)" % (self.sabit_dizi(l), self.vk(x)), "bool", x.s)

    def sabit_dizi(self, l):
        """bir kez kurulan, yalnız okunan dizi"""
        return self.sabit_dizi_kod("dz(%s)" % ", ".join(self.vk(z) for z in l))

    def sabit_dizi_kod(self, c):
        return "da[%d]" % self.a.da.setdefault(c, len(self.a.da))

    def sabit_ogeler(self, e):
        """hepsi sabit dizi yazımı ise öğeleri, değilse None"""
        if e["k"] == "par":
            return self.sabit_ogeler(e["a"])
        if e["k"] != "dizi" or not e["e"]:
            return None
        l = [self.ifade(z) for z in e["e"]]
        return l if all(z.k and (z.t in SAYI or re.fullmatch(r"s[kn]\[\d+\]", z.c)) for z in l) else None

    def sirala(self, arg, kur, tur, cev=None, saf=None):
        """GDScript işlenenleri soldan sağa hesaplar; C++'ta sıra belirsiz: yan etkili işlenen varsa sırayla geçicilere"""
        cev = cev or (lambda x: x.c)
        kirli = sum(1 for x in arg if not x.s)
        s = kirli == 0 if saf is None else saf and kirli == 0
        if kirli and sum(1 for x in arg if not x.k) > 1:
            g = [self.yeni("a") if not x.k else None for x in arg]
            on = "".join("auto %s = %s; " % (n, cev(x)) for n, x in zip(g, arg) if n)
            return X("[&]{ %sreturn %s; }()" % (on, kur([n or cev(x) for n, x in zip(g, arg)])), tur, s)
        return X(kur([cev(x) for x in arg]), tur, s)

    def bool_(self, x):
        t = x.t
        if t == "bool":
            return x.c
        if t in ("int", "float"):
            return "((%s) != 0)" % x.c
        if t == "Variant":
            return "dogru(%s)" % x.c
        if t.startswith("o:"):
            return "((%s) != nullptr)" % (x.c if self.a.ct(t) == "N" else "(%s).p" % x.c)
        if t.startswith("s:"):
            return "((%s) != nullptr)" % x.c
        if t.startswith("Array"):
            return "(dz_n(%s) != 0)" % x.c
        if t in ("String", "Dictionary"):
            return "(!(%s).is_empty())" % x.c
        if t in PACKED:
            return "((%s).n() != 0)" % x.c
        if t == "null":
            return "false"
        return "dogru(%s)" % self.a.cev(x, "Variant")

    def e_tekli(self, e):
        x = self.ifade(e["a"])
        op = e["op"]
        if op == "!":
            return X("(!%s)" % self.bool_(x), "bool", x.s)
        if op == "+":
            return x
        if x.t == "bool":
            x = X(self.a.cev(x, "int"), "int", x.s, x.k)
        if op == "~":
            if x.t != "int":
                raise Olmaz("~" + x.t)
            return X("(~%s)" % x.c, "int", x.s, x.k)
        if x.t in ("int", "float") or x.t in DEGER:
            return X("(-%s)" % x.c, x.t, x.s, x.k)
        if x.t == "Variant":
            return X("islem(10, %s, Variant())" % x.c, "Variant", x.s)
        raise Olmaz("-" + x.t)

    def e_uclu(self, e):
        k, x, y = self.ifade(e["kos"]), self.ifade(e["a"]), self.ifade(e["b"])
        if x.t == y.t:
            t = x.t
        elif x.t in ("int", "float") and y.t in ("int", "float"):
            t = "float"
        elif x.t == "null" and y.t[:2] in ("o:", "s:"):
            t = y.t
        elif y.t == "null" and x.t[:2] in ("o:", "s:"):
            t = x.t
        elif x.t.startswith("Array") and y.t.startswith("Array"):
            t = "Array"
        elif x.t[:2] in ("o:", "s:") and y.t[:2] in ("o:", "s:"):
            t = "o:Object"
        elif {x.t, y.t} == {"String", "StringName"}:
            t = "String"
        else:
            t = "Variant"
        if t[:2] in ("S:", "E:", "T:"):
            raise Olmaz("sınıf değeri üçlüde")
        c = self.a.ct(t)
        return X("(%s ? %s(%s) : %s(%s))" % (self.bool_(k), "(" + c + ")" if "*" in c else c, self.a.cev(x, t), "(" + c + ")" if "*" in c else c, self.a.cev(y, t)),
                 t, k.s and x.s and y.s)

    def e_is(self, e):
        x = self.ifade(e["a"])
        t = self.a.tur(e["tur"], self.b)
        if t.startswith("s:"):
            b = self.a.betik(t[2:])
            b.kul_uye.setdefault
            return X("(mir<M_%s>(ham(%s)) != nullptr)" % (b.ad, self.a.cev(x, "Variant")) if x.t == "Variant" else
                     "(%s != nullptr)" % self.a.cev(x, t), "bool", x.s)
        if t.startswith("o:"):
            if x.t == "Variant":
                return X("sinif_mi(ham(%s), %s)" % (x.c, cdize(t[2:])), "bool", x.s)
            return X("sinif_mi(%s, %s)" % (self.a.cev(x, "o:Object"), cdize(t[2:])), "bool", x.s)
        if x.t == "Variant":
            return X("(vt(%s) == %d)" % (x.c, TIPNO["Array" if t.startswith("Array") else t]), "bool", x.s)
        return X("true" if x.t == t else "false", "bool", x.s)

    def e_as(self, e):
        x = self.ifade(e["a"])
        t = self.a.tur(e["tur"], self.b)
        if t.startswith("o:"):
            if x.t == t or (x.t.startswith("o:") and t[2:] in list(self.a.api.ata(x.t[2:]))):
                return X(self.a.cev(x, t), t, x.s)
            n = "ham(%s)" % x.c if x.t == "Variant" else self.a.cev(x, "o:Object")
            c = "[&]{ N n_ = %s; return sinif_mi(n_, %s) ? n_ : (N)nullptr; }()" % (n, cdize(t[2:]))
            return X("RO(%s)" % c if self.a.ct(t) == "RO" else c, t, x.s)
        return X(self.a.cev(x, t), t, x.s)

    def e_ic(self, e):
        x, l = self.ifade(e["a"]), self.sabit_ogeler(e["b"])
        if l:
            return self.icinde(x, l)
        y = self.ifade(e["b"])
        t = y.t
        if t.startswith("Array"):
            return self.sirala([x, y], lambda c: "dz_var(%s, %s)" % (c[1], c[0]), "bool", lambda z: self.vk(z) if z is x else z.c)
        if t == "Dictionary":
            return self.sirala([x, y], lambda c: "(sz_bul(%s, %s) != nullptr)" % (c[1], self.sanah(c[0])), "bool",
                               lambda z: ("(int64_t)(%s)" % z.c if z.t == "int" else self.vk(z)) if z is x else z.c)
        if t == "String":
            return self.sirala([x, y], lambda c: "((%s).find(%s) >= 0)" % (c[1], c[0]), "bool", lambda z: self.a.cev(z, "String"))
        return self.sirala([x, y], lambda c: "dogru(islem(%d, %s, %s))" % (OPNO["ic"], c[0], c[1]), "bool", lambda z: self.a.cev(z, "Variant"))

    def e_ikili(self, e):
        op = e["op"]
        x, y = self.ifade(e["a"]), self.ifade(e["b"])
        if op in ("&&", "||"):
            return X("(%s %s %s)" % (self.bool_(x), op, self.bool_(y)), "bool", x.s and y.s)
        return self.islem(op, x, y)

    def islem(self, op, x, y):
        a = self.a
        kars = op in ("==", "!=", "<", ">", "<=", ">=")
        if x.t[:2] in ("S:", "E:") or y.t[:2] in ("S:", "E:"):
            raise Olmaz("sınıf değeriyle işlem")
        if op in ("==", "!="):
            for p, q in ((x, y), (y, x)):
                if q.t == "null":
                    ters = "" if op == "==" else "!"
                    if p.t == "Variant":
                        return X("(%snil(%s))" % (ters, p.c), "bool", p.s)
                    if p.t[:2] in ("o:", "s:"):
                        return X("(%s %s nullptr)" % (p.c if a.ct(p.t) != "RO" else "(%s).p" % p.c, op), "bool", p.s)
                    if p.t == "null":
                        return X("true" if op == "==" else "false", "bool")
                    return X("false" if op == "==" else "true", "bool", p.s)
            if x.t[:2] in ("o:", "s:") and y.t[:2] in ("o:", "s:"):
                f = lambda z: "no(%s)" % z.c if z.t[0] == "s" else (z.c if a.ct(z.t) == "N" else "(%s).p" % z.c)      # noqa: E731
                return self.sirala([x, y], lambda c: "(%s %s %s)" % (c[0], op, c[1]), "bool", f)
        sayi = {"int", "float"}
        if x.t == "bool" and y.t == "bool" and op in ("==", "!="):
            return self.sirala([x, y], lambda c: "(%s %s %s)" % (c[0], op, c[1]), "bool")
        if x.t == "bool" and (y.t in sayi or y.t == "bool"):
            x = X(a.cev(x, "int"), "int", x.s, x.k)
        if y.t == "bool" and x.t in sayi:
            y = X(a.cev(y, "int"), "int", y.s, y.k)
        if x.t in sayi and y.t in sayi:
            ort = "int" if x.t == y.t == "int" else "float"
            if kars:
                return self.sirala([x, y], lambda c: "(%s %s %s)" % (c[0], op, c[1]), "bool", lambda z: a.cev(z, ort))
            if op == "**":
                if ort == "int":
                    return self.sirala([x, y], lambda c: "(int64_t)std::pow(%s, %s)" % (c[0], c[1]), "int", lambda z: a.cev(z, "float"))
                return self.sirala([x, y], lambda c: "std::pow(%s, %s)" % (c[0], c[1]), "float", lambda z: a.cev(z, "float"))
            if op in ("%", "/") and ort == "int":
                if y.k:
                    return self.sirala([x, y], lambda c: "(%s %s %s)" % (c[0], op, c[1]), "int")
                return self.sirala([x, y], lambda c: "%s(%s, %s)" % ("kalan_" if op == "%" else "bol_", c[0], c[1]), "int")
            if op == "%" or (ort == "float" and op not in "+-*/"):
                raise Olmaz("float " + op)
            return self.sirala([x, y], lambda c: "(%s %s %s)" % (c[0], op, c[1]), ort, lambda z: a.cev(z, ort))
        diz = ("String", "StringName", "NodePath")
        if x.t in diz and y.t in diz:
            if op == "+":
                return self.sirala([x, y], lambda c: "(%s + %s)" % (c[0], c[1]), "String", lambda z: a.cev(z, "String"))
            if kars:
                if op in ("==", "!=") and "NodePath" not in (x.t, y.t):
                    tt = "StringName" if x.t == y.t == "StringName" or x.t == "StringName" and y.k or y.t == "StringName" and x.k else "String"

                    def dz(z):
                        m = re.fullmatch(r"(sk|sn)\[(\d+)\]", z.c)
                        if m:
                            d = list(a.sk if m.group(1) == "sk" else a.sn)[int(m.group(2))]
                            return a.SN(d) if tt == "StringName" else a.SK(d)
                        return a.cev(z, tt)
                    return self.sirala([x, y], lambda c: "%s%s(%s, %s)" % ("!" if op == "!=" else "", "sn_es" if tt == "StringName" else "str_es", c[0], c[1]), "bool", dz)
                tt = "String"
                return self.sirala([x, y], lambda c: "(%s %s %s)" % (c[0], op, c[1]), "bool", lambda z: a.cev(z, tt))
        if x.t == "String" and op == "%":
            return self.sirala([x, y], lambda c: "bicim(%s, %s)" % (c[0], c[1]), "String", lambda z: z.c if z is x else a.cev(z, "Variant"))
        if x.t == "Variant" or y.t == "Variant":
            if op in ("==", "!="):
                return self.sirala([x, y], lambda c: "%ses_v(%s, %s)" % ("!" if op == "!=" else "", c[0], c[1]), "bool", self.vk)
            if kars:
                return self.sirala([x, y], lambda c: "dogru(islem(%d, %s, %s))" % (OPNO[op], c[0], c[1]), "bool", self.vk)
            return self.sirala([x, y], lambda c: "islem(%d, %s, %s)" % (OPNO[op], c[0], c[1]), "Variant", self.vk)
        xt = "Array" if x.t.startswith("Array") else x.t
        yt = "Array" if y.t.startswith("Array") else y.t
        r = a.api.op.get((xt, op, yt))
        if r is None:
            raise Olmaz("işlem %s %s %s" % (x.t, op, y.t))
        if op == "*" and xt == "Transform3D" and yt == "PackedVector3Array":
            return self.sirala([x, y], lambda c: "PA<PackedVector3Array>((%s).xform(*(%s).p))" % (c[0], c[1]), r)
        if xt in DEGER and yt in PACKED or xt in PACKED:
            raise Olmaz("packed işlemi")
        if xt in DEGER or yt in DEGER:
            f = lambda z: "(real_t)(%s)" % z.c if z.t in sayi else z.c      # noqa: E731
            if op == "*" and yt in ("Basis", "Quaternion", "Transform3D") and xt in ("Vector3", "AABB", "Plane"):
                return self.sirala([x, y], lambda c: "(%s).xform_inv(%s)" % (c[1], c[0]), r)
            if op == "*" and xt in ("Basis", "Quaternion", "Transform3D") and yt in ("Vector3", "AABB", "Plane"):
                return self.sirala([x, y], lambda c: "(%s).xform(%s)" % (c[0], c[1]), r)
            if xt.endswith("i") and yt in sayi:
                raise Olmaz("tam vektör işlemi")
            return self.sirala([x, y], lambda c: "(%s %s %s)" % (c[0], op, c[1]), r, f)
        if xt == yt and xt in ("Array", "Dictionary", "RID") and op in ("==", "!=", "+"):
            return self.sirala([x, y], lambda c: "(%s %s %s)" % (c[0], op, c[1]), r)
        return self.sirala([x, y], lambda c: a.cev(X("islem(%d, %s, %s)" % (OPNO[op], c[0], c[1]), "Variant"), r), r, lambda z: a.cev(z, "Variant"))

    def e_dizin(self, e):
        x, i = self.ifade(e["a"]), self.ifade(e["i"])
        return self.dizin_al(x, i)

    def dizin_al(self, x, i):
        a, t = self.a, x.t
        if t.startswith("Array"):
            et = t[6:-1] if t != "Array" else "Variant"
            r = self.sirala([x, i], lambda c: "dz_oku(%s, %s)" % (c[0], c[1]), "Variant", lambda z: z.c if z is x else a.cev(z, "int"))
            if "[&]" in r.c[:4]:
                r.c = "Variant(%s)" % r.c
            return X(a.cev(r, et), et, r.s) if et != "Variant" else r
        if t == "Dictionary":
            return self.sozluk_al(x, i)
        if t in PACKED:
            et = PACKED[t]
            return self.sirala([x, i], lambda c: "(%s)pa_oku(%s, %s)" % (a.ct(et), c[0], c[1]), et, lambda z: z.c if z is x else a.cev(z, "int"))
        if t in ("Vector3", "Vector2", "Color", "Vector4"):
            return self.sirala([x, i], lambda c: "(double)(%s)[%s]" % (c[0], c[1]), "float", lambda z: z.c if z is x else a.cev(z, "int"))
        if t == "Basis":
            return self.sirala([x, i], lambda c: "(%s).get_column(%s)" % (c[0], c[1]), "Vector3", lambda z: z.c if z is x else a.cev(z, "int"))
        if t == "Variant":
            return self.sirala([x, i], lambda c: "dizin(%s, %s)" % (c[0], c[1]), "Variant", lambda z: z.c if z is x else self.vk(z))
        raise Olmaz("dizin " + t)

    # --- çağrılar ---
    def e_cagri(self, e):
        f, a = e["f"], self.a
        if f["k"] == "ad":
            ad = f["ad"]
            if self.yerel(ad):
                raise Olmaz("yerel çağrılabilir")
            k, fn = self.b.sinifi("func", ad)
            if fn:
                return self.betik_cagri(X("self", self.b.t) if not fn["static"] else None, self.b, k, fn, e["arg"])
            arg = [self.ifade(x) for x in e["arg"]]
            if ad in a.api.yerlesik or ad in ("Vector3",):
                return self.kurucu(ad, arg)
            y = self.gislev(ad, arg)
            if y:
                return y
            if a.api.metot(self.b.motor, ad)[1]:
                if self.f is not None and self.f["static"]:
                    raise Olmaz("durağan işlevde motor işlevi " + ad)
                return self.motor_cagri(X("no(self)", "o:" + self.b.motor), ad, arg)
            raise Olmaz("bilinmeyen işlev " + ad)
        if f["k"] != "uye":
            raise Olmaz("çağrılan ifade")
        ad = f["ad"]
        if ad == "call" and f["a"]["k"] == "ad" and (self.yerel(f["a"]["ad"]) or ("", ""))[1] == "LAMBDA":
            return self.lambda_cagri(f["a"]["ad"], e["arg"])
        if f["a"]["k"] == "ad" and not self.yerel(f["a"]["ad"]) and f["a"]["ad"] in a.api.yerlesik and not self.b.sinifi("var", f["a"]["ad"])[1]:
            t = f["a"]["ad"]
            m = a.api.yerlesik[t]["_m"].get(ad)
            if not m or not m["is_static"]:
                raise Olmaz("%s.%s" % (t, ad))
            arg = [self.ifade(x) for x in e["arg"]]
            return self.yerlesik_metot(X(t + "::", t), ad, arg)
        if ad == "emit" and f["a"]["k"] == "ad" and not self.yerel(f["a"]["ad"]) and self.f is not None and not self.f["static"]:
            q = self.b      # kendi sinyali: ad.emit(...)
            while q and f["a"]["ad"] not in q.d["signal"]:
                q = q.ust
            if q or any(z["name"] == f["a"]["ad"] for w in a.api.ata(self.b.motor) for z in a.api.sinif[w].get("signals", [])):
                arg = [self.ifade(z) for z in e["arg"]]
                return self.sirala(arg, lambda c: "cag(no(self), %s, %s%s)" % (a.SN("emit_signal"), a.SN(f["a"]["ad"]), "".join(", " + z for z in c)), "void", self.vk, saf=False)
        if ad in ("connect", "is_connected", "disconnect") and f["a"]["k"] == "uye":
            x = self.ifade(f["a"]["a"])
            mt = a.api.tekil.get(x.t[2:]) if x.t[:2] == "E:" else x.t[2:] if x.t[:2] == "o:" else None
            if mt and any(z["name"] == f["a"]["ad"] for q in a.api.ata(mt) for z in a.api.sinif[q].get("signals", [])):
                arg = [self.cagrilabilir(e["arg"][0])] + [self.ifade(z) for z in e["arg"][1:]]
                c = "cag(%s, %s, %s%s)" % (x.c if a.ct(x.t) != "RO" else x.c + ".p", a.SN(ad), a.SN(f["a"]["ad"]), "".join(", " + self.vk(z) for z in arg))
                return X(c, "Variant", False)
            raise Olmaz("sinyal")
        x = self.ifade(f["a"])
        t = x.t
        if t[:2] in ("s:", "S:"):
            b = a.betik(t[2:])
            k, fn = b.sinifi("func", ad)
            if fn:
                if t[0] == "S" and not fn["static"]:
                    raise Olmaz("sınıftan örnek işlevi")
                return self.betik_cagri(None if fn["static"] else x, b, k, fn, e["arg"])
            if ad == "new":
                argx = [self.ifade(y) for y in e["arg"]]
                c = self.sirala(argx, lambda c: "cag(bt_%s, %s%s)" % (b.ad, a.SN("new"), "".join(", " + z for z in c)), "Variant", self.vk, saf=False)
                return X("mir<M_%s>(ham(sakla(%s)))" % (b.ad, c.c), "s:" + b.yol, False)
            if t[0] == "S":
                raise Olmaz("betik sınıfı işlevi " + ad)
            if b.sinifi("var", ad)[1]:
                raise Olmaz("üye çağrılabilir")
            x = X(a.cev(x, "o:" + b.motor), "o:" + b.motor, x.s)
            t = x.t
        if t.startswith("Array") and ad in ("filter", "map", "any", "all") and len(e["arg"]) == 1 and e["arg"][0]["k"] == "lambda":
            g, o = self.yeni("k"), self.yeni("o")
            et = t[6:-1] if t != "Array" else "Variant"
            y = self.lambda_govde(e["arg"][0], [(o, "Variant")])
            dn = {"filter": ("Array r_;", "if (%s) r_.push_back(%s);" % (self.bool_(y), o), "r_", "Array"),
                  "map": ("Array r_;", "r_.push_back(%s);" % a.cev(y, "Variant"), "r_", "Array"),
                  "any": ("", "if (%s) return true;" % self.bool_(y), "false", "bool"),
                  "all": ("", "if (!%s) return false;" % self.bool_(y), "true", "bool")}[ad]
            if ad == "filter" and et != "Variant":
                # Array.filter sonucu kaynağın türünü taşır; betik türü için boş kopya
                dn = ("Array r_ = %s;" % (self.tipli(t, "Array()") if et in TIPNO else "%s.duplicate(false); r_.clear()" % g),) + dn[1:3] + (t,)
            return X("[&]{ Array %s = %s; %s for (int64_t i_ = 0; i_ < dz_n(%s); i_++) { const Variant %s = dz_oku(%s, i_); %s } return %s; }()" % (
                g, x.c, dn[0], g, o, g, dn[1], dn[2]), dn[3], y.s and x.s)
        if t.startswith("Array") and ad == "sort_custom" and len(e["arg"]) == 1 and e["arg"][0]["k"] == "lambda":
            # sıralamayı motorun kendisi yapar (eşitlerin sırası aynı kalsın), yalnız karşılaştırma C++'ta
            i, j = self.yeni("a"), self.yeni("b")
            y = self.lambda_govde(e["arg"][0], [(i, "Variant"), (j, "Variant")])
            return X("dz_sirala(%s, [&](const Variant &%s, const Variant &%s) -> bool { return %s; })" % (x.c, i, j, self.bool_(y)), "void", False)
        arg = [self.ifade(y) for y in e["arg"]]
        if t.startswith("E:"):
            s = t[2:]
            if s in a.api.tekil:
                return self.motor_cagri(X(x.c, "o:" + a.api.tekil[s]), ad, arg, True)
            ms, m = a.api.metot(s, ad)
            if ad == "new" and not arg:
                return X("%s(yeni_nesne(\"%s\"))" % (a.ct("o:" + s), s), "o:" + s, False)
            if m and m["is_static"]:
                return self.motor_cagri(x, ad, arg, durgan=True)
            raise Olmaz("%s.%s()" % (s, ad))
        if t.startswith("o:"):
            return self.motor_cagri(x, ad, arg)
        if t == "Variant":
            return self.sirala([x] + arg, lambda c: "dcag(%s, %s%s)" % (c[0], a.SN(ad), "".join(", " + z for z in c[1:])), "Variant",
                               lambda z: z.c if z is x else self.vk(z), saf=False)
        return self.yerlesik_metot(x, ad, arg)

    def cagrilabilir(self, e):
        if e["k"] == "ad" and not self.yerel(e["ad"]):
            k, fn = self.b.sinifi("func", e["ad"])
            if fn:
                return X("nesne_islev(%s, %s)" % ("bt_" + k.ad if fn["static"] else "no(self)", self.a.SN(e["ad"])), "Callable")
        raise Olmaz("çağrılabilir")

    def lambda_yerel(self, s, d):
        """`var ad := func(...) -> Tür:` (çok satırlı, yalnız ad.call(...) ile kullanılan) → C++ lambda"""
        l = s["e"]
        if "g" not in l or self.yeniden(s["ad"]) or not self.f:
            raise Olmaz("lambda değer olarak")
        a, don, kap, n = self.a, self.don, self.kap, len(self.kap)
        rt = a.tur(l["ret"], self.b) if l["ret"] else "Variant"
        # GDScript yerelleri lambda kurulurken değeriyle yakalar: sonradan yeniden yazılan yerel kullanılırsa çevrilmez
        self.kap = [{ad: (v if not self.yeniden(ad) else ("", "YASAK")) for ad, v in k.items()} for k in kap] + [{}]
        try:
            pt = [a.tur(p["tur"], self.b) if p["tur"] else "Variant" for p in l["par"]]
            if any(p["e"] is not None for p in l["par"]):
                raise Olmaz("lambda varsayılanı")
            im = ", ".join("%s %s" % (a.ct(t), self.tanimla(p["ad"], t)) for p, t in zip(l["par"], pt))
            self.don = rt
            g = self.blok(l["g"], d + 1)
        finally:
            self.don, self.kap = don, kap
        assert len(self.kap) == n
        ad = self.tanimla(s["ad"], "LAMBDA")
        self.lambdalar = dict(getattr(self, "lambdalar", {}), **{ad: (pt, rt)})
        ct = a.ct(rt)
        son = "" if rt == "void" else "%sreturn %s;\n" % (CIKIS * (d + 1), "nullptr" if "*" in ct or ct == "N" else ct + "()")
        return "auto %s = [&](%s) -> %s {\n%s\n%s%s};" % (ad, im, ct, g, son, CIKIS * d)

    def lambda_cagri(self, ad, arg):
        a, c0 = self.a, self.yerel(ad)[0]
        pt, rt = self.lambdalar[c0]
        if len(arg) != len(pt):
            raise Olmaz("lambda argümanı")
        argx = [self.ifade(y) for y in arg]
        tt = dict((id(z), t) for z, t in zip(argx, pt))
        return self.sirala(argx, lambda c: "%s(%s)" % (c0, ", ".join(c)), rt, lambda z: self.donus(z, tt[id(z)]), saf=False)

    def lambda_govde(self, l, par):
        """tek ifadelik lambda: parametreleri verilen C++ adlarıyla derler"""
        self.kap.append({})
        try:
            for p, (c, t) in zip(l["par"], par):
                tt = self.a.tur(p["tur"], self.b) if p["tur"] else t
                self.kap[-1][p["ad"]] = ("(%s)" % self.a.cev(X(c, t), tt), tt)
            return self.ifade(l["e"])
        finally:
            self.kap.pop()

    def betik_cagri(self, x, b, k, fn, arg):
        a = self.a
        argx = [self.ifade(y) for y in arg]
        rt = a.islev_turu(k, fn)
        if len(argx) > len(fn["par"]):
            raise Olmaz("fazla argüman")
        pt = []
        for p in fn["par"]:
            pt.append(a.par_turu(k, fn, p))
        # alt sınıfta ezilen işlev: devingen
        if a.cevrilir(k, fn["ad"]):
            for p, t in list(zip(fn["par"], pt))[len(argx):]:
                if p["e"] is None:
                    raise Olmaz("eksik argüman")
                argx.append(Islev(a, k, None).ifade(p["e"]))
            hep = ([x] if x else []) + argx
            tt = dict((id(z), t) for z, t in zip(argx, pt))

            def cv(z):
                if x is not None and z is x:
                    c = z.c if z.c == "self" else "nn(%s)" % z.c
                    if a.betik(z.t[2:]) is not k:
                        c = "static_cast<M_%s *>(%s)" % (k.ad, c)
                    return c
                c = a.cev(z, tt[id(z)])
                ct = a.ct(tt[id(z)])
                return c if z.t == tt[id(z)] or "*" in ct else "%s(%s)" % (ct, c)
            a.kul_islev.add((k.yol, fn["ad"]))
            y = self.sirala(hep, lambda c: "f_%s_%s(%s)" % (k.ad, fn["ad"], ", ".join(c)), rt, cv, saf=False)
            return y
        a.geri[(k.yol, fn["ad"])] = a.geri.get((k.yol, fn["ad"]), 0) + 1
        h = "no(%s)" % x.c if x else "bt_" + k.ad
        hep = argx
        c = self.sirala(hep, lambda c: "cag(%s, %s%s)" % (h, a.SN(fn["ad"]), "".join(", " + z for z in c)), "Variant", self.vk, saf=False)
        if rt == "void":
            return X(c.c, "void", False)
        return X(a.cev(X("Variant(%s)" % c.c, "Variant"), rt) if rt != "Variant" else c.c, rt, False)

    def motor_cagri(self, x, ad, arg, tekil=False, durgan=False):
        a = self.a
        s = x.t[2:]
        ms, m = a.api.metot(s, ad)
        if not m:
            # türü daha geniş bilinen nesne: betik işlevi olabilir
            if s in ("Node", "Node3D", "Object", "RefCounted", "Resource") or not tekil:
                a.geri[("?", ad)] = a.geri.get(("?", ad), 0) + 1
                return self.sirala([x] + arg, lambda c: "cag(%s, %s%s)" % (c[0], a.SN(ad), "".join(", " + z for z in c[1:])), "Variant",
                                   lambda z: a.cev(z, "o:Object") if z is x else self.vk(z), saf=False)
            raise Olmaz("%s.%s motor işlevi yok" % (s, ad))
        if m["is_vararg"] or ad in ("get", "set", "call", "callv", "set_deferred", "connect", "disconnect", "is_connected", "get_indexed", "set_indexed"):
            if ad == "get" and len(arg) == 1 and arg[0].k and arg[0].t in ("String", "StringName"):
                n = a.gy.setdefault(re.fullmatch(r"sn\[(\d+)\]", a.cev(arg[0], "StringName")).group(0), len(a.gy))
                return X("nesne_uye_k(%s, %s, gy[%d])" % (a.cev(x, "o:Object"), a.cev(arg[0], "StringName"), n), "Variant", x.s)
            if ad == "get" and len(arg) == 1:
                return self.sirala([x] + arg, lambda c: "nesne_uye(%s, %s)" % (c[0], c[1]), "Variant", lambda z: a.cev(z, "o:Object") if z is x else a.cev(z, "StringName"))
            if ad in ("get", "call", "callv", "set", "emit_signal", "call_deferred", "set_deferred"):
                rt = a.api.tur(m["return_value"]["type"]) if m.get("return_value") else "void"
                c = self.sirala([x] + arg, lambda c: "cag(%s, %s%s)" % (c[0], a.SN(ad), "".join(", " + z for z in c[1:])), "Variant",
                                lambda z: a.cev(z, "o:Object") if z is x else self.vk(z), saf=False)
                return X(c.c if rt in ("Variant", "void") else a.cev(c, rt), rt, False)
            raise Olmaz("motor işlevi " + ad)
        par = m.get("arguments", [])
        arg = list(arg)
        for p in par[len(arg):]:
            if "default_value" not in p:
                raise Olmaz("eksik motor argümanı %s.%s" % (s, ad))
            arg.append(self.varsayilan(p["default_value"], a.api.tur(p["type"])))
        rt = a.api.tur(m["return_value"]["type"]) if m.get("return_value") else "void"
        tt = dict((id(z), a.api.tur(p["type"])) for z, p in zip(arg, par))
        saf = bool(m.get("is_const"))
        mb = a.MB(ms, m)

        def cv(z):
            if z is x:
                return a.cev(z, "o:Object") if a.ct(z.t) != "N" else z.c
            c = a.cev(z, tt[id(z)])
            ct = a.ct(tt[id(z)])
            if re.fullmatch(r"s[kn]\[\d+\]", c):
                return c
            return "(%s)(%s)" % (ct, c) if ct in ("bool", "int64_t", "double", "N") else ("%s(%s)" % (ct, c) if z.t != tt[id(z)] else c)
        if ms == "Node3D" and m["name"] == "set_position" and not tekil:
            os, om = a.api.metot("Node3D", "g" + m["name"][1:])
            mo = a.MB(os, om)
            return self.sirala([x] + arg, lambda c: "cg_ayar(%s, %s, %s)" % (mb, mo, ", ".join(c)), rt, cv, saf=saf)
        if durgan:
            y = self.sirala(arg, lambda c: "cgs<%s>(%s%s)" % (a.ct(rt), mb, "".join(", " + z for z in c)), rt, cv, saf=saf)
        elif tekil:
            y = self.sirala(arg, lambda c: "cg<%s>(%s, %s%s)" % (a.ct(rt), mb, x.c, "".join(", " + z for z in c)), rt, cv, saf=saf)
        else:
            y = self.sirala([x] + arg, lambda c: "cg<%s>(%s, %s%s)" % (a.ct(rt), mb, c[0], "".join(", " + z for z in c[1:])), rt, cv, saf=saf)
        return y

    def varsayilan(self, d, t):
        if t.startswith("o:") or d == "null":
            return X("Variant()", "null", True, True)
        if t in PACKED:
            return X("PA<%s>()" % t, t)
        if d in ("[]", "{}") or t.startswith("Array"):
            return X("Array()" if t.startswith("Array") else "Dictionary()", t)
        p = ayristir.Ayristirici(ayristir.belirtecle(d))
        x = Islev(self.a, self.b, None).ifade(p.ifade())
        return X(self.a.cev(x, t), t, True, True)

    def kurucu(self, t, arg):
        a, n = self.a, len(arg)
        at = [x.t for x in arg]
        if t in ("int", "float", "bool") and n == 1:
            x = arg[0]
            if x.t in SAYI or x.t == "Variant":
                return X(a.cev(x, t), t, x.s)
            if x.t in ("String", "StringName"):
                return X("(%s)Variant(%s).operator %s()" % (CT[t], a.cev(x, "String"), {"int": "int64_t", "float": "double", "bool": "bool"}[t]), t, x.s)
        if t == "String" and n == 1:
            return X("String(%s)" % a.cev(arg[0], "Variant"), t, arg[0].s) if at[0] not in ("String", "StringName") else X(a.cev(arg[0], "String"), t, arg[0].s)
        if t in ("StringName", "NodePath") and n == 1 and at[0] in ("String", "StringName", "NodePath"):
            return X("%s(%s)" % (t, arg[0].c), t, arg[0].s) if at[0] != t else arg[0]
        if t in ("Array", "Dictionary", "Callable") and n == 0:
            return X(t + "()", t)
        if t == "Array" and n == 1:
            if at[0].startswith("Array"):
                return arg[0]
            if at[0] in PACKED:
                return X(a.cev(arg[0], "Array"), t, arg[0].s)
        if t == "Dictionary" and n == 1 and at[0] == "Dictionary":
            return arg[0]
        if t in PACKED:
            if n == 0:
                return X("PA<%s>()" % t, t)
            if at[0].startswith("Array"):
                return X("PA<%s>(%s(%s))" % (t, t, arg[0].c), t, arg[0].s)
            if at[0] == t:
                return arg[0]
        if t in DEGER:
            if n == 0:
                return X(t + "()", t, True, True)
            if n == 1 and at[0] == "Variant":
                return X(a.cev(arg[0], t), t, arg[0].s)
            for k in a.api.yerlesik[t]["constructors"]:
                pr = [p["type"] for p in k.get("arguments", [])]
                if len(pr) == n and all(p == q or (p in ("float", "int") and q in ("int", "float", "Variant")) or (q == "Variant" and n == 3 and t == "Basis") or
                                        (q == "Variant" and n == 2 and p == "Vector3" and t == "Quaternion" and at[1] == "float") for p, q in zip(pr, at)):
                    tt = dict((id(z), p) for z, p in zip(arg, pr))

                    def cv(z):
                        c = a.cev(z, tt[id(z)])
                        return "(real_t)(%s)" % c if tt[id(z)] == "float" else ("(int32_t)(%s)" % c if tt[id(z)] == "int" else c)
                    if t == "Basis" and pr == ["Vector3"] * 3:
                        y = self.sirala(arg, lambda c: "basis_stn(%s)" % ", ".join(c), t, cv)
                    elif t == "Transform3D" and pr == ["Vector3"] * 4:
                        y = self.sirala(arg, lambda c: "Transform3D(basis_stn(%s), %s)" % (", ".join(c[:3]), c[3]), t, cv)
                    elif t == "Quaternion" and pr == ["Vector3"] * 2:
                        y = self.sirala(arg, lambda c: "q_yay(%s)" % ", ".join(c), t, cv)
                    else:
                        y = self.sirala(arg, lambda c: "%s(%s)" % (t, ", ".join(c)), t, cv)
                    y.k = all(z.k for z in arg)
                    return y
        raise Olmaz("kurucu %s(%s)" % (t, ", ".join(at)))

    F1 = {"sin": "std::sin", "cos": "std::cos", "tan": "std::tan", "acos": "acos_", "asin": "asin_", "atan": "std::atan", "exp": "std::exp", "log": "std::log",
          "sqrt": "std::sqrt", "absf": "absf_", "signf": "signf_", "floorf": "std::floor", "ceilf": "std::ceil", "deg_to_rad": "deg_to_rad_",
          "rad_to_deg": "rad_to_deg_", "sinh": "std::sinh", "cosh": "std::cosh", "tanh": "std::tanh"}
    F2 = {"minf": "minf_", "maxf": "maxf_", "atan2": "std::atan2", "pow": "std::pow", "fmod": "std::fmod", "fposmod": "fposmod_"}
    F3 = {"clampf": "clampf_", "lerpf": "lerpf_", "smoothstep": "smoothstep_", "move_toward": "move_toward_"}

    def gislev(self, ad, arg):
        """genel işlevler"""
        a, n = self.a, len(arg)
        at = [x.t for x in arg]
        fl = lambda z: a.cev(z, "float")      # noqa: E731
        it = lambda z: a.cev(z, "int")      # noqa: E731
        for d, k in ((self.F1, 1), (self.F2, 2), (self.F3, 3)):
            if ad in d and n == k:
                a.kul_genel.add((ad, k))
                return self.sirala(arg, lambda c: "%s(%s)" % (d[ad], ", ".join(c)), "float", fl)
        if ad == "round" and n == 1 and at[0] in ("float", "int"):
            return X("Math::round(%s)" % arg[0].c, "float", arg[0].s) if at[0] == "float" else arg[0]
        if ad == "roundf":
            return X("Math::round(%s)" % fl(arg[0]), "float", arg[0].s)
        if ad in ("floor", "ceil") and at[0] in ("float", "int"):
            return X("std::%s(%s)" % (ad, arg[0].c), "float", arg[0].s) if at[0] == "float" else arg[0]
        if ad in ("floori", "ceili", "roundi"):
            f = {"floori": "std::floor", "ceili": "std::ceil", "roundi": "Math::round"}[ad]
            return X("(int64_t)%s(%s)" % (f, fl(arg[0])), "int", arg[0].s)
        if ad in ("absi", "signi"):
            return X("%s_(%s)" % (ad, it(arg[0])), "int", arg[0].s)
        if ad in ("abs", "sign") and at[0] in ("int", "float"):
            return X("%s%s_(%s)" % (ad, "i" if at[0] == "int" else "f", arg[0].c), at[0], arg[0].s)
        if ad in ("mini", "maxi", "posmod", "clampi"):
            return self.sirala(arg, lambda c: "%s_(%s)" % (ad, ", ".join(c)), "int", it)
        if ad in ("min", "max") and n >= 2 and len(set(at)) == 1 and at[0] in ("int", "float"):
            u = "i" if at[0] == "int" else "f"

            def kur(c):
                r = c[0]
                for z in c[1:]:
                    r = "%s%s_(%s, %s)" % (ad, u, r, z)
                return r
            return self.sirala(arg, kur, at[0])
        if ad == "clamp" and set(at) <= {"int", "float"} and len(set(at)) == 1:
            return self.sirala(arg, lambda c: "clamp%s_(%s)" % ("i" if at[0] == "int" else "f", ", ".join(c)), at[0])
        if ad == "lerp" and at[0] in ("Vector3", "Quaternion", "Color", "Vector2") and at[1] == at[0]:
            m = "slerp" if at[0] == "Quaternion" else "lerp"
            return self.sirala(arg, lambda c: "(%s).%s(%s, (real_t)(%s))" % (c[0], m, c[1], c[2]), at[0], lambda z: fl(z) if z is arg[2] else z.c)
        if ad == "lerp" and set(at) <= {"int", "float"}:
            return self.sirala(arg, lambda c: "lerpf_(%s)" % ", ".join(c), "float", fl)
        if ad in ("is_nan", "is_inf", "is_finite", "is_zero_approx", "is_equal_approx"):
            f = {"is_nan": "std::isnan", "is_inf": "std::isinf", "is_finite": "std::isfinite", "is_zero_approx": "Math::is_zero_approx", "is_equal_approx": "Math::is_equal_approx"}[ad]
            return self.sirala(arg, lambda c: "%s(%s)" % (f, ", ".join(c)), "bool", fl)
        if ad in ("wrapf", "inverse_lerp", "remap", "snappedf", "rotate_toward", "ease", "pingpong", "db_to_linear", "linear_to_db",
                  "randf", "randf_range", "randfn"):
            return self.sirala(arg, lambda c: "UtilityFunctions::%s(%s)" % (ad, ", ".join(c)), "float", fl, saf=not ad.startswith("rand"))
        if ad in ("lerp_angle", "angle_difference"):
            return self.sirala(arg, lambda c: "%s(%s)" % ("aci_ara_" if ad == "lerp_angle" else "aci_fark_", ", ".join(c)), "float", fl)
        if ad in ("wrapi", "randi", "randi_range", "snappedi", "nearest_po2"):
            return self.sirala(arg, lambda c: "(int64_t)UtilityFunctions::%s(%s)" % (ad, ", ".join(c)), "int", it, saf=not ad.startswith("rand"))
        if ad == "str" and n == 1:
            return X("str_(%s)" % a.cev(arg[0], "Variant"), "String", arg[0].s)
        if ad == "str":
            return self.sirala(arg, lambda c: "UtilityFunctions::str(%s)" % ", ".join(c), "String", lambda z: a.cev(z, "Variant"))
        if ad in ("print", "printerr", "push_warning", "push_error", "printt", "prints"):
            return self.sirala(arg, lambda c: "UtilityFunctions::%s(%s)" % (ad, ", ".join(c)), "void", lambda z: "Variant(%s)" % a.cev(z, "Variant"), saf=False)
        if ad == "is_instance_valid":
            x = arg[0]
            if x.t == "Variant":
                return X("(ham(%s) != nullptr)" % x.c, "bool", x.s)
            return X(self.bool_(x), "bool", x.s)
        if ad == "len" and at[0].startswith("Array"):
            return X("dz_n(%s)" % arg[0].c, "int", arg[0].s)
        if ad == "typeof" and at[0] == "Variant":
            return X("(int64_t)vt(%s)" % arg[0].c, "int", arg[0].s)
        if ad == "hash":
            return X("(int64_t)UtilityFunctions::hash(%s)" % a.cev(arg[0], "Variant"), "int", arg[0].s)
        if ad == "instance_from_id":
            return X("gdi::gdextension_interface_object_get_instance_from_id((GDObjectInstanceID)(%s))" % it(arg[0]), "o:Object", arg[0].s)
        if ad == "range":
            if n == 1:
                return X("aralik(0, %s, 1)" % it(arg[0]), "Array", arg[0].s)
            return self.sirala(arg, lambda c: "aralik(%s%s)" % (", ".join(c), ", 1" if n == 2 else ""), "Array", it)
        if ad == "load":
            return X("RO(yukle_kaynak(%s))" % a.cev(arg[0], "String"), "o:Resource", False)
        if ad == "weakref":
            return X("Variant(UtilityFunctions::weakref(%s))" % a.cev(arg[0], "Variant"), "Variant", arg[0].s)
        if ad in a.api.islev and ad in ("min", "max", "clamp", "lerp", "abs", "sign", "floor", "ceil", "round", "snapped", "wrap", "is_same", "typeof"):
            rt = a.api.islev[ad]["return_type"]
            return self.sirala(arg, lambda c: "UtilityFunctions::%s(%s)" % (ad, ", ".join(c)), rt, lambda z: "Variant(%s)" % a.cev(z, "Variant"))
        return None

    def yerlesik_metot(self, x, ad, arg):
        a = self.a
        t = "Array" if x.t.startswith("Array") else x.t
        et = x.t[6:-1] if x.t.startswith("Array[") else "Variant"
        if t == "StringName":
            x, t = X("String(%s)" % x.c, "String", x.s), "String"
        if t == "Callable" and ad in ("call", "is_valid", "is_null"):      # motorun kendi yöntemi, devingen
            y = self.sirala([x] + arg, lambda c: "dcag(%s, %s%s)" % (c[0], a.SN(ad), "".join(", " + z for z in c[1:])), "Variant", self.vk, saf=False)
            return y if ad == "call" else X(a.cev(y, "bool"), "bool", False)
        if t in ("null", "Callable", "Signal"):
            raise Olmaz("%s.%s()" % (t, ad))
        m = a.api.yerlesik.get(t, {}).get("_m", {}).get(ad)
        if not m:
            raise Olmaz("%s.%s() yok" % (t, ad))
        if m["is_vararg"]:
            raise Olmaz("%s.%s()" % (t, ad))
        rt = m.get("return_type") or "void"
        rt = "int" if rt.startswith("enum::") else rt
        par = m.get("arguments", [])
        saf = bool(m["is_const"] or m["is_static"]) and t in DEGER or ad in ("size", "is_empty", "has", "get", "find", "keys", "values", "back", "front", "max", "min")
        if t.startswith("Array") and ad == "size":
            return X("dz_n(%s)" % x.c, "int", x.s)
        if t.startswith("Array") and ad == "is_empty":
            return X("(dz_n(%s) == 0)" % x.c, "bool", x.s)
        if t == "Dictionary" and ad in ("size", "is_empty"):
            return X("sz_n(%s)" % x.c, "int", x.s) if ad == "size" else X("(sz_n(%s) == 0)" % x.c, "bool", x.s)
        if t == "Dictionary" and ad == "clear":
            return X("sz_sil(%s)" % x.c, "void", False)
        if t == "Dictionary" and ad == "erase" and arg[0].t in ("String", "Variant", "StringName", "int"):
            tam = arg[0].t == "int"
            return self.sirala([x] + arg, lambda c: "sz_at(%s, %s, %s)" % (c[0], self.sanah(c[1]), c[1]) if self.sanah(c[1]) != c[1] else
                               "[&]{ const Dictionary &d_ = %s; const auto &k_ = %s; return sz_at(d_, k_, %s); }()" % (c[0], c[1], "V(k_)" if tam else "k_"), "bool", lambda z: z.c if z is x else ("(int64_t)(%s)" % z.c if tam else self.vk(z)))
        if t == "String" and ad in ("length", "is_empty"):
            return X("str_boy(%s)" % x.c, "int", x.s) if ad == "length" else X("(str_n(%s) == 0)" % x.c, "bool", x.s)
        if t in PACKED:
            if ad == "size":
                return X("(%s).n()" % x.c, "int", x.s)
            if ad == "is_empty":
                return X("((%s).n() == 0)" % x.c, "bool", x.s)
        if t == "Dictionary" and ad == "get":
            return self.sozluk_al(x, arg[0], arg[1] if len(arg) > 1 else None)
        if t == "Dictionary" and ad == "has":
            return self.sozluk_var(x, arg[0])
        if x.t == "Array" and ad == "has":
            return self.sirala([x] + arg, lambda c: "dz_var(%s, %s)" % (c[0], c[1]), "bool", lambda z: z.c if z is x else self.vk(z), saf=True)
        for p, z in zip(par, arg):
            if p["type"] == "Callable":
                raise Olmaz("%s.%s(Callable)" % (t, ad))
        tt = {}
        for z, p in zip(arg, par):
            tt[id(z)] = "int" if p["type"].startswith("enum::") else p["type"]
        for p in par[len(arg):]:
            if "default_value" not in p:
                raise Olmaz("eksik argüman %s.%s" % (t, ad))
            if t in DEGER:
                break
            z = self.varsayilan(p["default_value"], p["type"])
            z.t = p["type"] if z.t != "null" else z.t
            tt[id(z)] = p["type"]
            arg = arg + [z]

        def cv(z):
            if z is x:
                return z.c
            q = tt[id(z)]
            if q == "Variant":
                if et != "Variant" and ad in ("append", "push_back", "has", "find", "insert", "fill", "erase") and z.t != et and et in ("int", "float"):
                    return "V(%s)" % a.cev(z, et)
                return self.vk(z)
            c = a.cev(z, q)
            if q == "float" and t in DEGER:
                return "(real_t)(%s)" % c
            if q in PACKED:
                return "*(%s).p" % c
            return c
        cag = {"get_axis": "get_axis", "get_angle": "get_angle"}.get(ad, ad)
        if x.c.endswith("::"):
            kur = lambda c: "%s%s(%s)" % (x.c, cag, ", ".join(c))      # noqa: E731
            y = self.sirala(arg, kur, rt, cv, saf=saf)
        else:
            nk = "->" if t in PACKED else "."
            al = (lambda c: "(%s).p->%s(%s)" % (c[0], cag, ", ".join(c[1:]))) if nk == "->" else (lambda c: "(%s).%s(%s)" % (c[0], cag, ", ".join(c[1:])))
            # yazan yöntem geçiciye değil asıl değişkene uygulanmalı: Dizi/Sözlük/PA başvurudur, String ve değer türleri kopya döndürür
            y = self.sirala([x] + arg, al, rt, cv, saf=saf)
        a.kul_metot[(t, ad)] = 1
        if rt == "float":
            y.c = "(double)" + y.c if y.c[0] == "(" or y.c[0].isalpha() else "(double)(%s)" % y.c
        elif rt == "int":
            y.c = "(int64_t)" + y.c
        elif rt == "void" and t in PACKED | {}.keys():
            pass
        if rt in PACKED:
            y.c = "PA<%s>(%s)" % (rt, y.c)
        if t.startswith("Array") and rt == "Variant" and et != "Variant":
            return X(a.cev(y, et), et, y.s)
        return y

    # --- atama ---
    def sozluk_yaz(self, x, i, v):
        g = self.yeni("v")
        d = v.t in SAYI or v.t in DEGER or v.t in ("String", "StringName", "Array", "Dictionary") or v.t.startswith("Array[")
        k = "(int64_t)(%s)" % i.c if i.t == "int" else self.sanah(self.vk(i))
        return "{ %s %s = %s; %s s_ = %s; sz_yaz(s_, %s, %s); }" % (self.a.ct(v.t) if d else "Variant", g, v.c if d else self.a.cev(v, "Variant"),
                                                                  "const Dictionary &" if i.s and x.s else "Dictionary", x.c, k, g)

    def yaz(self, h, v):
        """h = v; v: X (tek kez kullanılır). Dönüş: deyim"""
        a = self.a
        k = h["k"]
        if k == "par":
            return self.yaz(h["a"], v)
        if k == "ad":
            ad = h["ad"]
            y = self.yerel(ad)
            if y:
                return "%s = %s;" % (y[0], a.cev(v, y[1]))
            kb, vv = self.b.sinifi("var", ad)
            if vv:
                return self.yaz_uye(X("self", self.b.t), ad, v)
            kb, vv = self.b.sinifi("svar", ad)
            if vv:
                t = a.uye_turu(kb, ad)      # get/set'li durağan burada elenir
                kb.kul_st[ad] = t
                return "st_%s->s_%s(%s);" % (kb.ad, ad, self.donus(v, t))
            if a.api.ozellik(self.b.motor, ad)[1]:
                return self.yaz_uye(X("no(self)", "o:" + self.b.motor), ad, v)
            raise Olmaz("yazılamaz ad " + ad)
        if k == "uye":
            if h["a"]["k"] in ("ad", "uye", "dizin", "cagri", "par", "self", "as"):
                x = self.ifade(h["a"])
                if x.t in DEGER:
                    g = self.yeni("d")
                    y = self.yerel(h["a"]["ad"]) if h["a"]["k"] == "ad" else None
                    if y:
                        return self.bilesen(y[0], x.t, h["ad"], v)
                    gv = self.yeni("v")
                    return "{ auto %s = %s; %s %s = %s; %s %s }" % (gv, v.c, a.ct(x.t), g, x.c, self.bilesen(g, x.t, h["ad"], X(gv, v.t)), self.yaz(h["a"], X(g, x.t)))
                if x.t == "Variant":
                    g, gv = self.yeni("d"), self.yeni("v")
                    ic = ""
                    if h["a"]["k"] != "cagri":
                        ic = " if (vt(%s) != 24) { %s }" % (g, self.yaz(h["a"], X(g, "Variant")))
                    return "{ Variant %s = %s; Variant %s = %s; dyaz(%s, %s, %s);%s }" % (gv, a.cev(v, "Variant"), g, x.c, g, a.SN(h["ad"]), gv, ic)
                if x.t == "Dictionary":
                    return self.sozluk_yaz(x, X(a.SK(h["ad"]), "String", True, True), v)
                return self.yaz_uye(x, h["ad"], v)
            raise Olmaz("atama hedefi")
        if k == "dizin":
            x, i = self.ifade(h["a"]), self.ifade(h["i"])
            t = x.t
            gv = self.yeni("v")
            if t.startswith("Array"):
                et = t[6:-1] if t != "Array" else None
                vt = et if et in ("int", "float", "String", "Vector3", "bool") else v.t
                c = a.cev(v, vt) if vt != "null" else "Variant()"
                if v.t[:2] in ("s:", "o:", "S:"):
                    c = a.cev(v, "Variant")
                return "{ auto %s = %s; vy(dz_yaz(%s, %s), %s); }" % (gv, c, x.c, a.cev(i, "int"), gv)
            if t == "Dictionary":
                return self.sozluk_yaz(x, i, v)
            if t in PACKED:
                return "{ auto %s = %s; pa_yaz(%s, %s, %s); }" % (gv, a.cev(v, PACKED[t]), x.c, a.cev(i, "int"), gv)
            if t in ("Vector3", "Vector2"):
                g = self.yeni("d")
                return "{ auto %s = %s; %s %s = %s; %s[%s] = (real_t)%s; %s }" % (gv, a.cev(v, "float"), t, g, x.c, g, a.cev(i, "int"), gv, self.yaz(h["a"], X(g, t)))
            if t == "Variant":
                g = self.yeni("d")
                ic = "" if h["a"]["k"] == "cagri" else " if (deger_mi(%s)) { %s }" % (g, self.yaz(h["a"], X(g, "Variant")))
                return "{ Variant %s = %s; Variant %s = %s; dizin_yaz(%s, %s, %s);%s }" % (gv, a.cev(v, "Variant"), g, x.c, g, self.vk(i), gv, ic)
            raise Olmaz("dizine yazım " + t)
        raise Olmaz("atama hedefi " + k)

    def donus(self, v, t):
        c = self.a.cev(v, t)
        ct = self.a.ct(t)
        return c if v.t == t or "*" in ct else "%s(%s)" % (ct, c)

    def bilesen(self, g, t, ad, v):
        a = self.a
        u = a.api.yerlesik[t]["_u"].get(ad)
        if not u:
            raise Olmaz("%s.%s yazımı" % (t, ad))
        c = a.cev(v, u)
        if t == "Basis":
            return "%s.set_column(%d, %s);" % (g, "xyz".index(ad), c)
        if ad == "end":
            return "%s.set_end(%s);" % (g, c)
        if t == "Color" and ad not in "rgba":
            raise Olmaz("Color." + ad)
        if u == "float":
            c = "(real_t)(%s)" % c
        elif u == "int":
            c = "(int32_t)(%s)" % c
        return "%s.%s = %s;" % (g, ad, c)

    def yaz_uye(self, x, ad, v):
        a, t = self.a, x.t
        if t.startswith("s:"):
            b = a.betik(t[2:])
            k, vv = b.sinifi("var", ad)
            if vv:
                tt = a.uye_turu(k, ad)
                if ad in k.d["ozellik"]:
                    # Object::set: GDScript'in içerden yazışındaki gibi set işlevi koşar
                    return "{ Variant v_ = %s; N o_ = no(%s); if (o_) uye_yaz(o_, %s, v_); else hata(\"boş nesneye yazım\"); }" % (a.cev(v, "Variant"), x.c, a.SN(ad))
                k.kul_uye[ad] = tt
                p = x.c if x.c == "self" else "nn(%s)" % x.c
                return "%s->s_%s(%s);" % (p, ad, self.donus(v, tt))
            k, vv = b.sinifi("svar", ad)
            if vv:
                t = "S:" + b.yol
            else:
                x = X(a.cev(x, "o:" + b.motor), "o:" + b.motor)
                t = x.t
        if t.startswith("S:"):
            b = a.betik(t[2:])
            k, vv = b.sinifi("svar", ad)
            if not vv:
                raise Olmaz("durağan yok " + ad)
            tt = a.uye_turu(k, ad)
            k.kul_st[ad] = tt
            return "st_%s->s_%s(%s);" % (k.ad, ad, self.donus(v, tt))
        if t.startswith("o:"):
            s, o = a.api.ozellik(t[2:], ad)
            if not o or not o.get("setter"):
                if t[2:] in ("Node3D", "Node", "Object", "RefCounted"):
                    return "{ Variant v_ = %s; Variant h_ = %s; dyaz(h_, %s, v_); }" % (a.cev(v, "Variant"), a.cev(x, "Variant"), a.SN(ad))
                raise Olmaz("%s.%s yazılamaz" % (t, ad))
            arg = [v]
            if "index" in o:
                arg = [X("(int64_t)%d" % o["index"], "int", True, True), v]
            return self.motor_cagri(x, o["setter"], arg).c + ";"
        raise Olmaz("yazım %s.%s" % (t, ad))

    # --- deyimler ---
    def blok(self, g, d):
        self.kap.append({})
        c = []
        for x in g:
            c.append(CIKIS * d + self.deyim(x, d))
        self.kap.pop()
        return "\n".join(c)

    def deyim(self, s, d):
        k = s["k"]
        try:
            return getattr(self, "d_" + k)(s, d)
        except Olmaz as o:
            if "satır" not in str(o):
                raise Olmaz("satır %d: %s" % (s["s"], o))
            raise

    def d_ifade(self, s, d):
        e = s["e"]
        if e["k"] == "sabit":
            return ";"
        x = self.ifade(e)
        return "(void)(%s);" % x.c if x.t != "void" else x.c + ";"

    def d_break(self, s, d):
        return "break;"

    def d_continue(self, s, d):
        return "continue;"

    def tanimla(self, ad, t):
        c = "l_" + cad(ad)
        self.kap[-1][ad] = (c, t)
        return c

    def d_var(self, s, d):
        a = self.a
        if s["e"] and s["e"]["k"] == "lambda":
            return self.lambda_yerel(s, d)
        if s["tur"]:
            t = a.tur(s["tur"], self.b)
            x = self.ifade(s["e"]) if s["e"] else None
            ip = t == "Variant" and a.ipucu.get("%s.%s:%s" % (self.b.ad, self.f["ad"] if self.f else "", s["ad"]))
            if ip:
                t = a.ipucu_tur(ip, self.b)
        elif s["e"] is None:
            t, x = "Variant", None
        else:
            x = self.ifade(s["e"])
            t = x.t if s["cikar"] or s.get("sabit") or not self.yeniden(s["ad"]) else "Variant"
            ip = a.ipucu.get("%s.%s:%s" % (self.b.ad, self.f["ad"] if self.f else "", s["ad"]))
            if ip:
                t = a.ipucu_tur(ip, self.b)
            if t == "null":
                t = "Variant"
            if t == "void":
                t = "Variant"
                raise Olmaz("void değişken")
        if t[:2] in ("S:", "E:") or t[:3] in ("EN:", "SE:"):
            if t[0] == "S" and t[1] == ":":
                self.kap[-1][s["ad"]] = (x.c, t)
                return ";"
            raise Olmaz("sınıf değişkeni")
        ct = a.ct(t)
        c = self.donus(x, t) if x else None
        n = self.tanimla(s["ad"], t)
        if c is None:
            c = {"bool": "false", "int": "0", "float": "0.0"}.get(t, "nullptr" if ct == "N" or "*" in ct else "%s()" % ct)
        if t.startswith("Array[") and s["e"] and s["e"]["k"] == "dizi":
            c = self.tipli(t, c)
        return "%s %s = %s;" % (ct, n, c)

    def yeniden(self, ad):
        """yerel değişken gövdede yeniden atanıyor mu (atanmıyorsa türsüz bildirim de değerinin türündedir)"""
        if not hasattr(self, "atananlar"):
            self.atananlar = set()

            def gez(n):
                if isinstance(n, dict):
                    if n.get("k") == "ata":
                        h = n["h"]
                        while h["k"] in ("dizin", "uye", "par"):
                            h = h["a"]
                        if h["k"] == "ad":
                            self.atananlar.add(h["ad"])
                    for v in n.values():
                        gez(v)
                elif isinstance(n, (list, tuple)):
                    for v in n:
                        gez(v)
            gez(self.f["govde"] if self.f else None)
        return ad in self.atananlar

    def tipli(self, t, c):
        et = t[6:-1]
        if et in TIPNO:
            return "tipli_dizi(%d, %s)" % (TIPNO[et], c)
        raise Olmaz("türlü dizi " + t)

    def d_ata(self, s, d):
        op = s["op"]
        if op == "=":
            v = self.ifade(s["e"])
            if v.t == "void":
                raise Olmaz("void atama")
            return self.yaz(s["h"], v)
        x = self.ifade(s["h"])
        h = s["h"]
        while h["k"] in ("dizin", "uye"):
            if h["k"] == "dizin" and not self.ifade(h["i"]).s:
                raise Olmaz("yan etkili dizinle birleşik atama")
            h = h["a"]
        return self.yaz(s["h"], self.islem(op[:-1], x, self.ifade(s["e"])))

    def d_if(self, s, d):
        if "'_yerel'" in repr(s["dal"][0][0]):      # yerel yola geçiş satırı: C++'ta yok
            return ";"
        c = []
        for i, (k, g) in enumerate(s["dal"]):
            kx = self.bool_(self.ifade(k))
            c.append("%sif (%s) {\n%s\n%s}" % ("" if i == 0 else " else ", kx, self.blok(g, d + 1), CIKIS * d))
        if s["yok"] is not None:
            c.append(" else {\n%s\n%s}" % (self.blok(s["yok"], d + 1), CIKIS * d))
        return "".join(c)

    def d_while(self, s, d):
        return "while (%s) {\n%s\n%s}" % (self.bool_(self.ifade(s["e"])), self.blok(s["g"], d + 1), CIKIS * d)

    def d_return(self, s, d):
        r = self.don
        if s["e"] is None:
            return "return;" if r == "void" else "return %s();" % self.a.ct(r)
        x = self.ifade(s["e"])
        if r == "void":
            return "{ %s; return; }" % x.c
        if x.t == "void":
            return "{ %s; return Variant(); }" % x.c
        return "return %s;" % self.donus(x, r)

    def d_match(self, s, d):
        x = self.ifade(s["e"])
        g = self.yeni("m")
        c = ["{ %s %s = %s;\n%s" % (self.a.ct(x.t), g, x.c, CIKIS * d)]
        ilk = True
        for des, kos, govde in s["dal"]:
            ks = []
            for p in des:
                if p is None:
                    ks.append("true")
                else:
                    ks.append(self.islem("==", X(g, x.t), self.ifade(p)).c)
            kk = " || ".join(ks)
            if kos is not None:
                kk = "(%s) && %s" % (kk, self.bool_(self.ifade(kos)))
            c.append("%sif (%s) {\n%s\n%s}" % ("" if ilk else " else ", kk, self.blok(govde, d + 1), CIKIS * d))
            ilk = False
        c.append(" }")
        self.matchde = True
        return "".join(c)

    def d_for(self, s, d):
        a = self.a
        e = s["e"]
        i = self.yeni("i")
        ic = CIKIS * (d + 1)
        self.kap.append({})
        try:
            ar = None
            if e["k"] == "cagri" and e["f"]["k"] == "ad" and e["f"]["ad"] == "range" and not self.b.sinifi("func", "range")[1]:
                ar = [self.ifade(x) for x in e["arg"]]
            else:
                l = self.sabit_ogeler(e)
                x = X(self.sabit_dizi(l), "Array") if l else self.ifade(e)
                if x.t.startswith("Array") and re.fullmatch(r"\(cs_\w+->\w+ \+ cs_\w+->\w+\)", x.c):      # iki sabit dizinin toplamı
                    x = X(self.sabit_dizi_kod(x.c), x.t)
                if x.t == "int":
                    ar = [x]
            if ar is not None:
                vt = a.tur(s["tur"], self.b) if s["tur"] else "int"
                cs = [a.cev(z, "int") for z in ar]
                b0, son, ad = ("0", cs[0], "1") if len(cs) == 1 else (cs[0], cs[1], cs[2] if len(cs) > 2 else "1")
                n = self.tanimla(s["ad"], vt)
                g = self.blok(s["g"], d + 1)
                if ad == "1":
                    return "for (int64_t %s = %s, s%s = %s; %s < s%s; %s++) {\n%s%s %s = %s;\n%s\n%s}" % (
                        i, b0, i, son, i, i, i, ic, a.ct(vt), n, a.cev(X(i, "int"), vt), g, CIKIS * d)
                return "for (int64_t %s = %s, s%s = %s, d%s = %s; d%s > 0 ? %s < s%s : %s > s%s; %s += d%s) {\n%s%s %s = %s;\n%s\n%s}" % (
                    i, b0, i, son, i, ad, i, i, i, i, i, i, i, ic, a.ct(vt), n, a.cev(X(i, "int"), vt), g, CIKIS * d)
            t = x.t
            if t.startswith("Array"):
                et = t[6:-1] if t != "Array" else "Variant"
                vt = a.tur(s["tur"], self.b) if s["tur"] else et
                n = self.tanimla(s["ad"], vt)
                g = self.blok(s["g"], d + 1)
                return "{ const Array %sk%s = %s; for (int64_t %s = 0; %s < dz_n(k%s); %s++) {\n%s%s %s = %s;\n%s\n%s} }" % (
                    "&" if x.c.startswith("da[") else "", i, x.c, i, i, i, i, ic, a.ct(vt), n, a.cev(X("dz_oku(k%s, %s)" % (i, i), "Variant"), vt), g, CIKIS * d)
            if t == "Dictionary":
                vt = a.tur(s["tur"], self.b) if s["tur"] else "Variant"
                n = self.tanimla(s["ad"], vt)
                g = self.blok(s["g"], d + 1)
                return "{ Array k%s = (%s).keys(); for (int64_t %s = 0; %s < dz_n(k%s); %s++) {\n%s%s %s = %s;\n%s\n%s} }" % (
                    i, x.c, i, i, i, i, ic, a.ct(vt), n, a.cev(X("dz_oku(k%s, %s)" % (i, i), "Variant"), vt), g, CIKIS * d)
            if t in PACKED:
                et = PACKED[t]
                vt = a.tur(s["tur"], self.b) if s["tur"] else et
                n = self.tanimla(s["ad"], vt)
                g = self.blok(s["g"], d + 1)
                return "{ %s k%s = %s; for (int64_t %s = 0; %s < k%s.n(); %s++) {\n%s%s %s = %s;\n%s\n%s} }" % (
                    a.ct(t), i, x.c, i, i, i, i, ic, a.ct(vt), n, a.cev(X("(%s)pa_oku(k%s, %s)" % (a.ct(et), i, i), et), vt), g, CIKIS * d)
            if t == "Variant":
                vt = a.tur(s["tur"], self.b) if s["tur"] else "Variant"
                n = self.tanimla(s["ad"], vt)
                g = self.blok(s["g"], d + 1)
                return "for (Yineleyici k%s(%s); k%s.var; k%s.ilerle()) {\n%s%s %s = %s;\n%s\n%s}" % (
                    i, x.c, i, i, ic, a.ct(vt), n, a.cev(X("k%s.al()" % i, "Variant"), vt), g, CIKIS * d)
            raise Olmaz("for " + t)
        finally:
            self.kap.pop()

    def imza(self):
        a, f = self.a, self.f
        self.don = a.islev_turu(self.b, f)
        p = []
        if not f["static"]:
            p.append("M_%s *self" % self.b.ad)
        for x in f["par"]:
            t = a.par_turu(self.b, f, x)
            p.append("%s %s" % (a.ct(t), self.tanimla(x["ad"], t)))
        return "%s f_%s_%s(%s)" % (a.ct(self.don), self.b.ad, f["ad"], ", ".join(p))

    def tam(self):
        f = self.f
        if f["govde"] is None:
            raise Olmaz("ayrıştırılamadı: %s" % f["neden"])
        if f["await"]:
            raise Olmaz("await")
        im = self.imza()
        gv = f["govde"]
        if (self.b.ad, f["ad"]) in self.a.girisler:      # kancadan önceki satırları GDScript zaten koştu: C++ bir daha koşarsa süre iki kat akar
            k = next((i for i, s in enumerate(gv) if s["k"] == "if" and "'_yerel'" in repr(s["dal"][0][0])), 0)
            if any(s["k"] == "var" for s in gv[:k]):
                raise Olmaz("kancadan önce yerel değişken var; kanca işlevin başına alınmalı")
            gv = gv[k:]
        g = self.blok(gv, 1)
        son = "" if self.don == "void" else "\n\treturn %s();" % self.a.ct(self.don) if "*" not in self.a.ct(self.don) and self.a.ct(self.don) != "N" else "\n\treturn nullptr;"
        return im, "%s {\n%s%s%s\n}\n" % (im, self.bol_kodu(), g, son)

    def bol_kodu(self):
        """Hata arama (-DHIZ_BOL): HIZ_KAPALI ortamında adı geçen işlev GDScript hâliyle çalışır (bol.py ikili arar)"""
        a, f = self.a, self.f
        gir = (self.b.ad, f["ad"]) in a.girisler
        x = [a.cev(X("l_" + p["ad"], a.par_turu(self.b, f, p)), "Variant") for p in f["par"]]
        c = "cag(%s, %s%s)" % ("bt_" + self.b.ad if f["static"] else "no(self)", a.SN(f["ad"]), "".join(", " + z for z in x))
        if self.don != "void":
            c = "return " + (a.cev(X("Variant(%s)" % c, "Variant"), self.don) if self.don != "Variant" else c)
        else:
            c += "; return"
        if gir:      # girişin GDScript hâli kancadan geri gelmesin
            c = "Variant y_; uye_oku(no(self), \"_yerel\", y_); uye_yaz(no(self), \"_yerel\", Variant()); %s; uye_yaz(no(self), \"_yerel\", y_); return" % c.rsplit("; return", 1)[0]
        return "#ifdef HIZ_BOL\n\tstatic const bool bol_ = bol_kapali(\"%s.%s\");\n\tif (bol_) { %s; }\n#endif\n" % (self.b.ad, f["ad"], c)


def liste_oku(yol):
    d, g = {}, []
    for h in open(yol, encoding="utf-8"):
        h = h.split("#")[0].strip()
        if not h:
            continue
        p = h.split()
        if p[0] == "giris":
            g.append((p[1].split(".")[0], p[1].split(".")[1]))
            continue
        if p[0].startswith("res://"):
            d.setdefault(p[0], []).extend(p[1:])
    return d, g


# ------------------------------------------------------------------------------------------------------------ üretim
def ayna_kodu(a, b, sm):
    """b betiğinin üyelerine erişim (sm: durağan değişkenler)"""
    k = sorted((b.kul_st if sm else b.kul_uye).items())
    ad = ("SM_" if sm else "M_") + b.ad
    ust = None if sm else b.ust
    h = ["struct %s : %s {" % (ad, "M_" + ust.ad if ust else "Ayna"), "\tenum { ID = %d };" % b.no]
    h.append("\tstatic int y_[%d];      // üyenin dizideki yeri (başta motorun bildirdiği sıradan)" % (len(k) + 1))
    for i, (u, t) in enumerate(k):
        ct = a.ct(t)
        if t.startswith("s:"):
            m = ct[:-2]
            h.append("\tOnb<%s> o_%s;" % (m, u))
            h.append("\t_FORCE_INLINE_ %s *g_%s() { return o_%s.al(u[y_[%d]]); }" % (m, u, u, i))
            h.append("\t_FORCE_INLINE_ void s_%s(%s *x) { u[y_[%d]] = V(no(x)); }" % (u, m, i))
        else:
            h.append("\t_FORCE_INLINE_ typename Uy<%s>::R g_%s() { return Uy<%s>::al(u[y_[%d]]); }" % (ct, u, ct, i))
            h.append("\t_FORCE_INLINE_ void s_%s(%s x) { vy(u[y_[%d]], x); }" % (u, ct, i))
    if sm:
        h.append("\tbool turu(int) const override { return false; }")
        h.append("\tvoid tazele_st() { u = *reinterpret_cast<Variant **>((char *)o + yer_durgan); }")
    else:
        h.append("\tbool turu(int id) const override { return id == ID%s; }" % (" || M_%s::turu(id)" % ust.ad if ust else ""))
        h.append("\tstatic %s *bos();" % ad)
    h.append("};")
    c = ["int %s::y_[%d];" % (ad, len(k) + 1)]
    if not sm:
        # boş nesne: bütün üyeler boş Variant'a bakar (GDScript hata verip işlevi bırakır; burada hata yazılır, sürer)
        c.append("%s *%s::bos() { static %s *b = nullptr; if (!b) { b = new %s(); b->u = new Variant[%d]; } hata(\"boş %s\"); return b; }" % (ad, ad, ad, ad, 2048, b.ad))
    c.append("static const char *const ad_%s[] = { %s };" % (ad, ", ".join([cdize(u) for u, t in k] + ["nullptr"])))
    # durağan değişkenlerin sırası: motor listelemiyor; bildirim sırası (derleyicininkiyle aynı) + değer doğrulaması
    if sm:
        sira = list(b.d["svar"])
        c.append("static const int sira_%s[] = { %s };" % (ad, ", ".join([str(sira.index(u)) for u, t in k] + ["-1"])))
    return "\n".join(h), "\n".join(c)


def uret(a, giris, cik, ayrinti):
    # sabit noktaya dek: çevrilemeyen işlev geri çağrıya düşer, onu çağıranlar yeniden derlenir
    while True:
        a.sn.clear(), a.sk.clear(), a.vk.clear(), a.mb.clear(), a.tk.clear(), a.geri.clear(), a.csabit.clear(), a.da.clear(), a.gy.clear()
        a.kul_islev, a.kul_genel, a.kul_metot = set(), set(), {}
        a.girisler = set(map(tuple, giris))
        for b in a.betikler.values():
            b.kul_uye.clear(), b.kul_st.clear(), b.kul_sb.clear()
        n0 = len(a.gerekce)
        govde, imza = {}, {}
        for yol, adlar in a.liste.items():
            b = a.betik(yol)
            for ad in dict.fromkeys(adlar):
                if (yol, ad) in a.gerekce:
                    continue
                f = b.d["func"].get(ad)
                if not f:
                    a.gerekce[(yol, ad)] = "işlev yok"
                    continue
                try:
                    im, g = Islev(a, b, f).tam()
                    imza[(yol, ad)] = im
                    govde.setdefault(yol, []).append(g)
                except Olmaz as o:
                    a.gerekce[(yol, ad)] = str(o)
        if len(a.gerekce) == n0:
            break
    os.makedirs(cik, exist_ok=True)
    # giriş kabukları
    gk, gb, eksik = [], [], []
    for bad, fad in giris:
        b = next(x for x in a.betikler.values() if x.ad == bad)
        if (b.yol, fad) not in imza:
            eksik.append("%s.%s: %s" % (bad, fad, a.gerekce.get((b.yol, fad))))
            continue
        f = b.d["func"][fad]
        ic = Islev(a, b, f)
        ic.imza()
        par = [] if f["static"] else ["const Variant &self_"]
        arg = [] if f["static"] else ["self"]
        for i, p in enumerate(f["par"]):
            t = ic.kap[-1][p["ad"]][1]
            par.append("const Variant &a%d_" % i)
            c = a.cev(X("a%d_" % i, "Variant"), t)
            arg.append(c)
        rt = a.islev_turu(b, f)
        cg = "f_%s_%s(%s)" % (b.ad, fad, ", ".join(arg))
        g = ["Variant HizYerel::%s_%s(%s) {" % (b.ad, fad, ", ".join(par)), "\tGiris g_;"]
        if not f["static"]:
            g.append("\tM_%s *self = mir<M_%s>(ham(self_));\n\tif (!self) { hata(\"giriş: %s aynası yok\"); return Variant(); }" % (b.ad, b.ad, b.ad))
        g.append("\t%s;\n\treturn Variant();\n}" % cg if rt == "void" else "\treturn %s;\n}" % a.cev(X(cg, rt), "Variant"))
        gk.append(("\tVariant %s_%s(%s);" % (b.ad, fad, ", ".join(par)), "\n".join(g)))
        gb.append('\tClassDB::bind_method(D_METHOD("%s_%s"%s), &HizYerel::%s_%s);' % (
            b.ad, fad, "".join(', "%s"' % p.split("&")[1] for p in par), b.ad, fad))
    bt = [b for b in a.betikler.values()]
    aynali = [b for b in bt]
    # üst sınıf önce
    sirali, gor = [], set()

    def ekle(b):
        if b.yol in gor:
            return
        gor.add(b.yol)
        if b.dis:
            ekle(b.dis)
        if b.ust:
            ekle(b.ust)
        sirali.append(b)
    for b in aynali:
        ekle(b)
    h = ["// ÜRETİLDİ: tools/hiz/cevir.py. Elle değiştirme.", "#pragma once", '#include "hiz_cekirdek.hpp"', '#include "hiz_yardimci.hpp"', "namespace hiz {"]
    h += ["struct M_%s;" % b.ad for b in sirali]
    h += ["extern StringName *sn;", "extern String *sk;", "extern Array *da;", "extern int (*gy)[%d];" % (len(a.betikler) + 2)]
    h += ["extern N bt_%s;" % b.ad for b in sirali]
    h += ["extern MB mb_%s_%s;" % k for k in sorted(a.mb)]
    h += ["extern TK tk_%s;" % k for k in sorted(a.tk)]
    h += ["N oto_%s_();\n#define oto_%s() mir<M_%s>(oto_%s_())" % (k, k, a.betik(y).ad, k) for k, y in a.oto.items() if y in a.betikler]
    ortak = ['#include "uretilen.hpp"', "namespace hiz {", "StringName *sn = nullptr;", "String *sk = nullptr;", "Variant *vk = nullptr, *vke = nullptr;", "uint32_t *vkh = nullptr;", "uint8_t *vkm = nullptr;", "Array *da = nullptr;",
             "int (*gy)[%d] = nullptr;" % (len(a.betikler) + 2)]
    ortak += ["N bt_%s = nullptr;" % b.ad for b in sirali]
    ortak += ['MB mb_%s_%s("%s", "%s", %dll);' % (s, m, s, m, o) for (s, m), o in sorted(a.mb.items())]
    ortak += ['TK tk_%s("%s");' % (k, k) for k in sorted(a.tk)]
    ortak += ['N oto_%s_() { static uint64_t id = 0; N o = id ? gdi::gdextension_interface_object_get_instance_from_id(id) : nullptr; if (!o) { o = oto_al("%s"); id = o ? gdi::gdextension_interface_object_get_instance_id(o) : 0; } return o; }' % (k, k)
              for k, y in a.oto.items() if y in a.betikler]
    kur, sil, snk = [], [], []
    for b in sirali:
        x, c = ayna_kodu(a, b, False)
        h.append(x)
        ortak.append(c)
        snk.append(("M_" + b.ad, len(b.kul_uye), b.ad, False))
    for b in sirali:
        if b.kul_st:
            x, c = ayna_kodu(a, b, True)
            h.append(x)
            h.append("extern SM_%s *st_%s;" % (b.ad, b.ad))
            ortak.append(c)
            ortak.append("SM_%s *st_%s = nullptr;" % (b.ad, b.ad))
            snk.append(("SM_" + b.ad, len(b.kul_st), b.ad, True))
            kur.append("\tst_%s = new SM_%s(); st_%s->o = bt_%s; st_%s->tazele_st();" % (b.ad, b.ad, b.ad, b.ad, b.ad))
            sil.append("\tdelete st_%s; st_%s = nullptr;" % (b.ad, b.ad))
    # hiç yazılmayan durağan değişkenler ve sabitler: başta bir kez
    for b in sirali:
        cs = sorted((k[1], t[0]) for k, t in a.csabit.items() if k[0] == b.ad)
        for on, liste in (("sb", sorted(b.kul_sb.items())), ("cs", cs)):
            if not liste:
                continue
            tn = "%s_t_%s" % (on.upper(), b.ad)
            h.append("struct %s {\n%s\n};\nextern %s *%s_%s;" % (tn, "\n".join("\t%s %s{};" % (a.ct(t), u) for u, t in liste), tn, on, b.ad))
            ortak.append("%s *%s_%s = nullptr;" % (tn, on, b.ad))
            kur.append("\t%s_%s = new %s();" % (on, b.ad, tn))
            if on == "cs":
                kur.append("\t{ Dictionary sz_ = sabitler(bt_%s);" % b.ad)
            for u, t in liste:
                oku = "\t{ Variant v; uye_oku(bt_%s, StringName(\"%s\"), v); " % (b.ad, u) if on == "sb" else "\t{ Variant v = sz_.get(StringName(\"%s\"), Variant()); " % u
                kur.append(oku + "%s_%s->%s = %s; }" % (on, b.ad, u, a.cev(X("v", "Variant"), t)))
            if on == "cs":
                kur.append("\t}")
            sil.append("\tdelete %s_%s; %s_%s = nullptr;" % (on, b.ad, on, b.ad))
    h += [im + ";" for im in imza.values()]
    h.append("} // namespace hiz")
    ortak.append("Ayna *ayna_yap(N o, N betik) {\n\tstd::vector<N> z;\n\tfor (N s = betik; s; s = ust_betik(s)) {")
    ortak += ["\t\tif (s == bt_%s) { Ayna *a = new M_%s(); a->o = o; a->bno = M_%s::ID; a->tazele(); return a; }" % (b.ad, b.ad, b.ad) for b in sirali]
    ortak.append("\t}\n\treturn nullptr;\n}")
    ortak.append("bool uretilen_kur() {")
    ortak += ["\tbt_%s = %s; if (!bt_%s) return false;" % (
        b.ad, 'ic_betik(bt_%s, "%s")' % (b.dis.ad, b.icad) if b.dis else 'betik_al("%s")' % b.yol, b.ad) for b in sirali]
    ortak.append("\tstatic const char *const s[] = { %s };\n\tsn = new StringName[%d];\n\tfor (int i = 0; i < %d; i++) sn[i] = StringName(s[i]);" % (
        ", ".join([cdize(x) for x in a.sn] + ["nullptr"]), len(a.sn) + 1, len(a.sn)))
    ortak.append("\tstatic const char *const d[] = { %s };\n\tsk = new String[%d];\n\tfor (int i = 0; i < %d; i++) sk[i] = String::utf8(d[i]);" % (
        ", ".join([cdize(x) for x in a.sk] + ["nullptr"]), len(a.sk) + 1, len(a.sk)))
    ortak.append("\tvk = new Variant[%d];" % (len(a.vk) + 1))
    for i, (t, d) in enumerate(a.vk):
        ortak.append("\tvk[%d] = Variant(%s);" % (i, "String::utf8(%s)" % cdize(d) if t == "String" else "StringName(%s)" % cdize(d)))
    for m, n, bad, st in snk:
        if not n:
            continue
        if st:
            ortak.append("\tif (!sira_kur_st(bt_%s, ad_%s, sira_%s, %s::y_)) return false;" % (bad, m, m, m))
        else:
            ortak.append("\tif (!sira_kur(bt_%s, ad_%s, %s::y_)) return false;" % (bad, m, m))
    ortak.append("\tvkh = new uint32_t[%d];\n\tfor (int i = 0; i < %d; i++) vkh[i] = sz_h(vk[i]);" % (len(a.vk) + 1, len(a.vk)))
    ortak.append("\tvke = new Variant[%d];\n\tvkm = new uint8_t[%d]();" % (len(a.vk) + 1, len(a.vk) + 1))
    ortak += kur
    ortak.append("\tda = new Array[%d];" % (len(a.da) + 1))
    ortak += ["\tda[%d] = %s;" % (i, c) for i, c in enumerate(a.da)]
    ortak.append("\tgy = new int[%d][%d];\n\tmemset(gy, -1, sizeof(int) * %d);" % (len(a.gy) + 1, len(a.betikler) + 2, (len(a.gy) + 1) * (len(a.betikler) + 2)))
    for c, i in a.gy.items():
        ad = list(a.sn)[int(c[3:-1])]
        for b in sirali:
            kb, vv = b.sinifi("var", ad)
            if vv and ad not in kb.d["getli"]:
                ortak.append("\tgy[%d][M_%s::ID] = uye_sirasi(bt_%s, %s);" % (i, b.ad, b.ad, cdize(ad)))
    ortak.append("\treturn true;\n}\nvoid uretilen_sil() {")
    ortak += sil
    ortak += ["\tdelete[] sn; delete[] sk; delete[] vk; delete[] vke; delete[] vkm; delete[] vkh; delete[] da; delete[] gy; sn = nullptr; sk = nullptr; vk = nullptr;"]
    ortak.append("}")
    oz = {}
    for yol in a.liste:
        oz[dosyasi(yol)] = ozet(dosyasi(yol))
    # tür/sabit bilgisi alınan öbür betikler de özete girer (iç sınıf: dış betiğin dosyası)
    for b in sirali:
        if b.yol not in a.liste and (b.dis or b.kul_uye or b.kul_st or b.kul_sb or any(k[0] == b.ad for k in a.csabit)):
            oz[dosyasi(b.yol)] = ozet(dosyasi(b.yol))
    oz = list(oz.items())
    ortak.append("extern const char *const ozet[][2];\nconst char *const ozet[][2] = { %s, { nullptr, nullptr } };" % ", ".join('{ "%s", "%s" }' % x for x in oz))
    ortak.append("} // namespace hiz")
    yaz(cik, "uretilen.hpp", "\n".join(h))
    yaz(cik, "uretilen_ortak.cpp", "\n".join(ortak))
    for yol, g in govde.items():
        # büyük betik birkaç birime bölünür (paralel derleme)
        pc, boy = [[]], 0
        for x in g:
            if boy > 150000:
                pc.append([])
                boy = 0
            pc[-1].append(x)
            boy += len(x)
        for i, y in enumerate(pc):
            yaz(cik, "uretilen_%s%s.cpp" % (a.betik(yol).ad, "_%d" % i if i else ""), '#include "uretilen.hpp"\nnamespace hiz {\n' + "\n".join(y) + "} // namespace hiz\n")
    yaz(cik, "uretilen_giris.hpp", "\n".join(x for x, y in gk) + "\n")
    yaz(cik, "uretilen_giris.cpp", '#include "hiz_yerel.hpp"\nnamespace hiz {\n' + "\n".join(y for x, y in gk) +
        "\nvoid HizYerel::uretilen_bagla() {\n" + "\n".join(gb) + "\n}\n} // namespace hiz\n")
    yaz(cik, "uretilen_sinama.cpp", sinama_kodu(a))
    json.dump(dict(oz), open(os.path.join(cik, "ozet.json"), "w"), indent=0)
    n = sum(len(set(v)) for v in a.liste.values())
    print("ÇEVİRİ işlev %d/%d; geri çağrılan betik işlevi %d; motor işlevi %d" % (len(imza), n, len(a.geri), len(a.mb)))
    if ayrinti:
        def kisa(y):
            return y.split("/")[-1].replace(".gd", "")
        print("-- çevrilemeyen:")
        for (y, f), g in sorted(a.gerekce.items()):
            print("  %s.%s: %s" % (kisa(y), f, g))
        print("-- geri çağrı:", " ".join("%s.%s" % (kisa(y), f) for y, f in sorted(a.geri)))
    # Betik girişte koşulsuz yerel yola geçer (`_yerel.call(...); return`): C++'ı olmayan giriş kişiyi dondurur
    if eksik:
        sys.exit("GİRİŞ ÇEVRİLMEDİ: " + "; ".join(eksik))


def sinama_kodu(a):
    """çevrilen işlevlerin kullandığı değer türü yöntemleri: C++ sonucu motorunkiyle bit bit aynı mı (rastgele girdi)"""
    ur = {"float": "r_f()", "int": "(int64_t)(rnd() % 3)", "bool": "((rnd() & 1) != 0)", "Vector3": "r_v3()", "Vector2": "r_v2()", "Vector4": "r_v4()", "Quaternion": "r_q()", "Basis": "r_b()",
          "Transform3D": "Transform3D(r_b(), r_v3())", "AABB": "AABB(r_v3(), r_v3().abs())", "Color": "Color((real_t)r_f(), (real_t)r_f(), (real_t)r_f(), 1)"}
    c = []
    for t, ad in sorted(a.kul_metot):
        if t not in DEGER or t not in ur:
            continue
        m = a.api.yerlesik[t]["_m"][ad]
        par = [p["type"] for p in m.get("arguments", []) if "default_value" not in p]
        if m["is_static"] or any(p not in ur for p in par):
            continue
        # ağırlıklar 0..1, eksenler birim
        dg = []
        for p, q in zip(par, m.get("arguments", [])):
            dg.append("r_u()" if p == "float" and q["name"] in ("weight", "delta", "angle") else "r_v3().normalized()" if q["name"] in ("axis", "n", "with_normal") else ur[p])
        rt = m.get("return_type")
        for son in ("", ):
            c.append("\tfor (int i = 0; i < 4000; i++) { %s x = %s; %s Variant g = %s; Variant k = Variant(x).call(\"%s\"%s); if (!ayni(g, k)) { kotu(\"%s.%s\", g, k); break; } }" % (
                t, ur[t], " ".join("%s p%d = %s;" % (a.ct(p), i, d) for i, (p, d) in enumerate(zip(par, dg))),
                ("Variant((double)x.%s(%s))" if rt == "float" else "Variant((int64_t)x.%s(%s))" if rt == "int" else "Variant(x.%s(%s))") % (
                    ad, ", ".join(("(real_t)p%d" if p == "float" else "p%d") % i for i, p in enumerate(par))),
                ad, "".join(", p%d" % i if p != "float" else ", (double)(real_t)p%d" % i for i, p in enumerate(par)), t, ad))
    ops = [("Vector3", "Basis"), ("Vector3", "Quaternion"), ("Vector3", "Transform3D"), ("Basis", "Vector3"), ("Quaternion", "Vector3"), ("Transform3D", "Vector3"),
           ("Basis", "Basis"), ("Quaternion", "Quaternion"), ("Transform3D", "Transform3D"), ("Transform3D", "AABB"), ("Vector3", "Vector3")]
    i = Islev(a, next(iter(a.betikler.values())), None)
    for x, y in ops:
        k = i.islem("*", X("x", x), X("y", y))
        c.append("\tfor (int i = 0; i < 4000; i++) { %s x = %s; %s y = %s; Variant g = Variant(%s); Variant k = islem(8, x, y); if (!ayni(g, k)) { kotu(\"%s*%s\", g, k); break; } }" % (
            x, ur[x], y, ur[y], k.c, x, y))
    for ad, n in sorted(a.kul_genel):
        d = {1: i.F1, 2: i.F2, 3: i.F3}[n][ad]
        cag = ", ".join("p%d" % z for z in range(n))
        mt = ad if ad not in ("floorf", "ceilf") else ad
        c.append("\tfor (int i = 0; i < 4000; i++) { %s Variant g = Variant((double)%s(%s)); Variant k = Variant((double)UtilityFunctions::%s(%s)); if (!ayni(g, k)) { kotu(\"%s\", g, k); break; } }" % (
            " ".join("double p%d = r_f();" % z for z in range(n)), d, cag, mt, cag, ad))
    kr = [("Quaternion", ["Basis"]), ("Quaternion", ["Vector3", "Vector3"]), ("Basis", ["Quaternion"])]
    for t, ar in kr:
        dg = ["r_v3().normalized()" if p == "Vector3" else ur[p] for p in ar]
        c.append("\tfor (int i = 0; i < 4000; i++) { %s Variant g = Variant(%s(%s)); Variant k = kur(%d, dz(%s)); if (!ayni(g, k)) { kotu(\"%s(%s)\", g, k); break; } }" % (
            " ".join("%s p%d = %s;" % (p, i_, d) for i_, (p, d) in enumerate(zip(ar, dg))), "q_yay" if ar == ["Vector3", "Vector3"] else t, ", ".join("p%d" % z for z in range(len(ar))), TIPNO[t],
            ", ".join("p%d" % z for z in range(len(ar))), t, ",".join(ar)))
    c.append("\tfor (int i = 0; i < 4000; i++) { Vector3 e = r_v3() * (real_t)0.3, f = i % 3 ? -e * (real_t)2.0 : e; if (i % 2) f += r_v3() * (real_t)1e-4; Variant g = Variant(q_yay(e, f)); Variant k = kur(15, dz(e, f)); if (!ayni(g, k)) { kotu(\"Quaternion(koşut)\", g, k); break; } }")
    c.append("\tfor (int i = 0; i < 4000; i++) { Vector3 e = r_v3().normalized(); double u = r_f(); Variant g = Variant(Quaternion(e, (real_t)u)); Variant k = kur(15, dz(e, u)); if (!ayni(g, k)) { kotu(\"Quaternion(eksen,açı)\", g, k); break; } }")
    c.append("\tfor (int i = 0; i < 4000; i++) { Vector3 e = r_v3().normalized(); double u = r_f(); Variant g = Variant(Basis(e, (real_t)u)); Variant k = kur(17, dz(e, u)); if (!ayni(g, k)) { kotu(\"Basis(eksen,açı)\", g, k); break; } }")
    return '#include "uretilen.hpp"\n#include "hiz_sinama.hpp"\nnamespace hiz {\nint sinama() {\n\tint n0 = kotu_n;\n' + "\n".join(c) + "\n\treturn kotu_n - n0;\n}\n} // namespace hiz\n"


YAZILAN = set()


def yaz(cik, ad, s):
    """değişmediyse dokunma (yeniden derlenmesin)"""
    YAZILAN.add(ad)
    y = os.path.join(cik, ad)
    if os.path.exists(y) and open(y, encoding="utf-8").read() == s:
        return
    open(y, "w", encoding="utf-8").write(s)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--api", required=True)
    p.add_argument("--sabit", required=True)
    p.add_argument("--cikti", required=True)
    p.add_argument("--liste", default=os.path.join(KOK, "tools/hiz/liste.txt"))
    p.add_argument("--ayrinti", action="store_true")
    s = p.parse_args()
    liste, giris = liste_oku(s.liste)
    ipucu = {}
    for h in open(s.liste, encoding="utf-8"):
        m = re.match(r"ipucu\s+(\S+)\s+(\S+)", h)
        if m:
            ipucu[m.group(1)] = m.group(2)
    a = Ana(Api(s.api), json.load(open(s.sabit)), liste, ipucu)
    uret(a, giris, s.cikti, s.ayrinti)
    for ad in os.listdir(s.cikti):      # önceki çeviriden kalan parça derlemeye girmesin
        if re.fullmatch(r"uretilen_.*\.[ch]pp", ad) and ad not in YAZILAN:
            os.remove(os.path.join(s.cikti, ad))


if __name__ == "__main__":
    main()
