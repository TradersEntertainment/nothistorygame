#!/bin/bash
# esitle.sh <proj>: ana ağacın scripts/tests/tools'unu deneme projesine kopyalar (hud.gd ve yakin_dizi.gd dışında)
cd /home/user/nothistorygame && tar c --exclude=scripts/ui/hud.gd --exclude=scripts/npc/yakin_dizi.gd scripts tests tools | tar x -C /root/is/p/$1 && echo ESIT $1
