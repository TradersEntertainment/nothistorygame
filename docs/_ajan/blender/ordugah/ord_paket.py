# ord_paket.py <küme>... : /root/is/cikti → assets/models/g/ordugah_yakin (webp/jpg + glb + içe aktarma ayarı). F1
import sys, bat_paket as B, os, shutil
from PIL import Image
G = "/home/user/nothistorygame/assets/models/g/ordugah_yakin/"; os.makedirs(G,exist_ok=True)
ORN = "/home/user/nothistorygame/assets/models/g/batarya/bat_depo_"
def imp(y, e):
    """içe aktarma ayarı bat_depo'nunkiyle aynı (kimlik ve yol Godot'un)"""
    if os.path.exists(y+".import"): return
    s = open(ORN+e+(".jpg" if e == "normal" else ".webp")+".import").read(); open(y+".import","w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'+s[s.index("[params]"):])
for k in sys.argv[1:]:
    b = []
    for e in ("renk","orm","normal"):
        y = f"{G}{k}_{e}.{'jpg' if e == 'normal' else 'webp'}"; I_ = B.keskin(Image.open(f"{B.C}{k}_{e}.png").convert("RGB"),e)
        if e == "normal": I_.save(y,quality=80,subsampling=0,optimize=True)
        else: I_.save(y,quality=84,method=5)
        imp(y,e); b.append(os.path.getsize(y)/1e6)
    shutil.copy(f"{B.C}{k}.glb",G+k+".glb"); print("PAKET",k,[round(q,2) for q in b],"glb %.2f"%(os.path.getsize(G+k+".glb")/1e6))
