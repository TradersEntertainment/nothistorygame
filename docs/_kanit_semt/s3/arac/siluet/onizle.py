# sur kesiminin yazılımla önizlemesi (ekran kilidi gerekmez): iki dar bakış, alt alta
import numpy as np, gor, bak
from PIL import Image
z = bak.Y(); d = np.load(gor.IS + 'sur_son.npz'); k = d['T'] != 6
for q in 'VNCTOUG': setattr(z, q, d[q][k])
o = Image.new('RGB', (1920, 1650))
for i, b in enumerate(((-26, 11.8, -60), (10, 12, -60), (-62, 12, -60))):
    gor.onizle(z, bak.v2((-33, 14.5, -3.4)), bak.v2(b), gor.IS + 'on_a.png', 1920, 1080, 30); o.paste(Image.open(gor.IS + 'on_a.png').crop((0, 330, 1920, 880)), (0, i * 550))
o.save(gor.IS + 'on.png')
