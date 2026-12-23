# on.sh <kamera anahtarı> <ozel,…> [kareler] : dök + çiz + levha
S=/tmp/claude-0/s/545219986531/scratchpad; cd $S/y4; export PYTHONPATH=$S/pyek
python3 kam.py > /dev/null; python3 gor.py /home/user/nothistorygame/docs/_kanit_semt/s2/kamera_y4.json $1 $2 ${3:-g1,g2,t60} > /dev/null
python3 - $1 ${3:-g1,g2,t60} <<'P'
import sys
from PIL import Image
L=[Image.open('on/%s_%s.jpg'%(a,k)) for a in sys.argv[1].split(',') for k in sys.argv[2].split(',')]
c=Image.new('RGB',(1200,675*len(L))); [c.paste(i,(0,675*n)) for n,i in enumerate(L)]; c.save('on/l.jpg',quality=85)
P
