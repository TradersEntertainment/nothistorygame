"""Yere düşen gün payı: salon_g (gölge ağı) ile güneşe ışın; harita y=0, 0,5 m'lik kutularda yüzde"""
import sys, math, numpy as np, i3d
from embreex import rtcore_scene
from embreex.mesh_construction import TriangleMesh
from salon import CIKTI, XW, XE, ZI
T = [i3d.oku(f"{CIKTI}/{a}.i3d") for a in (sys.argv[1] if len(sys.argv) > 1 else "salon_g").split(",")]; T = np.concatenate([a["P"].astype(np.float32)[a["I"]] for a in T])
s = rtcore_scene.EmbreeScene(); TriangleMesh(s, T); e, y = math.radians(-48), math.radians(150); d = -np.array([-math.sin(y)*math.cos(e), math.sin(e), -math.cos(y)*math.cos(e)]); print("güneşe", d.round(3))
x = np.arange(XW, XE, .025)+.0125; z = np.arange(-ZI, ZI, .025)+.0125; X, Z = np.meshgrid(x, z); o = np.stack([X.ravel(), np.full(X.size, .03), Z.ravel()], 1).astype(np.float32)
L = (np.asarray(s.run(o, np.tile(d, (len(o), 1)).astype(np.float32), output=1)["primID"]) < 0).reshape(X.shape); print("aydınlık %.2f" % (100*L.mean()))
k = 20; h, w = L.shape; M = L[:h//k*k, :w//k*k].reshape(h//k, k, w//k, k).mean((1, 3))
for i, r in enumerate(M): print("z%5.1f " % (z[0]+i*.5), "".join("." if q < .01 else str(min(9, int(q*10))) for q in r))
