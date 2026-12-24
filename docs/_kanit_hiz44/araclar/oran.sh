#!/bin/bash
# oran.sh sen [n] [kare]: iki yol aynı anda; kare ve aktarım ortancası (ms/kişi) + oran
S=/tmp/claude-0/s/759067349743/scratchpad; cd ${KOKU:-/home/user/nothistorygame}; G=$S/godot/godot; export GDERI_HIZ_KIT=${KIT:-$S/derleme/libhiz.so}
for sen in $1; do a="sen=$sen n=${2:-16} kare=${3:-300} $4"
timeout 100 $G --headless --fixed-fps 60 --path . res://tests/_hiz44/hiz.tscn -- $a > $S/oy_$sen.txt 2>&1 & 
GDERI_HIZ0=1 timeout 100 $G --headless --fixed-fps 60 --path . res://tests/_hiz44/hiz.tscn -- $a > $S/oe_$sen.txt 2>&1; wait
python3 - $S/oe_$sen.txt $S/oy_$sen.txt $sen <<'P'
import re,sys
def o(f):
    r={}
    for m in re.finditer(r"HIZ44 (\w+) .*?kisi=(\d+).*?ort=([\d.]+) ortanca=([\d.]+)",open(f).read()): r[m[1]]=(float(m[4])/int(m[2]),float(m[3])/int(m[2]))
    return r
I=lambda f:float(re.search(r"HIZ44 islemci .*?kisi_basi=([\d.]+)",open(f).read())[1])
a,b=o(sys.argv[1]),o(sys.argv[2])
i,j=I(sys.argv[1]),I(sys.argv[2])
k,l=a["kare"][0],b["kare"][0]; m,n=a["aktarim"][0],b["aktarim"][0]
print("%-8s işlemci: %.3f → %.3f ms/kişi (%.2f)   kare: %.3f → %.3f (%.2f)   aktarım: %.3f → %.3f (%.2f)"%(sys.argv[3],i,j,j/i,k,l,l/k,m,n,n/m))
P
done
