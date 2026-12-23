# malz2.py — büroya özel malzemeler: en ince desen 4 doku pikselinden (≈5 mm) iri, pürüz geniş lekeler hâlinde (yansıma kumlanmasın)
import sys; sys.path[1:1] = ["/root/is/blender/garaj"]
import bpy
from kit import *
import malz as z
hx = z.hx; _bir = z._bir
def ton(c, k): return tuple(min(1., x*k) for x in c)
def _n1(m, v, o, d=2, p=0.5): return m.gur(v, o, d, p)
def ahs(h, cila=0.44, dam=1.0, bev=0.003, ol=1.0, ken=0.30):
    """mobilya ahşabı: uzun damar, yumuşak halka; kenar açılıp beyazlamaz, el değen yer koyu ve hafif parlak"""
    def f(m):
        c = hx(h); L = m.loc if ol == 1.0 else m.olc(m.loc, (ol,)*3); bk = m.gur(m.olc(L,(0.5,2.0,2.0)),1.6,2); d = m.ayir(L)
        hal = m.mat('SINE', m.mat('MULTIPLY', m.mat('ADD', m.mat('ADD', d[1], m.mat('MULTIPLY', d[2], 0.55)), m.mat('MULTIPLY', bk, 0.16)), 74.)); hal = m.ara(hal, -0.6, 1.1); lif = m.gur(m.olc(L,(2.2,46.,46.)),1.0,2,0.5); leke = m.gur(L,2.6,3,0.5)
        a = m.kar(m.mat('MULTIPLY', hal, 0.40*dam), ton(c,1.16), ton(c,0.62)); a = m.kar(m.ara(lif,0.32,0.70,0.34*dam,0.), a, ton(c,0.50)); inc = m.ara(m.gur(m.olc(L,(1.3,92.,92.)),1.0,2,0.5),0.42,0.62); a = m.kar(m.mat('MULTIPLY',inc,0.18*dam),a,ton(c,0.52)); a = m.kar(m.mat('MULTIPLY', m.rnd, 0.22), a, ton(c,0.66)); a = m.kar(m.ara(leke,0.50,0.75,0.,0.22), a, ton(c,0.50))
        a = m.kar(m.mat('MULTIPLY', m.kenar(0.007,0.03,0.30), ken), a, ton(c,1.55)); a = m.kar(m.mat('MULTIPLY', m.kir(0.07), 0.42), a, ton(c,0.30))
        return m.son(a, m.karf(m.ara(leke,0.3,0.7), cila, min(1,cila+0.12)), 0., m.mat('MULTIPLY', lif, 1.), 0.0004, bevel=bev)
    return _bir(f"ahs{h}{cila}{dam}{bev}{ol}{ken}", f)
