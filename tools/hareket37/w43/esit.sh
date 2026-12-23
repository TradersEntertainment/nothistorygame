#!/bin/bash
# esit.sh <ad> : depodaki scripts/tests/tools -> deneme kopyası (hud kancası ve yakin_dizi korunur)
R=/home/user/nothistorygame; H=/root/is/w43/$1
for f in $(cd $R && find scripts tests tools -newer $H/.esit -type f \( -name '*.gd' -o -name '*.tscn' -o -name '*.py' -o -name '*.sh' \) 2>/dev/null); do
 [ $f = scripts/ui/hud.gd ] && continue; mkdir -p $(dirname $H/$f); cp $R/$f $H/$f; done; touch $H/.esit
