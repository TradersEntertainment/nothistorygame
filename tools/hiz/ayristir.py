"""HIZ 44: GDScript ayrıştırıcısı (çeviricinin ön yüzü).

Dosyayı üst düzey bildirimlere böler; her işlevi ayrı ayrıştırır. Ayrıştırılamayan işlev (çok satırlı lambda vb.) hata
sayılmaz: `govde = None` kalır, çevirici onu GDScript'e bırakır.

Düğümler demet (tuple) değil sözlüktür: {"k": tür, "s": satır, ...}.
"""
import re

ANAHTAR = {
    "if", "elif", "else", "for", "while", "match", "when", "break", "continue", "pass", "return", "class", "class_name",
    "extends", "is", "in", "as", "self", "super", "signal", "func", "static", "const", "enum", "var", "breakpoint", "preload",
    "await", "yield", "assert", "void", "PI", "TAU", "INF", "NAN", "and", "or", "not", "true", "false", "null",
}
BELIRTEC = re.compile(r'''
    (?P<bosluk>[ \t\r]+)
  | (?P<yorum>\#[^\n]*)
  | (?P<devam>\\[ \t]*\n)
  | (?P<yeni>\n)
  | (?P<uzun>[&^]?r?("""(?:[^\\]|\\.)*?"""|\'\'\'(?:[^\\]|\\.)*?\'\'\'))
  | (?P<dize>[&^]?r?("(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*'))
  | (?P<dugum>[$][A-Za-z_][\w/]*|[$]"[^"]*"|%[A-Za-z_]\w*(?=[.\)]))
  | (?P<sayi>0x[0-9a-fA-F_]+|0b[01_]+|(?:\d[\d_]*\.?[\d_]*|\.\d[\d_]*)(?:[eE][+-]?\d+)?)
  | (?P<ad>[^\W\d]\w*)
  | (?P<im>\*\*=|<<=|>>=|\*\*|<<|>>|->|:=|==|!=|<=|>=|&&|\|\||\+=|-=|\*=|/=|%=|&=|\|=|\^=|\.\.|[-+*/%&|^~<>=!.,:;()\[\]{}@?])
''', re.X | re.S)


class Hata(Exception):
    pass


class T:
    __slots__ = ("t", "v", "s")

    def __init__(self, t, v, s):
        self.t, self.v, self.s = t, v, s

    def __repr__(self):
        return "%s:%r@%d" % (self.t, self.v, self.s)


def belirtecle(kaynak, satir0=1):
    cik, i, satir, der, bas = [], 0, satir0, 0, True
    girinti = [0]
    n = len(kaynak)
    while i < n:
        if bas and der == 0:
            j = i
            while j < n and kaynak[j] in "\t ":
                j += 1
            if j < n and kaynak[j] in "\n#\r":
                k = kaynak.find("\n", j)
                if k < 0:
                    break
                i = k + 1
                satir += 1
                continue
            g = j - i
            i = j
            if g > girinti[-1]:
                girinti.append(g)
                cik.append(T("GIR", "", satir))
            while g < girinti[-1]:
                girinti.pop()
                cik.append(T("CIK", "", satir))
            if g != girinti[-1]:
                raise Hata("girinti %d" % satir)
            bas = False
            if i >= n:
                break
        m = BELIRTEC.match(kaynak, i)
        if not m:
            raise Hata("belirteç %d: %r" % (satir, kaynak[i:i + 20]))
        t, v = m.lastgroup, m.group(m.lastgroup)
        # iç içe adsız kümeler yüzünden lastgroup güvenilmez olabilir
        for ad in ("bosluk", "yorum", "devam", "yeni", "uzun", "dize", "dugum", "sayi", "ad", "im"):
            if m.group(ad) is not None:
                t, v = ad, m.group(ad)
                break
        if t == "dugum" and v[0] == "%":
            # %Ad ancak işlenen bekleniyorsa düğümdür; yoksa kalan işlemi
            once = cik[-1] if cik else None
            if once and (once.t in ("ad", "sayi", "dize", "uzun") and once.v not in ANAHTAR or once.v in (")", "]", "}")):
                t, v = "im", "%"
        if t == "sayi" and v.endswith(".") and i + len(v) < n and (kaynak[i + len(v)].isalpha() or kaynak[i + len(v)] == "."):
            v = v[:-1]
        i += len(v)
        if t in ("bosluk", "yorum"):
            continue
        if t == "devam":
            satir += 1
            continue
        if t == "yeni":
            if der == 0:
                if cik and cik[-1].t not in ("YENI", "GIR", "CIK"):
                    cik.append(T("YENI", "", satir))
                bas = True
            satir += 1
            continue
        if t in ("uzun", "dize"):
            cik.append(T("dize", v, satir))
            satir += v.count("\n")
            continue
        if t == "im":
            if v in "([{":
                der += 1
            elif v in ")]}":
                der -= 1
        if t == "ad" and v in ANAHTAR:
            t = "anh"
        cik.append(T(t, v, satir))
    if cik and cik[-1].t != "YENI":
        cik.append(T("YENI", "", satir))
    while len(girinti) > 1:
        girinti.pop()
        cik.append(T("CIK", "", satir))
    cik.append(T("SON", "", satir))
    return cik