def aynalik(h="5a3822", cila=0.60):
    """masa aynalığı: ortadan kitap gibi eşlenmiş ceviz kaplama (kemerli halkalar), çevresinde çapraz bordür ve 8 mm açık kakma (kenarı yumuşak: uzakta kesik çizgi olmasın); el değen pahta açılma.
    loc = (dikey, ortadan yatay, derinlik), yari = yarı boylar (ofis.ayna yazar)"""
    def f(m):
        c = hx(h); L = m.ayir(m.loc); V,U = L[0],L[1]; Y = m.ayir(m.attr("yari").outputs["Vector"]); au = m.mat('ABSOLUTE',U); k = m.mat('MULTIPLY',m.rnd,37.)
        def yv(a,b): v = m.n("ShaderNodeCombineXYZ"); m.bag(m.mat('MULTIPLY',V,a),v.inputs[0]); m.bag(m.mat('MULTIPLY',au,b),v.inputs[1]); m.bag(k,v.inputs[2]); return v.outputs[0]
        x = m.mat('MULTIPLY',m.mat('ADD',V,m.mat('ADD',0.12,m.mat('MULTIPLY',m.rnd,0.16))),0.17); r = m.mat('ADD',m.mat('SQRT',m.mat('ADD',m.mat('MULTIPLY',au,au),m.mat('MULTIPLY',x,x))),m.mat('MULTIPLY',m.gur(yv(2.4,8.0),1.,3,0.5),0.034))
        hal = m.ara(m.mat('SINE',m.mat('MULTIPLY',r,400.)),0.0,0.95); gen = m.ara(m.mat('SINE',m.mat('MULTIPLY',r,88.)),-0.6,1.0); gz = m.ara(m.gur(yv(7.0,150.),1.,2,0.5),0.46,0.66); al = m.gur(yv(15.,3.2),1.,2,0.5)
        a = m.kar(m.mat('MULTIPLY',hal,0.44),ton(c,1.26),ton(c,0.60)); a = m.kar(m.mat('MULTIPLY',gen,0.30),a,ton(c,0.58)); a = m.kar(m.mat('MULTIPLY',gz,0.24),a,ton(c,0.38)); a = m.kar(m.ara(al,0.40,0.68,0.,0.26),a,ton(c,1.70)); a = m.kar(m.ara(au,0.0006,0.0020,0.55,0.),a,ton(c,0.34))
        e = m.mat('MINIMUM',m.mat('SUBTRACT',Y[0],m.mat('ABSOLUTE',V)),m.mat('SUBTRACT',Y[1],au)); q = m.mat('ABSOLUTE',m.mat('SUBTRACT',e,0.034)); a = m.kar(m.ara(e,0.032,0.036,0.34,0.),a,ton(c,0.50)); a = m.kar(m.ara(q,0.0055,0.0105,0.50,0.),a,ton(c,0.30)); ka = m.ara(q,0.0022,0.0062,1.,0.); a = m.kar(m.mat('MULTIPLY',ka,0.72),a,hx("a87a45"))
        ke = m.mat('MULTIPLY',m.kenar(0.009,0.04,0.30),m.ara(m.gur(m.dunya,8.,3,0.55),0.32,0.60)); a = m.kar(m.mat('MULTIPLY',ke,0.80),a,hx("a8764a")); a = m.kar(m.mat('MULTIPLY',m.kir(0.05),0.46),a,ton(c,0.26)); g = m.gur(m.dunya,3.2,3,0.5); a = m.kar(m.ara(m.mat('ADD',V,Y[0]),0.0,0.12,0.22,0.),a,ton(c,0.40))
        return m.son(a,m.karf(m.ara(g,0.3,0.7),cila,cila+0.12),0.,m.mat('SUBTRACT',1.,m.mat('MULTIPLY',gz,0.6)),0.0002,bevel=0.003)
    return _bir(f"ayna{h}{cila}", f)
