# odanın pişen ışığı (gece 03.00, lambalar kapalı): mavi gece göğü + sodyum sokak lambası (karşı kaldırım değil, bizim cephenin önü: aşağıdan tavana ve duvara vurur) + saatin kırmızısı
import bpy, math, os
from kit import *
import malz as z
G_ = lambda ad, v: float(os.environ.get(ad, v)); PANO = "PANO" in os.environ
# ışık üç kümede ayrı ayrı pişer (isikla.py KUME), ağırlıkları harman.py'de birleşir: denge değişince yeniden pişirme gerekmez
KAT = dict(zip(("soguk", "kose", "direk"), (float(q) for q in os.environ.get("KAT", "1,1,1").split(","))))
def isiklar(sc):
    w = bpy.data.worlds.new("w"); sc.world = w; b = w.node_tree.nodes["Background"]; b.inputs[0].default_value = (*z.hx("33508e"), 1); b.inputs[1].default_value = G_("GDUNYA", 0.4) if PANO else 0.
    def l(tip, p, h, g, renk, kume="soguk", **k):
        i = bpy.data.lights.new("i", tip); i.energy = g*(KAT[kume] if PANO else 1.); i.color = z.hx(renk) if isinstance(renk, str) else renk
        for a, b_ in k.items(): setattr(i, a, b_)
        o = bpy.data.objects.new("i", i); o["kume"] = kume; sc.collection.objects.link(o); a = C4@Vector(p); q = C4@Vector(h); o.location = a; o.rotation_euler = (q-a).to_track_quat('-Z', 'Y').to_euler(); return o
    # ay: keskin, soğuk bir ışın. Pencere kayıtlarının gölgesiyle kilime ve yorganın kenarına düşer (yön oyundaki göğün ayıyla aynı)
    l('SUN', (0.42, 3.0, -1.45), (0.0, 2.0, 0.0), G_("GAY", 3.6), (0.25, 0.45, 1.0), angle=0.013)
    # gök: pencereden uzakta geniş yüzey; koyu, doygun gece mavisi
    # panoramada görünen gök; pişirmede onun pencereden giren payı: boşluğa oturan eşdeğer yüzey (her örnek içeri düşer, duvarda gürültü kalmaz)
    if PANO: l('AREA', (0.3, 3.4, -6.5), (0.3, 1.2, 0.2), G_("GGOK", 560), "8fa6dc", shape='RECTANGLE', size=5.0, size_y=4.0)
    else: l('AREA', (0.3, 1.5, -1.985), (0.3, 1.5, 0.0), G_("GPEN", 7.0), "8fa6dc", shape='RECTANGLE', size=1.02, size_y=1.02, spread=math.radians(140))
    # sodyum (dar tayf: turuncu, mavisi yok); küçük kaynak, pencere hizasının az altında: kayıtlı pencere izi kapı köşesine, takvime ve belgeye düşer (kat2.py'de seçildi)
    l('POINT', (-1.10, 1.05, -4.60), (0, 1, 0), G_("GSOD", 620), (1.0, 0.300, 0.030), "kose", shadow_soft_size=0.085)
    # eski ikinci lamba (sol duvara silik iz) kalktı
    # caddenin yüksek direği (sağ üstte, yeni beyaz lamba): pencerenin soğuk dili yatağın, yorganın üstünden geçip sol duvara uzanır. Karenin baş ışığı budur (GOZ_Y2_9).
    # Sodyumken yorganın mavisini kahverengiye boyuyor, oda gün batımı gibi okunuyordu; sıcak ışık yalnız kapı köşesindeki alçak lambada kaldı
    l('POINT', tuple(float(q) for q in os.environ.get("GDIREK", "4.5,4.5,-7.1").split(",")), (0, 1, 0), G_("GSOD2", 2600), (0.36, 0.51, 0.72), "direk", shadow_soft_size=0.10)
    if not PANO: l('POINT', (-0.60, 0.555, -1.545), (0, 0, 0), 0.042, "ff2418", shadow_soft_size=0.03)
    # yatağın beyaz çarşafından komodinin yan yüzüne sekme: aradaki 12 cm'lik boşlukta ışık yolu örnek bulamıyor, yüz zifiri kalıyordu
    if not PANO: l('AREA', (-0.762, 0.445, -1.40), (-0.66, 0.36, -1.47), G_("GSEK", .022), "8ea2cc", shape='RECTANGLE', size=0.40, size_y=0.08, spread=math.radians(170))
