#!/usr/bin/env python3
"""doku_bizans.py (F2): IST3D ortak katmanlarının oyuna giren küçük boyu → assets/ist3d/bizans/doku/
  python3 docs/_ajan/blender/bizans/doku_bizans.py <katbc klasörü> <P1 cikti klasörü> <tools/ist3d kopyası (isci.py, tas_dil.py)>
Katmanlar P1'in 55592ab0 gövdesinden (katman.py → otur.py). Tam boy (P6 ya da S1: assets/ist3d/doku/*.png) gelirse yükleyici onu kullanır,
bu klasör silinebilir: aynı katman sırası, aynı kanallar. Küçültme: renk 1024 piksel/katman kayıplı WebP, eğim 512 piksel/katman."""
import os, sys, shutil, numpy as np
from PIL import Image
KAT, P1, ARAC = sys.argv[1:4]
D = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../assets/ist3d/bizans/doku"))
os.makedirs(D, exist_ok=True)
DIZI = '[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[deps]\n\nsource_file="res://assets/ist3d/bizans/doku/%s"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=%s\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal=%d\nslices/vertical=%d\n'
IKI = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/ist3d/bizans/doku/%s"\n\n[params]\n\ncompress/mode=%d\ncompress/high_quality=false\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/normal_map=2\ncompress/channel_pack=0\nmipmaps/generate=%s\nmipmaps/limit=-1\nroughness/mode=0\nroughness/src_normal=""\nprocess/fix_alpha_border=false\nprocess/premult_alpha=false\nprocess/normal_map_invert_y=false\nprocess/hdr_as_srgb=false\nprocess/hdr_clamp_exposure=false\nprocess/size_limit=0\ndetect_3d/compress_to=0\n'
def imp(ad, metin):
    y = f"{D}/{ad}.import"
    if not os.path.exists(y): open(y, "w").write(metin)
if not os.path.exists(f"{D}/ist_renk.webp"):
  s = Image.new("RGB", (4096, 6144))
  for k in range(24): s.paste(Image.open(f"{KAT}/{k:02d}_renk.png").convert("RGB"), (k % 4*1024, k//4*1024))
  s.save(f"{D}/ist_renk.webp", quality=95, method=4); imp("ist_renk.webp", DIZI % ("ist_renk.webp", "false", 4, 6))
if not os.path.exists(f"{D}/ist_nrk.webp"):
  N = 512; s = np.zeros((6*N, 4*N, 4), np.uint8)
  for k in range(24):
    a = np.asarray(Image.open(f"{KAT}/{k:02d}_nrk.png").convert("RGBA")).astype(np.float32).reshape(N, 2, N, 2, 4).mean((1, 3))
    a[..., :2] = np.rint(a[..., :2]/3)*3-(np.rint(128/3)*3-128); a[..., 2:] = np.rint(a[..., 2:]/6)*6          # 85 ve 43 basamak: BC7'nin kendi basamağından ince, dosya yarıya iner
    s[k//4*N:(k//4+1)*N, k % 4*N:(k % 4+1)*N] = np.clip(np.rint(a), 0, 255)
  Image.fromarray(s, "RGBA").save(f"{D}/ist_nrk.webp", lossless=True, quality=90, method=6, exact=True); imp("ist_nrk.webp", DIZI % ("ist_nrk.webp", "true", 4, 6))
for f, mod, mip in (("ist_ince.png", 0, "true"), ("ist_makro.png", 2, "true"), ("ist_palet.png", 0, "false")):
    shutil.copy(f"{P1}/{f}", f"{D}/{f}"); imp(f, IKI % (f, mod, mip))
sys.path.insert(0, ARAC); import tas_dil, isci
tas_dil.palet_ek(f"{D}/ist_palet.png"); isci.uret(f"{D}/ist_isci.png"); imp("ist_isci.png", DIZI % ("ist_isci.png", "true", 2, 2))
print({f: os.path.getsize(f"{D}/{f}")//1024 for f in sorted(os.listdir(D)) if not f.endswith(".import")})
