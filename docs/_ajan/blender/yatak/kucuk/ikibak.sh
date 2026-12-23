#!/bin/bash
# ikibak.sh k1 k2 : gün ışığında iki önizleme yan yana → on/cc.png
cd /root/is/blender/yatak; ../v/bin/python bak.py ${SPP:-24} ${EN:-1200} $1,$2 gun 2>&1 | grep -E "Error|HATA|Trace|line"
../v/bin/python -c "
from PIL import Image
a,b=[Image.open('/root/is/on/%s_gun.png'%k).convert('RGB') for k in ('$1','$2')]; w,h=a.size; c=Image.new('RGB',(1800,900)); q=h
for i,x in enumerate((a,b)): c.paste(x.crop(((w-q)//2,0,(w+q)//2,h)).resize((900,900)),(i*900,0))
c.save('/root/is/on/cc.png')"
