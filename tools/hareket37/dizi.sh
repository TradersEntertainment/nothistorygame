#!/bin/bash
# Oyun içi hareket şeridi. Kullanım: dizi.sh <cikti> <bolum[:cesit]> [kim]
# Deneme projesinde (/root/is/w18/arac/proj) bölümü PACE=1 autotest'le oynatır; YAKINDIZI açık: seçilen kişi(ler)in
# konuşma başı / yürüme / boşta anlarında N ardışık kare (her açı ayrı kamera), sonra 4x3 şerit.
# Ortam (isteğe bağlı): DIZI_KIM (kim verilmezse), DIZI_N=12, DIZI_FPS=15, DIZI_ACI=oyun,on34,yan, DIZI_AN=konus,yuru,bos,
#   DIZI_MESAFE, DIZI_BOY=640x480, DIZI_ZAMAN=sabit|gercek, DIZI_SEYREK1=1, DIZI_KONUS_GEC=0, DIZI_SURE=900 (timeout sn)
# Çıktı: <cikti>/log_<bolum>.txt, <cikti>/kare/..., <cikti>/serit_<bolum>_<kisi>_<an>_<aci>.jpg; her şerit için "DIZI <dosya>".
G=/root/is/godot/godot
P=${DIZI_P:-/root/is/w18/arac/proj}
PY=/root/is/venv/bin/python3
K="$1"; B="$2"; KIM="${3:-$DIZI_KIM}"
if [ -z "$K" ] || [ -z "$B" ]; then echo "kullanim: dizi.sh <cikti> <bolum[:cesit]> [kim]"; exit 2; fi
case "$K" in /root/is/w18/*|/root/is/w19/*) ;; *) echo "cikti /root/is/w18/ altinda olmali"; exit 2;; esac
c=${B%%:*}; v=""; [ "$B" != "$c" ] && v="=${B#*:}"
ad=$(echo "$B" | tr ':' '_')
mkdir -p "$K"
L="$K/log_$ad.txt"
cd "$P" || exit 1
SURE=${DIZI_SURE:-900}; [ "$SURE" -gt 900 ] && SURE=900
PACE=1 YAKINDIZI="$K" DIZI_BOLUM="$ad" DIZI_KIM="$KIM" timeout "$SURE" xvfb-run -a -s "-screen 0 1600x900x24" \
  "$G" --path "$P" --rendering-driver opengl3 --resolution 1600x900 -- --chapter=$c --autotest$v > "$L" 2>&1
kod=$?
"$PY" -I /root/is/w18/arac/serit.py "$K" "$ad"
echo "SONUC $B kod=$kod pass=$(grep -c 'AUTOTEST PASS' "$L") err=$(grep -c 'SCRIPT ERROR' "$L") dizi=$(grep -c '^YAKINDIZI bitti' "$L") log=$L"
