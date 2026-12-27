#!/usr/bin/env bash
# ses_denet.sh <bolum…> : bolumu bassiz botla, sozler gercek suresinde calarken oynatir; ses denetcisi (AudioAudit) kesilen, ust uste binen, sessiz kalan sozu yazar. Cikti: log/ses_denet_<bolum>.txt
export MSYS_NO_PATHCONV=1
for b in "$@"; do ( source C:/oyun/arac/sira.sh; e=sd_$b; export APPDATA='D:\oyun_gecici\appdata\bot_'$e PACE=1; mkdir -p D:/oyun_gecici/appdata/bot_$e; cd C:/oyun/otr; t=$(date +%s); L=C:/oyun/log/ses_denet_$b.txt
kos ${SURE:-1500} $L C:/oyun/godot/Godot_v4.4.1-stable_win64_console.exe --headless --path . -- --chapter=$b --autotest --audioaudit=C:/oyun/log/ses_denet; rc=$?
echo "$b $(grep -aoE 'AUTOTEST[ _]?(PASS|FAIL)|(PASS|FAIL)' $L | tail -1) rc=$rc scripthata=$(grep -ac 'SCRIPT ERROR' $L) $(( $(date +%s)-t )) sn"; PYTHONUTF8=1 C:/oyun/pisir/env/Scripts/python.exe C:/oyun/arac/ses_ozet.py $L ); done
