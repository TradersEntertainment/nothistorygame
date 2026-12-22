# Zaman Bürosu'nun ortak malzemeleri (ad: malzeme, kenar m, piksel)
from ofis import *
import ofis as O
def karo():
    """1977 karosu: 25 cm vinil-asbest dama, mermer damarlı, aşınmış cila"""
    def f(m):
        d = m.ayir(m.dunya); q = 0.25; ix = m.mat('FLOOR', m.mat('DIVIDE', d[0], q)); iy = m.mat('FLOOR', m.mat('DIVIDE', d[1], q)); dm = m.mat('MODULO', m.mat('ADD', ix, iy), 2.)
        dv = m.mat('ABSOLUTE', m.mat('SUBTRACT', m.mat('FRACT', m.mat('DIVIDE', d[0], q)), 0.5)); du = m.mat('ABSOLUTE', m.mat('SUBTRACT', m.mat('FRACT', m.mat('DIVIDE', d[1], q)), 0.5)); dz = m.ara(m.mat('MAXIMUM', dv, du), 0.4955, 0.4985)
        cv = m.n("ShaderNodeCombineXYZ"); m.bag(ix, cv.inputs[0]); m.bag(iy, cv.inputs[1]); wn = m.n("ShaderNodeTexWhiteNoise"); m.bag(cv.outputs[0], wn.inputs["Vector"])
        dn = m.n("ShaderNodeVectorMath", operation='ADD'); m.bag(m.dunya, dn.inputs[0]); m.bag(m.olc(wn.outputs["Color"], 7.), dn.inputs[1]); w = dn.outputs[0]
        dam = m.ara(m.gur(m.olc(w, (1., 5., 1.)), 7., 7, 0.68, 1.2), 0.50, 0.66); g = m.gur(m.dunya, 2.0, 5, 0.6); ince = m.gur(m.dunya, 160., 3); ciz = m.ara(m.gur(m.olc(m.dunya, (90., 4., 1.)), 2., 3, 0.6, 1.5), 0.66, 0.72)
        a1 = m.kar(dam, z.hx("cdbd94"), z.hx("a8946a")); a2 = m.kar(dam, z.hx("5c4632"), z.hx("866a4c")); a = m.kar(dm, a1, a2); a = m.kar(m.mat('MULTIPLY', wn.outputs["Value"], 0.16), a, z.hx("4a3a28")); a = m.kar(m.ara(g, 0.45, 0.75, 0., 0.28), a, z.hx("4a4032")); a = m.kar(m.mat('MULTIPLY', ciz, 0.18), a, z.hx("e0d6bc")); a = m.kar(dz, a, z.hx("1c1712"))
        return m.son(a, m.karf(m.mat('MAXIMUM', dz, m.ara(g, 0.4, 0.75)), 0.20, 0.44), 0., m.mat('SUBTRACT', m.mat('MULTIPLY', ince, 0.10), dz), 0.0008, bevel=0.)
    return z._bir("karo77", f)
def yolluk():
    """koridor yolluğu: 1,5 m enli (x), 1,5 m rapor (y); bordo zemin, altın bordür, baklava göbek"""
    def f(m):
        d = m.ayir(m.dunya); q = lambda v: m.mat('MULTIPLY', m.mat('FLOOR', m.mat('DIVIDE', v, 0.0094)), 0.0094); x = q(d[0]); y = q(d[1]); u = m.mat('SUBTRACT', 0.75, m.mat('ABSOLUTE', m.mat('SUBTRACT', m.mat('FLOORED_MODULO', x, 1.5), 0.75))); yy = m.mat('ABSOLUTE', m.mat('SUBTRACT', m.mat('MODULO', m.mat('ADD', y, 0.), 0.75), 0.375)); y3 = m.mat('ABSOLUTE', m.mat('SUBTRACT', m.mat('MODULO', y, 0.125), 0.0625))
        BR, KO, AL, LA, KR = [z.hx(h) for h in ("6d1a1c","3c0f14","b98a34","1d2f4a","d9c89a")]; ma = m.mat; ar = lambda v, a, b: m.mat('MULTIPLY', m.ara(v, a-0.001, a+0.001), m.ara(v, b-0.001, b+0.001, 1., 0.))
        r = ma('ADD', ma('MULTIPLY', u, 1.15), yy); a = m.kar(m.ara(r, 0.350, 0.352, 1., 0.), BR, KO); a = m.kar(ar(r, 0.335, 0.352), a, AL); a = m.kar(m.ara(r, 0.235, 0.237, 1., 0.), a, LA); a = m.kar(ar(r, 0.222, 0.237), a, KR); a = m.kar(m.ara(r, 0.130, 0.132, 1., 0.), a, BR); a = m.kar(ar(r, 0.120, 0.131), a, AL); a = m.kar(m.ara(r, 0.045, 0.047, 1., 0.), a, KR)
        r2 = ma('ADD', ma('MULTIPLY', ma('ABSOLUTE', ma('SUBTRACT', u, 0.40)), 1.15), ma('SUBTRACT', 0.375, yy)); a = m.kar(m.ara(r2, 0.110, 0.112, 1., 0.), a, LA); a = m.kar(ar(r2, 0.098, 0.111), a, AL); a = m.kar(m.ara(r2, 0.040, 0.042, 1., 0.), a, KR)
        k = m.ara(u, 0.549, 0.551); b = m.kar(m.ara(ma('ADD', ma('ABSOLUTE', ma('SUBTRACT', u, 0.63)), y3), 0.052, 0.054, 1., 0.), LA, AL); b = m.kar(m.ara(ma('ADD', ma('ABSOLUTE', ma('SUBTRACT', u, 0.63)), y3), 0.024, 0.026, 1., 0.), b, BR); a = m.kar(k, a, b)
        for s, e in ((0.549,0.561),(0.700,0.712)): a = m.kar(ar(u, s, e), a, KR)
        a = m.kar(m.ara(u, 0.711, 0.713), a, BR); a = m.kar(m.ara(u, 0.735, 0.737), a, AL)
        t = m.gur(m.dunya, 420., 3, 0.7); g = m.gur(m.dunya, 3., 4); a = m.kar(m.ara(t, 0.35, 0.75, 0., 0.35), a, (0.012,0.006,0.005)); a = m.kar(m.ara(g, 0.45, 0.8, 0., 0.22), a, z.hx("7a6a55")); il = m.mat('PINGPONG', m.mat('MULTIPLY', d[1], 212.), 0.5)
        return m.son(a, 0.95, 0., m.mat('ADD', t, m.mat('MULTIPLY', il, 0.8)), 0.0016, bevel=0.)
    return z._bir("yolluk", f)
