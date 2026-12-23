# raster.so sarmalayıcısı: görünürlük ve önizleme (oyun gölgelendiricisinin kaba eşi)
import ctypes, math, numpy as np
from PIL import Image
IS = '/tmp/claude-0/s/883452612122/scratchpad/siluet/'
_L = ctypes.CDLL(IS + 'raster.so'); fp = np.ctypeslib.ndpointer(np.float32, flags='C'); ip = np.ctypeslib.ndpointer(np.int32, flags='C')
_L.ciz.argtypes = [fp, ctypes.c_int, fp, ctypes.c_float, ctypes.c_int, ctypes.c_int, ctypes.c_float, ip, fp, ctypes.c_void_p]
def kam(goz, bak):
    f = np.array(bak, float) - goz; f /= np.linalg.norm(f); s = np.cross(f, (0, 1, 0)); s /= np.linalg.norm(s); u = np.cross(s, f)
    return np.array([[*s, -s @ goz], [*u, -u @ goz], [*f, -f @ goz]], np.float32)
def ciz(V, goz, bak, W, H, fov, bb=False, yakin=.5):
    M = np.ascontiguousarray(kam(np.array(goz, float), bak)); id = np.empty((H, W), np.int32); z = np.empty((H, W), np.float32); B = np.empty((H, W, 3), np.float32) if bb else None
    _L.ciz(np.ascontiguousarray(V, np.float32), len(V), M, H / 2 / math.tan(math.radians(fov) / 2), W, H, yakin, id, z, B.ctypes.data if bb else None)
    return id, z, B
ISIK = {'gunduz': dict(yon=(-46, 130), gun=(1.0, .87, .70), ge=1.55, ust=(.36, .47, .66), yer=(.30, .26, .20), pus=(.60, .70, .80), tepe=(.22, .42, .72), pd=.0011),
        'aksam': dict(yon=(-9, -95), gun=(1.0, .42, .16), ge=1.9, ust=(.34, .34, .52), yer=(.30, .20, .14), pus=(.86, .52, .36), tepe=(.20, .24, .42), pd=.0014),
        'gece': dict(yon=(-38, -150), gun=(.35, .45, 1.0), ge=.16, ust=(.030, .040, .085), yer=(.012, .014, .024), pus=(.022, .030, .062), tepe=(.006, .010, .032), pd=.0016)}
def onizle(Y, goz, bak, yol, W=1920, H=1080, fov=65, isik='gunduz', ek=None):
    id, z, B = ciz(Y.V, goz, bak, W, H, fov, True); L = ISIK[isik]; m = id >= 0; t = id[m]; b = B[m][:, :, None]
    P = (Y.V[t] * b).sum(1); N = (Y.N[t] * b).sum(1); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9; C = (Y.C[t] * b).sum(1); O = (Y.O[t] * b[..., 0]).sum(1); U = (Y.U[t] * b).sum(1); K = Y.T[t]
    rx, ry = (math.radians(a) for a in L['yon']); g = np.array([math.sin(ry) * math.cos(rx), -math.sin(rx), math.cos(ry) * math.cos(rx)])
    d = z[m]; pix = d / (H / 2 / math.tan(math.radians(fov) / 2))
    def per(x): s = np.sin(x * np.array([12.9898, 78.233])).sum(-1) * 43758.5453; return s - np.floor(s)
    c = C.copy(); q = (K == 1); uu, vv = U[q, 0], U[q, 1]; hu = np.floor(uu / 2.3); kv = np.floor((vv - .9) / 2.8); a = uu / 2.3 - hu; bv = (vv - .9) / 2.8 - kv
    w = (abs(a - .5) < .17) & (bv < .42) & (vv > .9) & (vv < 12); s = np.clip(1.3 - pix[q] / .9, 0, 1); c[q] *= (1 - .72 * (w * s))[:, None] * np.where(vv < .5, .72, 1)[:, None]
    q = (K == 2); c[q] *= (1 + .10 * np.sin(U[q, 1] * 16) * np.clip(1.5 - pix[q] * 6, 0, 1))[:, None]
    nl = np.clip(N @ g, 0, 1); nl = np.where(K == 3, np.clip(N @ g * .6 + .4, 0, 1), nl)
    I = c * O[:, None] * (np.array(L['gun']) * L['ge'] * nl[:, None] + np.array(L['ust']) * (.5 + .5 * N[:, 1:2]) + np.array(L['yer']) * (.5 - .5 * N[:, 1:2]))
    f = 1 - np.exp(-(L['pd'] * np.minimum(d, 260) + L['pd'] * .36 * np.maximum(d - 260, 0))); f = np.where(K == 7, np.maximum(f, O), f)[:, None]; I = I * (1 - f) + np.array(L['pus']) * f
    im = np.empty((H, W, 3)); M = kam(np.array(goz, float), bak); foc = H / 2 / math.tan(math.radians(fov) / 2)
    jj, ii = np.mgrid[0:H, 0:W]; dr = ((ii - W / 2) / foc)[..., None] * M[0, :3] + ((H / 2 - jj) / foc)[..., None] * M[1, :3] + M[2, :3]; dr /= np.linalg.norm(dr, axis=2, keepdims=True); k = np.clip(dr[..., 1:2] * 2.2, 0, 1) ** .6
    im[:] = np.array(L['pus']) * 1.05 * (1 - k) + np.array(L['tepe']) * k; im[m] = I; im = np.clip(im, 0, None); im = im / (1 + im * .25)
    Image.fromarray((np.clip(im, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).save(yol, quality=92)
def gorunur(V, kameralar, W=2400, H=700, fov=36):
    """üçgen başına en çok piksel (bütün kameralar içinde)"""
    en = np.zeros(len(V), np.int32)
    for g, b in kameralar:
        id, _, _ = ciz(V, g, b, W, H, fov); u, n = np.unique(id[id >= 0], return_counts=True); en[u] = np.maximum(en[u], n)
    return en
