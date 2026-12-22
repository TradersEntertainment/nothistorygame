from kit import *
def hx(h): 
    c = [int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple((x/12.92 if x <= 0.04045 else ((x+0.055)/1.055)**2.4) for x in c)
_c = {}
def _bir(ad, f):
    if ad not in _c: _c[ad] = f(M(ad))
    return _c[ad]
def ahsap(h, cila=0.55, koyu=0.45, yip=0.7):
    def f(m):
        c = hx(h); v = m.olc(m.loc, (1.0, 9.0, 9.0))
        bk = m.gur(m.olc(m.loc, (0.6,2.2,2.2)), 1.6, 3)
        d = m.ayir(m.loc); hal = m.mat('SINE', m.mat('MULTIPLY', m.mat('ADD', m.mat('ADD', d[1], m.mat('MULTIPLY', d[2], 0.55)), m.mat('MULTIPLY', bk, 0.13)), 210.))
        hal = m.ara(hal, -0.2, 1.0); lif = m.gur(m.olc(m.loc, (3.5, 130., 130.)), 1.0, 5, 0.7); leke = m.gur(m.loc, 3.2, 5, 0.6)
        a = m.kar(hal, tuple(x*1.12 for x in c), tuple(x*koyu*1.15 for x in c)); a = m.kar(m.ara(lif, 0.35, 0.75, 0.55, 0.), a, tuple(x*0.42 for x in c))
        a = m.kar(m.mat('MULTIPLY', m.ara(m.rnd, 0, 1), 0.35), a, tuple(x*0.6 for x in c)); a = m.kar(m.ara(leke, 0.52, 0.75, 0., 0.45), a, tuple(x*0.35 for x in c))
        ke = m.mat('MULTIPLY', m.kenar(0.012), m.ara(m.gur(m.loc, 22., 4), 0.35, 0.62)); a = m.kar(m.mat('MULTIPLY', ke, yip), a, tuple(min(1,x*1.9+0.05) for x in c))
        a = m.kar(m.mat('MULTIPLY', m.kir(0.10), 0.6), a, tuple(x*0.18 for x in c))
        return m.son(a, m.karf(m.ara(lif, 0.3, 0.8), cila, min(1, cila+0.25)), 0., m.mat('SUBTRACT', m.mat('MULTIPLY', lif, 0.6), m.mat('MULTIPLY', hal, 0.25)), 0.0016, bevel=0.005)
    return _bir("ahsap"+h+str(cila), f)
def boyali(h, puruz=0.42, asin=1.0, pas=1.0, metalik=True, kir=0.7, alt="8c8f94"):
    """boyalı sac: kenarda çıplak metal, etrafında pas, kuytuda kir"""
    def f(m):
        c = hx(h); g1 = m.gur(m.dunya, 26., 6, 0.62); g2 = m.gur(m.dunya, 5., 5, 0.6); ince = m.gur(m.dunya, 140., 3)
        ke = m.kenar(0.010, 0.015, 0.18); dok = m.mat('MULTIPLY', m.mat('ADD', m.mat('MULTIPLY', ke, 0.62), m.mat('MULTIPLY', m.ara(g2, 0.55, 0.8), 0.28)), m.ara(g1, 0.32, 0.66))
        cip = m.ara(m.mat('MULTIPLY', dok, asin), 0.20, 0.27); hale = m.ara(m.mat('MULTIPLY', dok, asin*pas), 0.10, 0.24)
        a = m.kar(m.ara(g2, 0.3, 0.7), tuple(x*0.82 for x in c), tuple(min(1,x*1.14) for x in c)); a = m.kar(m.mat('MULTIPLY', m.kir(0.08), kir), a, tuple(x*0.16+0.004 for x in c))
        a = m.kar(m.mat('MULTIPLY', m.ara(g1, 0.60, 0.78), 0.35*kir), a, hx("2a2118")); a = m.kar(m.mat('MULTIPLY', hale, 0.85), a, m.kar(g1, hx("4a2412"), hx("8a4a22"))); a = m.kar(cip, a, hx(alt))
        return m.son(a, m.karf(cip, m.karf(hale, m.karf(g1, puruz-0.08, puruz+0.14), 0.85), 0.36), m.mat('MULTIPLY', cip, 0.9) if metalik else 0., m.mat('SUBTRACT', m.mat('MULTIPLY', ince, 0.12), cip), 0.0009)
    return _bir("boya"+h+str(asin)+str(puruz), f)
def metal(h, puruz=0.32, firca=1.0, kir=0.6, ok=0.0, okh="4a2412"):
    def f(m):
        c = hx(h); fr = m.gur(m.olc(m.loc, (4., 240., 240.)), 1., 4, 0.7); g = m.gur(m.dunya, 9., 6, 0.62); cz = m.ara(m.gur(m.olc(m.dunya, (30., 3., 30.)), 6., 2, 0.4, 2.), 0.66, 0.70)
        a = m.kar(m.ara(g, 0.3, 0.72), tuple(x*0.72 for x in c), tuple(min(1,x*1.1) for x in c)); a = m.kar(m.mat('MULTIPLY', fr, 0.3*firca), a, tuple(x*0.5 for x in c))
        k = m.mat('MULTIPLY', m.kir(0.06), kir); a = m.kar(k, a, tuple(x*0.12+0.003 for x in c)); o = m.mat('MULTIPLY', m.ara(m.gur(m.dunya, 14., 7, 0.66), 0.56, 0.68), ok); a = m.kar(o, a, hx(okh))
        p = m.mat('ADD', m.karf(g, puruz-0.10, puruz+0.16), m.mat('MULTIPLY', fr, 0.10*firca)); p = m.karf(m.mat('MAXIMUM', k, o), p, 0.8)
        return m.son(a, p, m.mat('SUBTRACT', 1., m.mat('MAXIMUM', m.mat('MULTIPLY', k, 0.7), o)), m.mat('ADD', m.mat('MULTIPLY', fr, 0.25*firca), m.mat('MULTIPLY', cz, -0.6)), 0.0005)
    return _bir("metal"+h+str(puruz)+str(ok), f)
def duz(h, puruz=0.6, met=0., gur=0.12, kir=0.6, kab=0.0004, ol=60.):
    def f(m):
        c = hx(h); g = m.gur(m.dunya, 7., 5, 0.6); i = m.gur(m.dunya, ol, 4); a = m.kar(m.ara(g, 0.3, 0.7), tuple(x*(1-gur) for x in c), tuple(min(1,x*(1+gur)) for x in c))
        a = m.kar(m.mat('MULTIPLY', m.kir(0.07), kir), a, tuple(x*0.2 for x in c)); return m.son(a, m.karf(g, puruz-0.06, puruz+0.1), met, i, kab)
    return _bir("duz"+h+str(puruz)+str(ol), f)
def lastik(): 
    def f(m):
        g = m.gur(m.dunya, 12., 6, 0.65); return m.son(m.kar(m.ara(g, 0.45, 0.75, 0., 0.7), hx("17181a"), hx("4a463e")), m.karf(g, 0.7, 0.9), 0., m.gur(m.dunya, 90., 3), 0.0008)
    return _bir("lastik", f)
def karton(h="b48a5a"):
    def f(m):
        c = hx(h); d = m.ayir(m.loc); ol = m.mat('SINE', m.mat('MULTIPLY', d[0], 900.)); g = m.gur(m.dunya, 6., 6, 0.6); lf = m.gur(m.dunya, 120., 3)
        a = m.kar(m.ara(g, 0.35, 0.7), tuple(x*0.78 for x in c), tuple(x*1.08 for x in c)); a = m.kar(m.mat('MULTIPLY', m.kenar(0.01), 0.6), a, tuple(min(1,x*1.5) for x in c)); a = m.kar(m.mat('MULTIPLY', m.ara(lf, 0.55, 0.75), 0.25), a, tuple(x*0.5 for x in c))
        return m.son(a, 0.88, 0., m.mat('ADD', m.mat('MULTIPLY', ol, 0.12), m.mat('MULTIPLY', g, 1.2)), 0.0012)
    return _bir("karton"+h, f)
def mantar():
    def f(m):
        v = m.vor(m.dunya, 95.); g = m.gur(m.dunya, 40., 4); a = m.kar(m.ara(v, 0.1, 0.6), hx("c79a62"), hx("7a4f28")); a = m.kar(m.ara(g, 0.62, 0.7), a, hx("3a2414")); return m.son(a, 0.92, 0., v, 0.0016)
    return _bir("mantar", f)
def kagit(h="efe8d4"):
    def f(m):
        c = hx(h); g = m.gur(m.loc, 14., 5, 0.6); d = m.ayir(m.loc); s = m.ara(m.mat('SINE', m.mat('MULTIPLY', d[1], 420.)), 0.80, 0.95); s = m.mat('MULTIPLY', s, m.ara(m.gur(m.olc(m.loc, (70., 8., 8.)), 1., 2), 0.42, 0.5))
        a = m.kar(m.ara(g, 0.4, 0.75), c, tuple(x*0.72*k for x, k in zip(c, (1,0.94,0.8)))); a = m.kar(m.mat('MULTIPLY', s, 0.75), a, hx("2b3a66")); return m.son(a, 0.85, 0., g, 0.001)
    return _bir("kagit"+h, f)
def isikli(h, g, taban=None):
    return _bir("isik"+h+str(g), lambda m: m.son(hx(taban or h), 0.3, 0., isik=hx(h), isikg=g))
def cam(h="9fc4b8"):
    return _bir("cam"+h, lambda m: m.son(m.kar(m.gur(m.dunya, 20., 4), hx(h), tuple(x*0.6 for x in hx(h))), 0.08, 0.))
def beton():
    def f(m):
        w = m.dunya; g = m.gur(w, 1.3, 7, 0.62); g2 = m.gur(w, 9., 7, 0.66); ince = m.gur(w, 120., 4, 0.7); d = m.ayir(w)
        cat = m.ara(m.vor(m.kar(0.10, w, m.n_renk(w)), 0.62, 'DISTANCE_TO_EDGE'), 0., 0.009, 1., 0.); cat = m.mat('MULTIPLY', cat, m.ara(m.gur(w, 0.8, 3), 0.50, 0.62))
        dz = lambda ek, per, of: m.ara(m.mat('ABSOLUTE', m.mat('SUBTRACT', m.mat('PINGPONG', m.mat('ADD', ek, of), per/2), 0.)), 0.006, 0.014, 1., 0.)
        derz = m.mat('MAXIMUM', dz(d[0], 2.0, 1.0), dz(d[1], 2.0, 1.0))
        a = m.kar(m.ara(g, 0.3, 0.72), hx("3d4045"), hx("6f7073")); a = m.kar(m.ara(g2, 0.42, 0.72, 0., 0.55), a, hx("2b2c2f")); a = m.kar(m.ara(ince, 0.6, 0.8, 0., 0.35), a, hx("8f8d86"))
        yag = m.vor(m.kar(0.35, w, m.n_renk(w, 3.)), 0.55); yag = m.mat('MULTIPLY', m.ara(yag, 0.16, 0.34, 1., 0.), 0.9)
        a = m.kar(yag, a, hx("121315")); a = m.kar(m.mat('MAXIMUM', cat, derz), a, hx("0c0d0e")); a = m.kar(m.mat('MULTIPLY', m.kir(0.30), 0.75), a, hx("101114"))
        # platformun çevresinde aşınmış sarı şerit (r 1,32–1,40; merkez Godot (0,-1,6) = Blender (0,1.6))
        rr = m.mat('SQRT', m.mat('ADD', m.mat('POWER', d[0], 2.), m.mat('POWER', m.mat('SUBTRACT', d[1], 1.6), 2.))); sr = m.mat('MULTIPLY', m.ara(rr, 1.62, 1.625), m.ara(rr, 1.70, 1.705, 1., 0.)); sr = m.mat('MULTIPLY', sr, m.ara(g2, 0.40, 0.55, 0.92, 0.1))
        a = m.kar(sr, a, hx("b98a1e"))
        p = m.karf(yag, m.karf(g2, 0.62, 0.86), 0.24)
        return m.son(a, p, 0., m.mat('SUBTRACT', m.mat('ADD', m.mat('MULTIPLY', g2, 0.6), m.mat('MULTIPLY', ince, 0.35)), m.mat('MULTIPLY', m.mat('MAXIMUM', cat, derz), 3.5)), 0.0022, bevel=0.002)
    return _bir("beton", f)
def _n_renk(s, v, ol=2.2):
    d = s.n("ShaderNodeTexNoise"); s.bag(v, d.inputs["Vector"]); d.inputs["Scale"].default_value = ol; d.inputs["Detail"].default_value = 3; return d.outputs["Color"]
M.n_renk = _n_renk
def duvar(ust="8d9aa6", alt="3c5560", h=1.22):
    """alt yarısı yağlı boya, üstü badana; dökülen sıvanın altında tuğla"""
    def f(m):
        w = m.dunya; d = m.ayir(w); y = d[2]; g = m.gur(w, 1.1, 7, 0.6); g2 = m.gur(w, 7., 7, 0.64); ince = m.gur(w, 75., 5, 0.7)
        sn = m.mat('ADD', y, m.mat('MULTIPLY', m.gur(w, 60., 2), 0.004)); dal = m.ara(sn, h, h+0.003, 1., 0.); bant = m.mat('MULTIPLY', m.ara(sn, h, h+0.003), m.ara(sn, h+0.045, h+0.048, 1., 0.))
        cu, ca = hx(ust), hx(alt)
        u = m.kar(m.ara(g, 0.3, 0.7), tuple(x*0.72 for x in cu), tuple(min(1,x*1.08) for x in cu)); ak = m.gur(m.olc(w, (9., 9., 0.55)), 1.6, 5, 0.6); u = m.kar(m.mat('MULTIPLY', m.ara(ak, 0.52, 0.74), 0.55), u, hx("4a4237"))
        u = m.kar(m.ara(y, 2.2, 3.2, 0., 0.45), u, hx("3a3630"))
        l = m.kar(m.ara(g2, 0.3, 0.7), tuple(x*0.8 for x in ca), tuple(x*1.15 for x in ca)); a = m.kar(dal, u, l); a = m.kar(bant, a, tuple(x*0.35 for x in ca))
        dok = m.gur(w, 2.1, 8, 0.62); esik = m.karf(m.ara(y, 0.0, 0.7, 1., 0.), 0.665, 0.60); fark = m.mat('SUBTRACT', dok, esik); boy = m.ara(fark, -0.012, -0.006); siv = m.ara(fark, 0.018, 0.026)
        sv = m.kar(g2, hx("8b8577"), hx("b5ad9c")); a = m.kar(boy, a, sv)
        t = m.n("ShaderNodeTexBrick"); cv = m.n("ShaderNodeCombineXYZ"); m.bag(m.mat('ADD', d[0], d[1]), cv.inputs[0]); m.bag(y, cv.inputs[1]); m.bag(cv.outputs[0], t.inputs["Vector"]); t.inputs["Scale"].default_value = 1.
        t.inputs["Brick Width"].default_value = 0.21; t.inputs["Row Height"].default_value = 0.075; t.inputs["Mortar Size"].default_value = 0.007
        m.bag(hx("7a3a26"), t.inputs["Color1"]); m.bag(hx("94543a"), t.inputs["Color2"]); m.bag(hx("847c6e"), t.inputs["Mortar"]); tg = m.kar(m.ara(g2, 0.4, 0.8, 0., 0.5), t.outputs[0], hx("3a2018")); a = m.kar(siv, a, tg)
        c = m.mat('MULTIPLY', m.ara(m.vor(m.kar(0.12, w, m.n_renk(w, 3.)), 0.8, 'DISTANCE_TO_EDGE'), 0., 0.005, 1., 0.), m.ara(m.gur(w, 0.9, 3), 0.52, 0.62)); a = m.kar(m.mat('MULTIPLY', c, 0.85), a, hx("1c1a18"))
        a = m.kar(m.ara(y, 0., 0.28, 0.65, 0.), a, hx("1d1b18")); a = m.kar(m.mat('MULTIPLY', m.kir(0.35), 0.55), a, hx("17181b"))
        p = m.karf(boy, m.karf(dal, 0.88, m.karf(g2, 0.30, 0.50)), 0.93)
        hh = m.mat('SUBTRACT', m.mat('ADD', m.mat('MULTIPLY', ince, 0.25), m.mat('MULTIPLY', g2, 0.8)), m.mat('ADD', m.mat('MULTIPLY', boy, 0.7), m.mat('ADD', m.mat('MULTIPLY', siv, 4.), m.mat('ADD', m.mat('MULTIPLY', c, 2.), m.mat('MULTIPLY', m.mat('MULTIPLY', siv, t.outputs[1]), 2.)))))
        return m.son(a, p, 0., hh, 0.0024, bevel=0.002)
    return _bir("duvar"+ust+alt, f)
def tavan():
    def f(m):
        w = m.dunya; g = m.gur(w, 1.2, 7, 0.62); g2 = m.gur(w, 8., 6); d = m.ayir(w); kal = m.ara(m.mat('PINGPONG', m.mat('ADD', d[1], 0.1), 0.10), 0., 0.004, 1., 0.); li = m.gur(m.olc(w, (1.5, 40., 1.)), 2., 4)
        a = m.kar(m.ara(g, 0.3, 0.72), hx("3b3e42"), hx("6b6a67")); a = m.kar(m.ara(li, 0.5, 0.8, 0., 0.4), a, hx("2a2b2d")); a = m.kar(m.mat('MULTIPLY', m.ara(g, 0.60, 0.72), 0.6), a, hx("5a4028")); a = m.kar(m.mat('MULTIPLY', kal, 0.7), a, hx("17181a"))
        return m.son(a, 0.9, 0., m.mat('SUBTRACT', m.mat('MULTIPLY', g2, 0.6), m.mat('MULTIPLY', kal, 1.4)), 0.003)
    return _bir("tavan", f)
def serit():
    """tehlike şeridi: sarı-siyah çapraz, aşınmış"""
    def f(m):
        d = m.ayir(m.loc); s = m.ara(m.mat('PINGPONG', m.mat('ADD', d[0], d[1]), 0.055), 0.026, 0.029); g = m.gur(m.dunya, 24., 6, 0.64); ke = m.mat('MULTIPLY', m.kenar(0.01), m.ara(g, 0.35, 0.6)); cip = m.ara(m.mat('ADD', ke, m.mat('MULTIPLY', m.ara(g, 0.6, 0.75), 0.4)), 0.25, 0.32)
        a = m.kar(s, hx("17181a"), hx("d9a21c")); a = m.kar(m.ara(g, 0.45, 0.8, 0., 0.5), a, hx("3a3020")); a = m.kar(cip, a, hx("7e8288")); a = m.kar(m.mat('MULTIPLY', m.kir(0.05), 0.6), a, hx("0c0c0c")); return m.son(a, m.karf(cip, 0.5, 0.35), m.mat('MULTIPLY', cip, 0.9), m.mat('MULTIPLY', cip, -1.), 0.0008)
    return _bir("serit", f)
def izgara():
    """baklavalı sac: 36 mm arayla mercek kabartmalar, sırayla +45 ve -45 derece. Rengi sacla aynı, yalnız sırtı ayak sürtmesinden bir tık açık ve düz"""
    def f(m):
        P_ = 0.036; d = m.ayir(m.dunya); ix = m.mat('DIVIDE',d[0],P_); iz = m.mat('DIVIDE',d[1],P_); fx = m.mat('FLOOR',ix,0.); fz = m.mat('FLOOR',iz,0.)
        lx = m.mat('SUBTRACT',m.mat('SUBTRACT',ix,fx),0.5); lz = m.mat('SUBTRACT',m.mat('SUBTRACT',iz,fz),0.5); s_ = m.mat('SUBTRACT',m.mat('MULTIPLY',m.mat('FLOORED_MODULO',m.mat('ADD',fx,fz),2.),2.),1.)
        u = m.mat('MULTIPLY',m.mat('ADD',lx,m.mat('MULTIPLY',s_,lz)),0.7071); v = m.mat('MULTIPLY',m.mat('SUBTRACT',lx,m.mat('MULTIPLY',s_,lz)),0.7071)
        q = m.mat('ADD',m.mat('POWER',m.mat('ABSOLUTE',m.mat('DIVIDE',u,0.43)),2.),m.mat('POWER',m.mat('ABSOLUTE',m.mat('DIVIDE',v,0.150)),2.)); k = m.ara(q,0.10,1.0,1.,0.); g = m.gur(m.dunya, 7., 5, 0.6)
        a = m.kar(m.ara(g, 0.3, 0.7), hx("50555b"), hx("686e75")); a = m.kar(m.mat('MULTIPLY',k,0.45), a, hx("8b9197")); a = m.kar(m.mat('MULTIPLY', m.ara(g, 0.60, 0.74), 0.45), a, hx("3f2c20")); a = m.kar(m.mat('MULTIPLY', m.kir(0.05), 0.75), a, hx("101114")); return m.son(a, m.karf(k, 0.62, 0.46), 0.45, k, 0.0030)
    return _bir("izgara", f)
