#!/usr/bin/env bash
# hazirla.sh <surum> "<ad>" [Godot sablon .tpz ya da klasoru] : yayin oncesi her seyi hazirlar ve SINAR; hicbir seyi yayinlamaz
#   kurucuyu derler, sablon verildiyse Linux motorunu ve Mac iskeletini cikarir, surum listesini yazar, butun kurucu denemelerini kosar.
#   Ortam: ONCEKI=<yayindaki surumun pck'si> (kac MB inecegini yazar)  ESKI_KURUCU=<yayindaki Setup exe> (gecis denemesi)  PYTHON
S=${3:+$(cygpath -m "$(realpath "$3")")}; cd "$(dirname "$0")" || exit 1; export PYTHONUTF8=1 PYTHONDONTWRITEBYTECODE=1; KOK=${OYUN_KOK:-C:/oyun}; P=${PYTHON:-$KOK/pisir/env/Scripts/python.exe}; C=${CIKTI:-$KOK/gecici/yayin4}; export CIKTI=$C KURUCU=$C/Kurucu.exe MOTOR=${MOTOR:-$KOK/gecici/motor}
[ $# -ge 2 ] || { sed -n 2,4p hazirla.sh; exit 2; }; mkdir -p "$C" || exit 1
bash ../kurucu/derle.sh "$(cygpath -w "$C/Kurucu.exe")" && bash ../kurucu/derle.sh "$(cygpath -w "$C/Kurucu_sinama.exe")" SINAMA || { echo "KURUCU DERLENMEDI"; exit 1; }
if [ -n "$S" ]; then "$P" motor_al.py "$1" "$S" "$MOTOR" || exit 1
elif [ -d "$MOTOR" ] && [ -f "$MOTOR/mac/Contents/Info.plist" ]; then sed -i -E "s|(<key>CFBundle(ShortVersionString\|Version)</key><string>)[^<]*|\1$1|" "$MOTOR/mac/Contents/Info.plist"; fi      # motor ayni, yalniz surum yazisi
"$P" yayin.py hazirla "$1" "$2" || exit 1; if [ -n "$ONCEKI" ]; then "$P" yayin.py fark "$ONCEKI" || exit 1; fi
T="$C/dene_$$"; mkdir -p "$T"; k=0      # denemeler ~100 MB yer tutar, sonunda silinir
"$P" ../kurucu/dene.py "$(cygpath -w "$C/Kurucu.exe")" "$T/w" ${ESKI_KURUCU:+"$ESKI_KURUCU" "$C/Kurucu_sinama.exe"} > "$C/dene_windows.txt" 2>&1 || k=1; tail -1 "$C/dene_windows.txt"; grep KALDI "$C/dene_windows.txt"
"$P" ../linux/dene.py "$T/l" "$(cygpath -w "$(command -v bash)")" > "$C/dene_linux.txt" 2>&1 || k=1; tail -1 "$C/dene_linux.txt"; grep KALDI "$C/dene_linux.txt"
rm -rf "$T"; [ $k = 0 ] && echo "SINAMALAR GECTI. Gercek boyda prova: yayin.py sunucu 8917 ; sonra Kurucu.exe --klasor <bos> --kaynak http://127.0.0.1:8917/kurulum.json --acma" || { echo "SINAMA KALDI, YAYINLAMA"; exit 1; }
