K=/home/user/nothistorygame/docs/_ajan/blender/garaj/kucuk/kare2.sh; O=$1; mkdir -p $O
( KISISIZ=1 ISIN=60 bash $K $O/kapali kapi > $O/kapi_a.log 2>&1 ) &
( DISARI=1 KISISIZ=1 ISIN=60 bash $K $O/acik kapi > $O/kapi_b.log 2>&1 ) &
wait; mv $O/kapali/kapi*.jpg $O/kapi_kapali.jpg; mv $O/acik/kapi*.jpg $O/kapi.jpg; echo KAPI_BITTI; cat $O/kapi_?.log | grep -a "KARE kapi\|Failed\|SHADER"