def tabla(h="4c2817", X0=-0.12, Z0=4.45):
    """masa tablası: dört enli tahta, keskin ince damar, kenarda el aşınması, fincan izleri, cila farkı; bankacı lambasının havuzu"""
    def f(m):
        c = hx(h); d = m.ayir(m.dunya); X = d[0]; Z = m.mat('MULTIPLY',d[1],-1.); th = m.mat('FLOOR',m.mat('DIVIDE',Z,0.25)); kay = m.mat('MULTIPLY',m.mat('SINE',m.mat('MULTIPLY',th,12.9898)),43.7)
        v = m.n("ShaderNodeCombineXYZ"); m.bag(m.mat('ADD',X,kay),v.inputs[0]); m.bag(Z,v.inputs[1]); m.bag(kay,v.inputs[2]); V = v.outputs[0]; eg = m.gur(m.olc(V,(0.9,3.2,1.)),1.,2,0.5)
        hal = m.mat('SINE',m.mat('ADD',m.mat('MULTIPLY',Z,430.),m.mat('MULTIPLY',eg,74.))); hal = m.ara(hal,-0.1,0.95); lif = m.ara(m.gur(m.olc(V,(3.0,115.,1.)),1.,2,0.55),0.40,0.66); uz = m.gur(m.olc(V,(1.6,16.,1.)),1.,3,0.55)
        a = m.kar(m.mat('MULTIPLY',hal,0.46),ton(c,1.22),ton(c,0.60)); goz_ = m.ara(m.gur(m.olc(V,(9.0,420.,1.)),1.,2,0.6),0.52,0.66); a = m.kar(m.mat('MULTIPLY',lif,0.40),a,ton(c,0.44)); a = m.kar(m.mat('MULTIPLY',goz_,0.42),a,ton(c,0.34)); a = m.kar(m.ara(uz,0.35,0.72,0.,0.34),a,ton(c,1.62)); a = m.kar(m.mat('MULTIPLY',m.mat('FRACT',kay),0.22),a,ton(c,0.62))
        dz_ = m.mat('ABSOLUTE',m.mat('SUBTRACT',m.mat('FRACT',m.mat('DIVIDE',Z,0.25)),0.5)); ek_ = m.ara(dz_,0.4935,0.5,0.,1.); a = m.kar(m.mat('MULTIPLY',ek_,0.62),a,ton(c,0.22))
        iz = None
        for x,q,r_ in ((-0.045,3.985,0.034),(0.285,3.890,0.034),(0.318,3.915,0.034),(-0.66,4.22,0.036),(0.83,4.16,0.034)):
            r = m.mat('SQRT',m.mat('ADD',m.mat('POWER',m.mat('ABSOLUTE',m.mat('SUBTRACT',X,x)),2.),m.mat('POWER',m.mat('ABSOLUTE',m.mat('SUBTRACT',Z,q)),2.))); h_ = m.ara(m.mat('ABSOLUTE',m.mat('SUBTRACT',r,r_)),0.0010,0.0036,1.,0.); iz = h_ if iz is None else m.mat('MAXIMUM',iz,h_)
        iz = m.mat('MULTIPLY',iz,m.ara(m.gur(m.dunya,24.,2),0.36,0.58)); a = m.kar(m.mat('MULTIPLY',iz,0.50),a,ton(c,0.30))
        ke = m.mat('MULTIPLY',m.kenar(0.010,0.05,0.32),m.ara(m.gur(m.dunya,7.,3,0.55),0.34,0.60)); a = m.kar(m.mat('MULTIPLY',ke,0.80),a,hx("b98450")); a = m.kar(m.mat('MULTIPLY',m.kir(0.05),0.55),a,ton(c,0.24)); g = m.gur(m.dunya,6.,3,0.5)
        r = m.mat('SQRT',m.mat('ADD',m.mat('POWER',m.mat('DIVIDE',m.mat('ABSOLUTE',m.mat('SUBTRACT',X,X0)),0.72),2.),m.mat('POWER',m.mat('DIVIDE',m.mat('ABSOLUTE',m.mat('SUBTRACT',Z,Z0)),0.52),2.))); hv = m.mat('POWER',m.ara(r,0.0,1.0,1.,0.),2.1)
        p = m.karf(m.ara(g,0.34,0.66),0.20,0.42); p = m.karf(m.mat('MULTIPLY',goz_,0.5),p,0.60); p = m.karf(iz,p,0.66); p = m.karf(ke,p,0.62); return m.son(a, p, 0., m.mat('SUBTRACT',1.,m.mat('ADD',m.mat('MULTIPLY',lif,0.4),ek_)), 0.0003, isik=m.kar(hv,(0.,0.,0.),(0.120,0.056,0.018)), bevel=0.003)
    return _bir("tabla"+h, f)
