# sokağın malzemeleri (malz.py üstüne). d = Blender dünya: x, y (Godot -z), z (yükseklik)
import sys; sys.path.insert(0,'/root/is/blender/garaj')
from malz import *
from malz import _bir
def _su(m, d, taban=0.55):   # yağmur: dipte sıçrayan çamur, aşağı akan koyu izler
    w = m.dunya; ak = m.gur(m.olc(w,(5.,5.,0.30)),1.5,6,0.62); ak2 = m.gur(m.olc(w,(22.,22.,0.5)),1.5,4,0.6)
    return m.mat('MAXIMUM', m.mat('MULTIPLY', m.ara(ak,0.50,0.72), 0.75), m.mat('MULTIPLY', m.ara(ak2,0.60,0.78),0.55)), m.mat('MULTIPLY', m.ara(m.mat('ADD', d[2], m.mat('MULTIPLY', m.gur(w,6.,4),0.35)),0.15,taban+0.35,1.,0.),0.85)
def siva(h, tamir=1.0, dok=0.):
    def f(m):
        w = m.dunya; d = m.ayir(w); c = hx(h); g = m.gur(w,0.7,6,0.6); g2 = m.gur(w,5.,6,0.65); ince = m.gur(w,60.,4,0.7)
        a = m.kar(m.ara(g,0.3,0.7), tuple(x*0.74 for x in c), tuple(min(1,x*1.1) for x in c)); a = m.kar(m.ara(g2,0.45,0.8,0.,0.4), a, tuple(x*0.5 for x in c))
        # onarım yamaları ve dökülen sıva
        dk = m.gur(w,1.25,7,0.6); so = m.ara(dk,0.655-dok,0.663-dok); al = m.ara(dk,0.690-dok,0.700-dok); a = m.kar(m.mat('MULTIPLY',so,tamir), a, m.kar(g2,hx("8d8779"),hx("b0a896"))); a = m.kar(m.mat('MULTIPLY',al,tamir), a, m.kar(m.ara(m.gur(m.olc(w,(3.,3.,14.)),2.,3),0.4,0.6),hx("5e4c3d"),hx("70604e")))
        ct = m.mat('MULTIPLY', m.ara(m.vor(m.kar(0.16,w,m.n_renk(w,2.)),0.55,'DISTANCE_TO_EDGE'),0.,0.0045,1.,0.), m.ara(m.gur(w,0.7,3),0.50,0.62)); a = m.kar(m.mat('MULTIPLY',ct,0.8), a, hx("1a1815"))
        iz, dip = _su(m,d); a = m.kar(m.mat('MULTIPLY',iz,0.62), a, tuple(x*0.30 for x in c)); a = m.kar(dip, a, hx("26231f")); a = m.kar(m.mat('MULTIPLY',m.kir(0.30),0.7), a, hx("15140f"))
        hh = m.mat('SUBTRACT', m.mat('ADD', m.mat('MULTIPLY',ince,0.35), m.mat('MULTIPLY',g2,0.6)), m.mat('ADD', m.mat('MULTIPLY',so,0.8), m.mat('ADD', m.mat('MULTIPLY',al,2.0), m.mat('MULTIPLY',ct,2.))))
        return m.son(a, m.karf(iz,0.86,0.55), 0., hh, 0.004, bevel=0.004)
    return _bir("siva"+h+str(tamir)+str(dok), f)
