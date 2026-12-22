# bak.py [acik] : modeli kurar, /root/is/k0/atolye.blend yazar. Kareler bakis.py ile (kurulum bir kez, ışık defalarca)
import sys, time, os; sys.path.insert(0,'/root/is/blender/garaj')
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from atolye import *
import isik as IS
t = time.time(); hepsi(); sc = bpy.context.scene; ACK = "acik" in sys.argv
def tasi(ad, M_):
    for o in GRUP[ad]: o.matrix_world = M_ @ o.matrix_world
G = lambda m: C4 @ m @ C4.inverted()
for i,(rx,rz) in enumerate(((0,20),(62,0),(20,-35))): tasi("halka%d"%i, G(T((0,1.3,-1.6)) @ R(rx,0,rz)))
tasi("kol", G(T((1.55,0,-1.0)) @ R(0,-35,0) @ T((-0.37,0.71,0.05)))); tasi("ic", G(T((-2.6,1.9,-2.965)))); tasi("levha", G(T((0,0,-1.6))))
if ACK:
    tasi("altcita", G(T((0,1.625,0))))
    for o in GRUP["kepenk"]: o.matrix_world = G(T((0,1.625,0))) @ o.matrix_world; o.hide_render = int(o.name[5]) > 2
bpy.context.view_layer.update()
say = {k:(len(v), sum(len(p.vertices)-2 for o in v for p in o.data.polygons)) for k,v in GRUP.items()}; print("TRI", sum(v[1] for v in say.values()), say, "sn", round(time.time()-t), flush=True)
# cam, çekirdek, ekranlar (oyunda kod çizer)
def kaba(b, p, renk, g=0., ry=0, kr=False):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=24,v_segments=16,radius=1) if kr else bmesh.ops.create_cube(bm,size=1); grup("kaba")
    for v in bm.verts: v.co = Vector((v.co.x*b[0],v.co.y*b[1],v.co.z*b[2]))
    return ekle(bm, z.isikli(renk,g,renk) if g else renk, p, (0,ry,0))
am = y2._bir("ayna_",lambda m: m.son((.8,.85,.85),0.02,1.,bevel=0.)); kaba((0.66,1.70,0.004),(3.87,1.15,1.9),am,0,-90); kaba((0.12,0.12,0.12),(0,1.3,-1.6),"bff8e6",14.,kr=True).visible_shadow = False
kaba((0.30,0.20,0.004),(3.535,2.23,0.05),"1a5a30",1.0,-90); kaba((1.44,0.026,0.026),(0,3.08,0.3),"eef4ff",14.).visible_shadow = False
for sx in (-1,1): kaba((0.006,0.10,0.006),(sx*1.38,2.09,-1.6-0.3+0.2),"c02018",0.3)
IS.kabuk(sc)
bpy.ops.wm.save_as_mainfile(filepath="/root/is/k0/atolye%s.blend" % ("_acik" if ACK else ""), compress=False); print("KURULDU", round(time.time()-t), flush=True)
