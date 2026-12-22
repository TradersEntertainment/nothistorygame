# isaret.py: ağ üstüne işaret (yok = 0). isr: ışıma rengi×şiddet, isi: lamba kimliği (yer başına yanar/söner; -1 hep yanar), gec: ışık geçirgenliği, yog: doku yoğunluğu çarpanı
import bpy
ISIK = {}     # grup -> [(kimlik, (x,y,z) Godot modül, renk doğrusal, güç W, yarıçap)]
def _ek(o, ad, tip, d, m=1):
    me = o.data; n = len(me.vertices); a = me.attributes.get(ad) or me.attributes.new(ad, tip, 'POINT'); a.data.foreach_set("vector" if tip == 'FLOAT_VECTOR' else "value", list(d)*n if m > 1 else [d]*n); return o
def yak(o, kim, renk, guc): _ek(o,"isr",'FLOAT_VECTOR',tuple(c*guc for c in renk[:3]),3); return _ek(o,"isi",'FLOAT',float(kim))
def yakd(o, kim, renk, guc, f):
    """köşe başına değişen ışıma: f(köşe) çarpanı"""
    yak(o,kim,renk,1.); d = []; [d.extend(c*guc*f(v.co) for c in renk[:3]) for v in o.data.vertices]; o.data.attributes["isr"].data.foreach_set("vector",d); return o
def gec(o, k): return _ek(o,"gec",'FLOAT',float(k))
def yog(o, k): return _ek(o,"yog",'FLOAT',float(k))