def btb(h, h2, h3="d9d4c4"):
    """70'ler apartmanı: küçük cam mozaik"""
    def f(m):
        w = m.dunya; d = m.ayir(w); cv = m.n("ShaderNodeCombineXYZ"); m.bag(m.mat('ADD',d[0],d[1]),cv.inputs[0]); m.bag(d[2],cv.inputs[1]); t = m.n("ShaderNodeTexBrick", offset=0.); m.bag(cv.outputs[0],t.inputs["Vector"]); t.inputs["Scale"].default_value = 1.
        t.inputs["Brick Width"].default_value = 0.055; t.inputs["Row Height"].default_value = 0.055; t.inputs["Mortar Size"].default_value = 0.0045; m.bag(hx(h),t.inputs["Color1"]); m.bag(hx(h2),t.inputs["Color2"]); m.bag(hx("6b675e"),t.inputs["Mortar"])
        rb = m.vor(m.olc(cv.outputs[0],(1.,1.,1.)),18.2,'F1',"Color"); a = m.kar(m.mat("MULTIPLY",m.ara(m.ayir(rb)[0],0.90,0.92),0.6), t.outputs[0], hx(h3)); g = m.gur(w,0.8,6,0.6); a = m.kar(m.ara(g,0.35,0.7,0.35,0.), a, hx("3b3a34"))
        dk = m.ara(m.gur(w,1.6,7,0.62),0.690,0.697); a = m.kar(dk, a, hx("9a9382")); iz, dip = _su(m,d); a = m.kar(m.mat('MULTIPLY',iz,0.6), a, hx("26241f")); a = m.kar(dip, a, hx("23211d")); a = m.kar(m.mat('MULTIPLY',m.kir(0.30),0.7), a, hx("14130f"))
        hh = m.mat('SUBTRACT', m.mat('MULTIPLY',m.mat('SUBTRACT',1.,t.outputs[1]),0.5), m.mat('MULTIPLY',dk,2.)); return m.son(a, m.karf(m.mat('MAXIMUM',dk,iz),0.22,0.7), 0., hh, 0.0016, bevel=0.003)
    return _bir("btb"+h+h2, f)
def tahta(h="6a3f2a"):
    """yatay bindirme tahta cephe, boyası kabarmış"""
    def f(m):
        w = m.dunya; d = m.ayir(w); c = hx(h); y = m.mat('ADD', d[2], m.mat('MULTIPLY', m.gur(m.olc(w,(0.5,0.5,0.)),1.,2),0.006)); t = m.mat('FRACT', m.mat('DIVIDE', y, 0.155)); sir = m.mat('FLOOR', m.mat('DIVIDE', y, 0.155)); ki = m.mat('FRACT', m.mat('MULTIPLY', m.mat('SINE', m.mat('MULTIPLY',sir,12.9898)),437.5))
        lif = m.gur(m.olc(w,(1.6,1.6,75.)),2.,5,0.68); g = m.gur(w,2.2,7,0.64); a = m.kar(ki, tuple(x*0.72 for x in c), tuple(min(1,x*1.25) for x in c)); a = m.kar(m.ara(lif,0.42,0.75,0.,0.5), a, tuple(x*0.4 for x in c)); sv_ = m.mat('ADD',m.gur(m.olc(w,(1.0,1.0,2.6)),2.2,7,0.64),m.mat('MULTIPLY',lif,0.24)); so = m.ara(sv_,0.705,0.715); ast = m.mat('MULTIPLY',m.ara(sv_,0.690,0.698),m.mat('SUBTRACT',1.,so)); a = m.kar(m.mat('MULTIPLY',ast,0.75), a, tuple(min(1,x*1.5+0.10) for x in c)); a = m.kar(so, a, m.kar(m.ara(lif,0.36,0.62),hx("33291f"),hx("75634c")))      # dökülen boya: önce astar kenarı, altında damarlı koyu tahta
       
        cz = m.ara(t,0.0,0.06,1.,0.); a = m.kar(m.mat('MULTIPLY',cz,0.85), a, hx("0d0906")); iz, dip = _su(m,d); a = m.kar(m.mat('MULTIPLY',iz,0.5), a, tuple(x*0.3 for x in c)); a = m.kar(dip, a, hx("1c1712")); a = m.kar(m.mat('MULTIPLY',m.kir(0.25),0.7), a, hx("0f0c09"))
        return m.son(a, m.karf(so,0.52,0.9), 0., m.mat('SUBTRACT', m.mat('ADD', m.mat('MULTIPLY', m.mat('SUBTRACT',1.,t),5.5), m.mat('MULTIPLY',lif,0.6)), m.mat('MULTIPLY',so,0.5)), 0.003, bevel=0.002)
    return _bir("tahta"+h, f)
