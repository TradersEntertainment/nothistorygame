#!/bin/bash
# duz.sh <proj> <modeller> <hiz>: yürürken basan ayak kalçanın altındayken (kop -12..12) topuk/burun yüksekliği (cm, kare ort./en çok)
for m in $(echo $2 | tr ',' ' '); do iz=${m#H:}
./olc.sh $1 yuru $m hiz=$3 n=90 iz=$iz | grep IZ43 | sed 's/= */=/g;s#/ *#/#g' | awk -v m=$m -v h=$3 '{for(i=1;i<=NF;i++){split($i,a,"=");d[a[1]]=a[2]} if(d["t"]<3.2||d["bas"]!=1)next; split(d["top"],T,"/");split(d["uc"],U,"/"); k=d["kop"]+0; if(k>-12&&k<12){n++;st+=T[2];su+=U[2];if(T[2]+0>mt)mt=T[2]+0;if(U[2]+0>mu)mu=U[2]+0} if(k>=12){o++;so+=U[2]; if(T[2]+0>mo)mo=T[2]+0} } END{printf "%s %.1f: orta topuk %.1f/%.1f burun %.1f/%.1f (n=%d) | onde burun ort %.1f topuk en %.1f\n",m,h,st/n,mt,su/n,mu,n,o?so/o:0,mo}'; done
