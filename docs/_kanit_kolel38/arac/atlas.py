import sys
from PIL import Image
# atlas.py cikti kare genislik dosya...  : her dosyanin (4 sutunlu) karelerini tek satira dizer (kareler "0,2,4")
cik, ks, g = sys.argv[1], [int(x) for x in sys.argv[2].split(',')], int(sys.argv[3])
im=Image.new('RGB',(g*len(ks), g*len(sys.argv[4:])))
for i,f in enumerate(sys.argv[4:]):
    q=Image.open(f)
    for j,k in enumerate(ks):
        im.paste(q.crop(((k%4)*480,(k//4)*480,(k%4)*480+480,(k//4)*480+480)).resize((g,g),Image.LANCZOS),(j*g,i*g))
im.save(cik,quality=88)