def tas(h="a59d8c"):
    """zemin kat taş/traverten kaplama 60x40"""
    def f(m):
        w = m.dunya; d = m.ayir(w); c = hx(h); cv = m.n("ShaderNodeCombineXYZ"); m.bag(m.mat('ADD',d[0],d[1]),cv.inputs[0]); m.bag(d[2],cv.inputs[1]); t = m.n("ShaderNodeTexBrick", offset=0.5); m.bag(cv.outputs[0],t.inputs["Vector"]); t.inputs["Scale"].default_value = 1.
        t.inputs["Brick Width"].default_value = 0.62; t.inputs["Row Height"].default_value = 0.40; t.inputs["Mortar Size"].default_value = 0.004; m.bag(tuple(x*0.82 for x in c),t.inputs["Color1"]); m.bag(tuple(min(1,x*1.1) for x in c),t.inputs["Color2"]); m.bag(hx("2f2c27"),t.inputs["Mortar"])
        dm = m.gur(m.olc(w,(1.,1.,6.)),3.,6,0.65,0.6); g = m.gur(w,1.2,6); a = m.kar(m.ara(dm,0.45,0.75,0.,0.6), t.outputs[0], tuple(x*0.55 for x in c)); de = m.ara(m.gur(m.olc(w,(1.,1.,2.6)),26.,3),0.66,0.70); a = m.kar(de, a, tuple(x*0.25 for x in c))
        iz, dip = _su(m,d); a = m.kar(m.mat('MULTIPLY',iz,0.6), a, tuple(x*0.3 for x in c)); a = m.kar(m.mat('MULTIPLY',dip,0.85), a, hx("201d19")); a = m.kar(m.mat('MULTIPLY',m.kir(0.3),0.7), a, hx("12110e")); return m.son(a, m.karf(g,0.42,0.7), 0., m.mat('SUBTRACT', m.mat('MULTIPLY',dm,0.3), m.mat('ADD', m.mat('MULTIPLY',t.outputs[1],2.), m.mat('MULTIPLY',de,1.2))), 0.002, bevel=0.004)
    return _bir("tas"+h, f)
def oluklu(h, per=0.09):
    """kepenk: yatay oluk + boya + pas"""
    def f(m):
        w = m.dunya; d = m.ayir(w); c = hx(h); s = m.mat('SINE', m.mat('MULTIPLY', d[2], TAU/per)); g = m.gur(w,3.,6,0.6); g1 = m.gur(w,24.,6,0.62); a = m.kar(m.ara(g,0.3,0.7), tuple(x*0.75 for x in c), tuple(min(1,x*1.12) for x in c)); a = m.kar(m.ara(s,-1.,-0.2,0.6,0.), a, tuple(x*0.25 for x in c))
        ps = m.mat('MULTIPLY', m.ara(g1,0.55,0.68), m.ara(d[2],0.1,1.3,1.,0.18)); a = m.kar(ps, a, m.kar(g1,hx("4a2412"),hx("7d4422"))); iz, dip = _su(m,d); a = m.kar(m.mat('MULTIPLY',iz,0.5), a, hx("1b1a18")); a = m.kar(m.mat('MULTIPLY',dip,0.7), a, hx("1e1b17")); a = m.kar(m.mat('MULTIPLY',m.kir(0.2),0.6), a, hx("0d0d0c"))
        return m.son(a, m.karf(ps,0.42,0.85), 0., s, 0.010, bevel=0.002)
    return _bir("oluklu"+h, f)
def gece_cam():
    """ışığı kapalı pencere: koyu cam, arkasında perde"""
    def f(m):
        d = m.ayir(m.loc); r = m.rnd; kv = m.mat('SINE', m.mat('ADD', m.mat('MULTIPLY', d[0], 62.), m.mat('MULTIPLY', m.gur(m.loc,3.,2),5.))); a = m.kar(m.ara(kv,-0.6,1.), hx("0b0d10"), m.kar(m.ara(r,0.3,0.7),hx("1b2028"),hx("2c2822"))); a = m.kar(m.ara(m.gur(m.dunya,9.,4),0.5,0.8,0.,0.4), a, hx("07080a")); return m.son(a, 0.06, 0., bevel=0.)
    return _bir("gececam", f)
