#!/bin/bash
# kur.sh <kaynak_proj> <hedef_dizin_adi>: kapı projesi = kaynak deneme projesinin (projG kalıbı: scripts/tests/tools kopya,
# gerisi asıl ağaca bağ, yakin_dizi + hud kancası + autoload) kopyası; config/name ayrı. Hedef /root/is/w19/kapi/ altında.
set -e
K="$1"; H="/root/is/w19/kapi/$2"
[ -d "$K/scripts" ] || { echo "kaynak yok"; exit 2; }
[ -e "$H" ] && { echo "hedef var: $H"; exit 2; }
cp -a "$K" "$H"
sed -i "s/^config\/name=.*/config\/name=\"w19kapi_$2\"/" "$H/project.godot"
grep -q 'YakinDizi=' "$H/project.godot" || { echo "autoload yok"; exit 3; }
[ -f "$H/scripts/npc/yakin_dizi.gd" ] || cp /root/is/w19/kapi/yakin_dizi.gd "$H/scripts/npc/"
grep -q '_yakindizi_bekle' "$H/scripts/ui/hud.gd" || { echo "hud kancası yok"; exit 4; }
echo "KAPI $H"