KACIS = {"n": "\n", "t": "\t", "r": "\r", '"': '"', "'": "'", "\\": "\\", "a": "\a", "b": "\b", "f": "\f", "v": "\v", "0": "\0"}


def dize_coz(v):
    tur = "String"
    if v[0] == "&":
        tur, v = "StringName", v[1:]
    elif v[0] == "^":
        tur, v = "NodePath", v[1:]
    ham = v[0] == "r"
    if ham:
        v = v[1:]
    v = v[3:-3] if v[:3] in ('"""', "'''") else v[1:-1]
    if ham:
        return tur, v

    def f(m):
        x = m.group(1)
        if x[0] in "uU":
            return chr(int(x[1:], 16))
        if x == "\n":
            return ""
        return KACIS.get(x, x)
    return tur, re.sub(r"\\(u[0-9a-fA-F]{4}|U[0-9a-fA-F]{6}|.|\n)", f, v, flags=re.S)


ATAMA = {"=", "+=", "-=", "*=", "/=", "%=", "**=", "&=", "|=", "^=", "<<=", ">>="}
# ikili işlem önceliği (GDScriptParser::Precedence sırası)
P_AS, P_UC, P_VEYA, P_VE, P_DEGIL, P_IC, P_KARS, P_BVEYA, P_BXOR, P_BVE, P_KAY, P_TOP, P_CARP, P_ISARET, P_BDEG, P_US, P_IS, \
    P_AWAIT, P_CAGRI = range(1, 20)
IKILI = {"||": P_VEYA, "&&": P_VE, "==": P_KARS, "!=": P_KARS, "<": P_KARS, ">": P_KARS, "<=": P_KARS, ">=": P_KARS, "|": P_BVEYA,
         "^": P_BXOR, "&": P_BVE, "<<": P_KAY, ">>": P_KAY, "+": P_TOP, "-": P_TOP, "*": P_CARP, "/": P_CARP, "%": P_CARP, "**": P_US}


