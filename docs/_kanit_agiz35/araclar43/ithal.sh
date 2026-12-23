#!/usr/bin/env bash
# ithal.sh <model> <yeni.glb> : GLB'yi depoya koyar, küçük projede içe aktarır, .scn'yi deponun içe aktarımına koyar
set -e
K=/home/user/nothistorygame; SP=/tmp/claude-0/s/980901168020/scratchpad; m=$1; g=$2; P=$SP/ithal/$m; D=$P/assets/models/g/kadro
mkdir -p $D; cp $SP/once7/project.godot $P/
cp --remove-destination $g $D/$m.glb; cp --remove-destination $K/assets/models/g/kadro/$m.glb.import $D/
for f in $K/assets/models/g/kadro/${m}_Color_*; do [ -f "$f" ] && cp --remove-destination "$f" $D/; done
cd $P; timeout 100 /opt/godot/Godot_v4.4.1-stable_linux.x86_64 --headless --import > imp.log 2>&1 || true
S=$(ls $P/.godot/imported/$m.glb-*.scn); [ -s "$S" ]
cp --remove-destination $g $K/assets/models/g/kadro/$m.glb
for f in $P/.godot/imported/$m.glb-* $P/.godot/imported/${m}_agiz35.png-*; do cp --remove-destination $f $K/.godot/imported/; done
cp --remove-destination $D/${m}_agiz35.png $D/${m}_agiz35.png.import $K/assets/models/g/kadro/
cd $K; git status --short | grep '^ M'; grep -c ERROR $P/imp.log || true; ls -la $S
