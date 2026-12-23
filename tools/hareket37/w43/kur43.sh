#!/bin/bash
# kur43.sh <ad> : deneme kopyası /root/is/w43/<ad> (scripts tests tools kopya, gerisi bağ)
R=/home/user/nothistorygame; H=/root/is/w43/$1; mkdir -p $H
rm -rf $H/scripts $H/tests $H/tools; cp -a $R/scripts $R/tests $R/tools $H/
for f in assets scenes i18n icon.svg icon.svg.import VERSION .godot; do [ -e $H/$f ] || ln -s $R/$f $H/$f; done
cp $R/project.godot $H/project.godot
sed -i "s/^config\/name=.*/config\/name=\"w43_$1\"/" $H/project.godot
grep -q YakinDizi= $H/project.godot || sed -i 's/^\[autoload\]$/[autoload]\n\nYakinDizi="*res:\/\/scripts\/npc\/yakin_dizi.gd"/' $H/project.godot
cp $R/tools/hareket37/yakin_dizi.gd $H/scripts/npc/yakin_dizi.gd
cd $H && patch -p5 -s scripts/ui/hud.gd < tools/hareket37/hud_hook.diff
echo ok $H
grep -q '^\[shader_globals\]' $H/project.godot || { echo; cat /root/is/w43/globals.txt; } >> $H/project.godot
grep -q Olay43= $H/project.godot || sed -i 's/^\[autoload\]$/[autoload]\n\nOlay43="*res:\/\/tools\/hareket37\/olay43.gd"/' $H/project.godot
touch $H/.esit
