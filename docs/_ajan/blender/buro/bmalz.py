# malz2.py — büroya özel malzemeler: en ince desen 4 doku pikselinden (≈5 mm) iri, pürüz geniş lekeler hâlinde (yansıma kumlanmasın)
import sys; sys.path[1:1] = ["/root/is/blender/garaj"]
from kit import *
import malz as z
hx = z.hx; _bir = z._bir
def ton(c, k): return tuple(min(1., x*k) for x in c)
def _n1(m, v, o, d=2, p=0.5): return m.gur(v, o, d, p)
def ahs(h, cila=0.44, dam=1.0, bev=0.003, ol=1.0):
    """mobilya ahşabı: uzun damar, yumuşak halka; kenar açılıp beyazlamaz, el değen yer koyu ve hafif parlak"""
    def f(m):
        c = hx(h); L = m.loc if ol == 1.0 else m.olc(m.loc, (ol,)*3); bk = m.gur(m.olc(L,(0.5,2.0,2.0)),1.6,2); d = m.ayir(L)
        hal = m.mat('SINE', m.mat('MULTIPLY', m.mat('ADD', m.mat('ADD', d[1], m.mat('MULTIPLY', d[2], 0.55)), m.mat('MULTIPLY', bk, 0.16)), 120.)); hal = m.ara(hal, -0.4, 1.0); lif = m.gur(m.olc(L,(2.2,46.,46.)),1.0,2,0.5); leke = m.gur(L,2.6,3,0.5)
        a = m.kar(m.mat('MULTIPLY', hal, 0.62*dam), ton(c,1.12), ton(c,0.56)); a = m.kar(m.ara(lif,0.32,0.70,0.34*dam,0.), a, ton(c,0.50)); a = m.kar(m.mat('MULTIPLY', m.rnd, 0.22), a, ton(c,0.66)); a = m.kar(m.ara(leke,0.50,0.75,0.,0.22), a, ton(c,0.50))
        a = m.kar(m.mat('MULTIPLY', m.kenar(0.007,0.03,0.30), 0.30), a, ton(c,1.55)); a = m.kar(m.mat('MULTIPLY', m.kir(0.07), 0.42), a, ton(c,0.30))
        return m.son(a, m.karf(m.ara(leke,0.3,0.7), cila, min(1,cila+0.12)), 0., m.mat('MULTIPLY', lif, 1.), 0.0004, bevel=bev)
    return _bir(f"ahs{h}{cila}{dam}{bev}{ol}", f)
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
        r = m.mat('SQRT',m.mat('ADD',m.mat('POWER',m.mat('DIVIDE',m.mat('ABSOLUTE',m.mat('SUBTRACT',X,-0.27)),0.36),2.),m.mat('POWER',m.mat('DIVIDE',m.mat('ABSOLUTE',m.mat('SUBTRACT',Z,4.49)),0.27),2.))); hv = m.mat('POWER',m.ara(r,0.0,1.0,1.,0.),1.6)
        return m.son(a, m.karf(y,m.karf(m.ara(g2,0.3,0.7),0.54,0.62),0.40), 0., m.ara(v,0.,0.16), 0.00030, isik=m.kar(hv,(0.,0.,0.),(0.030,0.034,0.0085)), bevel=0.001)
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
def isil(h, g, taban=None, puruz=0.3): return _bir(f"isil{h}{g}{taban}", lambda m: m.son(hx(taban or h), puruz, 0., isik=ton(hx(h),g) if g <= 1 else hx(h), isikg=1.0))
