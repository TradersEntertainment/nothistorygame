#!/bin/bash
# olayk.sh <dosya> <esik> [once] [sonra]
awk -v E=$2 -v A=${3:-3} -v B=${4:-3} '/IZ43/{split($0,q," s="); s=substr(q[2],1,1); k=++c[s]; L[s,k]=$0; if (match($0,/kay= *[0-9.]+/)) {split(substr($0,RSTART,RLENGTH),a,"="); if (a[2]+0>E) M[s,k]=1}} END{for(s=0;s<2;s++)for(i=1;i<=c[s];i++){p=0; for(j=i-B;j<=i+A;j++) if(M[s,j])p=1; if(p)print L[s,i]}}' $1 | sed -E 's/IZ43 //; s/walk //; s/ (hz|fa)=[^ ]+//g' | cut -c1-175
