cd /root/is/blender/yatak; ../v/bin/python ceket2.py $1 2>&1 | grep -E "COZ|Error|line"; ../v/bin/python onsim.py ck,cku,cki 2>&1 | grep -i error; ../v/bin/python -c "
from PIL import Image
c=Image.new('RGB',(1800,900))
for i,k in enumerate(('ck','cku','cki')): im=Image.open(f'/root/is/on/{k}.png').convert('RGB').crop((250,0,650,506)); c.paste(im.resize((600,760)),(i*600,0))
c.save('/root/is/on/cc.png')"