def sac(h, puruz=0.42):
    """boyalı çelik dolap: kenarda ve köşede boya atığı (koyu astar, açık kenar), dikey sürtme izi, dipte toz"""
    def f(m):
        c = hx(h); g = m.gur(m.dunya,3.0,3,0.5); a = m.kar(m.ara(g,0.3,0.7),ton(c,0.84),ton(c,1.12)); s_ = m.ara(m.gur(m.olc(m.dunya,(26.,26.,1.6)),1.,3,0.55),0.60,0.74,0.,0.22); a = m.kar(s_,a,ton(c,1.45))
        n = m.gur(m.dunya,26.,3,0.55); ke = m.kenar(0.007,0.03,0.30); at = m.ara(m.mat('ADD',m.mat('MULTIPLY',ke,0.42),n),0.80,0.86); cev = m.ara(m.mat('ADD',m.mat('MULTIPLY',ke,0.42),n),0.75,0.80); a = m.kar(m.mat('MULTIPLY',ke,0.28),a,ton(c,1.5)); a = m.kar(cev,a,ton(c,1.75)); a = m.kar(at,a,hx("3b332c")); a = m.kar(m.mat('MULTIPLY',m.kir(0.06),0.6),a,ton(c,0.24)); a = m.kar(m.ara(m.ayir(m.dunya)[2],0.02,0.30,0.38,0.),a,hx("3a3226"))
        return m.son(a, m.karf(at,m.karf(m.ara(g,0.3,0.7),puruz,puruz+0.10),0.62), 0., m.mat('SUBTRACT',1.,at), 0.0005, bevel=0.003)
    return _bir(f"sac{h}{puruz}", f)
def bakir(h="a4592f"):
    """dövme bakır: yuvarlak çekiç izleri, kuytuda koyu kir"""
    def f(m):
        c = hx(h); v = m.vor(m.loc,46.,'F1'); g = m.gur(m.dunya,5.,3,0.5); a = m.kar(m.ara(g,0.3,0.7),ton(c,0.72),ton(c,1.12)); a = m.kar(m.ara(v,0.25,0.70,0.,0.35),a,ton(c,0.45)); k = m.kir(0.05); a = m.kar(m.mat('MULTIPLY',k,0.7),a,(0.020,0.014,0.010)); return m.son(a, m.karf(g,0.30,0.44), m.mat('SUBTRACT',0.92,m.mat('MULTIPLY',k,0.5)), m.mat('SUBTRACT',1.,m.ara(v,0.,0.7)), 0.0016, bevel=0.002)
    return _bir("bakir"+h, f)
def met(h, puruz=0.30, kir=0.5, bev=0.0025):
    def f(m):
        c = hx(h); g = m.gur(m.dunya,4.,2,0.5); g2 = m.gur(m.dunya,13.,2,0.5); k = m.mat('MULTIPLY', m.kir(0.035), kir); a = m.kar(m.ara(g,0.3,0.7), ton(c,0.82), ton(c,1.08)); a = m.kar(m.ara(g2,0.55,0.75,0.,0.25), a, ton(c,0.62)); a = m.kar(k, a, ton(c,0.28)); a = m.kar(m.mat('MULTIPLY', m.kenar(0.004,0.03,0.3), 0.30), a, ton(c,1.40))
        p = m.karf(m.ara(g2,0.3,0.7), puruz-0.03, puruz+0.09); return m.son(a, m.karf(k,p,0.62), m.mat('SUBTRACT', 1., m.mat('MULTIPLY', k, 0.5)), None, bevel=bev)
    return _bir(f"met{h}{puruz}{kir}", f)
def emaye(h, puruz=0.30, asin=0.35, bev=0.003):
    """emaye/boyalı sac: temiz yüz, köşede ince açılma, kuytuda koyu"""
    def f(m):
        c = hx(h); g = m.gur(m.dunya,3.5,3,0.5); g2 = m.gur(m.dunya,16.,3,0.5); a = m.kar(m.ara(g,0.3,0.7), ton(c,0.86), ton(c,1.12)); ke = m.mat('MULTIPLY', m.kenar(0.005,0.05,0.4), asin); a = m.kar(ke, a, tuple(min(1,x*1.5+0.035) for x in c)); a = m.kar(m.mat('MULTIPLY', m.kir(0.05), 0.55), a, ton(c,0.25))
        return m.son(a, m.karf(m.ara(g2,0.3,0.7), puruz, puruz+0.09), 0., None, bevel=bev)
    return _bir(f"emaye{h}{puruz}{asin}", f)
def dz(h, puruz=0.6, gur=0.08, kir=0.5, bev=0.002):
    def f(m):
        c = hx(h); g = m.gur(m.dunya,5.,3,0.5); a = m.kar(m.ara(g,0.3,0.7), ton(c,1-gur), ton(c,1+gur)); a = m.kar(m.mat('MULTIPLY', m.kir(0.05), kir), a, ton(c,0.28)); return m.son(a, m.karf(g,puruz-0.03,puruz+0.06), 0., None, bevel=bev)
    return _bir(f"dz{h}{puruz}{gur}{kir}", f)
