#!/bin/bash
# yokus5.sh <proj> [modeller]: 12 derece iniş (+) ve çıkışta (-) yürüyüş, koşu, dönüş, kalkış, duruş
cd /root/is/w43; M=${2:-asker_yeniceri,nihat2}
for eg in ${EG:-12 -12}; do for k in "yuru hiz=1.3" "kos hiz=2.6" "don aci=120" "kalkis hiz=1.3" "durus hiz=1.3"; do set -- $1 $k; ./olc.sh $1 $2 $M $3 egim=$eg n=24 | tee y5.txt | awk -v e=$eg '{print e, $0}' | sed 's/KAY43 //;s/ikiayakhavada/havada/' | cut -c1-165; grep -q "SCRIPT ERROR" y5.txt && exit 1; done; done
