#!/bin/bash
# adim_boyu.sh <proj>: adım boyu / insanın aynı hızdaki adımı (L = kök(0,39 v)); maskeden adım sayısıyla
cd /root/is/w43
for h in 0.55 0.9 1.3 2.0; do ./olc.sh $1 yuru asker_yeniceri,nihat2,H:hikmet,biz_erkek4,urban,biz_mizrakci hiz=$h n=40 | awk -v v=$h 'function say(m,  i,c){c=0; for(i=1;i<=length(m);i++) if(substr(m,i,1)=="1" && substr(m,i==1?length(m):i-1,1)=="0")c++; return c}
{for(i=1;i<=NF;i++){split($i,a,"="); if(a[1]=="klip")k=a[2]; if(a[1]=="hz")hz=a[2]; if(a[1]=="fa")fa=a[2]; if(a[1]=="walk"||a[1]=="run"){split(a[2],b,"/"); sub("s","",b[1]); T[a[1]]=b[1]; A[a[1]]=say(b[2])+say(b[3])}} L=v*T[k]/hz/A[k]; N=sqrt(0.39*v); printf "%s v=%s %s fa=%.2f adim=%d adim/dk=%.0f L=%.2f insan=%.2f oran=%.2f\n",$2,v,k,fa,A[k],60*A[k]*hz/T[k],L,N,L/N}'; done