def lak(h, puruz=0.44):
    """saten yağlıboyalı lambri: dikey fırça izi, tahta tahta ton farkı, yer yer solma, dipte kir, pahlarda aşınıp açılmış boya ve görünen ahşap (izler bir pikselden geniş: uzakta kesik çizgi olmasın)"""
    def f(m):
        c = hx(h); yk = m.ayir(m.dunya)[2]; g = m.gur(m.dunya,1.7,3,0.5); fi = m.gur(m.olc(m.dunya,(36.,1.7,36.)),1.,3,0.55); fz = m.gur(m.olc(m.dunya,(36.,36.,1.7)),1.,3,0.55); so = m.gur(m.olc(m.dunya,(1.,1.,0.45)),3.4,4,0.58)
        a = m.kar(m.ara(g,0.30,0.70),ton(c,0.80),ton(c,1.18)); a = m.kar(m.mat('MULTIPLY',m.rnd,0.34),a,ton(c,0.66)); a = m.kar(m.ara(fz,0.42,0.72,0.,0.30),a,ton(c,1.46)); a = m.kar(m.ara(so,0.54,0.74,0.,0.30),a,tuple(x*k for x,k in zip(ton(c,1.62),(1.25,1.0,0.92))))
        dp = m.ara(m.mat('ADD',yk,m.mat('MULTIPLY',m.mat('SUBTRACT',so,0.5),0.30)),0.12,0.46,0.50,0.); a = m.kar(dp,a,hx("1d2320"))
        k = m.mat('MULTIPLY',m.kenar(0.011,0.05,0.34),m.ara(m.gur(m.dunya,6.,3,0.55),0.34,0.58)); a = m.kar(m.mat('MULTIPLY',k,0.56),a,ton(c,1.95)); s = m.mat('MULTIPLY',m.kenar(0.010,0.12,0.42),m.ara(m.gur(m.dunya,9.,3,0.6),0.50,0.64)); a = m.kar(m.mat('MULTIPLY',s,0.62),a,hx("86623e"))
        a = m.kar(m.mat('MULTIPLY',m.kir(0.06),0.34),a,ton(c,0.36)); return m.son(a,m.karf(g,puruz,puruz+0.14),0.,m.mat('MULTIPLY',fz,0.5),0.0004,bevel=0.003)
    return _bir(f"lak{h}{puruz}", f)
def kum(h, h2=None, per=0.05, tip=1, par=0.0, puruz=0.92):
    """dokuma kumaş: iki boylu ilmek alacası (≥5 mm), geniş solma; kadife parlaması par ile (kıvrım sırtı açık)"""
    def f(m):
        c = hx(h); d = m.ayir(m.loc); il = m.mat('ADD', m.gur(m.olc(m.loc,(70.,14.,14.)),1.,2), m.mat('ADD', m.gur(m.olc(m.loc,(14.,70.,14.)),1.,2), m.gur(m.olc(m.loc,(14.,14.,70.)),1.,2))); il = m.ara(il,1.20,1.80); g = m.gur(m.loc,2.6,3,0.5)
        a = m.kar(m.ara(g,0.3,0.7), ton(c,0.82), ton(c,1.12))
        if h2:
            e = {1:d[0],2:d[0],3:m.mat('ADD',d[0],d[1])}[tip]; k = m.ara(m.mat('PINGPONG',e,per),per*0.66,per*0.80)
            if tip == 2: k = m.mat('MULTIPLY',m.mat('ADD',k,m.ara(m.mat('PINGPONG',d[1],per),per*0.66,per*0.80)),0.55)
            a = m.kar(k,a,hx(h2))
        a = m.kar(m.mat('MULTIPLY',il,0.20),a,ton(c,1.45)); a = m.kar(m.mat('MULTIPLY',m.kir(0.05),0.45),a,ton(c,0.35))
        if par:
            nn = m.ayir(m.n("ShaderNodeNewGeometry").outputs["Normal"]); a = m.kar(m.mat('MULTIPLY',m.kenar(0.02,0.0,0.30),par),a,tuple(min(1,x*1.9+0.012) for x in c))
        return m.son(a, puruz, 0., il, 0.0005, bevel=0.)
    return _bir(f"kum{h}{h2}{per}{tip}{par}{puruz}", f)
