#!/bin/bash
# kur_yeni_kap.sh : boş bir kapta büronun pişirme hattını kurar (~3 dk). Sonra: /root/is/pis.sh oda:4096 mob:4096 esya:4096 zemin:4096 ve küçükler.
#   out/ depoda DEĞİL: dokular bu kaynaklardan ~25 dk'da yeniden pişer.
S=/home/user/nothistorygame; mkdir -p /root/is/{gd,on,w19/kapi} /root/is/blender; cd /root/is || exit 1
[ -d venv ] || { uv venv --python python3.13 venv; VIRTUAL_ENV=/root/is/venv uv pip install bpy==5.3.1 numpy scipy pillow OpenEXR scikit-image; }
[ -x gd/godot ] || { curl -sSL -o g.zip https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip; unzip -oq g.zip -d gd; mv gd/Godot* gd/godot; }
cp -r $S/docs/_ajan/blender/* blender/; ln -sfn /root/is/venv blender/v; ln -sfn $S w19/kapi/cevA; cp $S/docs/_ajan/blender/buro/{pis,dene_paket,tam_paket,kare,on}.sh $S/docs/_ajan/blender/buro/olc.py .; mkdir -p blender/buro/{d,out,log}
cd blender/buro; ../v/bin/python -c "
from PIL import Image
for f in ('hali_ham','kure','duvar_haritasi'): Image.open(f+'.jpg').convert('RGB').save(f+'.png')"
../v/bin/python desen2.py; ../v/bin/python desen3.py; ../v/bin/python desen4.py; bash $S/docs/_ajan/blender/buro/kucuk/kur.sh
