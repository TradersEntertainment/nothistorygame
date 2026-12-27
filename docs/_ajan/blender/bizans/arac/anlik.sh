#!/bin/bash
# anlik.sh <ad>: çalışma ağacının anlık kopyası (varlıklar sert bağ, betikler ve benim çıktılarım gerçek kopya)
S=/home/user/nothistorygame; T=/home/user/is/$1; rm -rf "$T"; mkdir -p "$T"; cd $S
for d in $(ls -A | grep -v "^\.git$"); do case $d in assets|.godot) cp -al $d "$T/";; *) cp -a $d "$T/";; esac; done
for d in assets/ist3d .godot/global_script_class_cache.cfg .godot/uid_cache.bin .godot/editor; do [ -e $d ] && { rm -rf "$T/$d"; cp -a $d "$T/$d"; }; done; rm -rf $T/.godot/shader_cache; du -sh $T | cut -f1