def buzlu():
    def f(m):
        v = m.vor(m.dunya, 160.); g = m.gur(m.dunya, 4., 3); return m.son(m.kar(m.ara(g, 0.3, 0.7), z.hx("b9c8bd"), z.hx("d3ddcf")), 0.34, 0., v, 0.0010, bevel=0.)
    return z._bir("buzlu", f)
def karton_tavan():
    """delikli akustik tavan plakası 60 cm, çıtalı"""
    def f(m):
        d = m.ayir(m.dunya); q = lambda e, p: m.mat('ABSOLUTE', m.mat('SUBTRACT', m.mat('FRACT', m.mat('DIVIDE', e, p)), 0.5)); dz = m.ara(m.mat('MAXIMUM', q(d[0], 0.5), q(d[1], 0.5)), 0.488, 0.494); de = m.ara(m.mat('SQRT', m.mat('ADD', m.mat('POWER', q(d[0], 0.025), 2.), m.mat('POWER', q(d[1], 0.025), 2.))), 0.12, 0.17, 1., 0.); ic_ = m.ara(m.mat('MAXIMUM', q(d[0], 0.5), q(d[1], 0.5)), 0.44, 0.45, 1., 0.); de = m.mat('MULTIPLY', de, ic_)
        g = m.gur(m.dunya, 1.6, 6, 0.62); a = m.kar(m.ara(g, 0.3, 0.72), z.hx("b8ac8c"), z.hx("d2c7a8")); a = m.kar(m.ara(m.gur(m.dunya, 0.9, 6, 0.6), 0.60, 0.72, 0., 0.55), a, z.hx("8a7146")); a = m.kar(de, a, z.hx("2a251c")); a = m.kar(dz, a, z.hx("4a4334")); return m.son(a, 0.92, 0., m.mat('SUBTRACT', 0., m.mat('MAXIMUM', de, m.mat('MULTIPLY', dz, 2.))), 0.0022, bevel=0.)
    return z._bir("karton_tavan", f)
LISTE = {"krem": (KREM, 4.0, 2048), "petrol": (PETROL, 2.0, 1024), "ceviz": (CEV, 2.0, 2048), "ceviz_koyu": (CEVK, 2.0, 1024), "mese": (MESE, 2.0, 2048), "pirinc": (PIR, 1.0, 1024), "pirinc_eski": (PIRE, 1.0, 1024),
    "sac_yesil": (YES, 2.0, 1024), "celik": (CELK, 1.0, 1024), "bakalit": (BAKE, 1.0, 512), "karo": (karo(), 2.0, 2048), "yolluk": (yolluk(), 1.5, 2048), "buzlu": (buzlu(), 1.0, 1024), "tavan": (karton_tavan(), 2.0, 2048),
    "kagit": (z.duz("efe8d4",0.85,gur=0.06), 1.0, 512), "kagit_sari": (z.duz("e6d48a",0.85,gur=0.06), 1.0, 256), "kagit_mavi": (z.duz("b9cfdc",0.85,gur=0.06), 1.0, 256), "kagit_pembe": (z.duz("e2bcb2",0.85,gur=0.06), 1.0, 256), "kagit_yesil": (z.duz("c3d6b2",0.85,gur=0.06), 1.0, 256), "mantar": (z.mantar(), 1.0, 1024), "bordo": (z.boyali("7a1f22",0.35,0.7,0.4), 1.0, 512), "siyah": (z.duz("0c0b0a",0.9), 1.0, 256), "hardal": (kadife("b9822c"), 1.0, 1024), "emaye": (z.boyali("e6e2d2",0.30,0.6,0.5), 1.0, 512)}

DUNYA = ("krem","karo","yolluk","tavan","emaye","buzlu","petrol")      # dünya eşlemeli (parçadan parçaya kesintisiz)