class Ayristirici:
    def __init__(self, blt):
        self.b, self.i = blt, 0

    @property
    def c(self):
        return self.b[self.i]

    def ileri(self):
        t = self.b[self.i]
        self.i += 1
        return t

    def im(self, v):
        t = self.c
        return t.t in ("im", "anh") and t.v == v

    def al(self, v):
        if self.im(v):
            self.i += 1
            return True
        return False

    def iste(self, v):
        if not self.al(v):
            raise Hata("satır %d: %r bekleniyordu, %r geldi" % (self.c.s, v, self.c.v or self.c.t))

    def ad(self):
        t = self.ileri()
        if t.t not in ("ad", "anh"):
            raise Hata("satır %d: ad bekleniyordu, %r" % (t.s, t.v))
        return t.v

    # --- tür ---
    def tur(self):
        t = self.c
        a = self.ad()
        while self.im(".") and self.b[self.i + 1].t == "ad":
            self.i += 1
            a += "." + self.ad()
        if self.al("["):
            ic = [self.tur()]
            while self.al(","):
                ic.append(self.tur())
            self.iste("]")
            return a + "[" + ",".join(ic) + "]"
        return a

    # --- ifade ---
    def ifade(self, onc=P_AS):
        t = self.ileri()
        s = t.s
        sol = self.on(t)
        while True:
            t = self.c
            if t.t not in ("im", "anh"):
                break
            v = t.v
            if v == "and":
                v = "&&"
            elif v == "or":
                v = "||"
            if v in IKILI:
                p = IKILI[v]
                if p < onc:
                    break
                self.i += 1
                sag = self.ifade(p + 1)
                sol = {"k": "ikili", "op": v, "a": sol, "b": sag, "s": s}
            elif v == "in" or (v == "not" and self.b[self.i + 1].v == "in"):
                if P_IC < onc:
                    break
                self.i += 2 if v == "not" else 1
                sag = self.ifade(P_IC + 1)
                sol = {"k": "ic", "a": sol, "b": sag, "s": s}
                if v == "not":
                    sol = {"k": "tekli", "op": "!", "a": sol, "s": s}
            elif v == "is":
                if P_IS < onc:
                    break
                self.i += 1
                deg = self.al("not")
                sol = {"k": "is", "a": sol, "tur": self.tur(), "s": s}
                if deg:
                    sol = {"k": "tekli", "op": "!", "a": sol, "s": s}
            elif v == "as":
                if P_AS < onc:
                    break
                self.i += 1
                sol = {"k": "as", "a": sol, "tur": self.tur(), "s": s}
            elif v == "if":
                if P_UC < onc:
                    break
                self.i += 1
                kos = self.ifade(P_UC)
                self.iste("else")
                deg = self.ifade(P_UC)
                sol = {"k": "uclu", "kos": kos, "a": sol, "b": deg, "s": s}
            elif v == ".":
                self.i += 1
                sol = {"k": "uye", "a": sol, "ad": self.ad(), "s": t.s}
            elif v == "(":
                self.i += 1
                arg = self.liste(")")
                sol = {"k": "cagri", "f": sol, "arg": arg, "s": t.s}
            elif v == "[":
                self.i += 1
                d = self.ifade()
                self.iste("]")
                sol = {"k": "dizin", "a": sol, "i": d, "s": t.s}
            else:
                break
        return sol

    def liste(self, son):
        c = []
        while not self.al(son):
            c.append(self.ifade())
            if not self.al(","):
                self.iste(son)
                break
        return c

    def on(self, t):
        v, s = t.v, t.s
        if t.t == "sayi":
            h = v.replace("_", "")
            if h[:2] in ("0x", "0b"):
                return {"k": "sabit", "tur": "int", "d": int(h, 0), "s": s}
            if re.fullmatch(r"\d+", h):
                return {"k": "sabit", "tur": "int", "d": int(h), "s": s}
            return {"k": "sabit", "tur": "float", "d": float(h), "s": s}
        if t.t == "dize":
            tur, d = dize_coz(v)
            return {"k": "sabit", "tur": tur, "d": d, "s": s}
        if t.t == "dugum":
            return {"k": "dugum", "yol": v[1:].strip('"') if v[0] == "$" else v, "s": s}
        if t.t == "ad":
            return {"k": "ad", "ad": v, "s": s}
        if v == "true" or v == "false":
            return {"k": "sabit", "tur": "bool", "d": v == "true", "s": s}
        if v == "null":
            return {"k": "sabit", "tur": "null", "d": None, "s": s}
        if v in ("PI", "TAU", "INF", "NAN"):
            return {"k": "sabit", "tur": "float", "d": {"PI": 3.1415926535897932384626433833, "TAU": 6.2831853071795864769252867666,
                    "INF": float("inf"), "NAN": float("nan")}[v], "s": s}
        if v in ("self", "super"):
            return {"k": v, "s": s}
        if v == "preload":
            self.iste("(")
            a = self.ifade()
            self.iste(")")
            return {"k": "preload", "a": a, "s": s}
        if v == "(":
            e = self.ifade()
            self.iste(")")
            return {"k": "par", "a": e, "s": s}
        if v == "[":
            return {"k": "dizi", "e": self.liste("]"), "s": s}
        if v == "{":
            c = []
            while not self.al("}"):
                if self.c.t == "ad" and self.b[self.i + 1].v == "=":
                    a = {"k": "sabit", "tur": "String", "d": self.ad(), "s": s}
                    self.iste("=")
                else:
                    a = self.ifade()
                    self.iste(":")
                c.append((a, self.ifade()))
                if not self.al(","):
                    self.iste("}")
                    break
            return {"k": "sozluk", "e": c, "s": s}
        if v in ("-", "+", "~"):
            return {"k": "tekli", "op": v, "a": self.ifade(P_ISARET if v != "~" else P_BDEG), "s": s}
        if v in ("!", "not"):
            return {"k": "tekli", "op": "!", "a": self.ifade(P_DEGIL), "s": s}
        if v == "await":
            return {"k": "await", "a": self.ifade(P_AWAIT), "s": s}
        if v == "func":
            return self.lambda_(s)
        raise Hata("satır %d: ifade bekleniyordu, %r" % (s, v or t.t))

    def lambda_(self, s):
        """`func(a, b): return ifade` (ifadesi "e") ya da ayraç dışında çok satırlı gövde (deyimleri "g", dönüş türü "ret")"""
        par = []
        if self.c.t == "ad" or not self.al("("):
            raise Hata("satır %d: lambda" % s)
        while not self.al(")"):
            par.append(self.var_ic(s))
            if not self.al(","):
                self.iste(")")
                break
        ret = self.tur() if self.al("->") else None
        if self.im(":") and self.b[self.i + 1].t == "YENI":
            return {"k": "lambda", "par": par, "g": self.blok(), "ret": ret, "s": s}
        self.iste(":")
        if not self.al("return"):
            raise Hata("satır %d: lambda" % s)
        return {"k": "lambda", "par": par, "e": self.ifade(), "s": s}

    # --- deyim ---
    def blok(self):
        """':' sonrası: aynı satır ya da girintili öbek"""
        self.iste(":")
        if self.c.t == "YENI":
            self.i += 1
            if self.c.t != "GIR":
                raise Hata("satır %d: girinti bekleniyordu" % self.c.s)
            self.i += 1
            c = []
            while self.c.t != "CIK":
                c += self.deyim()
            self.i += 1
            return c
        return self.deyim()

    def bitir(self):
        if self.al(";"):
            if self.c.t == "YENI":
                self.i += 1
            return
        if self.c.t == "YENI":
            self.i += 1
            return
        if self.c.t in ("SON", "CIK") or self.b[self.i - 1].t == "CIK":      # sonuncusu: çok satırlı lambda gövdesi deyimi de bitirdi
            return
        raise Hata("satır %d: deyim sonu bekleniyordu, %r" % (self.c.s, self.c.v))

    def deyim(self):
        t = self.c
        s, v = t.s, t.v
        if t.t == "im" and v == "@":
            self.i += 1
            self.ad()
            if self.al("("):
                self.liste(")")
            if self.c.t == "YENI":
                self.i += 1
            return []
        if t.t == "anh":
            if v == "var":
                self.i += 1
                d = self.var_ic(s)
                self.bitir()
                return [d]
            if v == "const":
                self.i += 1
                d = self.var_ic(s)
                d["sabit"] = True
                self.bitir()
                return [d]
            if v == "if":
                self.i += 1
                dal = [(self.ifade(), self.blok())]
                yok = None
                while self.im("elif"):
                    self.i += 1
                    dal.append((self.ifade(), self.blok()))
                if self.al("else"):
                    yok = self.blok()
                return [{"k": "if", "dal": dal, "yok": yok, "s": s}]
            if v == "for":
                self.i += 1
                ad = self.ad()
                tur = self.tur() if self.al(":") else None
                self.iste("in")
                e = self.ifade()
                return [{"k": "for", "ad": ad, "tur": tur, "e": e, "g": self.blok(), "s": s}]
            if v == "while":
                self.i += 1
                e = self.ifade()
                return [{"k": "while", "e": e, "g": self.blok(), "s": s}]
            if v == "match":
                return [self.match(s)]
            if v == "return":
                self.i += 1
                e = None
                if self.c.t not in ("YENI", "CIK", "SON") and not self.im(";"):
                    e = self.ifade()
                self.bitir()
                return [{"k": "return", "e": e, "s": s}]
            if v in ("break", "continue", "pass"):
                self.i += 1
                self.bitir()
                return [] if v == "pass" else [{"k": v, "s": s}]
            if v == "assert":
                self.i += 1
                self.iste("(")
                self.liste(")")
                self.bitir()
                return []
        e = self.ifade()
        if self.c.t == "im" and self.c.v in ATAMA:
            op = self.ileri().v
            d = {"k": "ata", "h": e, "op": op, "e": self.ifade(), "s": s}
        else:
            d = {"k": "ifade", "e": e, "s": s}
        self.bitir()
        return [d]

    def match(self, s):
        self.iste("match")
        e = self.ifade()
        self.iste(":")
        if self.c.t != "YENI":
            raise Hata("match")
        self.i += 1
        if self.ileri().t != "GIR":
            raise Hata("match girinti")
        dal = []
        while self.c.t != "CIK":
            des = []
            while True:
                if self.c.t == "ad" and self.c.v == "_":
                    self.i += 1
                    des.append(None)
                else:
                    p = self.ifade()
                    if p["k"] not in ("sabit", "ad", "uye", "tekli"):
                        raise Hata("satır %d: match deseni" % self.c.s)
                    des.append(p)
                if not self.al(","):
                    break
            kos = self.ifade() if self.al("when") else None
            dal.append((des, kos, self.blok()))
        self.i += 1
        return {"k": "match", "e": e, "dal": dal, "s": s}

    def var_ic(self, s):
        ad = self.ad()
        d = {"k": "var", "ad": ad, "tur": None, "cikar": False, "e": None, "s": s}
        if self.al(":="):
            d["cikar"] = True
            d["e"] = self.ifade()
        elif self.im(":") and self.b[self.i + 1].t == "YENI":
            pass      # türsüz özellik (`var x:` + altında get/set): iki noktayı çağıran okur
        elif self.al(":"):
            if self.al("="):
                d["cikar"] = True
                d["e"] = self.ifade()
            else:
                d["tur"] = self.tur()
                if self.al("="):
                    d["e"] = self.ifade()
        elif self.al("="):
            d["e"] = self.ifade()
        return d