def dri(h, puruz=0.50):
    """deri: iri yumuşak tane, geniş renk oynaması, kıvrımda koyu"""
    def f(m):
        c = hx(h); v = m.vor(m.loc,75.,'DISTANCE_TO_EDGE'); g = m.gur(m.loc,3.4,3,0.5); a = m.kar(m.ara(g,0.3,0.7), ton(c,0.74), ton(c,1.16)); a = m.kar(m.ara(v,0.0,0.10,0.22,0.), a, ton(c,0.45)); a = m.kar(m.mat('MULTIPLY',m.kenar(0.010),0.35),a,ton(c,1.55)); a = m.kar(m.mat('MULTIPLY',m.kir(0.05),0.5),a,ton(c,0.30)); return m.son(a, m.karf(g,puruz-0.05,puruz+0.08), 0., m.ara(v,0.,0.16), 0.0004, bevel=0.004)
    return _bir(f"dri{h}{puruz}", f)
def sumen(x0, x1, z0, z1, h="24553f"):
    """sümen derisi: kenarda ve elin durduğu yerde (koltuk yanı) koyu, cilalı; ortada mat"""
    def f(m):
        c = hx(h); d = m.ayir(m.dunya); X = d[0]; Z = m.mat('MULTIPLY',d[1],-1.); ex = m.mat('MINIMUM',m.mat('SUBTRACT',X,x0),m.mat('SUBTRACT',x1,X)); ez = m.mat('MINIMUM',m.mat('SUBTRACT',Z,z0),m.mat('SUBTRACT',z1,Z)); e = m.mat('MINIMUM',ex,ez); g = m.gur(m.dunya,5.,3,0.5); g2 = m.gur(m.dunya,14.,2,0.5)
        ke = m.ara(m.mat('ADD',e,m.mat('MULTIPLY',g,-0.05)),-0.030,0.045,1.,0.); el = m.mat('MULTIPLY',m.ara(m.mat('SUBTRACT',z1,Z),0.03,0.26,1.,0.),m.ara(m.mat('ABSOLUTE',m.mat('SUBTRACT',X,(x0+x1)/2-0.12)),0.10,0.42,1.,0.)); y = m.mat('MAXIMUM',m.mat('MULTIPLY',ke,0.85),m.mat('MULTIPLY',el,m.ara(g,0.25,0.6,0.4,0.9)))
        v = m.vor(m.dunya,80.,'DISTANCE_TO_EDGE'); a = m.kar(m.ara(g,0.3,0.7),ton(c,0.90),ton(c,1.12)); a = m.kar(y,a,ton(c,0.52)); a = m.kar(m.ara(v,0.,0.10,0.14,0.),a,ton(c,0.55)); a = m.kar(m.mat('MULTIPLY',m.kir(0.05),0.6),a,ton(c,0.25))
        # bankacı lambasının havuzu: gölgelendirici pişmiş ışığı 1,8'de sınırlıyor; sınırın üstünde kalan ılık pay burada (deri rengiyle)
        r = m.mat('SQRT',m.mat('ADD',m.mat('POWER',m.mat('DIVIDE',m.mat('ABSOLUTE',m.mat('SUBTRACT',X,-0.12)),0.60),2.),m.mat('POWER',m.mat('DIVIDE',m.mat('ABSOLUTE',m.mat('SUBTRACT',Z,4.45)),0.46),2.))); hv = m.mat('POWER',m.ara(r,0.0,1.0,1.,0.),2.1)
        return m.son(a, m.karf(y,m.karf(m.ara(g2,0.3,0.7),0.54,0.62),0.40), 0., m.ara(v,0.,0.16), 0.00030, isik=m.kar(hv,(0.,0.,0.),(0.074,0.070,0.018)), bevel=0.001)
    return _bir(f"sumen{h}", f)
