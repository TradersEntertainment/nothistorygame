#!/bin/bash
# snap.sh : betiklerin donmuş kopyası ($S/snap); assets ve .godot bağdır
S=${S:-/tmp/f1}; K=/home/user/nothistorygame; D=$S/snap; mkdir -p $D
for f in $K/* $K/.godot; do b=$(basename $f); case $b in scripts|tests|scenes|project.godot|i18n) rsync -a --delete $f $D/ 2>/dev/null || cp -r $f $D/;; *) [ -e $D/$b ] || ln -s $f $D/$b;; esac; done; ls $D | wc -l
