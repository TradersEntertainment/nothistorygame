# dene.py : modeli kurar, grup üçgenlerini sayar (hata avı)
import sys, time, traceback; sys.path.insert(0, '/root/is/blender/yatak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import oda; from kit import *
t = time.time()
for f in (oda.zemin_, oda.oda_, oda.pencere_, oda.perdeler_, oda.yatak_, oda.komodin_, oda.dolap_, oda.masa_, oda.duvar_, oda.ani_, oda.afis_, oda.yer_, oda.telefon):
    try: f()
    except Exception: print("HATA", f.__name__); traceback.print_exc(limit=-3)
exec([l for l in open('/root/is/blender/yatak/bake.py').read().split('\n') if l.startswith('SEYREK')][0])
for l in GRUP.values():
    for q in l:
        k = SEYREK.get(q.name.split('.')[0])
        if k: d_ = q.modifiers.new('d', 'DECIMATE'); d_.ratio = k
dg = bpy.context.evaluated_depsgraph_get(); S = {}
for g, l in GRUP.items():
    for o in l: m = o.evaluated_get(dg).data; q = sum(len(p.vertices)-2 for p in m.polygons); S.setdefault(g, {}); S[g][o.name.split(".")[0]] = S[g].get(o.name.split(".")[0], 0)+q
for g in S: print("GRUP", g, sum(S[g].values()), sorted(S[g].items(), key=lambda a: -a[1])[:9])
print("TOPLAM", sum(sum(s.values()) for s in S.values()), round(time.time()-t))
