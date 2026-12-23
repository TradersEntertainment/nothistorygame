#!/bin/bash
# depoya.sh : paketi, betikleri ve gölgelendiriciyi depoya kopyalar
cd /home/user/nothistorygame; H=assets/models/g/mekan_b1/sokak
for f in /root/is/pk/*; do b=$(basename $f); cmp -s $f $H/$b || cp $f $H/$b; done
for f in $H/*; do b=$(basename $f); [ -e /root/is/pk/$b ] || echo "depoda fazla: $b"; done
for f in $H/*; do case $f in *.import) ;; *) [ -e $f.import ] || { [ -e /root/is/kucuk_g/$f.import ] && cp /root/is/kucuk_g/$f.import $f.import || echo "import yok: $f"; };; esac; done
cp scripts/level/sokak_model.gd docs/_ajan/blender/sokak/sokak_model_yeni.txt
for f in docs/_ajan/blender/sokak/*.py docs/_ajan/blender/sokak/*.sh; do b=$(basename $f); [ -e /root/is/blender/sokak/$b ] && { cmp -s /root/is/blender/sokak/$b $f || cp /root/is/blender/sokak/$b $f; }; done
du -sm $H; git status --short | wc -l
