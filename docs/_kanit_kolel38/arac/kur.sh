#!/bin/bash
# kur.sh <ad> [ref]: deneme projesi /root/is/p/<ad>: scripts tests tools kopya (ref verilirse o git ağacından), gerisi bağ
R=/home/user/nothistorygame; P=/root/is/p/$1; mkdir -p $P
for f in assets i18n scenes docs store icon.svg icon.svg.import VERSION export_presets.cfg; do ln -sfn $R/$f $P/$f; done
if [ ! -d $P/.godot ]; then mkdir -p $P/.godot; cp -al $R/.godot/imported $P/.godot/imported; (cd $R/.godot && for x in *; do [ "$x" = imported ] || cp -a "$x" $P/.godot/; done); fi
if [ -n "$2" ]; then rm -rf $P/scripts $P/tests $P/tools; (cd $R && git archive $2 scripts tests tools project.godot) | tar x -C $P; else rm -rf $P/scripts $P/tests $P/tools; cp -a $R/scripts $R/tests $R/tools $P/; cp $R/project.godot $P/; fi
sed -i "s/^config\/name=.*/config\/name=\"deneme_$1\"/" $P/project.godot
sed -i '/^\[autoload\]/a\\nYakinDizi="*res://scripts/npc/yakin_dizi.gd"' $P/project.godot
cp $R/tools/hareket37/yakin_dizi.gd $P/scripts/npc/
cd $P && patch -s scripts/ui/hud.gd $R/tools/hareket37/hud_hook.diff && echo "KUR $P"
