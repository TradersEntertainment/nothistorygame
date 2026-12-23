cd /root/is/blender/sokak; for k in "a:4.27,0.72,4.68" "s:-4.18,0.45,3.57"; do timeout 100 /root/is/v/bin/python /root/is/arac/on_kedi.py kedi_b /root/is/w/on_kedi_${k%%:*}.png ${k##*:},0,0.10,0.03,4.6 0 2>&1 | grep "rror\|{" ; done
/root/is/v/bin/python - <<'P'
from PIL import Image
a=Image.open("/root/is/w/on_kedi_a.png").convert("RGB"); b=Image.open("/root/is/w/on_kedi_s.png").convert("RGB"); o=Image.new("RGB",(1920,650)); o.paste(a,(0,0)); o.paste(b,(960,0)); o.paste(a.resize((190,107)),(100,540)); o.paste(b.resize((190,107)),(1060,540)); o.save("/root/is/w/on_kedi_iki.png")
P