def gor(ad, dosya, puruz=0.86, met_=0., yansi=None, koyu=0.0):
    """görüntü (d/<dosya>.png), resuv koordinatıyla"""
    def f(m):
        i = m.n("ShaderNodeTexImage"); i.image = bpy.data.images.load("/root/is/blender/buro/d/"+dosya+".png", check_existing=True); i.extension = 'EXTEND'; m.bag(m.attr("resuv").outputs["Vector"], i.inputs[0]); a = i.outputs[0]; a = m.kar(m.mat('MULTIPLY',m.kir(0.03),0.5+koyu),a,m.kar(1.,a,(0.35,0.30,0.26),'MULTIPLY')); return m.son(a, puruz, met_, None, bevel=0.)
    return _bir("gor"+ad+str(puruz), f)
def zemin_():
    def f(m):
        uv = m.attr("resuv").outputs["Vector"]
        def r(d_, s=False):
            i = m.n("ShaderNodeTexImage"); i.image = bpy.data.images.load("/root/is/blender/buro/d/"+d_+".png", check_existing=True); i.extension = 'EXTEND'
            if s: i.image.colorspace_settings.name = 'Non-Color'
            m.bag(uv,i.inputs[0]); return i.outputs[0]
        a = m.kar(m.mat('MULTIPLY',m.kir(0.10),0.45),r("parke_renk"),(0.020,0.010,0.005)); return m.son(a, r("parke_puruz",True), 0., r("parke_yuk",True), 0.0005, bevel=0.)
    return _bir("zemin",f)
def boya2(h):
    """badana: geniş ton oynaması, çok hafif fırça; sıva kumu yok"""
    def f(m):
        w = m.dunya; g = m.gur(w,0.9,4,0.55); g2 = m.gur(w,5.,3,0.5); p = m.gur(m.olc(w,(1.,1.,1.)),26.,2,0.5); c = hx(h); a = m.kar(m.ara(g,0.32,0.70),ton(c,0.90),ton(c,1.05)); a = m.kar(m.ara(g2,0.58,0.80,0.,0.10),a,ton(c,0.62)); a = m.kar(m.mat('MULTIPLY',m.kir(0.20),0.35),a,ton(c,0.42)); return m.son(a, m.karf(g2,0.80,0.90), 0., p, 0.0010, bevel=0.002)
    return _bir("boya2"+h, f)
