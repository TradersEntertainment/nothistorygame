#!/usr/bin/env bash
# "önce" projesi: bütün dosyalar sert bağ, yedi yüz yamasız
set -e
K=/home/user/nothistorygame; SP=/tmp/claude-0/s/980901168020/scratchpad; O=/home/user/once
mkdir -p $O; cd $K
for d in *; do [ "$d" = docs ] && continue; cp -al "$K/$d" "$O/"; done
cp -al .godot $O/
rm -rf $O/scripts $O/project.godot; cp -a scripts project.godot $O/
rm -rf $O/.godot/shader_cache; for f in $O/.godot/*; do [ -f "$f" ] && cp "$f" "$f.y" && mv -f "$f.y" "$f"; done
for a in hikmet nihat2 fatih tolga2 theodoros imparator giustiniani2; do
  rm -f $O/assets/models/g/kadro/$a.glb; cp $SP/once7/assets/models/g/kadro/$a.glb $O/assets/models/g/kadro/
  for f in $SP/once7/.godot/imported/$a.glb-*; do rm -f $O/.godot/imported/$(basename $f); cp $f $O/.godot/imported/; done
done
echo TAMAM
