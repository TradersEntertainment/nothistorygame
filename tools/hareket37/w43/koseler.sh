#!/bin/bash
# koseler.sh <proj>: köşe dönüşü ölçümü, dört açı-hız çifti
cd /root/is/w43
for a in "150 1.2" "110 1.2" "90 0.8" "150 1.6" "45 1.3"; do set -- $1 $a; echo "== aci=$2 hiz=$3"; ./olc.sh $1 kose nihat2,asker_yeniceri,biz_erkek4,urban,fatih,biz_kadin,osm_sarikli_er,H:hikmet hiz=$3 aci=$2 n=60 | awk '{print $2, $4, $5, $7}'; done
