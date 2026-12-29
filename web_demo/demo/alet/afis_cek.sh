#!/usr/bin/env bash
# AÇILIŞ RESİMLERİNİ YENİDEN ÇEK: bash alet/afis_cek.sh [çıktı=<proje>_cikti]  (görüntü değişince; yaklaşık 1 dakika, sonra yap.sh)
# Üç resim oyunun kendisinden gelir (?gor=, kod/gezgin.gd): 1 topun ateşi, 2 surun yıkılışı, 3 çatlağın bantlanışı. İçeride 3840x2160 çizilip
# 1920x1080'e küçülür: kenarlar tırtıksız olur. Sayfanın yazısı solda durduğu için konu hep sağ yarıdadır.
P=$(cd "$(dirname "$0")/.." && pwd -W); C=${1:-${P}_cikti}; AD=afis_${P##*/}; K=C:/oyun/kare/web
cek() { bash C:/oyun/arac/web_kare.sh "${C#C:/oyun/web/}/index.html?oto=1&dil=tr&satir=2160&kalite=0&$1" --ad=$AD --sn=90 --boy=1920x1080 2>&1 | grep -E "HATA|OLC GOR" | cut -c1-120; }
cek 'asama=0&gor=ates!ates:-7.4,2.7,4.4,-2.5,2.6,-7'
cek 'asama=2&an=0.85&gor=sur!vurus:-14.5,4.6,-90,-17.5,8.6,-113'
cek 'asama=0&bant=2&catlak=1&gor=bant@bant:2.5,2.35,0.1,-1.2,1.55,-2.3'
python - "$K/$AD" "$P/kabuk" <<'PY'
import sys
from PIL import Image
for a, b in [('ates', 'afis'), ('sur', 'afis2'), ('bant_bant', 'afis3')]:
    im = Image.open(f'{sys.argv[1]}_{a}.jpg').convert('RGB'); im.save(f'{sys.argv[2]}/{b}.jpg', quality=80, optimize=True, progressive=True); print(b, im.size)
PY
ls -la $P/kabuk/afis*.jpg
