# karistir.py <çıkış.jpg> <kameralar> ay=g,renk gok=g,renk sod=g,r/g/b dolgu=g orta=. soguk=. : ayrı çizilmiş ışıkları oyunun ton eşlemesiyle (AgX + odanın renk tablosu) karıştırır, ölçer
import sys, os; os.environ["OPENCV_IO_ENABLE_OPENEXR"] = "1"
import bpy, numpy as np
from PIL import Image
H = lambda s: np.array([float(q) for q in s.split("/")]) if "/" in s else np.array([((int(s[i:i+2], 16)/255+.055)/1.055)**2.4 if int(s[i:i+2], 16) > 10 else int(s[i:i+2], 16)/255/12.92 for i in (0, 2, 4)])
A = dict(q.split("=", 1) for q in sys.argv[3:]); K = lambda ad: os.path.exists(f"/root/is/kat/{ad}")
def exr(f):
    im = bpy.data.images.load(f); im.colorspace_settings.name = 'Non-Color'; w, h = im.size; a = np.empty(w*h*4, np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); return a.reshape(h, w, 4)[::-1, :, :3].astype(np.float64)
I = np.array([[.544908136763631, .373779459598123, .0813849766864075], [.14044005884001, .754109598640138, .105433585368578], [.0888274118519154, .178877124650438, .732249999569483]])
O = np.array([[1.96455096027333, -.855858451178075, -.108867108268317], [-.299322433909111, 1.32645107415024, -.0270840209838748], [-.164368338060804, -.238224640688596, 1.40266534714327]])
def agx(c):
    c = np.maximum(c@I.T, 1e-10); x = (np.clip(np.log2(c), -12.4739311883324, 4.02606881166759)+12.4739311883324)/16.5
    x = .021*x+4.0111*x**2-25.682*x**3+70.359*x**4-74.778*x**5+27.069*x**6; return np.maximum(x@O.T, 0)**2.4
ss = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
mor = float(A.get('mor', .55))
def ton(c, orta, soguk):
    Y = np.array([.2126, .7152, .0722]); c = np.where(c <= .0031308, c*12.92, 1.055*np.maximum(c, 1e-9)**(1/2.4)-.055); y = (c@Y)[..., None]; c = np.clip(y+(c-y)*1.05, 0, 1)
    m = ss(.34, .06, c.max(2))*mor; y = (c@Y)[..., None]; c = c*(1-m[..., None])+y*np.array([.80, .99, 1.42])*m[..., None]
    c = c**orta; y = (c@Y)[..., None]; c = np.maximum(y+(c-y)*(1-soguk*ss(0, .16, c[..., 2]-c[..., 0]))[..., None], 0); u = c.max(2); w = ss(.40, .70, u)*ss(.10, .34, c[..., 0]-c[..., 2])*ss(-.02, .10, c[..., 0]-c[..., 1]); y = (c@Y)[..., None]
    c = y+(c-y)*(1+.32*w)[..., None]; c[..., 2] *= 1-.18*w; a = np.array([.022, .029, .044])*(1-ss(0, .24, u))[..., None]; c = np.clip(c, 0, 1); return c*(1-a)+a
R = []
for k in sys.argv[2].split(","):
    L = 0.
    for ad in ("ay", "gok", "sod", "saat"):
        if ad in A and K(f"{ad}_{k}.exr"): g, r = A[ad].split(","); L = L+exr(f"/root/is/kat/{ad}_{k}.exr")*float(g)*H(r)
    d = float(A.get("dolgu", .6)); c = 8.5*L; c = c+.35*np.array([.052, .070, .122])*d; diz = 3.; u = c.max(2); c = c*(np.where(u < diz, u, diz+diz*(1-np.exp(-(u-diz)/diz)))/np.maximum(u, 1e-6))[..., None]
    s = ton(agx(c), float(A.get("orta", 1.)), float(A.get("soguk", .28))); l = np.where(s <= .04045, s/12.92, ((s+.055)/1.055)**2.4)@np.array([.2126, .7152, .0722]); print(k, "%%5 %.4f  %%50 %.3f  %%95 %.3f  %%99 %.3f" % tuple(np.percentile(l, (5, 50, 95, 99)))); R.append((s*255+.5).astype(np.uint8))
n = 2 if len(R) > 1 else 1; h, w = R[0].shape[:2]; o = Image.new("RGB", (w*n, h*((len(R)+n-1)//n))); [o.paste(Image.fromarray(r), ((i % n)*w, (i//n)*h)) for i, r in enumerate(R)]; o.save(sys.argv[1], quality=92)
