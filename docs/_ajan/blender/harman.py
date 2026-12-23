# harman.py <yer> <gruplar,> <kume:ağırlık[:r/g/b],> : ayrı pişmiş ışık kümelerini ağırlıkla toplar -> out/<ad>_is*.exr, <ad>_ham*.npy (serit.py bunları okur)
import sys, bpy, numpy as np
O = "/root/is/blender/"+sys.argv[1]+"/out/"; K = [(q.split(":")[0], float(q.split(":")[1])*np.array([float(c) for c in (q.split(":")+["1/1/1"])[2].split("/")], np.float32)) for q in sys.argv[3].split(",")]      # r/g/b: kümenin rengi yeniden pişirmeden denenir
def oku(f): im = bpy.data.images.load(f, check_existing=False); im.colorspace_settings.name = 'Non-Color'; w, h = im.size; a = np.empty(w*h*4, np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); return a.reshape(h, w, 4)
for g in sys.argv[2].split(","):
    for y in range(3):
        np.save(O+f"{g}_ham{y}.npy", sum(np.load(O+f"{g}_{k}_ham{y}.npy").astype(np.float32)*v for k, v in K).astype(np.float16)); a = sum(oku(O+f"{g}_{k}_is{y}.exr")*np.append(v, 1.) for k, v in K).astype(np.float32); a[:, :, 3] = 1.
        im = bpy.data.images.new("h", a.shape[1], a.shape[0], float_buffer=True); im.colorspace_settings.name = 'Non-Color'; im.pixels.foreach_set(a.ravel()); im.filepath_raw = O+f"{g}_is{y}.exr"; im.file_format = 'OPEN_EXR'; im.save(); bpy.data.images.remove(im)
    print("HARMAN", g, sys.argv[3], flush=True)