def isik_cam(h, g=1.0, perde=0.75, ad=""):
    """yanan pencere: tül kıvrımları, içeride lambanın parıltısı; loc.x en uzun eksen"""
    def f(m):
        w = m.dunya; d = m.ayir(w); x = m.mat('ADD', d[0], d[1]); kv = m.mat('SINE', m.mat('ADD', m.mat('MULTIPLY', x, 75.), m.mat('MULTIPLY', m.gur(m.olc(w,(2.,2.,0.4)),2.,2),7.))); c = hx(h); ic_ = m.ara(m.gur(m.olc(w,(0.9,0.9,1.2)),1.3,3),0.35,0.7)
        a = m.kar(ic_, tuple(q*0.42 for q in c), c); a = m.kar(m.mat('MULTIPLY', m.ara(kv,-1.,0.9,1.,0.), perde*0.55), a, tuple(q*k for q,k in zip(c,(0.35,0.25,0.16)))); a = m.kar(m.ara(m.gur(w,7.,3),0.55,0.75,0.,0.3), a, tuple(q*0.3 for q in c))
        o = m.kar(0., a, (0,0,0)); return m.son(tuple(q*0.25 for q in c), 0.25, 0., isik=o, isikg=g, bevel=0.)
    return _bir("pencere"+h+str(g)+str(perde)+ad, f)
def bez(h, h2=None, per=0.16):
    """tente/branda kumaşı"""
    def f(m):
        w = m.dunya; d = m.ayir(m.loc); c = hx(h); g = m.gur(w,3.,6,0.62); a = c if h2 is None else m.kar(m.ara(m.mat('PINGPONG', d[0], per),per*0.48,per*0.52), c, hx(h2)); a = m.kar(m.ara(g,0.35,0.75,0.,0.6), a, tuple(x*0.35 for x in c)); a = m.kar(m.mat('MULTIPLY',m.kir(0.12),0.5), a, tuple(x*0.2 for x in c)); return m.son(a, m.karf(g,0.45,0.75), 0., m.gur(w,260.,2), 0.0006, bevel=0.)
    return _bir("bez"+h+str(h2), f)
def asfalt():
    """ıslak asfalt. ORM'un metal kanalı = su birikintisi örtüsü"""
    def f(m):
        w = m.dunya; d = m.ayir(w); ag = m.vor(w,95.); ar = m.vor(w,95.,'F1',"Color"); g = m.gur(w,0.55,6,0.55); g2 = m.gur(w,4.,6,0.65)
        a = m.kar(m.ayir(ar)[0], hx("17181b"), hx("3a3b3e")); a = m.kar(m.ara(m.ayir(ar)[1],0.90,0.94), a, hx("77736a")); a = m.kar(m.ara(g,0.3,0.7,0.,0.5), a, hx("0f1012")); a = m.kar(m.ara(g2,0.5,0.8,0.,0.4), a, hx("2a2621"))
        # kesip kapatılmış altyapı izi (z 9,3-10,2) ve zift dikişleri
        yz = m.mat('MULTIPLY',d[1],-1.); im = m.mat('ADD',yz,m.mat('MULTIPLY',m.gur(w,2.,3),0.10)); ya = m.mat('MULTIPLY',m.ara(im,9.35,9.36),m.ara(im,10.28,10.29,1.,0.)); a = m.kar(m.mat('MULTIPLY',ya,0.55), a, hx("121315")); kn = m.mat('MAXIMUM', m.ara(m.mat('ABSOLUTE',m.mat('SUBTRACT',im,9.355)),0.02,0.03,1.,0.), m.ara(m.mat('ABSOLUTE',m.mat('SUBTRACT',im,10.285)),0.02,0.03,1.,0.))
        ct = m.mat('MULTIPLY', m.ara(m.vor(m.kar(0.10,w,m.n_renk(w,3.)),0.55,'DISTANCE_TO_EDGE'),0.,0.010,1.,0.), m.ara(m.gur(w,0.45,3),0.46,0.56)); ku = m.mat('MULTIPLY', m.ara(m.vor(m.kar(0.03,w,m.n_renk(w,9.)),5.,'DISTANCE_TO_EDGE'),0.,0.05,1.,0.), m.ara(m.gur(w,0.5,4),0.62,0.68)); ck = m.mat('MAXIMUM', ct, ku); zf = m.mat('MAXIMUM', kn, m.mat('MULTIPLY', m.ara(m.vor(m.kar(0.08,m.olc(w,(1.,.7,1.)),m.n_renk(w,2.)),0.30,'DISTANCE_TO_EDGE'),0.004,0.012,1.,0.), 1.))
        a = m.kar(ck, a, hx("060607")); a = m.kar(zf, a, hx("08080a"))
        # su: alçak yerler + bordür dibi
        ol = m.mat('MAXIMUM', m.ara(yz,5.0,5.75,1.,0.), m.ara(yz,14.2,14.95)); al = m.mat('ADD', m.mat('MULTIPLY', m.gur(w,0.42,5,0.5),1.), m.mat('MULTIPLY', ol,0.10)); al = m.mat('ADD', al, m.mat('MULTIPLY', m.gur(w,7.,4),0.035)); su = m.ara(al,0.585,0.605); ya_ = m.ara(al,0.50,0.60)
        a = m.kar(m.mat('MULTIPLY',ya_,0.55), a, hx("060708")); yap = m.mat('MULTIPLY', m.ara(m.vor(m.kar(0.02,w,m.n_renk(w,20.)),2.1),0.030,0.036,1.,0.), m.ara(m.gur(w,0.6,3),0.50,0.56)); a = m.kar(yap, a, m.kar(m.gur(w,1.4,2),hx("6a4a1c"),hx("8a5a20")))
        hh = m.mat('MULTIPLY', m.mat('SUBTRACT',1.,su), m.mat('SUBTRACT', m.mat('ADD', m.mat('MULTIPLY', m.mat('SUBTRACT',1.,ag),0.9), m.mat('MULTIPLY',g2,1.2)), m.mat('MULTIPLY',m.mat('MAXIMUM',ck,zf),2.0)))
        return m.son(a, m.karf(su, m.karf(ya_,0.52,0.26), 0.03), su, hh, 0.0035, bevel=0.)
    return _bir("asfalt", f)
