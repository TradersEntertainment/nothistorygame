#!/bin/bash
# zincir5.sh <etiket>: taban denetimleri, sonra 13 bölüm (kopya d)
cd /root/is/w43; ./den.sh d $1 > ci/$1.out 2>&1
./ci43.sh d $1 0 3 10a 12:nihat 13:city 20 22 23 26 28o 31o 35o 43o 10g 17o 13 30 28o:edirne >> ci/$1.out 2>&1
echo BITTI >> ci/$1.out
