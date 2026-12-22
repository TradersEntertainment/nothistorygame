import sys; sys.path.insert(0,'/root/is/blender/sokak')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import sokak as S, sokak2, araba, isaret, bina, kit, traceback, os, importlib, collections
for _m in ("esya","uzak"):
    if os.path.exists(f"/root/is/blender/sokak/{_m}.py"): importlib.import_module(_m)
C = collections.Counter(); ek0 = kit.ekle
def ek(*a,**k):
    o = ek0(*a,**k); n = 0
    fr = [f.name for f in traceback.extract_stack()[:-1] if f.name not in ("ek","<module>","<listcomp>","<lambda>","ekle")]; C["/".join(fr[-3:])] += sum(len(p.vertices)-2 for p in o.data.polygons); return o
for m in (kit,S,sokak2,bina): m.ekle = ek
S.BINA[sys.argv[1]](); dg = bpy.context.evaluated_depsgraph_get(); print(sys.argv[1], sum(len(p.vertices)-2 for o in kit.GRUP[sys.argv[1]] for p in o.evaluated_get(dg).data.polygons))
for k,v in C.most_common(14): print("  ",v,k)
