#!/bin/bash
# bul.sh <esik> : olc.sh ... iz=<model> çıktısından (stdin) kay > esik olan karelerin çevresi, ayak ayak
awk -v e=$1 '/IZ43/{s=""; for(i=1;i<=NF;i++){ if($i ~ /^s=/) s=$i; if($i ~ /^kay=/){k=$i; sub(/kay=/,"",k); if(k=="")k=$(i+1)}} n[s]++; L[s,n[s]]=$0; K[s,n[s]]=k+0} END{for(s in n){for(i=1;i<=n[s];i++) if(K[s,i]>e){for(j=i-4;j<=i+3;j++) P[s,j]=1} for(i=1;i<=n[s];i++) if(P[s,i]) print L[s,i]}}' | sed -E 's/ (hz|fa|v|gvd|eg)= *[^ ]+//g' | cut -c1-190