def tavan_(h="cfc3a2"):
    """kasetli tavanın sıvası: sarkıtın çevresi temiz ve açık, köşelere doğru is ve yılların koyusu; mala izi, kapı yanında soluk su lekesi (kıl çatlaklar görüntü hatası gibi okunuyordu, kalktı)"""
    def f(m):
        c = hx(h); d = m.ayir(m.dunya); X = d[0]; Z = m.mat('MULTIPLY',d[1],-1.); g = m.gur(m.dunya,0.9,4,0.55); g2 = m.gur(m.dunya,3.4,4,0.6)
        r = m.mat('SQRT',m.mat('ADD',m.mat('POWER',m.mat('ABSOLUTE',X),2.),m.mat('POWER',m.mat('ABSOLUTE',m.mat('SUBTRACT',Z,3.0)),2.))); r = m.mat('ADD',r,m.mat('MULTIPLY',m.mat('SUBTRACT',g,0.5),1.6))
        mala = m.ara(m.gur(m.olc(m.dunya,(1.2,5.5,1.)),1.,4,0.6),0.36,0.66); a = m.kar(m.ara(g,0.32,0.70),ton(c,0.88),ton(c,1.06)); a = m.kar(m.mat('MULTIPLY',mala,0.16),a,ton(c,0.66)); a = m.kar(m.ara(g2,0.54,0.76,0.,0.20),a,ton(c,0.60))
        a = m.kar(m.ara(r,0.15,1.55,0.30,0.),a,hx("e0b06a")); a = m.kar(m.ara(r,1.1,4.1,0.,0.58),a,tuple(x*k for x,k in zip(ton(c,0.42),(0.94,0.92,1.10))))      # köşeler koyu ve bir tutam serin
        q = m.mat('ADD',m.mat('SQRT',m.mat('ADD',m.mat('POWER',m.mat('ABSOLUTE',m.mat('SUBTRACT',X,-1.95)),2.),m.mat('POWER',m.mat('ABSOLUTE',m.mat('SUBTRACT',Z,1.05)),2.))),m.mat('MULTIPLY',m.mat('SUBTRACT',g2,0.5),0.55)); su = m.mat('ADD',m.ara(q,0.10,0.52,0.20,0.),m.ara(m.mat('ABSOLUTE',m.mat('SUBTRACT',q,0.46)),0.004,0.050,0.16,0.)); a = m.kar(su,a,hx("8a6a3e"))
        v = m.vor(m.olc(m.dunya,(0.42,0.42,0.42)),1.,'DISTANCE_TO_EDGE'); cat = m.mat('MULTIPLY',m.ara(m.mat('ADD',v,m.mat('MULTIPLY',m.mat('SUBTRACT',g2,0.5),0.012)),0.,0.0013,1.,0.),m.ara(m.gur(m.dunya,0.6,2),0.52,0.62)); a = m.kar(m.mat('MULTIPLY',m.kir(0.20),0.45),a,ton(c,0.36))
        return m.son(a, m.karf(g2,0.80,0.90), 0., mala, 0.0016, bevel=0.002)
    return _bir("tavan"+h, f)
def duvark(h="d8c69c"):
    """duvar kâğıdı: krem üstüne ton sür ton kafes ve palmet (desen4.py), resim çıtasının üstü düz; güneş görmüş, dibi ve köşesi koyulmuş"""
    def f(m):
        c = hx(h); q = m.ayir(m.dunya); u = m.mat('SUBTRACT',q[0],q[1]); v = m.n("ShaderNodeCombineXYZ"); m.bag(m.mat('DIVIDE',u,0.42),v.inputs[0]); m.bag(m.mat('DIVIDE',m.mat('SUBTRACT',q[2],1.03),0.70),v.inputs[1])
        i = m.n("ShaderNodeTexImage"); i.image = bpy.data.images.load("/root/is/blender/buro/duvark.png",check_existing=True); i.image.colorspace_settings.name = 'Non-Color'; m.bag(v.outputs[0],i.inputs[0]); dd = m.ayir(i.outputs[0])[0]
        g = m.gur(m.dunya,0.9,4,0.55); g2 = m.gur(m.dunya,3.4,3,0.55); ust = m.ara(q[2],2.425,2.430,1.,0.); k = m.mat('MULTIPLY',m.mat('MULTIPLY',dd,ust),m.ara(g2,0.28,0.66,1.0,0.55))
        a = m.kar(m.ara(g,0.32,0.70),ton(c,0.88),ton(c,1.06)); a = m.kar(m.mat('MULTIPLY',k,0.50),a,tuple(x*y for x,y in zip(ton(c,1.0),(0.52,0.42,0.30)))); a = m.kar(m.ara(g2,0.58,0.80,0.,0.12),a,ton(c,0.60)); a = m.kar(m.ara(q[2],1.02,1.55,0.20,0.),a,tuple(x*y for x,y in zip(c,(0.50,0.42,0.32)))); a = m.kar(m.ara(q[2],2.55,2.95,0.,0.22),a,ton(c,0.55)); a = m.kar(m.mat('MULTIPLY',m.kir(0.20),0.40),a,ton(c,0.40))
        return m.son(a,m.karf(k,0.86,0.66),0.,k,0.0006,bevel=0.002)
    return _bir("duvark"+h, f)
def isil(h, g, taban=None, puruz=0.3): return _bir(f"isil{h}{g}{taban}", lambda m: m.son(hx(taban or h), puruz, 0., isik=ton(hx(h),g) if g <= 1 else hx(h), isikg=1.0))
