import sys, numpy as np, gor, json, veri
class Y: pass
def yukle(ad):
    d = np.load(gor.IS + ad); y = Y(); [setattr(y, k, d[k]) for k in 'VNCTOUG']; return y
v = veri.oku(gor.IS); ks = v['kesim']['mesoteikhion']; B = np.array(ks['b']).reshape(3, 3); O = np.array(ks['o']); v2 = lambda l: np.asarray(l, float) @ B + O
if __name__ == '__main__':
    y = yukle(sys.argv[1]); on = sys.argv[2]
    for ad, g, b in (('ust', (2, 14, 0), (-10, 9, -200)), ('sag', (-20, 14, 0), (150, 9, -200)), ('sol', (20, 14, 0), (-150, 9, -200))):
        for isik in (sys.argv[3] if len(sys.argv) > 3 else 'gunduz').split(','): gor.onizle(y, v2(g), v2(b), gor.IS + f'{on}_{ad}_{isik}.jpg', isik=isik)
