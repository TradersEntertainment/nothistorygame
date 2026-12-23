#!/bin/bash
# dizi.sh <proj> <cikti> <bolum[:cesit]> [kim]
export DIZI_ACI=${DIZI_ACI:-oyun,on34,yan}
P=/root/is/p/$1; K=$2; B=$3; KIM="${4:-$DIZI_KIM}"
c=${B%%:*}; v=""; [ "$B" != "$c" ] && v="=${B#*:}"; ad=$(echo "$B" | tr ':' '_')
mkdir -p $K; L=$K/log_$ad.txt; cd $P
bash /tmp/claude-0/s/752809200498/scratchpad/arac/yer.sh 1500
PACE=1 YAKINDIZI=$K DIZI_BOLUM=$ad DIZI_KIM="$KIM" timeout ${DIZI_SURE:-900} xvfb-run -a -s "-screen 0 1600x900x24" /root/is/godot/godot --path $P --rendering-driver opengl3 --resolution 1600x900 -- --chapter=$c --autotest$v > $L 2>&1 &
W=$!
# erken bitiş: son diziden sonra ${BOS_SN:-130} sn yeni dizi yoksa ve en az ${EN_AZ:-4} dizi varsa bu koşunun oyunu kapatılır
while kill -0 $W 2>/dev/null; do sleep 5; n=$(grep -c "^YAKINDIZI bitti" $L); [ "$n" != "$n0" ] && { n0=$n; t0=$SECONDS; }; if [ "$n" -ge ${EN_AZ:-4} ] && [ $((SECONDS-t0)) -gt ${BOS_SN:-130} ]; then G=$(ps -eo pid,comm,args | awk -v p="$P " '$2=="godot" && index($0,p){print $1}'); [ -n "$G" ] && kill $G; fi; done
wait $W
kod=$?
/root/is/venv/bin/python -I /home/user/nothistorygame/tools/hareket37/serit.py $K $ad
echo "SONUC $B kod=$kod pass=$(grep -c 'AUTOTEST PASS' $L) err=$(grep -c 'SCRIPT ERROR' $L) dizi=$(grep -c '^YAKINDIZI bitti' $L) kav=$(grep -c '^KAVRAMAAUDIT' $L) log=$L"
