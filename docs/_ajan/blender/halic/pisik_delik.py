#!/usr/bin/env python3
"""sur_b1 dokularında pişirmenin kaçırdığı küçük delikler (≤ 450 piksel) (ortam gölgesi 0, renk = arka plan kahvesi) taşın üstünde kara çentik okunuyordu.
Delik ve çevresindeki 2 piksel, en yakın sağlam pikselle doldurulur. Büyük karanlık yüzler ayrı iş: acik_yuz.py (bundan ÖNCE koşar).
Kullanım: python3 pisik_delik.py <depo kökü> <ad> …"""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import label, binary_dilation, distance_transform_edt, gaussian_filter, find_objects
for ad in sys.argv[2:]:
    D = "%s/assets/models/g/sur_b1/%s" % (sys.argv[1], ad); A = {k: np.asarray(Image.open(D + k + ".jpg").convert("RGB")).astype(float) for k in ("_renk", "_orm", "_normal")}
    ao = A["_orm"][..., 0]; kah = np.abs(A["_renk"] - np.array([76, 61, 46])).max(2) < 14; sifir = ao < 14; L, n = label(sifir); m = np.zeros(ao.shape, bool); say = []
    for i, o in enumerate(find_objects(L)):      # delik: ortam gölgesi sıfır, çevresindeki halka aydınlık (gerçek derz ya da ada kenarı değil)
        b = tuple(slice(max(q.start - 7, 0), q.stop + 7) for q in o); d = L[b] == i + 1; s = int(d.sum())
        if s < 12 or s > 450: continue
        h = binary_dilation(d, iterations=6) & ~binary_dilation(d, iterations=2)
        if np.percentile(ao[b][h], 25) > 95 and (np.abs(ao[b][h] - 128) < 3).mean() < 0.3: m[b] |= binary_dilation(d, iterations=3); say.append((s, b[1].start, b[0].start))
    # sağlam: ada içi (arka plan kahvesi ve deliğin kendisi değil)
    kotu = m | binary_dilation(kah, iterations=1); ix = distance_transform_edt(kotu, return_distances=False, return_indices=True)
    for k in ("_renk", "_orm"):      # normal haritası delikte zaten düz
        d = A[k][ix[0], ix[1]]; d = np.dstack([gaussian_filter(d[..., c], 2.0) for c in range(3)]); y = np.where(m[..., None], d, A[k])
        Image.fromarray(np.clip(y + 0.5, 0, 255).astype("u1")).save(D + k + ".jpg", quality=93, subsampling=0)
    print(ad, "delik", len(say), "piksel", int(m.sum()), sorted(say, reverse=True)[:6])
