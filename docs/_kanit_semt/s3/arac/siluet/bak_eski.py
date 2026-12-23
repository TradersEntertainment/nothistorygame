# eski kesimin önizlemesi: ordugâh ve Galata yönünden, sur yerine düz perde
import gor, bak, numpy as np
from yigin import *
y = bak.yukle('eski_son.npz')
z = Yigin()
for k in 'VNCTOUG': getattr(z, k).append(getattr(y, k))
def kutu(x0, x1, h, za, c): koy(z, [([(x0, -2, za), (x1, -2, za), (x1, h, za), (x0, h, za)], lin(c), 0, 1, [(0, 0)] * 4)], 0, 0, 0, 0)
kutu(-700, 700, 12, 0, 'b8a888')
for k in range(-11, 12): kutu(k * 60 - 6, k * 60 + 6, 19, .5, 'b8a888')
koy(z, [([(-3000, -.3, -4000), (-3000, -.3, 2000), (3000, -.3, 2000), (3000, -.3, -4000)], lin('7a7850'), 4, .2, [(0, 0)] * 4)], 0, 0, 0, 0); z.bitir()
gor.ISIK['gunduz'].update(pd=.0024)
for ad, g, b in (('goz', (24, 1.7, 448), (38, 30, 0)), ('ova', (0, 1.7, 238), (30, 25, -400)), ('kus', (28, 50, 118), (30, 25, -400)), ('galata', (-913, 27, -1322), (-300, 20, -900)), ('yakin', (-250, 40, 250), (-420, 40, -700))):
    for isik in ('gunduz', 'aksam') if ad == 'yakin' else ('gunduz',): gor.onizle(z, g, b, gor.IS + f'eski_{ad}_{isik}.jpg', isik=isik)
