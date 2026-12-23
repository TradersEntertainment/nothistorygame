#!/bin/bash
/root/is/venv/bin/python -c "
from PIL import Image
im=Image.open('/tmp/claude-0/s/752809200498/scratchpad/st/$1.jpg'); im.crop((${2:-0},0,${3:-2880},960)).resize((1920,int(960*1920/(${3:-2880}-${2:-0}))),3).save('/tmp/claude-0/s/752809200498/scratchpad/st/$1s.jpg')"
