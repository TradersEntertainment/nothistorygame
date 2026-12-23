# dalga.py : dolabın yanındaki duvarda (x = +2) dolap gölgesi dar bir basamakla bitiyor, serin ve sıcak ışığın birleştiği yerde koyu dikey bir oluk ("dalga") görünüyordu.
#   Yalnız o bölgede ışık z boyunca geniş süzülür: dolaptan pencere ışığına tek, yumuşak gölge geçişi. Sodyum izi, masa ve lamba gölgesi değişmez. serit.py çağırır.
import numpy as np
from scipy import ndimage as nd
ss = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0., 1.))
def dalga(A, P, K, sg=.26, z0=-1.27, z1=-.12, h0=.98):
    """A: üç yön (B,B,4), P: dokunun oda içi yeri (x, -z, y), K: dolu doku"""
    m = K & (np.abs(P[..., 0]-1.997) < .012) & (-P[..., 1] > z0) & (-P[..., 1] < z1+.9) & (P[..., 2] > .80); L, n = nd.label(m); say = 0
    for b, s in enumerate(nd.find_objects(L), 1):
        M = L[s] == b
        if M.sum() < 9000: continue
        Z, H = -P[s][..., 1], P[s][..., 2]; gy = np.abs(np.diff(Z, axis=0))[M[1:] & M[:-1]].mean(); gx = np.abs(np.diff(Z, axis=1))[M[:, 1:] & M[:, :-1]].mean(); ek = 0 if gy > gx else 1; k = sg/max(gy, gx); mf = M.astype(np.float32)
        w = ss(z1+.38, z1-.10, Z)*ss(z0, z0+.09, Z)*ss(h0-.16, h0+.12, H)*M; ek_ = M & (Z < .0) & (Z > -.45) & (H > 1.2) & (H < 1.9)      # masa üstü ve sodyum izi dışarıda
        top = sum(a[s][..., :3] for a in A).mean(2); tv = np.percentile(top[ek_], 80)*1.15; kis = np.minimum(1., tv/np.maximum(top, 1e-9)); w *= 1-ss(1.3, 2.2, top/tv)      # parlak iz süzgece taşmaz
        def f(T):      # yalnız duvarın kendi dokusu sayılır
            p = lambda q: nd.gaussian_filter1d(nd.gaussian_filter1d(q, k, axis=ek, mode='constant', truncate=2.5), k*.30, axis=1-ek, mode='constant'); return p(T*mf)/np.maximum(p(mf), 1e-4)
        for a in A:
            R0 = np.log(np.maximum(a[s][..., :3], 1e-6)); R = R0+np.log(kis)[..., None]; S = np.stack([f(R[..., c]) for c in range(3)], 2); a[s][..., :3] = np.where(M[..., None], np.exp(R0+(S-R0)*w[..., None]), a[s][..., :3])
        say += 1
    return say
