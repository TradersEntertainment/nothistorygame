#!/bin/bash
# dkopya.sh <ad> : bir'in calisma agacindan ayrik kopya (betikler), varliklar bir'e bag
R=/root/is/bir; H=/root/is/$1; mkdir -p $H; rm -rf $H/scripts $H/tests $H/tools
(cd $R && tar c scripts tests tools project.godot) | tar x -C $H
for d in assets i18n scenes docs icon.svg icon.svg.import .godot VERSION export_presets.cfg; do ln -sfn $R/$d $H/$d; done
sed -i "s#^config/name=.*#config/name=\"b44_$1\"#" $H/project.godot