def karo_tas(h="7d7a74"):
    def f(m):
        w = m.dunya; c = hx(h); g = m.gur(w,1.1,5); i = m.gur(w,70.,4,0.7); a = m.kar(m.rnd, tuple(x*0.62 for x in c), tuple(min(1,x*1.12) for x in c)); a = m.kar(m.ara(i,0.55,0.75,0.,0.5), a, tuple(x*0.4 for x in c)); a = m.kar(m.ara(g,0.4,0.7,0.,0.5), a, tuple(x*0.35 for x in c)); sk = m.ara(m.vor(m.kar(0.03,w,m.n_renk(w,14.)),4.3),0.045,0.055,1.,0.); a = m.kar(m.mat('MULTIPLY',sk,m.ara(m.gur(w,2.,2),0.55,0.6)), a, tuple(x*0.22 for x in c))
        a = m.kar(m.mat('MULTIPLY',m.kir(0.03),0.9), a, hx("0f0e0c")); su = m.ara(m.gur(w,0.9,5),0.56,0.62); a = m.kar(m.mat('MULTIPLY',su,0.5), a, tuple(x*0.2 for x in c)); return m.son(a, m.karf(su,0.45,0.10), m.mat('MULTIPLY',su,0.7), i, 0.0012, bevel=0.003)
    return _bir("karotas"+h, f)
def kabuk():
    def f(m):
        w = m.dunya; v = m.vor(m.olc(w,(14.,14.,4.)),1.,'DISTANCE_TO_EDGE'); g = m.gur(w,9.,6); a = m.kar(m.ara(v,0.,0.16), hx("120e0b"), hx("43372c")); a = m.kar(m.ara(m.gur(w,3.,3),0.5,0.6), a, hx("5c4f3e")); return m.son(a, 0.8, 0., m.mat('ADD',v,m.mat('MULTIPLY',g,0.4)), 0.02, bevel=0.)
    return _bir("kabuk", f)
def yaprak(h="33491f"):
    def f(m):
        c = hx(h); a = m.kar(m.rnd, tuple(x*0.45 for x in c), tuple(x*1.5 for x in c)); return m.son(a, 0.28, 0., bevel=0.)
    return _bir("yaprak"+h, f)
def araba_boya(h):
    def f(m):
        c = hx(h); w = m.dunya; g = m.gur(w,2.5,5); a = m.kar(m.ara(g,0.35,0.7), tuple(x*0.8 for x in c), c); d = m.ayir(w); a = m.kar(m.ara(m.mat('ADD',d[2],m.mat('MULTIPLY',m.gur(w,8.,4),0.18)),0.32,0.60,0.75,0.), a, hx("2a241c")); a = m.kar(m.mat('MULTIPLY',m.kir(0.04),0.8), a, hx("070707")); return m.son(a, m.karf(g,0.12,0.26), 0., bevel=0.004)
    return _bir("oto"+h, f)
