"""G38: Radu'nun sinisindeki kuşbaşı et ve soğan (ilkel kırmızı kutuların yerine). Kaynak: et_sisi modelinin kendi lokmaları.
Kullanım: python tools/model/sini_et38.py   →   assets/models/g/esya/el/esya_kusbasi.glb (kök: yığının altının ortası, üst +Y)"""
import bpy, math, random, os
from mathutils import Matrix, Vector
K = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'models', 'g', 'esya', 'el')
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(K, 'esya_et_sisi.glb'))
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]
bpy.context.view_layer.objects.active = o
o.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.remove_doubles(threshold=1e-5)
bpy.ops.mesh.separate(type='LOOSE')
bpy.ops.object.mode_set(mode='OBJECT')
et, sogan = [], []
for x in list(bpy.data.objects):
    if x.type != 'MESH':
        continue
    n = len(x.data.vertices)
    m = Vector((0, 0, 0))
    for v in x.data.vertices:
        m += v.co
    m /= n
    if n > 200 or (60 < n < 100 and max(x.dimensions) > 0.04):
        x.data.transform(Matrix.Translation(-m))
        x.matrix_world = Matrix.Identity(4)
        (et if n > 200 else sogan).append(x)
    else:
        bpy.data.objects.remove(x)
rnd = random.Random(38)
yer = [(0.0, 0.0)] + [(0.05 * math.cos(a), 0.05 * math.sin(a)) for a in [i * math.tau / 6 + 0.2 for i in range(6)]] \
    + [(0.1 * math.cos(a), 0.1 * math.sin(a)) for a in [i * math.tau / 11 for i in range(11)]]
ust = [(0.028 * math.cos(a), 0.028 * math.sin(a)) for a in (0.4, 2.5, 4.6)] + [(0.07 * math.cos(a), 0.07 * math.sin(a)) for a in (1.4, 3.4, 5.6)]
parca = []
for i, (x, y) in enumerate(yer + ust):
    kat = i >= len(yer)
    so = i % 3 == 2
    src = rnd.choice(sogan if so else et)
    c = src.copy()
    c.data = src.data.copy()
    bpy.context.collection.objects.link(c)
    don = Matrix.Rotation(rnd.uniform(0, math.tau), 4, 'Z') @ Matrix.Rotation(rnd.uniform(-0.35, 0.35) + (0.5 if kat and so else 0), 4, 'X') \
        @ (Matrix.Identity(4) if so else Matrix.Rotation(rnd.choice([0, math.pi / 2]), 4, 'X'))
    c.data.transform(don)
    alt = min(v.co.z for v in c.data.vertices)
    c.data.transform(Matrix.Translation((x + rnd.uniform(-0.006, 0.006), y + rnd.uniform(-0.006, 0.006), -alt - 0.002 + (0.032 if kat else 0.0))))
    parca.append(c)
for x in et + sogan:
    bpy.data.objects.remove(x)
bpy.ops.object.select_all(action='DESELECT')
for c in parca:
    c.select_set(True)
bpy.context.view_layer.objects.active = parca[0]
bpy.ops.object.join()
c = bpy.context.view_layer.objects.active
c.name = c.data.name = 'kusbasi'
d = c.modifiers.new('az', 'DECIMATE')
d.ratio = 0.55
bpy.ops.object.modifier_apply(modifier='az')
print('KUSBASI', len(c.data.vertices), len(c.data.polygons), tuple(round(d, 3) for d in c.dimensions))
bpy.ops.export_scene.gltf(filepath=os.path.abspath(os.path.join(K, 'esya_kusbasi.glb')), export_format='GLB', use_selection=True, export_yup=True, export_image_format='JPEG', export_jpeg_quality=88)
