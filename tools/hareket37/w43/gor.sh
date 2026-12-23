#!/bin/bash
# gor.sh <etiket> <ad> [ayak|tam] [en] -> scratchpad
/root/is/venv/bin/python3 -I -c "
from PIL import Image
im=Image.open('/root/is/w43/dizi/$1/serit_$2_${3:-tam}yan.jpg'); w,h=im.size; k=${4:-1500}/w; im.resize((int(w*k),int(h*k))).save('/tmp/claude-0/s/973511468097/scratchpad/v_$2_${3:-tam}.jpg')"
