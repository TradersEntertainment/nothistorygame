# dalga.py : geniş düz yüzeyde (duvar, tavan) pişmiş ışığın soluk, bulut gibi dalgasını tek yumuşak geçişe indirir. Kenarı belli olan gölge ve ışık izi kalır.
#   Sekizde bir boyda iki yanlı süzgeç (log parlaklık); yalnız düşük frekans oranı geri çarpılır, ince ayrıntı değişmez. serit.py çağırır.
import numpy as np
from scipy import ndimage as nd
def dalga(A, I, K, k=8, sg=4.5, sr=.26, enaz=260):
    B = I.shape[0]; n = B//k; ix = lambda M: M.reshape(n, k, n, k)
    say = np.bincount(I.ravel()); kt = nd.find_objects(I); buyuk = [i+1 for i, s in enumerate(kt) if s is not None and min(s[0].stop-s[0].start, s[1].stop-s[1].start) >= enaz and say[i+1] > .35*(s[0].stop-s[0].start)*(s[1].stop-s[1].start)]
    top = sum(a[..., :3] for a in A)/3
    for b in buyuk:
        s = kt[b-1]; y0, y1, x0, x1 = s[0].start//k*k, -(-s[0].stop//k)*k, s[1].start//k*k, -(-s[1].stop//k)*k; M = ((I[y0:y1, x0:x1] == b) & K[y0:y1, x0:x1]).astype(np.float32); h, w = (y1-y0)//k, (x1-x0)//k
        kc = lambda T: T.reshape(h, k, w, k).sum((1, 3)); pay = kc(M); D = np.stack([kc(top[y0:y1, x0:x1, c]*M) for c in range(3)], 2)/np.maximum(pay, 1)[..., None]; m = pay > .4*k*k; lg = np.log(np.maximum(D, 1e-6)); kl = nd.gaussian_filter(np.where(m, lg.mean(2), 0), 1.2)/np.maximum(nd.gaussian_filter(m.astype(np.float32), 1.2), 1e-3)
        F = lg
        for tur in range(2):
            r = int(sg*2.5); pr = r; Lp = np.pad(F, ((pr, pr), (pr, pr), (0, 0)), mode='edge'); mp = np.pad(m, pr); gp = np.pad(kl, pr, mode='edge'); S = np.zeros_like(F); W = np.zeros((h, w), np.float32)
            for dy in range(-r, r+1):
                for dx in range(-r, r+1):
                    ws = np.exp(-.5*(dy*dy+dx*dx)/sg**2)
                    if ws < .04: continue
                    sl = (slice(pr+dy, pr+dy+h), slice(pr+dx, pr+dx+w)); wr = ws*np.exp(-.5*((gp[sl]-kl)/sr)**2)*mp[sl]; S += Lp[sl]*wr[..., None]; W += wr
            F = np.where((m & (W > 1e-3))[..., None], S/np.maximum(W, 1e-3)[..., None], F); kl = F.mean(2)
        R = np.where(m[..., None], F-lg, 0.); mf = np.maximum(nd.zoom(m.astype(np.float32), k, order=1, grid_mode=True, mode='nearest'), 1e-3); R = np.stack([nd.zoom(R[..., c], k, order=1, grid_mode=True, mode='nearest')/mf for c in range(3)], 2); R = np.exp(np.clip(R, -.6, .6))*M[..., None]+(1-M[..., None])
        for a in A: a[y0:y1, x0:x1, :3] *= R
    return len(buyuk)
