#!/bin/bash
# temas.sh <proj> <etiket> <bolum[:cesit]> [en_cok] [bos_sn]: elleri bir şeye değenlerin kareleri (son kareden bos_sn sonra oyun kapanır)
S=/tmp/claude-0/s/752809200498/scratchpad; P=/root/is/p/$1; ad=$2_$(echo $3 | tr ':' '_'); c=${3%%:*}; v=""; [ "$3" != "$c" ] && v="=${3#*:}"; L=$S/tk/$ad.log; mkdir -p $S/tk; cd $P
bash $S/arac/yer.sh 1500 || exit 1
PACE=1 TEMASKARE=$S/tk/$ad.jpg TEMASKARE_N=${4:-6} timeout ${SURE:-700} xvfb-run -a -s "-screen 0 640x480x24" /root/is/godot/godot --path $P --rendering-driver opengl3 --resolution 480x270 -- --chapter=$c --autotest$v > $L 2>&1 &
W=$!; t0=$SECONDS; n0=0
while kill -0 $W 2>/dev/null; do sleep 4; n=$(grep -c "^TEMASKARE" $L); [ "$n" != "$n0" ] && { n0=$n; t0=$SECONDS; }; if [ "$n" -ge ${4:-6} ] || { [ "$n" -gt 0 ] && [ $((SECONDS-t0)) -gt ${5:-90} ]; }; then G=$(ps -eo pid,comm,args | awk -v p="$P " '$2=="godot" && index($0,p){print $1}'); [ -n "$G" ] && kill $G; fi; done
wait $W; echo "TEMAS $3 kod=$? kare=$(grep -c '^TEMASKARE' $L) err=$(grep -c 'SCRIPT ERROR' $L)"
