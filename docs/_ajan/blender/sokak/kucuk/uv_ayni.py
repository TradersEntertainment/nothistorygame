# yeni pişen renk ile depodaki renk aynı yerleşimde mi: ortalama fark ve karıştırılmış (ters çevrilmiş) kıyas
import numpy as np, glob, os
from PIL import Image
A="/home/user/nothistorygame/assets/models/g/mekan_b1/sokak/"; O="/root/is/blender/sokak/out/"
for g in "araba araba2 araba3 araba4 bina2 bina2b birikinti bisiklet cop esik izgara kedi_a kedi_c kepenk lamba moped rogar tepe".split():
    p=[q for q in (A+g+"_renk.webp",A+g+"_renk.jpg") if os.path.exists(q)][0]; a=Image.open(p).convert("RGB"); b=Image.open(O+g+"_renk.png").convert("RGB"); a=a.resize((512,512),Image.BOX); b=b.resize((512,512),Image.BOX); a=np.asarray(a).astype(float); b=np.asarray(b).astype(float); r=np.corrcoef(a.ravel(),b.ravel())[0,1]; print(f"{g:10s} fark {np.abs(a-b).mean():5.2f}  tersine {np.abs(a-b[::-1]).mean():5.1f}  bagıntı {r:.4f}", "" if r>0.985 else "<<< FARKLI")
