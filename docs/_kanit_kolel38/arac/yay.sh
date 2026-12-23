#!/bin/bash
# yay.sh: ana ağaçta son 1 saatte içe aktarılan dosyaları deneme kopyalarına yayar (yardımcınınki hariç: yalnız eksikler)
R=/home/user/nothistorygame/.godot/imported
for p in kolel jest serit; do find $R -type f -mmin -${1:-60} -print0 | xargs -0 -r cp -lf -t /root/is/p/$p/.godot/imported/; done
