# bat_on.py <parçalar> <kamera> [spp] [en] [isik]: batarya parçalarına yordamsal hızlı bakış. kamera: "px,py,pz>hx,hy,hz@fov;..."
import sys, time; sys.path.insert(0,'/root/is/blender/toplar')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from sahne import *; import batarya as BT, importlib
A = sys.argv[1:]; spp = int(A[2]) if len(A) > 2 else 16; en = int(A[3]) if len(A) > 3 else 960; t0 = time.time()
MOD = {}
for ad in ("batarya","batarya2","batarya3","batarya4","ordugah1","ordugah2","ordugah3","ordugah4","ordugah5","ordugah6"):
    try: MOD.update(importlib.import_module(ad).LISTE)
    except ModuleNotFoundError: pass
for q in A[0].split(";"):
    b = q.split("@"); ad = b[0]; p = tuple(map(float,b[1].split(","))) if len(b) > 1 else (0,0,0); r = tuple(map(float,b[2].split(","))) if len(b) > 2 else (0,0,0); grup(ad+str(p))
    with ic(p,r): MOD[ad]()
    if ad == "Iskele":                               # sol yarı ayna
        pass
print("UCGEN",{k:sayac(v) for k,v in GRUP.items()},round(time.time()-t0,1),flush=True)
zemin(60,160); gok("gun",(0.335,0.743,-0.579) if (len(A) < 5 or A[4] == "gun") else tuple(map(float,A[4].split(",")))); ayar(spp,en)
for i,k in enumerate(A[1].split(";")):
    a,b = k.split(">"); b,f = b.split("@"); cek((tuple(map(float,a.split(","))),tuple(map(float,b.split(","))),float(f)),f"/root/is/cikti/bat_{i}.jpg")
