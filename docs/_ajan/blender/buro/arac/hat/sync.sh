#!/bin/bash
# depodaki kaynakları çalışma kopyasına taşır
rsync -a --exclude v --exclude 'buro/out' --exclude 'buro/d' --exclude '*.png' /home/user/nothistorygame/docs/_ajan/blender/ /root/is/blender/ 2>/dev/null || cp -ru /home/user/nothistorygame/docs/_ajan/blender/* /root/is/blender/
