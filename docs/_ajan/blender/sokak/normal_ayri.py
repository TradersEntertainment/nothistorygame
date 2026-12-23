# normal_ayri.py <grup,..> : köşe normali sapması, kuralın dışında tuttuğu parçalar (torna/simit/küre/silindir/boru: dönel yüzey; yaprak) çıkarılarak
import sys, os, importlib; sys.path[0:0] = ['/root/is/blender/sokak','/root/is/blender']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import sokak as S, sokak2, araba, isaret, agirlikli_bl, kit
for m in ("bina","esya","uzak"): importlib.import_module(m)
MUAF = set(); DER = [0]
def sar(f):
    def g(*a,**k):
        once = set(bpy.data.objects); r = f(*a,**k); MUAF.update(o.name for o in set(bpy.data.objects)-once); return r
    return g
for ad in ("torna","simit","kure","silindir","boru","yapraklar"):
    for m in (kit,S,sokak2,araba,sys.modules["bina"],sys.modules["esya"],sys.modules["uzak"]):
        if hasattr(m,ad) and not getattr(getattr(m,ad),"_s",0): f = sar(getattr(m,ad)); f._s = 1; setattr(m,ad,f)
for G in sys.argv[1].split(","):
    S.BINA[G](); L = kit.GRUP[G]; n = len(L); K = [o for o in L if o.name not in MUAF]
    for ad,l in (("kalan",K),("dönel+yaprak",[o for o in L if o.name in MUAF])):
        if not l: print(G,ad,"yok"); continue
        bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.convert(target='MESH')
        if len(l) > 1: bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active; agirlikli_bl.uygula(o,50.); print("AYRI",G,ad,len(l),"parça","%.1f derece"%agirlikli_bl.sapma(o),flush=True)
