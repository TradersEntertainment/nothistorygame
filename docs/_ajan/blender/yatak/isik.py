# odanın pişen ışığı (gece 03.00, lambalar kapalı): mavi gece göğü + sodyum sokak lambası (karşı kaldırım değil, bizim cephenin önü: aşağıdan tavana ve duvara vurur) + saatin kırmızısı
import bpy, math, os
from kit import *
import malz as z
G_ = lambda ad, v: float(os.environ.get(ad, v)); PANO = "PANO" in os.environ
def isiklar(sc):
    w = bpy.data.worlds.new("w"); sc.world = w; b = w.node_tree.nodes["Background"]; b.inputs[0].default_value = (*z.hx("33508e"), 1); b.inputs[1].default_value = G_("GDUNYA", 0.4) if PANO else 0.
    def l(tip, p, h, g, renk, **k):
        i = bpy.data.lights.new("i", tip); i.energy = g; i.color = z.hx(renk) if isinstance(renk, str) else renk
        for a, b_ in k.items(): setattr(i, a, b_)
        o = bpy.data.objects.new("i", i); sc.collection.objects.link(o); a = C4@Vector(p); q = C4@Vector(h); o.location = a; o.rotation_euler = (q-a).to_track_quat('-Z', 'Y').to_euler(); return o
    # ay: keskin, soğuk bir ışın. Pencere kayıtlarının gölgesiyle kilime ve yorganın kenarına düşer (yön oyundaki göğün ayıyla aynı)
    l('SUN', (0.54, 3.0, -1.42), (0.0, 2.0, 0.0), G_("GAY", 5.0), "86a8f0", angle=0.013)
    # gök: pencereden uzakta geniş yüzey; koyu, doygun gece mavisi
    # panoramada görünen gök; pişirmede onun pencereden giren payı: boşluğa oturan eşdeğer yüzey (her örnek içeri düşer, duvarda gürültü kalmaz)
    if PANO: l('AREA', (0.3, 3.4, -6.5), (0.3, 1.2, 0.2), G_("GGOK", 900), "5f7fd6", shape='RECTANGLE', size=5.0, size_y=4.0)
    else: l('AREA', (0.3, 1.5, -1.985), (0.3, 1.5, 0.0), G_("GPEN", 9.0), "6f8cd8", shape='RECTANGLE', size=1.02, size_y=1.02, spread=math.radians(140))
    # sodyum (dar tayf: turuncu-sarı, mavisi yok); küçük kaynak: pencere kaydı ve perde gölgesi net düşer
    l('POINT', (-1.45, 0.30, -4.25), (0, 1, 0), G_("GSOD", 1300), (1.0, 0.38, 0.050), shadow_soft_size=0.085)
    # lambanın önündeki tabela kenarı: ışık pencerenin üst üçte birine çıkmaz; tavandaki leke küçülür, uzaktaki kenarı yumuşar (ay ve gök bunun üstünden geçer)
    me = bpy.data.meshes.new("tabela"); me.from_pydata([C4@Vector(v) for v in ((-1.10, 0.945, -3.2), (-0.30, 0.930, -3.2), (-0.30, 1.35, -3.2), (-1.10, 1.35, -3.2))], [], [(0, 1, 2, 3)]); sc.collection.objects.link(bpy.data.objects.new("tabela", me))
    if not PANO: l('POINT', (-0.60, 0.555, -1.545), (0, 0, 0), 0.018, "ff2418", shadow_soft_size=0.03)
    # yatağın beyaz çarşafından komodinin yan yüzüne sekme: aradaki 12 cm'lik boşlukta ışık yolu örnek bulamıyor, yüz zifiri kalıyordu
    if not PANO: l('AREA', (-0.762, 0.445, -1.40), (-0.66, 0.36, -1.47), G_("GSEK", .006), "8ea2cc", shape='RECTANGLE', size=0.40, size_y=0.08, spread=math.radians(170))
def kabuk(sc):
    """dış örtü: duvar-tavan-döşeme aralıklarından ay sızmasın (yalnız pencere açık)"""
    m = bpy.data.materials.new("kabuk"); m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.02, 0.02, 0.02, 1)
    def k(b, p):
        me = bpy.data.meshes.new("k"); x, y, q = [v/2 for v in b]; V = [(sx*x+p[0], sy*y+p[1], sz*q+p[2]) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
        me.from_pydata([C4@Vector(v) for v in V], [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]); me.materials.append(m); o = bpy.data.objects.new("k", me); sc.collection.objects.link(o)
    k((0.04, 3.4, 4.6), (-2.24, 1.3, 0)); k((0.04, 3.4, 4.6), (2.24, 1.3, 0)); k((4.6, 0.04, 4.6), (0, 2.86, 0)); k((4.6, 0.04, 4.6), (0, -0.26, 0)); k((4.6, 3.4, 0.04), (0, 1.3, 2.24))
    x0, x1, y0, y1 = 0.3-0.54, 0.3+0.54, 0.96, 2.04; zz = -2.03
    k((x0+2.3, 3.4, 0.03), ((x0-2.3)/2, 1.3, zz)); k((2.3-x1, 3.4, 0.03), ((x1+2.3)/2, 1.3, zz)); k((x1-x0, y0+0.4, 0.03), (0.3, (y0-0.4)/2, zz)); k((x1-x0, 3.0-y1, 0.03), (0.3, (3.0+y1)/2, zz))
