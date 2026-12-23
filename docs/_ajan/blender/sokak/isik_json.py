# isik_json.py <grup> : yalnız iç lambaları yeniden yazar (ağ ve doku değişmeden lamba gücü/yeri değiştiğinde)
import sys, json; sys.path[0:0] = ['/root/is/blender/sokak','/root/is/blender']
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
import sokak as S, sokak2, isaret, bina, esya, uzak
g = sys.argv[1]; S.BINA[g](); e = json.load(open(f"out/{g}.json")); y = isaret.ISIK.get(g,[]); json.dump(y,open(f"out/{g}.json","w")); print(g,"lamba",len(e),"->",len(y))
