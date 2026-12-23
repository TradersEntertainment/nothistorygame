#!/bin/bash
# semt_kare.sh ad sec kare isik en [bayraklar…] : temiz kopyada, oyunun kendi kancasıyla kareler
S=/tmp/claude-0/s/883452612122/scratchpad; ad=$1 sec=$2 kare=$3 isik=$4 en=$5; shift 5
cd $S/anlik2 || exit 1
XDG_DATA_HOME=$S/veri_ekran_b GODOT=$S/godot/godot COZ=${en}x$(( en*9/16 )) SURE=${SURE:-1800} docs/_kanit_semt/s3/arac/kos.sh -s res://docs/_kanit_semt/s3/arac/kare.tscn kamera=${KAM:-$S/anlik2/docs/_kanit_semt/s3/kamera.json} out=$S/koyis/$ad sec=$sec kare=$kare isik=$isik en=$en "$@" > $S/log/$ad.txt 2>&1
echo "kare=$(grep -cE '^S3KARE .*jpg' $S/log/$ad.txt)"; grep -E "SEMTKUR|S3KIR|S3STUDIOS" $S/log/$ad.txt | cut -c1-200
grep -E "SCRIPT ERROR|SHADER ERROR|compilation failed|SEMT (EKSIK|GIZLE|MALZEME|OZEL)" $S/log/$ad.txt | sort | uniq -c | head -12 | cut -c1-200
