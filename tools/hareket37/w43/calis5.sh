#!/bin/bash
# calis5.sh <proj> <model>: çekiç/balta işçisinin kalça, el ve diz aralığı (cm, derece)
cd /root/is/w43
for a in "hammer mallet" "chop axe"; do set -- $1 $2 $a; ./olc.sh $1 calis $2 is=$3 alet=$4 n=40 iz=$2 > c5.txt; echo "$3: $(grep CAL43 c5.txt | awk 'function n(s){gsub(/[^0-9.-]/,"",s); return s+0} NR>90{v[1]=n(substr($3,7));v[2]=n($4);v[3]=n($5);v[4]=n($7);v[5]=n(substr($9,5));v[6]=n($10); for(i=1;i<=6;i++){if(!(i in m)||v[i]<m[i])m[i]=v[i]; if(!(i in M)||v[i]>M[i])M[i]=v[i]}} END{printf "kalca x %.1f..%.1f y %.1f..%.1f z %.1f..%.1f | el y %.0f..%.0f | diz %.0f..%.0f / %.0f..%.0f",m[1],M[1],m[2],M[2],m[3],M[3],m[4],M[4],m[5],M[5],m[6],M[6]}') $(grep ERR c5.txt | head -2) $(tail -1 c5.txt | cut -c38-90)"; done