def kabuk(sc):
    """dış örtü: duvar-tavan-döşeme aralıklarından ay sızmasın (yalnız pencere açık)"""
    m = bpy.data.materials.new("kabuk"); m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.02, 0.02, 0.02, 1)
    def k(b, p):
        me = bpy.data.meshes.new("k"); x, y, q = [v/2 for v in b]; V = [(sx*x+p[0], sy*y+p[1], sz*q+p[2]) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
        me.from_pydata([C4@Vector(v) for v in V], [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]); me.materials.append(m); o = bpy.data.objects.new("k", me); sc.collection.objects.link(o)
    k((0.04, 3.4, 4.6), (-2.24, 1.3, 0)); k((0.04, 3.4, 4.6), (2.24, 1.3, 0)); k((4.6, 0.04, 4.6), (0, 2.86, 0)); k((4.6, 0.04, 4.6), (0, -0.26, 0)); k((4.6, 3.4, 0.04), (0, 1.3, 2.24))
    x0, x1, y0, y1 = 0.3-0.54, 0.3+0.54, 0.96, 2.04; zz = -2.03
    k((x0+2.3, 3.4, 0.03), ((x0-2.3)/2, 1.3, zz)); k((2.3-x1, 3.4, 0.03), ((x1+2.3)/2, 1.3, zz)); k((x1-x0, y0+0.4, 0.03), (0.3, (y0-0.4)/2, zz)); k((x1-x0, 3.0-y1, 0.03), (0.3, (3.0+y1)/2, zz))
def cam_kiri(sc):
    """pencerenin dışında saydam süzgeç: yağmur görmüş eski camın akıntısı ve kenara doğru sönüşü. Sodyumun duvardaki izi boya gibi düz, ay lekesi kesme kâğıt gibi keskin kalıyordu"""
    me = bpy.data.meshes.new("kc"); me.from_pydata([C4@Vector(v) for v in ((-.30, .90, -2.06), (.90, .90, -2.06), (.90, 2.10, -2.06), (-.30, 2.10, -2.06))], [], [(0, 1, 2, 3)]); m = M("cam_kiri"); me.materials.append(m.m if hasattr(m, "m") else m); o = bpy.data.objects.new("kc", me); sc.collection.objects.link(o)
    d = m.ayir(m.dunya); x, y = d[0], d[2]; k = lambda a, b: m.mat('MULTIPLY', a, b)
    uz = m.mat('SQRT', m.mat('ADD', k(k(m.mat('SUBTRACT', x, .34), 1.7), k(m.mat('SUBTRACT', x, .34), 1.7)), k(k(m.mat('SUBTRACT', y, 1.36), 1.5), k(m.mat('SUBTRACT', y, 1.36), 1.5))))
    v = k(m.ara(uz, .10, 1.05, 1., .30), m.ara(y, 1.03, 1.30, .10, 1.)); g = m.ara(m.gur(m.olc(m.dunya, (7., 7., 2.2)), 1., 3, .55), .34, .66, .62, 1.); e = m.ara(m.gur(m.dunya, 21., 3, .6), .30, .70, .86, 1.); t = k(k(v, g), e)
    b = m.n("ShaderNodeBsdfTransparent"); ck = m.n("ShaderNodeOutputMaterial"); c = m.kar(t, (0, 0, 0), (1, 1, 1)); m.t.links.new(c, b.inputs[0]); m.t.links.new(b.outputs[0], ck.inputs[0])
