# onsim.py : kumaş benzetimlerinin hızlı bakış kareleri → /root/is/on/
import sys; sys.path[0:0] = ["/root/is/blender/yatak", "/root/is/blender/garaj"]
from benz import *
A = {"yastik": ([("yastik", (.6,.58,.52), .03)], (0.75, 1.15, 0.05), (0.02, .60, -.74), 40),
     "canta": ([("canta", (.5,.42,.3), 0)], (0.45, -0.25, 0.95), (0, -.40, 0), 45),
     "battaniye": ([("battaniye", (.06,.13,.25), .055), ("yastik", (.6,.58,.52), 0)], (1.5, 1.45, 1.0), (0, .45, .2), 50),
     "battaniye2": ([("battaniye", (.06,.13,.25), .055), ("yastik", (.6,.58,.52), 0)], (-.35, 1.35, -1.0), (.05, .5, .3), 62),
     "carsaf": ([("battaniye", (.06,.13,.25), .055), ("yastik", (.6,.58,.52), 0), ("carsaf", (.7,.68,.62), 0)], (1.3, 1.25, .3), (0, .55, -.2), 45),
     "ceket": ([(k, (.05,.06,.09), .012) for k in ("ceket", "kol_sag", "kol_sol", "yaka")]+[("kravat", (.3,.03,.05), 0), ("kravat2", (.3,.03,.05), 0)], (-.65, 1.05, -1.25), (0, .62, -.24), 40),
     "ceketon": ([(k, (.05,.06,.09), .012) for k in ("ceket", "kol_sag", "kol_sol", "yaka")], (.75, 1.25, .95), (0, .62, -.24), 40),
     "perde": ([("perde_sol", (.25,.10,.11), 0), ("perde_sag", (.25,.10,.11), 0)], (.1, 1.5, .9), (.1, 1.2, -1.7), 65),
     "camasir": ([("havlu", (.5,.3,.2), 0), ("tisort", (.4,.45,.5), 0), ("gomlek", (.12,.18,.3), .02)], (.75, .95, -.75), (0, .38, 0), 40)}
for k in sys.argv[1].split(","):
    P, g, b, f = A[k]; onizle([(*oku(n), r, c) for n, r, c in P if os.path.exists(SIM+n+".npz")], f"/root/is/on/{k}.png", g, b, f, 900, 24)
