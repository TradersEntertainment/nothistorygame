# zdoku.py [ad,...] : zemin dokularını doğrudan depoya ve deneme projesine yazar (paket2 ile aynı nitelik; .import'a dokunmaz)
import sys, shutil; from PIL import Image
O="/root/is/blender/sokak/out/"; H="/home/user/nothistorygame/assets/models/g/mekan_b1/sokak/"; P="/root/is/kucuk_g/assets/models/g/mekan_b1/sokak/"
for a in (sys.argv[1].split(",") if len(sys.argv)>1 else ["asfalt_renk","asfalt_nh","harita"]):
    im=Image.open(O+f"z_{a}.png").convert("RGB"); f=f"z_{a}.jpg"; im.save(H+f,quality=96 if a=="harita" else 88,subsampling=0); shutil.copy(H+f,P+f); import os; print(f,im.size,os.path.getsize(H+f)//1024,"KB")
