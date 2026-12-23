"""katman görüntülerini tek dikey şeride dizer (Texture2DArray içe aktarımı): python3 serit.py <doku dizini> <proje kökü>"""
import sys, os, numpy as np
from PIL import Image
from doku import KATMAN, N
d, k = sys.argv[1:3]; o = f"{k}/assets/textures/lagim"; os.makedirs(o, exist_ok=True)
NRK = KATMAN[:6]+["kil"]      # demir, bez, kil ve atlas tek kabartma katmanı paylaşır (paket payı 25 MB altında kalsın)
for ad, kip, KL in (("renk", "RGB", KATMAN), ("nrk", "RGBA", NRK)):
    S = Image.new(kip, (N, N*len(KL)))
    for i, q in enumerate(KL): S.paste(Image.open(f"{d}/{q}_{ad}.png").convert(kip), (0, i*N))
    S.save(f"{o}/lagim_{ad}.webp", quality=90 if ad == "renk" else 92, method=4, alpha_quality=92, exact=True); print(ad, os.path.getsize(f"{o}/lagim_{ad}.webp")//1024, "KB")
