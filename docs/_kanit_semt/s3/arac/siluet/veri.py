# Dökülen v2 verisini okur (dok.gd çıktısı)
import json, re, numpy as np
def oku(k):
    t = open(k + '/veri.json').read()
    v = json.loads(re.sub(r'(?<=[:,\[])nan(?=[,\]}])', 'null', t))
    v['h'] = np.fromfile(k + '/h.f32', '<f4').reshape(v['nz'], v['nx'])
    v['mah'] = np.fromfile(k + '/mah.u8', np.uint8).reshape(v['nz'], v['nx'])
    v['eh'] = np.fromfile(k + '/eski_h.f32', '<f4').reshape(v['enz'], v['enx'])
    return v
def ornek(izgara, r, adim, x, z):
    """çift doğrusal örnekleme"""
    n, m = izgara.shape
    fx = np.clip((np.asarray(x, float) - r[0]) / adim, 0, m - 1.001); fz = np.clip((np.asarray(z, float) - r[1]) / adim, 0, n - 1.001)
    i = fx.astype(int); j = fz.astype(int); tx = fx - i; tz = fz - j
    a = izgara[j, i] * (1 - tx) + izgara[j, i + 1] * tx; b = izgara[j + 1, i] * (1 - tx) + izgara[j + 1, i + 1] * tx
    return a * (1 - tz) + b * tz
