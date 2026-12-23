cd /root/is; venv/bin/python -c "
import sys; from PIL import Image
for k in ('oyuncu','masa','geri','pencere','dolap','giris'): Image.open('/root/is/dn/$1/%s.png'%k).convert('RGB').resize((1600,900)).save('/root/is/dn/b_%s.jpg'%k,quality=92)"
