#!/bin/bash
# anlik.sh [kayıt] : ölçüm kopyasının kodunu yalnız kayıtlı ağaçtan yeniler (yardımcıların yarım dosyaları girmez)
K=${1:-HEAD}
cd /home/user/nothistorygame || exit 1
rm -rf /tmp/claude-0/s/883452612122/scratchpad/anlik/scripts /tmp/claude-0/s/883452612122/scratchpad/anlik/tests /tmp/claude-0/s/883452612122/scratchpad/anlik/scenes
git archive "$K" project.godot scripts scenes tests i18n tools docs/_kanit_semt assets/ist3d icon.svg icon.svg.import VERSION | tar -x -C /tmp/claude-0/s/883452612122/scratchpad/anlik
touch /tmp/claude-0/s/883452612122/scratchpad/anlik/docs/.gdignore
echo "anlik = $(git rev-parse --short "$K") betik=$(find /tmp/claude-0/s/883452612122/scratchpad/anlik/scripts -name '*.gd' | wc -l)"