def erisim(p):
    """özellik gövdesinde tanımlı erişimciler: {"get", "set"} (`set(v):`, `get:`, `get = _f, set = _g`)"""
    p.iste(":")
    c, der, bas = set(), 0, True
    while p.c.t != "SON":
        t = p.ileri()
        if t.t in ("GIR", "CIK"):
            der += 1 if t.t == "GIR" else -1
            bas = True
            continue
        if bas and der <= 1 and t.v in ("get", "set"):
            c.add(t.v)
        bas = t.t == "YENI" or t.v == ","
    return c


def dosya(yol):
    """Dönüş: {"class_name", "extends", "const": {ad: var}, "var": {ad: var}, "svar": {...}, "func": {ad: işlev}, "enum": {...},
    "ozellik": get/set'li üyeler, "getli": okuması işlev çalıştıranlar, "ic": {iç sınıf: aynı düzende sözlük}}"""
    return coz(open(yol, encoding="utf-8").read(), yol)


def coz(metin, yol, once=0):
    """once: metnin dosyadaki yerinden önceki satır sayısı (iç sınıf gövdesi)"""
    satir = metin.split("\n")
    d = {"yol": yol, "class_name": None, "extends": "RefCounted", "const": {}, "var": {}, "svar": {}, "func": {}, "enum": {}, "signal": set(),
         "hata": [], "ozellik": set(), "getli": set(), "ic": {}}
    # üst düzey parçalar: sütun 0'da başlayan ve yorum/boş olmayan satırdan sonrakine dek (ayraç ve uzun dize içi hariç)
    bas = []
    der, uzun = 0, None
    for no, h in enumerate(satir):
        if der == 0 and uzun is None and h and h[0] not in "\t #\r)]}":
            bas.append(no)
        i = 0
        while i < len(h):
            if uzun:
                k = h.find(uzun, i)
                if k < 0:
                    break
                i, uzun = k + 3, None
                continue
            c = h[i]
            if c == "#":
                break
            if h.startswith('"""', i) or h.startswith("'''", i):
                uzun = h[i:i + 3]
                i += 3
                continue
            if c in "\"'":
                j = i + 1
                while j < len(h) and h[j] != c:
                    j += 2 if h[j] == "\\" else 1
                i = j + 1
                continue
            if c in "([{":
                der += 1
            elif c in ")]}":
                der -= 1
            i += 1
    bas.append(len(satir))
    not_ = []
    for a, b in zip(bas, bas[1:]):
        parca = "\n".join(satir[a:b])
        ilk = satir[a]
        no0 = once + a + 1
        while ilk.startswith("@"):
            m = re.match(r"@(\w+)(\([^)]*\))?\s*", ilk)
            not_.append(m.group(1))
            ilk = ilk[m.end():]
            parca = parca[m.end():]
        if not ilk.strip():
            continue
        notlar, not_ = not_, []
        m = re.match(r"(static\s+)?func\s+(\w+)", ilk)
        try:
            if m:
                f = {"ad": m.group(2), "static": bool(m.group(1)), "s": no0, "son": once + b, "par": [], "ret": None, "govde": None, "neden": None}
                d["func"][m.group(2)] = f
                f["await"] = re.search(r"\bawait\b", re.sub(r"#.*", "", parca)) is not None
                try:
                    p = Ayristirici(belirtecle(parca, no0))
                    p.al("static")
                    p.iste("func")
                    p.ad()
                    p.iste("(")
                    while not p.al(")"):
                        f["par"].append(p.var_ic(no0))
                        if not p.al(","):
                            p.iste(")")
                            break
                    if p.al("->"):
                        f["ret"] = p.tur()
                    f["govde"] = p.blok()
                except Hata as h:
                    f["neden"] = str(h)
            elif re.match(r"(static\s+)?var\b|const\b", ilk):
                p = Ayristirici(belirtecle(parca, no0))
                st = p.al("static")
                tur = p.ileri().v
                v = p.var_ic(no0)
                v["not"] = notlar
                if p.im(":"):
                    d["ozellik"].add(v["ad"])
                    if "get" in erisim(p):
                        d["getli"].add(v["ad"])
                d["const" if tur == "const" else "svar" if st else "var"][v["ad"]] = v
            elif ilk.startswith("class_name"):
                m = re.match(r"class_name\s+(\w+)(?:\s+extends\s+(\S+))?", ilk)
                d["class_name"] = m.group(1)
                if m.group(2):
                    d["extends"] = m.group(2).strip('"')
            elif ilk.startswith("extends"):
                d["extends"] = ilk.split()[1].strip('"')
            elif ilk.startswith("enum"):
                p = Ayristirici(belirtecle(parca, no0))
                p.iste("enum")
                ad = p.ad() if p.c.t == "ad" else None
                p.iste("{")
                no, uy = 0, {}
                while not p.al("}"):
                    x = p.ad()
                    if p.al("="):
                        e = p.ifade()
                        no = e["d"] if e["k"] == "sabit" else -e["a"]["d"]
                    uy[x] = no
                    no += 1
                    p.al(",")
                d["enum"][ad or "_%d" % a] = uy
            elif ilk.startswith("signal"):
                d["signal"].add(re.match(r"signal\s+(\w+)", ilk).group(1))
            elif ilk.startswith("class"):
                m = re.match(r"class\s+(\w+)(?:\s+extends\s+([\w.]+))?\s*:\s*(#.*)?$", ilk)
                if not m or '"""' in parca or "'''" in parca:      # girintisi alınınca uzun dizenin içeriği değişirdi
                    raise Hata("satır %d: iç sınıf başlığı" % no0)
                ic = coz("\n".join(x[1:] if x[:1] == "\t" else x for x in satir[a + 1:b]), yol, once + a + 1)
                if m.group(2):
                    ic["extends"] = m.group(2)
                d["ic"][m.group(1)] = ic
            else:
                d["hata"].append((no0, "bilinmeyen üst düzey: " + ilk[:60]))
        except Hata as h:
            d["hata"].append((no0, str(h)))
    return d


if __name__ == "__main__":
    import sys
    for y in sys.argv[1:]:
        d = dosya(y)
        kotu = [(f["ad"], f["neden"]) for f in d["func"].values() if f["govde"] is None]
        print("%-28s işlev %d, ayrıştırılamayan %d, hata %s" % (y.split("/")[-1], len(d["func"]), len(kotu), d["hata"][:4]))
        for k in kotu:
            print("   ", *k)
