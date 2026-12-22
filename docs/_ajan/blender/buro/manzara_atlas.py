# manzara_atlas.py <hedef dizin> : dokuz ada -> pencere_cag.jpg (renk, kenarı taşırılmış) + pencere_cag_m.png (R örtü, G yanan pencere). 3x3 göz.
import sys, numpy as np; from PIL import Image; from scipy.ndimage import distance_transform_edt as edt
O = "/root/is/blender/buro/out/"; R, M = [], []
for c in range(9):
    a = np.asarray(Image.open(O+f"cag_{c}_isik.png").convert("RGBA")).astype(np.float32); y = np.asarray(Image.open(O+f"cag_{c}_yan.png").convert("RGBA")).astype(np.float32); al = a[...,3]/255
    i = edt(al < 0.6, return_distances=False, return_indices=True); r = a[...,:3][i[0],i[1]]; e = y[...,0]*y[...,3]/255
    al[:3] = 0; al[-3:] = 0; al[:,:3] = 0; al[:,-3:] = 0; R.append(r); M.append(np.dstack([al*255,e,e*0]))
f = lambda Q: Image.fromarray(np.clip(np.vstack([np.hstack(Q[3*i:3*i+3]) for i in range(3)]),0,255).astype(np.uint8))
f(R).save(sys.argv[1]+"/pencere_cag.jpg",quality=93,subsampling=0); f(M).save(sys.argv[1]+"/pencere_cag_m.png"); print("ATLAS",f(R).size)
